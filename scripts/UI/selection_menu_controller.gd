class_name SelectionMenuController
extends Control
## Controlador de selección de confederación y selección nacional para Mundial 2026.

const RUTA_TOURNAMENT_HUB := "res://escenas/UI/TournamentHub.tscn"
const COLOR_TEXTO_DORADO := Color(0.9, 0.78, 0.15, 1.0)

var _grid_equipos: GridContainer
var _mensaje_vacio: Label

var _mapa_region_fondo: TextureRect
var _preview_bandera: TextureRect
var _preview_nombre: Label
var _preview_estrellas: HBoxContainer

var _preview_cabeza: TextureRect
var _preview_camiseta: TextureRect
var _btn_comenzar: Button

var _equipo_seleccionado: TeamData
var _region_actual: String = ""
var _botones_region: Dictionary = {}
var _boton_region_seleccionada: Button
var _boton_equipo_seleccionado: Button


func _ready() -> void:
	_grid_equipos = get_node_or_null("Layout/ContenidoPrincipal/PanelCentral/Scroll/GridEquipos") as GridContainer
	_mensaje_vacio = get_node_or_null("Layout/ContenidoPrincipal/PanelCentral/MensajeVacio") as Label

	_mapa_region_fondo = get_node_or_null("Layout/ContenidoPrincipal/PanelDerecho/MapaRegionFondo") as TextureRect
	_preview_bandera = get_node_or_null("Layout/ContenidoPrincipal/PanelDerecho/ContenidoDerecho/PreviewBandera") as TextureRect
	_preview_nombre = get_node_or_null("Layout/ContenidoPrincipal/PanelDerecho/ContenidoDerecho/PreviewNombre") as Label
	_preview_estrellas = get_node_or_null("Layout/ContenidoPrincipal/PanelDerecho/ContenidoDerecho/PreviewEstrellas") as HBoxContainer

	_preview_cabeza = get_node_or_null("Layout/ContenidoPrincipal/PanelDerecho/ContenidoDerecho/ComposicionSprite/PreviewCabeza") as TextureRect
	_preview_camiseta = get_node_or_null("Layout/ContenidoPrincipal/PanelDerecho/ContenidoDerecho/ComposicionSprite/PreviewCamiseta") as TextureRect
	_btn_comenzar = get_node_or_null("Layout/PanelInferior/BtnComenzar") as Button

	if _btn_comenzar != null:
		_btn_comenzar.disabled = true
		_btn_comenzar.pressed.connect(_on_comenzar_presionado)

	_conectar_filtro("BtnSudamerica", "Sudamérica")
	_conectar_filtro("BtnEuropa", "Europa")
	_conectar_filtro("BtnNorteYCentro", "Norte y Centroamérica")
	_conectar_filtro("BtnAfrica", "África")
	_conectar_filtro("BtnAsia", "Asia")
	_conectar_filtro("BtnOceania", "Oceanía")

	_mostrar_region("Sudamérica")


func _conectar_filtro(nombre_nodo_boton: String, region: String) -> void:
	var boton := get_node_or_null("Layout/ContenidoPrincipal/PanelIzquierdo/%s" % nombre_nodo_boton) as Button
	if boton != null:
		_botones_region[region] = boton
		boton.pressed.connect(_mostrar_region.bind(region))


func _actualizar_boton_region_seleccionado(region: String) -> void:
	if _boton_region_seleccionada != null and is_instance_valid(_boton_region_seleccionada):
		_boton_region_seleccionada.remove_theme_color_override("font_color")

	if _botones_region.has(region):
		var boton := _botones_region[region] as Button
		if boton != null:
			boton.add_theme_color_override("font_color", COLOR_TEXTO_DORADO)
			_boton_region_seleccionada = boton


func _mostrar_region(region: String) -> void:
	_region_actual = RepositorioFormatos.normalizar_region(region)
	_actualizar_boton_region_seleccionado(_region_actual)
	_boton_equipo_seleccionado = null

	var equipos: Array[TeamData] = RepositorioEquipos.obtener_equipos_por_region(_region_actual)

	if _grid_equipos != null:
		for hijo: Node in _grid_equipos.get_children():
			hijo.queue_free()

	if _mensaje_vacio != null:
		_mensaje_vacio.visible = equipos.is_empty()

	if _grid_equipos != null:
		for equipo: TeamData in equipos:
			var carta := _crear_tarjeta_equipo(equipo)
			_grid_equipos.add_child(carta)

	_actualizar_mapa_region(_region_actual)
	_resetear_preview()


