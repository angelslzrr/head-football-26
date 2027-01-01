class_name GeneradorEliminacion
extends GeneradorFormato
## Generador para llaves de eliminación directa (partido único o ida y vuelta).


@warning_ignore("integer_division")
func generar_estructura(fase: FaseTorneo, equipos: Array[String]) -> void:
	var orden: Array[String] = []
	orden.assign(equipos)
	if fase.sorteo_aleatorio:
		AleatorioUtil.mezclar(orden)

	var llaves: Array[LlaveEliminacion] = []
	for i: int in range(0, orden.size() - 1, 2):
		var llave := LlaveEliminacion.new()
		llave.ronda = 1
		llave.posicion = i / 2
		llave.equipo_local = orden[i]
		llave.equipo_visitante = orden[i + 1]
		llave.ida_y_vuelta = fase.llaves_ida_y_vuelta
		llaves.append(llave)

	fase.llaves = llaves


func procesar_resultado(
	fase: FaseTorneo,
	equipo_local: String,
	equipo_visitante: String,
	goles_local: int,
	goles_visitante: int
) -> void:
	var llave: LlaveEliminacion = null
	for l: LlaveEliminacion in fase.llaves:
		if l.jugado:
			continue
		var coincide_directo: bool = l.equipo_local == equipo_local and l.equipo_visitante == equipo_visitante
		var coincide_inverso: bool = l.ida_y_vuelta and l.equipo_local == equipo_visitante and l.equipo_visitante == equipo_local
		if coincide_directo or coincide_inverso:
			llave = l
			break

	if llave == null:
		return

	if not llave.ida_y_vuelta:
		if goles_local == goles_visitante:
			var resuelto: Vector2i = SimulationEngine.resolver_empate_si_corresponde(
				equipo_local,
				equipo_visitante,
				goles_local,
				goles_visitante
			)
			goles_local = resuelto.x
			goles_visitante = resuelto.y

		llave.goles_local_ida = goles_local
		llave.goles_visitante_ida = goles_visitante
		llave.jugado_ida = true
		llave.ganador = equipo_local if goles_local >= goles_visitante else equipo_visitante
	elif not llave.jugado_ida:
		# Es la ida. Un empate aquí es válido; no hay penales.
		llave.goles_local_ida = goles_local
		llave.goles_visitante_ida = goles_visitante
		llave.jugado_ida = true
	else:
		# Es la vuelta.
		llave.goles_local_vuelta = goles_local
		llave.goles_visitante_vuelta = goles_visitante
		llave.jugado_vuelta = true

		if llave.goles_global_local == llave.goles_global_visitante:
			# Empate global: desempata el de mejor Ranking FIFA.
			var puesto_local_original: int = RankingFifaProvider.obtener_posicion(llave.equipo_local)
			var puesto_visitante_original: int = RankingFifaProvider.obtener_posicion(llave.equipo_visitante)

			if puesto_local_original <= puesto_visitante_original:
				llave.goles_visitante_vuelta += 1
			else:
				llave.goles_local_vuelta += 1

		llave.ganador = llave.equipo_local if llave.goles_global_local >= llave.goles_global_visitante else llave.equipo_visitante

	_generar_siguiente_ronda_si_corresponde(fase, llave.ronda)


@warning_ignore("integer_division")
func _generar_siguiente_ronda_si_corresponde(fase: FaseTorneo, ronda_recien_jugada: int) -> void:
	if fase.ronda_unica:
		return

	var llaves_ronda: Array[LlaveEliminacion] = []
	for l: LlaveEliminacion in fase.llaves:
		if l.ronda == ronda_recien_jugada:
			llaves_ronda.append(l)

	llaves_ronda.sort_custom(func(a: LlaveEliminacion, b: LlaveEliminacion) -> bool:
		return a.posicion < b.posicion
	)

	for l: LlaveEliminacion in llaves_ronda:
		if not l.jugado:
			return

	if llaves_ronda.size() <= 1:
		return

	var ganadores: Array[String] = []
	for l: LlaveEliminacion in llaves_ronda:
		ganadores.append(l.ganador)

	var siguiente_ronda: int = ronda_recien_jugada + 1
	for i: int in range(0, ganadores.size() - 1, 2):
		var nueva_llave := LlaveEliminacion.new()
		nueva_llave.ronda = siguiente_ronda
		nueva_llave.posicion = i / 2
		nueva_llave.equipo_local = ganadores[i]
		nueva_llave.equipo_visitante = ganadores[i + 1]
		nueva_llave.ida_y_vuelta = fase.llaves_ida_y_vuelta
		fase.llaves.append(nueva_llave)


func fase_completa(fase: FaseTorneo) -> bool:
	if fase.llaves.is_empty():
		return false

	if fase.ronda_unica:
		for l: LlaveEliminacion in fase.llaves:
			if not l.jugado:
				return false
		return true

	var ronda_final: int = _obtener_ronda_maxima(fase)
	var llaves_final: Array[LlaveEliminacion] = []
	for l: LlaveEliminacion in fase.llaves:
		if l.ronda == ronda_final:
			llaves_final.append(l)

	return llaves_final.size() == 1 and llaves_final[0].jugado


func obtener_clasificados(fase: FaseTorneo) -> Array[String]:
	if fase.llaves.is_empty():
		return []

	if fase.ronda_unica:
		var ganadores: Array[String] = []
		for l: LlaveEliminacion in fase.llaves:
			ganadores.append(l.ganador)
		return ganadores

	var ronda_final: int = _obtener_ronda_maxima(fase)
	var final_llave: LlaveEliminacion = null
	for l: LlaveEliminacion in fase.llaves:
		if l.ronda == ronda_final:
			final_llave = l
			break

	if final_llave == null:
		return []

	var campeon: String = final_llave.ganador
	var subcampeon: String = final_llave.equipo_visitante if final_llave.ganador == final_llave.equipo_local else final_llave.equipo_local
	return [campeon, subcampeon]


func _obtener_ronda_maxima(fase: FaseTorneo) -> int:
	var max_ronda: int = -1
	for l: LlaveEliminacion in fase.llaves:
		if l.ronda > max_ronda:
			max_ronda = l.ronda
	return max_ronda
