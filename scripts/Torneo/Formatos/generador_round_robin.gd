class_name GeneradorRoundRobin
extends GeneradorFormato
## Generador para fases todos contra todos ida y vuelta (ej: CONMEBOL).


func generar_estructura(fase: FaseTorneo, equipos: Array[String]) -> void:
	fase.calendario = GeneradorFixture.generar_fixture_ida_y_vuelta(equipos)
	fase.tabla_posiciones = []
	for nombre: String in equipos:
		var fila := EstadisticasEquipoGuardado.new()
		fila.nombre_equipo = nombre
		fase.tabla_posiciones.append(fila)
	fase.jornada_actual = 1


func procesar_resultado(
	fase: FaseTorneo,
	equipo_local: String,
	equipo_visitante: String,
	goles_local: int,
	goles_visitante: int
) -> void:
	var partido: PartidoFixture = null
	for p: PartidoFixture in fase.calendario:
		if not p.jugado and p.equipo_local == equipo_local and p.equipo_visitante == equipo_visitante:
			partido = p
			break

	if partido == null:
		return

	partido.goles_local = goles_local
	partido.goles_visitante = goles_visitante
	partido.jugado = true

	EstadisticasHelper.registrar_resultado(fase.tabla_posiciones, equipo_local, equipo_visitante, goles_local, goles_visitante)

	var faltan_partidos: bool = false
	for p: PartidoFixture in fase.calendario:
		if p.jornada == fase.jornada_actual and not p.jugado:
			faltan_partidos = true
			break

	if not faltan_partidos:
		fase.jornada_actual += 1


func fase_completa(fase: FaseTorneo) -> bool:
	for p: PartidoFixture in fase.calendario:
		if not p.jugado:
			return false
	return true


func obtener_clasificados(fase: FaseTorneo) -> Array[String]:
	return EstadisticasHelper.ordenar_tabla(fase.tabla_posiciones)


## Separa la tabla final en dos listas: directos y repechaje.
## Devuelve {"directos": Array[String], "repechaje": Array[String]}.
func obtener_clasificados_con_repechaje(
	fase: FaseTorneo,
	cantidad_directos: int,
	cantidad_repechaje: int
) -> Dictionary:
	var tabla_ordenada: Array[String] = EstadisticasHelper.ordenar_tabla(fase.tabla_posiciones)
	var total: int = tabla_ordenada.size()

	var fin_directos: int = mini(cantidad_directos, total)
	var directos: Array[String] = []
	if fin_directos > 0:
		directos.assign(tabla_ordenada.slice(0, fin_directos))

	var repechaje: Array[String] = []
	if fin_directos < total and cantidad_repechaje > 0:
		var fin_repechaje: int = mini(fin_directos + cantidad_repechaje, total)
		repechaje.assign(tabla_ordenada.slice(fin_directos, fin_repechaje))

	return {
		"directos": directos,
		"repechaje": repechaje,
	}
