class_name GeneradorFixture
extends RefCounted
## Genera calendarios Round-Robin de una vuelta (con balanceo de localías en impares)
## y de ida y vuelta.


@warning_ignore("integer_division")
static func generar_rondas_una_vuelta(nombres_equipos: Array[String]) -> Array[PartidoFixture]:
	var equipos: Array[String] = []
	equipos.assign(nombres_equipos)
	AleatorioUtil.mezclar(equipos)

	var es_impar: bool = equipos.size() % 2 != 0
	if es_impar:
		equipos.append("") # centinela de descanso

	var n: int = equipos.size()
	var rondas: int = n - 1
	var partidos_por_ronda: int = n / 2

	var indices: Array[int] = []
	for i: int in range(n):
		indices.append(i)

	var ida_solamente: Array[PartidoFixture] = []

	for ronda: int in range(rondas):
		for i: int in range(partidos_por_ronda):
			var indice_local: int = indices[i]
			var indice_visitante: int = indices[n - 1 - i]

			var local_es_primero: bool = (ronda % 2 == 0) if i == 0 else (i % 2 == 1)

			var local: String = equipos[indice_local] if local_es_primero else equipos[indice_visitante]
			var visitante: String = equipos[indice_visitante] if local_es_primero else equipos[indice_local]

			if not local.is_empty() and not visitante.is_empty():
				var partido := PartidoFixture.new()
				partido.jornada = ronda + 1
				partido.equipo_local = local
				partido.equipo_visitante = visitante
				ida_solamente.append(partido)

		var ultimo: int = indices[n - 1]
		for i: int in range(n - 1, 1, -1):
			indices[i] = indices[i - 1]
		indices[1] = ultimo

	# Si es impar, arreglamos las localías para que sean equitativas.
	if es_impar:
		_balancear_localias(ida_solamente, nombres_equipos.size())

	return ida_solamente


static func _balancear_localias(partidos: Array[PartidoFixture], total_equipos_reales: int) -> void:
	var indice_por_equipo: Dictionary = {}
	var siguiente_indice: int = 0

	for partido: PartidoFixture in partidos:
		if not indice_por_equipo.has(partido.equipo_local):
			indice_por_equipo[partido.equipo_local] = siguiente_indice
			siguiente_indice += 1
		if not indice_por_equipo.has(partido.equipo_visitante):
			indice_por_equipo[partido.equipo_visitante] = siguiente_indice
			siguiente_indice += 1

	for partido: PartidoFixture in partidos:
		var indice_local: int = int(indice_por_equipo[partido.equipo_local])
		var indice_visitante: int = int(indice_por_equipo[partido.equipo_visitante])

		if not _es_local_segun_circulante(indice_local, indice_visitante, total_equipos_reales):
			var temp: String = partido.equipo_local
			partido.equipo_local = partido.equipo_visitante
			partido.equipo_visitante = temp


@warning_ignore("integer_division")
static func _es_local_segun_circulante(indice_a: int, indice_b: int, total_equipos: int) -> bool:
	var diferencia: int = ((indice_b - indice_a) % total_equipos + total_equipos) % total_equipos
	return diferencia >= 1 and diferencia <= (total_equipos - 1) / 2


static func generar_fixture_ida_y_vuelta(nombres_equipos: Array[String]) -> Array[PartidoFixture]:
	var ida_solamente: Array[PartidoFixture] = generar_rondas_una_vuelta(nombres_equipos)

	# Calculamos dinámicamente cuántas jornadas tuvo la ida.
	var rondas_ida: int = 0
	for partido: PartidoFixture in ida_solamente:
		if partido.jornada > rondas_ida:
			rondas_ida = partido.jornada

	var vuelta: Array[PartidoFixture] = []
	for partido: PartidoFixture in ida_solamente:
		var partido_vuelta := PartidoFixture.new()
		partido_vuelta.jornada = partido.jornada + rondas_ida
		partido_vuelta.equipo_local = partido.equipo_visitante
		partido_vuelta.equipo_visitante = partido.equipo_local
		vuelta.append(partido_vuelta)

	ida_solamente.append_array(vuelta)
	return ida_solamente
