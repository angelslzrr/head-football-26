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
