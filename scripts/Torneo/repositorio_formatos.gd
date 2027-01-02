class_name RepositorioFormatos
extends RefCounted
## Única fuente de verdad de las confederaciones implementadas y sus fases.

const TODAS_LAS_REGIONES: Array[String] = [
	"Sudamérica",
	"Oceanía",
	"Norte y Centroamérica",
	"África",
	"Asia",
	"Europa",
]


## Normaliza claves legacy de guardados JSON v3 generados por C# ("Oceania" -> "Oceanía").
static func normalizar_region(region: String) -> String:
	return "Oceanía" if region == "Oceania" else region


static func obtener_formato_conmebol() -> Array[FaseTorneo]:
	var f1 := FaseTorneo.new()
	f1.nombre = "Eliminatoria Sudamericana"
	f1.tipo = TipoFormato.ROUND_ROBIN
	f1.zona_directa_cantidad = 6
	f1.zona_repechaje_cantidad = 1
	return [f1]


static func obtener_formato_ofc() -> Array[FaseTorneo]:
	var f1 := FaseTorneo.new()
	f1.nombre = "Ronda 1"
	f1.tipo = TipoFormato.ELIMINACION
	f1.sorteo_aleatorio = true
	f1.equipos_participantes_iniciales = 4
	f1.clasifican_a_siguiente_fase = 1

	var f2 := FaseTorneo.new()
	f2.nombre = "Ronda 2 — Fase de Grupos"
	f2.tipo = TipoFormato.GRUPOS
	f2.equipos_por_grupo = 4
	f2.clasifican_a_siguiente_fase = -1

	var f3 := FaseTorneo.new()
	f3.nombre = "Ronda 3 — Semifinales y Final"
	f3.tipo = TipoFormato.ELIMINACION
	f3.sorteo_aleatorio = false
	f3.perdedor_es_repechaje = true

	return [f1, f2, f3]


static func obtener_formato_concacaf() -> Array[FaseTorneo]:
	var f1 := FaseTorneo.new()
	f1.nombre = "Ronda 1 — Play-in"
	f1.tipo = TipoFormato.ELIMINACION
	f1.sorteo_aleatorio = true
	f1.ronda_unica = true
	f1.llaves_ida_y_vuelta = true
	f1.equipos_participantes_iniciales = 4
	f1.clasifican_a_siguiente_fase = -1

	var f2 := FaseTorneo.new()
	f2.nombre = "Ronda 2 — Fase de Grupos"
	f2.tipo = TipoFormato.GRUPOS
	f2.equipos_por_grupo = 5
	f2.clasifican_a_siguiente_fase = -1

	var f3 := FaseTorneo.new()
	f3.nombre = "Ronda 3 — Fase Final"
	f3.tipo = TipoFormato.GRUPOS
	f3.equipos_por_grupo = 4
	f3.ida_y_vuelta = true
	f3.clasifican_por_grupo = 1          # Solo el 1° de cada grupo va directo
	f3.divide_clasificados = true        # Activa cruce de grupos
	f3.cantidad_clasificados_extra = 2   # 2 mejores segundos van a repechaje

	return [f1, f2, f3]


static func obtener_formato_caf() -> Array[FaseTorneo]:
	var f1 := FaseTorneo.new()
	f1.nombre = "Ronda 1 — Fase de Grupos"
	f1.tipo = TipoFormato.GRUPOS
	f1.equipos_por_grupo = 6
	f1.ida_y_vuelta = true
	f1.divide_clasificados = true
	f1.cantidad_clasificados_extra = 4

	var f2 := FaseTorneo.new()
	f2.nombre = "Ronda 2 — Play-offs rumbo a Repesca"
	f2.tipo = TipoFormato.ELIMINACION
	f2.sorteo_aleatorio = false          # Crucial para cruzar por Ranking FIFA
	f2.ganador_es_repechaje = true       # El campeón de esta mini-llave va a repechaje

	return [f1, f2]


static func obtener_formato_afc() -> Array[FaseTorneo]:
	var f1 := FaseTorneo.new()
	f1.nombre = "Ronda 1 — Play-in"
	f1.tipo = TipoFormato.ELIMINACION
	f1.sorteo_aleatorio = true
	f1.ronda_unica = true
	f1.llaves_ida_y_vuelta = true
	f1.equipos_participantes_iniciales = 20 # Las 20 peor rankeadas
	f1.clasifican_a_siguiente_fase = -1     # Todos los ganadores avanzan

	var f2 := FaseTorneo.new()
	f2.nombre = "Ronda 2 — Fase de Grupos"
	f2.tipo = TipoFormato.GRUPOS
	f2.equipos_por_grupo = 4                # 9 grupos
	f2.ida_y_vuelta = true
	f2.clasifican_a_siguiente_fase = -1     # 1° y 2° de cada grupo avanzan

	var f3 := FaseTorneo.new()
	f3.nombre = "Ronda 3 — Fase de Grupos"
	f3.tipo = TipoFormato.GRUPOS
	f3.equipos_por_grupo = 6                # 3 grupos
	f3.ida_y_vuelta = true
	f3.clasifican_por_grupo = 2             # 1° y 2° directo al Mundial
	f3.repechaje_por_grupo = 2              # 3° y 4° avanzan a Ronda 4

	var f4 := FaseTorneo.new()
	f4.nombre = "Ronda 4 — Fase de Grupos"
	f4.tipo = TipoFormato.GRUPOS
	f4.equipos_por_grupo = 3                # 2 grupos
	f4.ida_y_vuelta = false                 # Una sola vuelta
	f4.clasifican_por_grupo = 1             # 1° directo al Mundial
	f4.repechaje_por_grupo = 1              # 2° avanza a Ronda 5

	var f5 := FaseTorneo.new()
	f5.nombre = "Ronda 5 — Repechaje Asiático"
	f5.tipo = TipoFormato.ELIMINACION
	f5.sorteo_aleatorio = false
	f5.ronda_unica = true
	f5.llaves_ida_y_vuelta = true
	f5.ganador_es_repechaje = true          # El ganador va a repesca intercontinental

	return [f1, f2, f3, f4, f5]


static func obtener_formato_uefa() -> Array[FaseTorneo]:
	var f1 := FaseTorneo.new()
	f1.nombre = "Ronda 1 — Fase de Grupos"
	f1.tipo = TipoFormato.GRUPOS
	f1.numero_grupos_fijo = 12
	f1.equipos_por_grupo = 4
	f1.ida_y_vuelta = true
	f1.clasifican_por_grupo = 1
	f1.repechaje_por_grupo = 1
	f1.cantidad_clasificados_extra = 4
	f1.comparar_grupos_con_tabla_ajustada = true

	var f2 := FaseTorneo.new()
	f2.nombre = "Ronda 2 — Play-offs UEFA"
	f2.tipo = TipoFormato.ELIMINACION
	f2.sorteo_aleatorio = false
	f2.sorteo_por_bombos = true
	f2.ronda_unica = false
	f2.llaves_ida_y_vuelta = false
	f2.cantidad_llaves_finales = 4
	f2.ganador_es_repechaje = false
	f2.perdedor_es_repechaje = false

	return [f1, f2]


static func obtener_formato_por_region(region: String) -> Array[FaseTorneo]:
	match normalizar_region(region):
		"Sudamérica":
			return obtener_formato_conmebol()
		"Oceanía":
			return obtener_formato_ofc()
		"Norte y Centroamérica":
			return obtener_formato_concacaf()
		"África":
			return obtener_formato_caf()
		"Asia":
			return obtener_formato_afc()
		"Europa":
			return obtener_formato_uefa()
		_:
			return []
