class_name LlaveEliminacion
extends RefCounted
## Representa un cruce de eliminación directa (partido único o ida y vuelta).
## Modelo serializable compatible con el esquema JSON v3.

var ronda: int = 0
var posicion: int = 0

## Roles fijos de la ida.
var equipo_local: String = ""
var equipo_visitante: String = ""

var ida_y_vuelta: bool = false

var jugado_ida: bool = false
var goles_local_ida: int = 0
var goles_visitante_ida: int = 0

## En la vuelta, "local" es equipo_visitante jugando en su casa.
var jugado_vuelta: bool = false
var goles_local_vuelta: int = 0
var goles_visitante_vuelta: int = 0

var ganador: String = ""

# --- Propiedades calculadas (excluidas de to_dict()) ---

var jugado: bool:
	get:
		return jugado_vuelta if ida_y_vuelta else jugado_ida

## Suma cruzada de goles para sacar el global.
var goles_global_local: int:
	get:
		return (goles_local_ida + goles_visitante_vuelta) if ida_y_vuelta else goles_local_ida

var goles_global_visitante: int:
	get:
		return (goles_visitante_ida + goles_local_vuelta) if ida_y_vuelta else goles_visitante_ida


func to_dict() -> Dictionary:
	return {
		"Ronda": ronda,
		"Posicion": posicion,
		"EquipoLocal": equipo_local,
		"EquipoVisitante": equipo_visitante,
		"IdaYVuelta": ida_y_vuelta,
		"JugadoIda": jugado_ida,
		"GolesLocalIda": goles_local_ida,
		"GolesVisitanteIda": goles_visitante_ida,
		"JugadoVuelta": jugado_vuelta,
		"GolesLocalVuelta": goles_local_vuelta,
		"GolesVisitanteVuelta": goles_visitante_vuelta,
		"Ganador": ganador,
	}


static func from_dict(data: Dictionary) -> LlaveEliminacion:
	var llave := LlaveEliminacion.new()
	var ronda_raw: Variant = data.get("Ronda", 0)
	var pos_raw: Variant = data.get("Posicion", 0)
	var local_raw: Variant = data.get("EquipoLocal", "")
	var visitante_raw: Variant = data.get("EquipoVisitante", "")
	var ida_vuelta_raw: Variant = data.get("IdaYVuelta", false)
	var jugado_ida_raw: Variant = data.get("JugadoIda", false)
	var gl_ida_raw: Variant = data.get("GolesLocalIda", 0)
	var gv_ida_raw: Variant = data.get("GolesVisitanteIda", 0)
	var jugado_vuelta_raw: Variant = data.get("JugadoVuelta", false)
	var gl_vuelta_raw: Variant = data.get("GolesLocalVuelta", 0)
	var gv_vuelta_raw: Variant = data.get("GolesVisitanteVuelta", 0)
	var ganador_raw: Variant = data.get("Ganador", "")

	llave.ronda = int(ronda_raw) if (ronda_raw is int or ronda_raw is float) else 0
	llave.posicion = int(pos_raw) if (pos_raw is int or pos_raw is float) else 0
	llave.equipo_local = str(local_raw) if local_raw != null else ""
	llave.equipo_visitante = str(visitante_raw) if visitante_raw != null else ""
	llave.ida_y_vuelta = bool(ida_vuelta_raw) if ida_vuelta_raw != null else false
	llave.jugado_ida = bool(jugado_ida_raw) if jugado_ida_raw != null else false
	llave.goles_local_ida = int(gl_ida_raw) if (gl_ida_raw is int or gl_ida_raw is float) else 0
	llave.goles_visitante_ida = int(gv_ida_raw) if (gv_ida_raw is int or gv_ida_raw is float) else 0
	llave.jugado_vuelta = bool(jugado_vuelta_raw) if jugado_vuelta_raw != null else false
	llave.goles_local_vuelta = int(gl_vuelta_raw) if (gl_vuelta_raw is int or gl_vuelta_raw is float) else 0
	llave.goles_visitante_vuelta = int(gv_vuelta_raw) if (gv_vuelta_raw is int or gv_vuelta_raw is float) else 0
	llave.ganador = str(ganador_raw) if ganador_raw != null else ""
	return llave
