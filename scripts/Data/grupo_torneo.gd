class_name GrupoTorneo
extends RefCounted
## Encapsula un grupo individual dentro de una fase de tipo Grupos.
## Es un mini-torneo con su calendario y su tabla de posiciones independiente.

var nombre: String = "" # "Grupo A", "Grupo B"
var equipos: Array[String] = []
var calendario: Array[PartidoFixture] = []
var tabla_posiciones: Array[EstadisticasEquipoGuardado] = []


func to_dict() -> Dictionary:
	var calendario_arr: Array = []
	for partido: PartidoFixture in calendario:
		if partido != null:
			calendario_arr.append(partido.to_dict())

	var tabla_arr: Array = []
	for stats: EstadisticasEquipoGuardado in tabla_posiciones:
		if stats != null:
			tabla_arr.append(stats.to_dict())

	return {
		"Nombre": nombre,
		"Equipos": equipos.duplicate(),
		"Calendario": calendario_arr,
		"TablaPosiciones": tabla_arr,
	}


static func from_dict(data: Dictionary) -> GrupoTorneo:
	var grupo := GrupoTorneo.new()
	var nombre_raw: Variant = data.get("Nombre", "")
	grupo.nombre = str(nombre_raw) if nombre_raw != null else ""

	var equipos_raw: Variant = data.get("Equipos", [])
	if equipos_raw is Array:
		for item: Variant in equipos_raw:
			if item != null:
				grupo.equipos.append(str(item))

	var calendario_raw: Variant = data.get("Calendario", [])
	if calendario_raw is Array:
		for item: Variant in calendario_raw:
			if item is Dictionary:
				grupo.calendario.append(PartidoFixture.from_dict(item))

	var tabla_raw: Variant = data.get("TablaPosiciones", [])
	if tabla_raw is Array:
		for item: Variant in tabla_raw:
			if item is Dictionary:
				grupo.tabla_posiciones.append(EstadisticasEquipoGuardado.from_dict(item))

	return grupo
