class_name RankingFifaProvider
extends RefCounted
## Proveedor cacheado de posiciones del Ranking FIFA desde res://data/ranking_fifa.txt.

const RUTA_RANKING := "res://data/ranking_fifa.txt"
const POSICION_DESCONOCIDA := 2147483647
const _ALIASES: Dictionary = {
	"estados unidos": "eeuu",
	"irlanda": "republica de irlanda",
}

static var _ranking: Dictionary = {}
static var _cargado: bool = false


static func _cargar_si_hace_falta() -> void:
	if _cargado:
		return

	_ranking.clear()
	_cargado = true

	if not FileAccess.file_exists(RUTA_RANKING):
		push_error("No se encontró ranking_fifa.txt. El sorteo usará orden alfabético como respaldo.")
		return

	var archivo := FileAccess.open(RUTA_RANKING, FileAccess.READ)
	if archivo == null:
		push_error("No se pudo abrir ranking_fifa.txt (Error %d)." % FileAccess.get_open_error())
		return

	var contenido: String = archivo.get_as_text()
	archivo.close()

	var regex := RegEx.new()
	if regex.compile("^\\s*(\\d+)\\.\\s+(.+?)\\s*$") != OK:
		push_error("No se pudo compilar la expresión regular del Ranking FIFA.")
		return

	for linea: String in contenido.split("\n"):
		var resultado: RegExMatch = regex.search(linea.strip_edges())
		if resultado == null:
			continue

		var posicion: int = int(resultado.get_string(1))
		var nombre: String = _normalizar(resultado.get_string(2))
		_ranking[nombre] = posicion


static func obtener_posicion(nombre_equipo: String) -> int:
	_cargar_si_hace_falta()

	var clave: String = _normalizar(nombre_equipo)
	if _ALIASES.has(clave):
		clave = str(_ALIASES[clave])
	if _ranking.has(clave):
		var posicion: Variant = _ranking[clave]
		return int(posicion)

	push_error("'%s' no está en el ranking FIFA. Se le asigna la última posición." % nombre_equipo)
	return POSICION_DESCONOCIDA


static func limpiar_cache() -> void:
	_ranking.clear()
	_cargado = false


static func _normalizar(texto: String) -> String:
	var salida: String = texto.strip_edges().to_lower()
	salida = salida.replace("á", "a").replace("à", "a").replace("ä", "a").replace("â", "a")
	salida = salida.replace("Á", "a").replace("À", "a").replace("Ä", "a").replace("Â", "a")
	salida = salida.replace("é", "e").replace("è", "e").replace("ë", "e").replace("ê", "e")
	salida = salida.replace("É", "e").replace("È", "e").replace("Ë", "e").replace("Ê", "e")
	salida = salida.replace("í", "i").replace("ì", "i").replace("ï", "i").replace("î", "i")
	salida = salida.replace("Í", "i").replace("Ì", "i").replace("Ï", "i").replace("Î", "i")
	salida = salida.replace("ó", "o").replace("ò", "o").replace("ö", "o").replace("ô", "o")
	salida = salida.replace("Ó", "o").replace("Ò", "o").replace("Ö", "o").replace("Ô", "o")
	salida = salida.replace("ú", "u").replace("ù", "u").replace("ü", "u").replace("û", "u")
	salida = salida.replace("Ú", "u").replace("Ù", "u").replace("Ü", "u").replace("Û", "u")
	salida = salida.replace("ñ", "n").replace("Ñ", "n")
	salida = salida.replace("ç", "c").replace("Ç", "c")
	return salida
