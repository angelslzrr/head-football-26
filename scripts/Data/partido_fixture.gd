class_name PartidoFixture
extends RefCounted
## Representa un partido individual dentro del calendario del torneo.
## Modelo serializable compatible con el esquema JSON v3.

var jornada: int = 0
var equipo_local: String = ""
var equipo_visitante: String = ""

## Bandera para determinar si la simulación o el jugador ya resolvieron este encuentro.
var jugado: bool = false

var goles_local: int = 0
var goles_visitante: int = 0


func to_dict() -> Dictionary:
	return {
		"Jornada": jornada,
		"EquipoLocal": equipo_local,
		"EquipoVisitante": equipo_visitante,
		"Jugado": jugado,
		"GolesLocal": goles_local,
		"GolesVisitante": goles_visitante,
	}


static func from_dict(data: Dictionary) -> PartidoFixture:
	var partido := PartidoFixture.new()
	var jornada_raw: Variant = data.get("Jornada", 0)
	var local_raw: Variant = data.get("EquipoLocal", "")
	var visitante_raw: Variant = data.get("EquipoVisitante", "")
	var jugado_raw: Variant = data.get("Jugado", false)
	var goles_local_raw: Variant = data.get("GolesLocal", 0)
	var goles_visitante_raw: Variant = data.get("GolesVisitante", 0)

	partido.jornada = int(jornada_raw) if (jornada_raw is int or jornada_raw is float) else 0
	partido.equipo_local = str(local_raw) if local_raw != null else ""
	partido.equipo_visitante = str(visitante_raw) if visitante_raw != null else ""
	partido.jugado = bool(jugado_raw) if jugado_raw != null else false
	partido.goles_local = int(goles_local_raw) if (goles_local_raw is int or goles_local_raw is float) else 0
	partido.goles_visitante = int(goles_visitante_raw) if (goles_visitante_raw is int or goles_visitante_raw is float) else 0
	return partido
