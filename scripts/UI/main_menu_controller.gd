class_name MainMenuController
extends Control
## Controlador del Menú Principal: navegación, partidas guardadas y volumen persistente.

const RUTA_PARTIDO_RAPIDO := "res://escenas/cancha.tscn"
const RUTA_SELECCION_EQUIPOS := "res://escenas/UI/SelectionMenu.tscn"
const RUTA_TOURNAMENT_HUB := "res://escenas/UI/TournamentHub.tscn"
const RUTA_CONFIG := "user://configuracion.cfg"

var _btn_partido_rapido: Button
var _btn_mundial_2026: Button
var _btn_salir: Button

var _overlay_partida_en_curso: Control
var _label_info_partida: Label
var _btn_continuar: Button
var _btn_nuevo_campeonato: Button

var _btn_volumen_popup: TextureButton
var _panel_volumen: PanelContainer
var _slider_volumen: VSlider
var _config := ConfigFile.new()


func _ready() -> void:
	var musica := get_node_or_null("/root/MusicaGlobal") as AudioStreamPlayer
	if musica != null and not musica.playing:
		musica.play()

	_btn_partido_rapido = get_node_or_null("PanelBotones/BtnPartidoRapido") as Button
	_btn_mundial_2026 = get_node_or_null("PanelBotones/BtnMundial2026") as Button
	_btn_salir = get_node_or_null("PanelBotones/BtnSalir") as Button

	_overlay_partida_en_curso = get_node_or_null("OverlayPartidaEnCurso") as Control
	_label_info_partida = get_node_or_null("OverlayPartidaEnCurso/CentroTarjeta/TarjetaPartida/ContenidoTarjeta/LabelInfo") as Label
	_btn_continuar = get_node_or_null("OverlayPartidaEnCurso/CentroTarjeta/TarjetaPartida/ContenidoTarjeta/Botones/BtnContinuar") as Button
	_btn_nuevo_campeonato = get_node_or_null("OverlayPartidaEnCurso/CentroTarjeta/TarjetaPartida/ContenidoTarjeta/Botones/BtnNuevoCampeonato") as Button

	_btn_volumen_popup = get_node_or_null("BtnVolumenPopup") as TextureButton
	_panel_volumen = get_node_or_null("PanelVolumen") as PanelContainer
	_slider_volumen = get_node_or_null("PanelVolumen/SliderVolumen") as VSlider

	if _btn_partido_rapido != null:
		_btn_partido_rapido.pressed.connect(_on_partido_rapido_presionado)
	if _btn_mundial_2026 != null:
		_btn_mundial_2026.pressed.connect(_on_mundial_2026_presionado)
	if _btn_salir != null:
		# En Web/HTML5 get_tree().quit() no tiene efecto: ocultamos el botón.
		_btn_salir.visible = not OS.has_feature("web")
		_btn_salir.pressed.connect(_on_salir_presionado)

	if _btn_continuar != null:
		_btn_continuar.pressed.connect(_on_continuar_presionado)
	if _btn_nuevo_campeonato != null:
		_btn_nuevo_campeonato.pressed.connect(_on_nuevo_campeonato_presionado)

	if _btn_volumen_popup != null:
		_btn_volumen_popup.pressed.connect(_on_volumen_popup_presionado)
	if _slider_volumen != null:
		_slider_volumen.value_changed.connect(_on_volumen_cambiado)

	if _overlay_partida_en_curso != null:
		_overlay_partida_en_curso.visible = false

	if _config.load(RUTA_CONFIG) == OK:
		var volumen_raw: Variant = _config.get_value("Audio", "VolumenMaster", 0.5)
		var volumen_guardado: float = float(volumen_raw) if (volumen_raw is int or volumen_raw is float) else 0.5
		if _slider_volumen != null:
			_slider_volumen.value = volumen_guardado
		_aplicar_volumen(volumen_guardado)
	elif _slider_volumen != null:
		_aplicar_volumen(float(_slider_volumen.value))


func _on_volumen_popup_presionado() -> void:
	if _panel_volumen != null:
		_panel_volumen.visible = not _panel_volumen.visible


func _on_mundial_2026_presionado() -> void:
	if GestorGuardado.existe_guardado():
		var estado: TournamentState = GestorGuardado.cargar_torneo()
		if estado != null:
			var texto_fase: String = estado.fase_actual.nombre if estado.fase_actual != null else "Torneo Finalizado"
			if _label_info_partida != null:
				_label_info_partida.text = "%s — %s" % [estado.nombre_equipo_jugador, texto_fase]
			if _overlay_partida_en_curso != null:
				_overlay_partida_en_curso.visible = true
			return

	var tree: SceneTree = get_tree()
	if tree != null:
		tree.change_scene_to_file(RUTA_SELECCION_EQUIPOS)


func _on_continuar_presionado() -> void:
	if _overlay_partida_en_curso != null:
		_overlay_partida_en_curso.visible = false
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.change_scene_to_file(RUTA_TOURNAMENT_HUB)


func _on_nuevo_campeonato_presionado() -> void:
	if _overlay_partida_en_curso != null:
		_overlay_partida_en_curso.visible = false
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.change_scene_to_file(RUTA_SELECCION_EQUIPOS)


func _on_partido_rapido_presionado() -> void:
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.change_scene_to_file(RUTA_PARTIDO_RAPIDO)


func _on_salir_presionado() -> void:
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.quit()


func _on_volumen_cambiado(valor_lineal: float) -> void:
	_aplicar_volumen(valor_lineal)
	_config.set_value("Audio", "VolumenMaster", valor_lineal)
	_config.save(RUTA_CONFIG)


func _aplicar_volumen(valor_lineal: float) -> void:
	var indice_bus: int = AudioServer.get_bus_index("Master")
	if indice_bus < 0:
		return

	if valor_lineal <= 0.0:
		AudioServer.set_bus_mute(indice_bus, true)
	else:
		AudioServer.set_bus_mute(indice_bus, false)
		AudioServer.set_bus_volume_db(indice_bus, linear_to_db(valor_lineal))
