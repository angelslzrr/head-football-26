class_name EstadisticasHelper
extends RefCounted
## Utilidades para actualizar y ordenar tablas de posiciones bajo criterio FIFA.


static func registrar_resultado(
	tabla: Array[EstadisticasEquipoGuardado],
	local: String,
	visitante: String,
	goles_local: int,
	goles_visitante: int
) -> void:
	var eq_local: EstadisticasEquipoGuardado = null
	var eq_visitante: EstadisticasEquipoGuardado = null

	for fila: EstadisticasEquipoGuardado in tabla:
		if fila.nombre_equipo == local:
			eq_local = fila
		if fila.nombre_equipo == visitante:
			eq_visitante = fila

	if eq_local == null or eq_visitante == null:
		push_error("No se encontró en la tabla uno de los equipos del partido: %s vs %s" % [local, visitante])
		return

	eq_local.jugados += 1
	eq_visitante.jugados += 1
	eq_local.goles_favor += goles_local
	eq_local.goles_contra += goles_visitante
	eq_visitante.goles_favor += goles_visitante
	eq_visitante.goles_contra += goles_local

	if goles_local > goles_visitante:
		eq_local.ganados += 1
		eq_visitante.perdidos += 1
	elif goles_local < goles_visitante:
		eq_visitante.ganados += 1
		eq_local.perdidos += 1
	else:
		eq_local.empatados += 1
		eq_visitante.empatados += 1


static func ordenar_por_criterio_fifa(equipos: Array[EstadisticasEquipoGuardado]) -> Array[EstadisticasEquipoGuardado]:
	var copia: Array[EstadisticasEquipoGuardado] = []
	copia.assign(equipos)
	copia.sort_custom(func(a: EstadisticasEquipoGuardado, b: EstadisticasEquipoGuardado) -> bool:
		if a.puntos != b.puntos:
			return a.puntos > b.puntos
		if a.diferencia_goles != b.diferencia_goles:
			return a.diferencia_goles > b.diferencia_goles
		return a.goles_favor > b.goles_favor
	)
	return copia


static func ordenar_tabla(tabla: Array[EstadisticasEquipoGuardado]) -> Array[String]:
	var ordenados: Array[EstadisticasEquipoGuardado] = ordenar_por_criterio_fifa(tabla)
	var nombres: Array[String] = []
	for fila: EstadisticasEquipoGuardado in ordenados:
		nombres.append(fila.nombre_equipo)
	return nombres


static func ordenar_por_criterio_fifa_con_ranking(equipos: Array[EstadisticasEquipoGuardado]) -> Array[EstadisticasEquipoGuardado]:
	var copia: Array[EstadisticasEquipoGuardado] = []
	copia.assign(equipos)
	var posiciones: Dictionary = {}
	for eq: EstadisticasEquipoGuardado in copia:
		posiciones[eq.nombre_equipo] = RankingFifaProvider.obtener_posicion(eq.nombre_equipo)
	copia.sort_custom(func(a: EstadisticasEquipoGuardado, b: EstadisticasEquipoGuardado) -> bool:
		if a.puntos != b.puntos:
			return a.puntos > b.puntos
		if a.diferencia_goles != b.diferencia_goles:
			return a.diferencia_goles > b.diferencia_goles
		if a.goles_favor != b.goles_favor:
			return a.goles_favor > b.goles_favor
		return int(posiciones[a.nombre_equipo]) < int(posiciones[b.nombre_equipo])
	)
	return copia


## Recalcula la tabla de un grupo ajustándola a `tamano_objetivo` equipos
## (en UEFA: 4 equipos = 6 partidos). Si el grupo tiene más equipos, descarta
## los resultados jugados contra quienes terminaron más allá de `tamano_objetivo`
## (ej: el 5.º puesto), preservando el orden oficial de clasificación del grupo.
static func calcular_tabla_ajustada_grupo(grupo: GrupoTorneo, tamano_objetivo: int = 4) -> Array[EstadisticasEquipoGuardado]:
	var tabla_oficial: Array[EstadisticasEquipoGuardado] = ordenar_por_criterio_fifa_con_ranking(grupo.tabla_posiciones)

	if grupo.equipos.size() <= tamano_objetivo:
		var copias: Array[EstadisticasEquipoGuardado] = []
		for fila: EstadisticasEquipoGuardado in tabla_oficial:
			var clon := EstadisticasEquipoGuardado.new()
			clon.nombre_equipo = fila.nombre_equipo
			clon.jugados = fila.jugados
			clon.ganados = fila.ganados
			clon.empatados = fila.empatados
			clon.perdidos = fila.perdidos
			clon.goles_favor = fila.goles_favor
			clon.goles_contra = fila.goles_contra
			copias.append(clon)
		return copias

	var descartados: Array[String] = []
	for i: int in range(tamano_objetivo, tabla_oficial.size()):
		descartados.append(tabla_oficial[i].nombre_equipo)

	var tabla_ajustada: Array[EstadisticasEquipoGuardado] = []
	var limite: int = mini(tamano_objetivo, tabla_oficial.size())
	for i: int in range(limite):
		var fila_nueva := EstadisticasEquipoGuardado.new()
		fila_nueva.nombre_equipo = tabla_oficial[i].nombre_equipo
		tabla_ajustada.append(fila_nueva)

	for partido: PartidoFixture in grupo.calendario:
		if not partido.jugado:
			continue
		if descartados.has(partido.equipo_local) or descartados.has(partido.equipo_visitante):
			continue
		registrar_resultado(
			tabla_ajustada,
			partido.equipo_local,
			partido.equipo_visitante,
			partido.goles_local,
			partido.goles_visitante
		)

	return tabla_ajustada


## Devuelve las estadísticas ajustadas (sin resultados vs el 5.º puesto) del
## equipo que ocupó la posición oficial `indice_posicion` (0-indexado) del grupo.
static func obtener_estadistica_ajustada_en_posicion(
	grupo: GrupoTorneo,
	indice_posicion: int,
	tamano_objetivo: int = 4
) -> EstadisticasEquipoGuardado:
	var tabla_ajustada: Array[EstadisticasEquipoGuardado] = calcular_tabla_ajustada_grupo(grupo, tamano_objetivo)
	if indice_posicion >= 0 and indice_posicion < tabla_ajustada.size():
		return tabla_ajustada[indice_posicion]
	return null
