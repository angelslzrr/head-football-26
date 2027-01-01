class_name MenuPausaController
extends CanvasLayer
## Controlador del menú de pausa durante el partido (process_mode = ALWAYS en escena).
## Gestiona pausa/reanudación por Escape o botón y sanción Walkover (0-3) en torneos.

const RUTA_TOURNAMENT_HUB := "res://escenas/UI/TournamentHub.tscn"
const RUTA_MAIN_MENU := "res://escenas/UI/MainMenu.tscn"

var _btn_reanudar: Button
var _btn_salir: Button
var _dialogo_confirmar_salida: ConfirmationDialog


func _ready() -> void:
	_btn_reanudar = get_node_or_null("PanelCentral/CajaBotones/BtnReanudar") as Button
	_btn_salir = get_node_or_null("PanelCentral/CajaBotones/BtnSalir") as Button
	_dialogo_confirmar_salida = get_node_or_null("DialogoConfirmarSalida") as ConfirmationDialog

	if _btn_reanudar != null:
		_btn_reanudar.pressed.connect(_reanudar)
	if _btn_salir != null:
		_btn_salir.pressed.connect(_on_btn_salir_presionado)
	if _dialogo_confirmar_salida != null:
		_dialogo_confirmar_salida.confirmed.connect(_salir_del_partido)

	visible = false


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel") and not GameManager.partido_terminado:
		alternar_pausa()


func alternar_pausa() -> void:
	if visible:
		_reanudar()
	else:
		_pausar()


func _on_btn_salir_presionado() -> void:
	if _dialogo_confirmar_salida != null:
		_dialogo_confirmar_salida.popup_centered()


func _pausar() -> void:
	visible = true
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = true

	var texto_dialogo := get_node_or_null("DialogoConfirmarSalida/TextoDialogo") as Label
	if texto_dialogo != null:
		texto_dialogo.text = (
			"Si sales ahora, este partido se contará como\nPERDIDO 0-3 por abandono."
			if PuenteTorneo.partido_de_torneo
			else "¿Seguro que quieres salir?\nPerderás el progreso de este partido."
		)


func _reanudar() -> void:
	visible = false
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false


func _salir_del_partido() -> void:
	# Garantiza siempre despausar el árbol antes de cambiar de escena.
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	tree.paused = false

	if PuenteTorneo.partido_de_torneo:
		# Sanción reglamentaria por abandono (0-3).
		PuenteTorneo.guardar_resultado(0, 3)
		tree.change_scene_to_file(RUTA_TOURNAMENT_HUB)
	else:
		tree.change_scene_to_file(RUTA_MAIN_MENU)
