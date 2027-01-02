class_name GestorTorneo
extends RefCounted
## Orquestador principal de la lógica competitiva de eliminatorias y fases.


static func obtener_generador(tipo: int) -> GeneradorFormato:
	match tipo:
		TipoFormato.ROUND_ROBIN:
			return GeneradorRoundRobin.new()
		TipoFormato.GRUPOS:
			return GeneradorGrupos.new()
		TipoFormato.ELIMINACION:
			return GeneradorEliminacion.new()
		_:
			push_error("Tipo de formato no soportado: %d" % tipo)
			return null


static func registrar_anfitriones_si_corresponde(estado: TournamentState) -> void:
	if estado == null:
		return
	if RepositorioFormatos.normalizar_region(estado.region) != "Norte y Centroamérica":
		return
	for anfitrion: String in RepositorioEquipos.obtener_nombres_anfitriones_mundial():
		estado.agregar_clasificado_directo_unico(anfitrion)


static func iniciar_torneo(estado: TournamentState, fases: Array[FaseTorneo], equipos: Array[String]) -> void:
	estado.fases = fases
	estado.fase_actual_indice = 0
	registrar_anfitriones_si_corresponde(estado)

	if fases.is_empty():
		return

	var primera_fase: FaseTorneo = fases[0]
	var hay_separacion_por_ranking: bool = primera_fase.equipos_participantes_iniciales > 0 \
		and primera_fase.equipos_participantes_iniciales < equipos.size()

	var entrada_primera_fase: Array[String] = []

	if hay_separacion_por_ranking:
		var ordenados: Array[String] = []
		ordenados.assign(equipos)
		var posiciones: Dictionary = {}
		for eq: String in ordenados:
			posiciones[eq] = RankingFifaProvider.obtener_posicion(eq)
		ordenados.sort_custom(func(a: String, b: String) -> bool:
			return int(posiciones[a]) > int(posiciones[b])
		)

		var corte: int = primera_fase.equipos_participantes_iniciales
		entrada_primera_fase.assign(ordenados.slice(0, corte))

		var sembrados: Array[String] = []
		sembrados.assign(ordenados.slice(corte, ordenados.size()))
		if fases.size() > 1:
			fases[1].equipos_directos = sembrados
	else:
		entrada_primera_fase.assign(equipos)

	var generador: GeneradorFormato = obtener_generador(primera_fase.tipo)
	if generador != null:
		generador.generar_estructura(primera_fase, entrada_primera_fase)


static func procesar_resultado(
	estado: TournamentState,
	equipo_local: String,
	equipo_visitante: String,
	goles_local: int,
	goles_visitante: int
) -> void:
	var fase_actual: FaseTorneo = estado.fase_actual
	if fase_actual == null:
		return

	var generador: GeneradorFormato = obtener_generador(fase_actual.tipo)
	if generador != null:
		generador.procesar_resultado(fase_actual, equipo_local, equipo_visitante, goles_local, goles_visitante)


## Devuelve Array[Dictionary] con claves {"local": String, "visitante": String}.
static func obtener_partidos_pendientes(fase: FaseTorneo) -> Array[Dictionary]:
	var pendientes: Array[Dictionary] = []

	match fase.tipo:
		TipoFormato.ROUND_ROBIN:
			for p: PartidoFixture in fase.calendario:
				if not p.jugado:
					pendientes.append({"local": p.equipo_local, "visitante": p.equipo_visitante})
		TipoFormato.GRUPOS:
			for grupo: GrupoTorneo in fase.grupos:
				for p: PartidoFixture in grupo.calendario:
					if not p.jugado:
						pendientes.append({"local": p.equipo_local, "visitante": p.equipo_visitante})
		TipoFormato.ELIMINACION:
			for l: LlaveEliminacion in fase.llaves:
				if l.jugado:
					continue
				if not l.ida_y_vuelta or not l.jugado_ida:
					pendientes.append({"local": l.equipo_local, "visitante": l.equipo_visitante})
				else:
					pendientes.append({"local": l.equipo_visitante, "visitante": l.equipo_local})

	return pendientes


