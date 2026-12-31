extends Node
## Singleton global (Autoload). Persiste y recupera TournamentState como JSON v3.

const RUTA_GUARDADO := "user://torneo_guardado.json"

## Única fuente de verdad sobre qué versión de esquema entiende el juego actual.
const VERSION_ACTUAL := 3


func guardar_torneo(estado: TournamentState) -> void:
	if estado == null:
		push_error("No se puede guardar un TournamentState nulo.")
		return

	estado.version_guardado = VERSION_ACTUAL
	var json_texto := JSON.stringify(estado.to_dict(), "  ", false)

	var archivo := FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	if archivo == null:
		push_error("No se pudo abrir el archivo de guardado para escritura: %s (Error %d)" % [RUTA_GUARDADO, FileAccess.get_open_error()])
		return

	archivo.store_string(json_texto)
	archivo.close()

	print("Torneo guardado en %s (versión %d)" % [ProjectSettings.globalize_path(RUTA_GUARDADO), VERSION_ACTUAL])


func cargar_torneo() -> TournamentState:
	if not FileAccess.file_exists(RUTA_GUARDADO):
		print("No hay ningún torneo guardado todavía.")
		return null

	var archivo := FileAccess.open(RUTA_GUARDADO, FileAccess.READ)
	if archivo == null:
		push_error("No se pudo abrir el archivo de guardado para lectura: %s (Error %d)" % [RUTA_GUARDADO, FileAccess.get_open_error()])
		return null

	var json_texto := archivo.get_as_text()
	archivo.close()

	if json_texto.strip_edges().is_empty():
		push_error("El archivo de guardado está vacío. Se descarta.")
		return null

	var version_encontrada := _leer_version_sin_deserializar_todo(json_texto)
	if version_encontrada < VERSION_ACTUAL:
		print("El guardado es de una versión anterior (v%d, se requiere v%d). Se descarta y el juego debe iniciar un torneo nuevo." % [version_encontrada, VERSION_ACTUAL])
		return null

	var json := JSON.new()
	var err := json.parse(json_texto)
	if err != OK or not (json.data is Dictionary):
		push_error("No se pudo leer el guardado (JSON corrupto): %s" % json.get_error_message())
		return null

	var estado := TournamentState.from_dict(json.data as Dictionary)
	if estado == null:
		push_error("El guardado es nulo. Se descarta.")
		return null

	return estado


## Inspecciona únicamente el campo "VersionGuardado" del JSON crudo, sin
## mapear el resto de la estructura contra TournamentState. Evita que el valor
## por defecto (2) oculte guardados antiguos sin esa clave.
func _leer_version_sin_deserializar_todo(json_texto: String) -> int:
	var json := JSON.new()
	if json.parse(json_texto) != OK or not (json.data is Dictionary):
		return 0 # el archivo ni siquiera es JSON válido

	var datos := json.data as Dictionary
	if datos.has("VersionGuardado"):
		var v: Variant = datos["VersionGuardado"]
		if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
			return int(v)
		return 0

	return 1 # el campo directamente no existe: guardado pre-Hito 8


func existe_guardado() -> bool:
	return FileAccess.file_exists(RUTA_GUARDADO)
