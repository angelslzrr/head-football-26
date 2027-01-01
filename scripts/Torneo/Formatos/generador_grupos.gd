class_name GeneradorGrupos
extends GeneradorFormato
## Generador para fases de grupos con bombos por Ranking FIFA y sorteo serpentín.


func generar_estructura(fase: FaseTorneo, equipos: Array[String]) -> void:
	var por_grupo: int = fase.equipos_por_grupo if fase.equipos_por_grupo > 0 else 4
	var numero_grupos: int = int(ceil(float(equipos.size()) / float(por_grupo)))

	var ordenados: Array[String] = []
	ordenados.assign(equipos)
	var posiciones: Dictionary = {}
	for eq: String in ordenados:
		posiciones[eq] = RankingFifaProvider.obtener_posicion(eq)
	ordenados.sort_custom(func(a: String, b: String) -> bool:
		return int(posiciones[a]) < int(posiciones[b])
	)

	var grupos: Array[GrupoTorneo] = []
	for i: int in range(numero_grupos):
		var grupo := GrupoTorneo.new()
		grupo.nombre = "Grupo %s" % String.chr(65 + i)
		grupos.append(grupo)

	for bombo: int in range(por_grupo):
		var inicio: int = bombo * numero_grupos
		if inicio >= ordenados.size():
			break
		var fin: int = mini(inicio + numero_grupos, ordenados.size())
		var equipos_bombo: Array[String] = []
		equipos_bombo.assign(ordenados.slice(inicio, fin))
		AleatorioUtil.mezclar(equipos_bombo)

		var inverso: bool = bombo % 2 == 1
		for i: int in range(equipos_bombo.size()):
			var indice_grupo: int = (numero_grupos - 1 - i) if inverso else i
			grupos[indice_grupo].equipos.append(equipos_bombo[i])

	for grupo: GrupoTorneo in grupos:
		grupo.calendario = GeneradorFixture.generar_fixture_ida_y_vuelta(grupo.equipos) \
			if fase.ida_y_vuelta \
			else GeneradorFixture.generar_rondas_una_vuelta(grupo.equipos)

		grupo.tabla_posiciones = []
		for nombre: String in grupo.equipos:
			var fila := EstadisticasEquipoGuardado.new()
			fila.nombre_equipo = nombre
			grupo.tabla_posiciones.append(fila)

	fase.grupos = grupos


func procesar_resultado(
	fase: FaseTorneo,
	equipo_local: String,
	equipo_visitante: String,
	goles_local: int,
	goles_visitante: int
) -> void:
	var grupo_encontrado: GrupoTorneo = null
	for grupo: GrupoTorneo in fase.grupos:
		if grupo.equipos.has(equipo_local) and grupo.equipos.has(equipo_visitante):
			grupo_encontrado = grupo
			break

	if grupo_encontrado == null:
		return

	var partido_encontrado: PartidoFixture = null
	for partido: PartidoFixture in grupo_encontrado.calendario:
		if not partido.jugado and partido.equipo_local == equipo_local and partido.equipo_visitante == equipo_visitante:
			partido_encontrado = partido
			break

	if partido_encontrado == null:
		return

	partido_encontrado.goles_local = goles_local
	partido_encontrado.goles_visitante = goles_visitante
	partido_encontrado.jugado = true

	EstadisticasHelper.registrar_resultado(
		grupo_encontrado.tabla_posiciones,
		equipo_local,
		equipo_visitante,
		goles_local,
		goles_visitante
	)


func fase_completa(fase: FaseTorneo) -> bool:
	for grupo: GrupoTorneo in fase.grupos:
		for partido: PartidoFixture in grupo.calendario:
			if not partido.jugado:
				return false
	return true


func obtener_clasificados(fase: FaseTorneo) -> Array[String]:
	var primeros: Array[String] = []
	var segundos: Array[String] = []

	for grupo: GrupoTorneo in fase.grupos:
		var tabla_ordenada: Array[String] = EstadisticasHelper.ordenar_tabla(grupo.tabla_posiciones)
		if tabla_ordenada.size() > 0:
			primeros.append(tabla_ordenada[0])
		if tabla_ordenada.size() > 1:
			segundos.append(tabla_ordenada[1])

	primeros.append_array(segundos)
	return primeros


## Separa a los clasificados en dos listas: líderes (directos) y mejores segundos.
## Devuelve {"directos": Array[String], "mejores_segundos": Array[String]}.
func obtener_clasificados_con_repechaje(fase: FaseTorneo, cantidad_mejores_segundos: int) -> Dictionary:
	var campeones: Array[String] = []
	var subcampeones: Array[EstadisticasEquipoGuardado] = []

	for grupo: GrupoTorneo in fase.grupos:
		var tabla_ordenada: Array[EstadisticasEquipoGuardado] = EstadisticasHelper.ordenar_por_criterio_fifa(grupo.tabla_posiciones)
		if tabla_ordenada.size() > 0:
			campeones.append(tabla_ordenada[0].nombre_equipo)
		if tabla_ordenada.size() > 1:
			subcampeones.append(tabla_ordenada[1])

	var orden_subcampeones: Array[EstadisticasEquipoGuardado] = EstadisticasHelper.ordenar_por_criterio_fifa(subcampeones)
	var mejores_segundos: Array[String] = []
	var limite: int = mini(cantidad_mejores_segundos, orden_subcampeones.size())
	for i: int in range(limite):
		mejores_segundos.append(orden_subcampeones[i].nombre_equipo)

	return {
		"directos": campeones,
		"mejores_segundos": mejores_segundos,
	}


## Reparto interno por grupo (ej: Asia Ronda 3 y Ronda 4).
## Devuelve {"directos": Array[String], "repechaje": Array[String]}.
func obtener_clasificados_por_grupo(fase: FaseTorneo) -> Dictionary:
	var directos: Array[String] = []
	var repechaje: Array[String] = []

	for grupo: GrupoTorneo in fase.grupos:
		var tabla_ordenada: Array[String] = EstadisticasHelper.ordenar_tabla(grupo.tabla_posiciones)
		var total: int = tabla_ordenada.size()

		var fin_directos: int = mini(fase.clasifican_por_grupo, total)
		if fin_directos > 0:
			directos.append_array(tabla_ordenada.slice(0, fin_directos))

		if fin_directos < total and fase.repechaje_por_grupo > 0:
			var fin_repechaje: int = mini(fin_directos + fase.repechaje_por_grupo, total)
			repechaje.append_array(tabla_ordenada.slice(fin_directos, fin_repechaje))

	return {
		"directos": directos,
		"repechaje": repechaje,
	}