static func avanzar_fase_si_corresponde(estado: TournamentState) -> bool:
	var fase_actual: FaseTorneo = estado.fase_actual
	if fase_actual == null:
		return false

	var generador_actual: GeneradorFormato = obtener_generador(fase_actual.tipo)
	if generador_actual == null or not generador_actual.fase_completa(fase_actual):
		return false

	fase_actual.completada = true

	var clasificados: Array[String] = []

	if fase_actual.comparar_grupos_con_tabla_ajustada and fase_actual.tipo == TipoFormato.GRUPOS:
		# Caso UEFA: tabla ajustada a 6 partidos (descartando 5.º puesto) para segundos y terceros.
		var generador_grupos := generador_actual as GeneradorGrupos
		var resultado: Dictionary = generador_grupos.obtener_clasificados_con_tabla_ajustada(fase_actual)
		var directos_raw: Variant = resultado["directos"]
		var playoff_raw: Variant = resultado["playoff"]

		var directos: Array[String] = []
		if directos_raw is Array:
			for eq: Variant in directos_raw:
				var nombre_eq: String = str(eq)
				directos.append(nombre_eq)
				estado.agregar_clasificado_directo_unico(nombre_eq)

		if playoff_raw is Array:
			for eq: Variant in playoff_raw:
				clasificados.append(str(eq))

		print("🌍 %d equipos clasificaron DIRECTO al Mundial: %s" % [directos.size(), ", ".join(directos)])
	elif fase_actual.divide_clasificados and fase_actual.tipo == TipoFormato.GRUPOS:
		# Caso CAF y CONCACAF Ronda 3
		var generador_grupos := generador_actual as GeneradorGrupos
		var resultado: Dictionary = generador_grupos.obtener_clasificados_con_repechaje(
			fase_actual,
			fase_actual.cantidad_clasificados_extra
		)
		var directos_raw: Variant = resultado["directos"]
		var segundos_raw: Variant = resultado["mejores_segundos"]

		var directos: Array[String] = []
		if directos_raw is Array:
			for eq: Variant in directos_raw:
				var nombre_eq: String = str(eq)
				directos.append(nombre_eq)
				estado.agregar_clasificado_directo_unico(nombre_eq)

		if segundos_raw is Array:
			for eq: Variant in segundos_raw:
				clasificados.append(str(eq))

		var posiciones: Dictionary = {}
		for eq: String in clasificados:
			posiciones[eq] = RankingFifaProvider.obtener_posicion(eq)
		clasificados.sort_custom(func(a: String, b: String) -> bool:
			return int(posiciones[a]) < int(posiciones[b])
		)

		print("🌍 %d equipos clasificaron DIRECTO al Mundial: %s" % [directos.size(), ", ".join(directos)])
	elif fase_actual.repechaje_por_grupo > 0 and fase_actual.tipo == TipoFormato.GRUPOS:
		# Caso Asia: reparto interno a cada grupo.
		var generador_grupos := generador_actual as GeneradorGrupos
		var resultado: Dictionary = generador_grupos.obtener_clasificados_por_grupo(fase_actual)
		var directos_raw: Variant = resultado["directos"]
		var repechaje_raw: Variant = resultado["repechaje"]

		var directos: Array[String] = []
		if directos_raw is Array:
			for eq: Variant in directos_raw:
				var nombre_eq: String = str(eq)
				directos.append(nombre_eq)
				estado.agregar_clasificado_directo_unico(nombre_eq)

		if repechaje_raw is Array:
			for eq: Variant in repechaje_raw:
				clasificados.append(str(eq))

		print("🌏 %d equipos clasificaron DIRECTO al Mundial: %s" % [directos.size(), ", ".join(directos)])
	else:
		clasificados = generador_actual.obtener_clasificados(fase_actual)

		if fase_actual.clasifican_a_siguiente_fase >= 0 and fase_actual.clasifican_a_siguiente_fase < clasificados.size():
			var recortados: Array[String] = []
			recortados.assign(clasificados.slice(0, fase_actual.clasifican_a_siguiente_fase))
			clasificados = recortados

	var siguiente_indice: int = estado.fase_actual_indice + 1

	if siguiente_indice >= estado.fases.size():
		if not fase_actual.comparar_grupos_con_tabla_ajustada and not fase_actual.divide_clasificados and fase_actual.repechaje_por_grupo == 0:
			if fase_actual.tipo == TipoFormato.ROUND_ROBIN or fase_actual.tipo == TipoFormato.GRUPOS:
				var zonas: Dictionary = ZonasClasificacionHelper.obtener_zonas(fase_actual)
				var directos_zonas: Variant = zonas["directos"]
				if directos_zonas is Array:
					for eq: Variant in directos_zonas:
						estado.agregar_clasificado_directo_unico(str(eq))
			elif fase_actual.tipo == TipoFormato.ELIMINACION:
				if not fase_actual.ganador_es_repechaje and clasificados.size() > 0:
					var cantidad_directos: int = mini(maxi(fase_actual.cantidad_llaves_finales, 1), clasificados.size())
					for i: int in range(cantidad_directos):
						estado.agregar_clasificado_directo_unico(clasificados[i])

		if fase_actual.tipo == TipoFormato.ELIMINACION and clasificados.size() > 0:
			if fase_actual.cantidad_llaves_finales > 1:
				print("🏆 Torneo finalizado. Clasificados de Play-offs: %s" % ", ".join(clasificados))
			else:
				print("🏆 Torneo finalizado. Campeón: %s" % clasificados[0])
		else:
			var listado: String = ", ".join(clasificados) if clasificados.size() > 0 else "(sin clasificados)"
			print("🏁 Torneo finalizado. Clasificados: %s" % listado)
		return true

	var fase_siguiente: FaseTorneo = estado.fases[siguiente_indice]

	if fase_actual.tipo == TipoFormato.GRUPOS and fase_siguiente.tipo == TipoFormato.ELIMINACION:
		if not fase_siguiente.sorteo_aleatorio and not fase_siguiente.sorteo_por_bombos:
			clasificados = _reordenar_cruce_cruzado(clasificados)

	var entrada: Array[String] = []
	entrada.assign(clasificados)
	if fase_siguiente.equipos_directos.size() > 0:
		entrada.append_array(fase_siguiente.equipos_directos)

	var generador_siguiente: GeneradorFormato = obtener_generador(fase_siguiente.tipo)
	if generador_siguiente != null:
		generador_siguiente.generar_estructura(fase_siguiente, entrada)
	estado.fase_actual_indice = siguiente_indice

	print("➡️  Fase completada: %s. Comienza: %s" % [fase_actual.nombre, fase_siguiente.nombre])
	return true