func _crear_tarjeta_equipo(equipo: TeamData) -> Button:
	var carta := Button.new()
	carta.custom_minimum_size = Vector2(300.0, 70.0)
	carta.pivot_offset = Vector2(150.0, 35.0)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 12)

	if equipo.flag_texture != null:
		var bandera := TextureRect.new()
		bandera.texture = equipo.flag_texture
		bandera.custom_minimum_size = Vector2(60.0, 40.0)
		bandera.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bandera.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bandera.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(bandera)

	var texto := Label.new()
	texto.text = equipo.team_name
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	texto.custom_minimum_size = Vector2(170.0, 0.0)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hbox.add_child(texto)

	carta.add_child(hbox)
	carta.mouse_entered.connect(_on_carta_mouse_entered.bind(carta))
	carta.mouse_exited.connect(_on_carta_mouse_exited.bind(carta))
	carta.pressed.connect(_seleccionar_equipo.bind(equipo, carta))
	return carta


func _on_carta_mouse_entered(carta: Button) -> void:
	if not is_instance_valid(carta) or not carta.is_inside_tree():
		return
	var tween: Tween = carta.create_tween()
	if tween != null:
		tween.tween_property(carta, "scale", Vector2(1.05, 1.05), 0.1).set_trans(Tween.TRANS_SINE)


func _on_carta_mouse_exited(carta: Button) -> void:
	if not is_instance_valid(carta) or not carta.is_inside_tree():
		return
	var tween: Tween = carta.create_tween()
	if tween != null:
		tween.tween_property(carta, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_SINE)


func _actualizar_mapa_region(region: String) -> void:
	if _mapa_region_fondo != null:
		_mapa_region_fondo.texture = UiTorneoHelper.obtener_textura_mapa_region(region)


func _resetear_preview() -> void:
	_equipo_seleccionado = null
	if _preview_bandera != null:
		_preview_bandera.texture = null
	if _preview_nombre != null:
		_preview_nombre.text = "Elige un equipo"
	if _preview_cabeza != null:
		_preview_cabeza.texture = null
	if _preview_camiseta != null:
		_preview_camiseta.texture = null
	UiTorneoHelper.dibujar_estrellas(_preview_estrellas, 0.0)
	if _btn_comenzar != null:
		_btn_comenzar.disabled = true


func _seleccionar_equipo(equipo: TeamData, boton: Button) -> void:
	_equipo_seleccionado = equipo

	if _preview_bandera != null:
		_preview_bandera.texture = equipo.flag_texture
	if _preview_nombre != null:
		_preview_nombre.text = equipo.team_name
	UiTorneoHelper.dibujar_estrellas(_preview_estrellas, equipo.star_rating)

	if _preview_cabeza != null:
		_preview_cabeza.texture = equipo.cabeza_texture
	if _preview_camiseta != null:
		_preview_camiseta.texture = equipo.camiseta_texture

	if _btn_comenzar != null:
		_btn_comenzar.disabled = false

	_actualizar_boton_equipo_seleccionado(boton)


func _actualizar_boton_equipo_seleccionado(nuevo_boton: Button) -> void:
	if _boton_equipo_seleccionado != null and is_instance_valid(_boton_equipo_seleccionado):
		_boton_equipo_seleccionado.remove_theme_stylebox_override("normal")

	if nuevo_boton == null or not is_instance_valid(nuevo_boton):
		return

	var estilo_seleccionado := StyleBoxFlat.new()
	estilo_seleccionado.bg_color = Color(0.87, 0.73, 0.0, 0.25)
	estilo_seleccionado.border_color = COLOR_TEXTO_DORADO
	estilo_seleccionado.border_width_left = 3
	estilo_seleccionado.border_width_right = 3
	estilo_seleccionado.border_width_top = 3
	estilo_seleccionado.border_width_bottom = 3
	estilo_seleccionado.corner_radius_top_left = 8
	estilo_seleccionado.corner_radius_top_right = 8
	estilo_seleccionado.corner_radius_bottom_left = 8
	estilo_seleccionado.corner_radius_bottom_right = 8

	nuevo_boton.add_theme_stylebox_override("normal", estilo_seleccionado)
	_boton_equipo_seleccionado = nuevo_boton


func _on_comenzar_presionado() -> void:
	if _equipo_seleccionado == null:
		return

	var estado := TournamentState.new()
	estado.nombre_equipo_jugador = _equipo_seleccionado.team_name
	estado.region = RepositorioFormatos.normalizar_region(_equipo_seleccionado.region)
	estado.fecha_guardado = Time.get_datetime_string_from_system(false, true)

	GestorGuardado.guardar_torneo(estado)
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.change_scene_to_file(RUTA_TOURNAMENT_HUB)
