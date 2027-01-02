class_name GeneradorGrupos
extends GeneradorFormato
## Generador para fases de grupos con bombos por Ranking FIFA y sorteo serpentín.


func generar_estructura(fase: FaseTorneo, equipos: Array[String]) -> void:
	var por_grupo: int = fase.equipos_por_grupo if fase.equipos_por_grupo > 0 else 4
	var numero_grupos: int = fase.numero_grupos_fijo if fase.numero_grupos_fijo > 0 else int(ceil(float(equipos.size()) / float(por_grupo)))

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

	var cantidad_bombos: int = int(ceil(float(ordenados.size()) / float(numero_grupos)))
	for bombo: int in range(cantidad_bombos):
		var inicio: int = bombo * numero_grupos
		if inicio >= ordenados.size():
			break
		var fin: int = mini(inicio + numero_grupos, ordenados.size())
		var equipos_bombo: Array[String] = []
		equipos_bombo.assign(ordenados.slice(inicio, fin))
		AleatorioUtil.mezclar(equipos_bombo)

		if equipos_bombo.size() < numero_grupos:
			var inicio_ultimos_grupos: int = numero_grupos - equipos_bombo.size()
			for i: int in range(equipos_bombo.size()):
				grupos[inicio_ultimos_grupos + i].equipos.append(equipos_bombo[i])
		else:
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


## Compara grupos de tamaño desigual (ej: UEFA 6 de 4 y 6 de 5) descartando
## los resultados contra el 5.º puesto para rankear segundos y elegir mejores terceros.
@warning_ignore("integer_division")
func obtener_clasificados_con_tabla_ajustada(fase: FaseTorneo) -> Dictionary:
	var tamano_objetivo: int = fase.equipos_por_grupo if fase.equipos_por_grupo > 0 else 4
	var directos: Array[String] = []
	var segundos_ajustados: Array[EstadisticasEquipoGuardado] = []
	var terceros_ajustados: Array[EstadisticasEquipoGuardado] = []

	for grupo: GrupoTorneo in fase.grupos:
		var tabla_oficial: Array[EstadisticasEquipoGuardado] = EstadisticasHelper.ordenar_por_criterio_fifa_con_ranking(grupo.tabla_posiciones)
		if tabla_oficial.size() > 0:
			directos.append(tabla_oficial[0].nombre_equipo)

		var stats_segundo: EstadisticasEquipoGuardado = EstadisticasHelper.obtener_estadistica_ajustada_en_posicion(grupo, 1, tamano_objetivo)
		if stats_segundo != null:
			segundos_ajustados.append(stats_segundo)

		var stats_tercero: EstadisticasEquipoGuardado = EstadisticasHelper.obtener_estadistica_ajustada_en_posicion(grupo, 2, tamano_objetivo)
		if stats_tercero != null:
			terceros_ajustados.append(stats_tercero)

	var segundos_ordenados: Array[EstadisticasEquipoGuardado] = EstadisticasHelper.ordenar_por_criterio_fifa_con_ranking(segundos_ajustados)
	var terceros_ordenados: Array[EstadisticasEquipoGuardado] = EstadisticasHelper.ordenar_por_criterio_fifa_con_ranking(terceros_ajustados)

	var mejores_terceros: Array[String] = []
	var limite_terceros: int = mini(maxi(fase.cantidad_clasificados_extra, 0), terceros_ordenados.size())
	for i: int in range(limite_terceros):
		mejores_terceros.append(terceros_ordenados[i].nombre_equipo)

	var cantidad_bombo_1: int = (segundos_ordenados.size() + mejores_terceros.size()) / 2
	var corte_bombo_1: int = mini(cantidad_bombo_1, segundos_ordenados.size())

	var bombo_1: Array[String] = []
	for i: int in range(corte_bombo_1):
		bombo_1.append(segundos_ordenados[i].nombre_equipo)

	var bombo_2: Array[String] = []
	for i: int in range(corte_bombo_1, segundos_ordenados.size()):
		bombo_2.append(segundos_ordenados[i].nombre_equipo)
	bombo_2.append_array(mejores_terceros)

	var playoff: Array[String] = []
	playoff.append_array(bombo_1)
	playoff.append_array(bombo_2)

	return {
		"directos": directos,
		"bombo_1": bombo_1,
		"bombo_2": bombo_2,
		"mejores_terceros": mejores_terceros,
		"playoff": playoff,
	}