@warning_ignore("integer_division")
static func _reordenar_cruce_cruzado(clasificados: Array[String]) -> Array[String]:
	var total_grupos: int = clasificados.size() / 2
	var primeros: Array[String] = []
	var segundos: Array[String] = []
	primeros.assign(clasificados.slice(0, total_grupos))
	segundos.assign(clasificados.slice(total_grupos, clasificados.size()))

	var cruzado: Array[String] = []
	for i: int in range(total_grupos):
		cruzado.append(primeros[i])
		cruzado.append(segundos[(i + 1) % total_grupos])
	return cruzado


## Devuelve los partidos de la jornada o ronda mínima pendiente.
## Cada elemento es {"local": String, "visitante": String}.
static func obtener_unidad_pendiente(fase: FaseTorneo) -> Array[Dictionary]:
	match fase.tipo:
		TipoFormato.ROUND_ROBIN:
			var pendientes: Array[PartidoFixture] = []
			var min_jornada: int = 2147483647
			for p: PartidoFixture in fase.calendario:
				if not p.jugado:
					pendientes.append(p)
					if p.jornada < min_jornada:
						min_jornada = p.jornada
			if pendientes.is_empty():
				return []
			var resultado: Array[Dictionary] = []
			for p: PartidoFixture in pendientes:
				if p.jornada == min_jornada:
					resultado.append({"local": p.equipo_local, "visitante": p.equipo_visitante})
			return resultado

		TipoFormato.GRUPOS:
			var pendientes: Array[PartidoFixture] = []
			var min_jornada: int = 2147483647
			for grupo: GrupoTorneo in fase.grupos:
				for p: PartidoFixture in grupo.calendario:
					if not p.jugado:
						pendientes.append(p)
						if p.jornada < min_jornada:
							min_jornada = p.jornada
			if pendientes.is_empty():
				return []
			var resultado: Array[Dictionary] = []
			for p: PartidoFixture in pendientes:
				if p.jornada == min_jornada:
					resultado.append({"local": p.equipo_local, "visitante": p.equipo_visitante})
			return resultado

		TipoFormato.ELIMINACION:
			var pendientes: Array[LlaveEliminacion] = []
			var min_ronda: int = 2147483647
			for l: LlaveEliminacion in fase.llaves:
				if not l.jugado:
					pendientes.append(l)
					if l.ronda < min_ronda:
						min_ronda = l.ronda
			if pendientes.is_empty():
				return []
			var resultado: Array[Dictionary] = []
			for l: LlaveEliminacion in pendientes:
				if l.ronda != min_ronda:
					continue
				if not l.ida_y_vuelta or not l.jugado_ida:
					resultado.append({"local": l.equipo_local, "visitante": l.equipo_visitante})
				else:
					resultado.append({"local": l.equipo_visitante, "visitante": l.equipo_local})
			return resultado

		_:
			return []


static func obtener_estrellas(equipos: Array[TeamData], nombre_equipo: String) -> float:
	for equipo: TeamData in equipos:
		if equipo.team_name == nombre_equipo:
			return equipo.star_rating
	return 3.0


static func simular_y_registrar_partido(
	estado: TournamentState,
	local: String,
	visitante: String,
	equipos: Array[TeamData]
) -> void:
	var estrellas_local: float = obtener_estrellas(equipos, local)
	var estrellas_visitante: float = obtener_estrellas(equipos, visitante)
	var marcador: Vector2i = SimulationEngine.simular_partido(estrellas_local, estrellas_visitante)
	procesar_resultado(estado, local, visitante, marcador.x, marcador.y)


static func torneo_finalizado(estado: TournamentState) -> bool:
	return estado.fase_actual != null \
		and estado.fase_actual.completada \
		and estado.fase_actual_indice == estado.fases.size() - 1


static func simular_torneo_completo(estado: TournamentState, equipos: Array[TeamData]) -> void:
	while not torneo_finalizado(estado):
		var fase_actual: FaseTorneo = estado.fase_actual
		if fase_actual == null:
			break

		var pendientes: Array[Dictionary] = obtener_unidad_pendiente(fase_actual)
		if pendientes.is_empty():
			if not avanzar_fase_si_corresponde(estado):
				break
			continue

		for partido: Dictionary in pendientes:
			simular_y_registrar_partido(
				estado,
				str(partido["local"]),
				str(partido["visitante"]),
				equipos
			)

		avanzar_fase_si_corresponde(estado)
