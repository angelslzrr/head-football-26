class_name EstadisticasEquipoGuardado
extends RefCounted
## Modelo de datos puro utilizado para la serialización en JSON v3.
## Representa las estadísticas de un equipo en la tabla de posiciones.

var nombre_equipo: String = ""
var jugados: int = 0
var ganados: int = 0
var empatados: int = 0
var perdidos: int = 0
var goles_favor: int = 0
var goles_contra: int = 0

## Propiedades calculadas dinámicamente (excluidas de to_dict()).
var diferencia_goles: int:
	get:
		return goles_favor - goles_contra

var puntos: int:
	get:
		return (ganados * 3) + empatados


func to_dict() -> Dictionary:
	return {
		"NombreEquipo": nombre_equipo,
		"Jugados": jugados,
		"Ganados": ganados,
		"Empatados": empatados,
		"Perdidos": perdidos,
		"GolesFavor": goles_favor,
		"GolesContra": goles_contra,
	}


static func from_dict(data: Dictionary) -> EstadisticasEquipoGuardado:
	var stats := EstadisticasEquipoGuardado.new()
	var nombre_raw: Variant = data.get("NombreEquipo", "")
	var jugados_raw: Variant = data.get("Jugados", 0)
	var ganados_raw: Variant = data.get("Ganados", 0)
	var empatados_raw: Variant = data.get("Empatados", 0)
	var perdidos_raw: Variant = data.get("Perdidos", 0)
	var gf_raw: Variant = data.get("GolesFavor", 0)
	var gc_raw: Variant = data.get("GolesContra", 0)

	stats.nombre_equipo = str(nombre_raw) if nombre_raw != null else ""
	stats.jugados = int(jugados_raw) if (jugados_raw is int or jugados_raw is float) else 0
	stats.ganados = int(ganados_raw) if (ganados_raw is int or ganados_raw is float) else 0
	stats.empatados = int(empatados_raw) if (empatados_raw is int or empatados_raw is float) else 0
	stats.perdidos = int(perdidos_raw) if (perdidos_raw is int or perdidos_raw is float) else 0
	stats.goles_favor = int(gf_raw) if (gf_raw is int or gf_raw is float) else 0
	stats.goles_contra = int(gc_raw) if (gc_raw is int or gc_raw is float) else 0
	return stats
