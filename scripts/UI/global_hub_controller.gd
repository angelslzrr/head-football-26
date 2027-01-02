class_name GlobalHubController
extends Control
## Visor de las eliminatorias del "Resto del Mundo" tras completar la región del jugador.

const RUTA_TOURNAMENT_HUB := "res://escenas/UI/TournamentHub.tscn"

var _titulo: Label
var _panel_izquierdo: VBoxContainer
var _dropdown_fases: OptionButton
var _pestanas: TabContainer
var _contenedor_posiciones: VBoxContainer
var _lista_fixture: VBoxContainer
var _btn_volver: Button

var _estado: TournamentState
var _region_visualizada: EliminatoriaRegion
var _indice_fase_visualizada: int = 0


func _ready() -> void:
	_titulo = get_node_or_null("Layout/Titulo") as Label
	_panel_izquierdo = get_node_or_null("Layout/ContenidoPrincipal/PanelIzquierdo") as VBoxContainer
	_dropdown_fases = get_node_or_null("Layout/ContenidoPrincipal/PanelDerecho/DropdownFases") as OptionButton
	_pestanas = get_node_or_null("Layout/ContenidoPrincipal/PanelDerecho/Pestanas") as TabContainer
	_contenedor_posiciones = get_node_or_null("Layout/ContenidoPrincipal/PanelDerecho/Pestanas/Posiciones/FondoTabla/ScrollPosiciones/ContenedorDinamicoPosiciones") as VBoxContainer
	_lista_fixture = get_node_or_null("Layout/ContenidoPrincipal/PanelDerecho/Pestanas/Fixture/FondoFixture/ScrollFixture/ListaFixture") as VBoxContainer
	_btn_volver = get_node_or_null("Layout/BarraInferior/BtnVolver") as Button

	if _btn_volver != null:
		_btn_volver.pressed.connect(_on_volver_presionado)
	if _dropdown_fases != null:
		_dropdown_fases.item_selected.connect(_on_fase_seleccionada)

	_estado = GestorGuardado.cargar_torneo()
	if _estado == null or _estado.resto_del_mundo.is_empty():
		push_error("No hay datos del Resto del Mundo. Volviendo al Hub.")
		_on_volver_presionado()
		return

	if _titulo != null:
		var total_clasificados: int = _estado.obtener_todos_los_clasificados_mundial().size()
		_titulo.text = "Resto del Mundo — %d clasificados directos al Mundial" % total_clasificados

	_construir_botones_de_region()
	_mostrar_region(_estado.resto_del_mundo[0])


func _on_volver_presionado() -> void:
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.change_scene_to_file(RUTA_TOURNAMENT_HUB)


func _construir_botones_de_region() -> void:
	if _panel_izquierdo == null:
		return

	for hijo: Node in _panel_izquierdo.get_children():
		hijo.queue_free()

	for region: EliminatoriaRegion in _estado.resto_del_mundo:
		var boton := Button.new()
		boton.custom_minimum_size = Vector2(0.0, 50.0)
		boton.text = region.region
		boton.pressed.connect(_mostrar_region.bind(region))
		_panel_izquierdo.add_child(boton)

	var total_mundial: int = _estado.obtener_todos_los_clasificados_mundial().size()
	var boton_mundial := Button.new()
	boton_mundial.custom_minimum_size = Vector2(0.0, 50.0)
	boton_mundial.text = "⭐ Mundial (%d)" % total_mundial
	boton_mundial.pressed.connect(_mostrar_vista_mundial_global)
	_panel_izquierdo.add_child(boton_mundial)


func _mostrar_vista_mundial_global() -> void:
	_region_visualizada = null
	if _dropdown_fases != null:
		_dropdown_fases.clear()
		_dropdown_fases.add_item("⭐ Clasificados directos al Mundial")
		_dropdown_fases.select(0)

	if _pestanas != null:
		_pestanas.tabs_visible = false
		_pestanas.current_tab = 0

	if _contenedor_posiciones == null:
		return

	for hijo: Node in _contenedor_posiciones.get_children():
		hijo.queue_free()

	var clasificados: Array[String] = _estado.obtener_todos_los_clasificados_mundial()
	_contenedor_posiciones.add_child(UiTorneoHelper.crear_encabezado_seccion(
		"%d selecciones clasificadas directo al Mundial 2026" % clasificados.size()
	))

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 16)
	flow.add_theme_constant_override("v_separation", 16)
	_contenedor_posiciones.add_child(flow)

	for nombre_equipo: String in clasificados:
		var equipo: TeamData = RepositorioEquipos.buscar_equipo(nombre_equipo)
		flow.add_child(_crear_tarjeta_clasificado(nombre_equipo, equipo))


func _mostrar_region(region: EliminatoriaRegion) -> void:
	_region_visualizada = region
	_indice_fase_visualizada = 0

	_poblar_dropdown_fases()
	_redibujar_fase_actual()


func _poblar_dropdown_fases() -> void:
	if _dropdown_fases == null or _region_visualizada == null:
		return

	_dropdown_fases.clear()

	for fase: FaseTorneo in _region_visualizada.fases:
		_dropdown_fases.add_item(fase.nombre)

	if not _region_visualizada.clasificados_directo_al_mundial.is_empty():
		_dropdown_fases.add_item("⭐ Clasificados al Mundial")

	_dropdown_fases.select(_indice_fase_visualizada)


func _on_fase_seleccionada(indice: int) -> void:
	_indice_fase_visualizada = indice
	_redibujar_fase_actual()


func _redibujar_fase_actual() -> void:
	if _region_visualizada == null:
		return

	var es_vista_clasificados: bool = _indice_fase_visualizada == _region_visualizada.fases.size()
	if es_vista_clasificados:
		_mostrar_vista_clasificados()
		return

	if _indice_fase_visualizada < 0 or _indice_fase_visualizada >= _region_visualizada.fases.size():
		return

	var fase: FaseTorneo = _region_visualizada.fases[_indice_fase_visualizada]

	if _pestanas != null:
		if fase.tipo == TipoFormato.ELIMINACION:
			_pestanas.tabs_visible = false
			_pestanas.current_tab = 0
		else:
			_pestanas.tabs_visible = true

	var renderizador: RenderizadorFase = RenderizadorFactory.obtener_renderizador(fase.tipo)
	if renderizador == null:
		return

	if _contenedor_posiciones != null:
		renderizador.dibujar_posiciones(_contenedor_posiciones, fase, "")
	if _lista_fixture != null:
		renderizador.dibujar_fixture(_lista_fixture, fase, "")


func _mostrar_vista_clasificados() -> void:
	if _pestanas != null:
		_pestanas.tabs_visible = false
		_pestanas.current_tab = 0

	if _contenedor_posiciones == null or _region_visualizada == null:
		return

	for hijo: Node in _contenedor_posiciones.get_children():
		hijo.queue_free()

	_contenedor_posiciones.add_child(UiTorneoHelper.crear_encabezado_seccion(
		"%d selecciones clasificadas directo" % _region_visualizada.clasificados_directo_al_mundial.size()
	))

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 16)
	flow.add_theme_constant_override("v_separation", 16)
	_contenedor_posiciones.add_child(flow)

	for nombre_equipo: String in _region_visualizada.clasificados_directo_al_mundial:
		var equipo: TeamData = RepositorioEquipos.buscar_equipo(nombre_equipo)
		flow.add_child(_crear_tarjeta_clasificado(nombre_equipo, equipo))


func _crear_tarjeta_clasificado(nombre_equipo: String, equipo: TeamData) -> Control:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.06, 0.12, 0.07, 0.6)
	estilo.border_color = UiTorneoHelper.COLOR_ENCABEZADO
	estilo.border_width_bottom = 2
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8
	estilo.corner_radius_top_left = 6
	estilo.corner_radius_top_right = 6
	estilo.corner_radius_bottom_left = 6
	estilo.corner_radius_bottom_right = 6

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(180.0, 0.0)
	panel.add_theme_stylebox_override("panel", estilo)

	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)

	if equipo != null and equipo.flag_texture != null:
		var bandera := TextureRect.new()
		bandera.texture = equipo.flag_texture
		bandera.custom_minimum_size = Vector2(0.0, 60.0)
		bandera.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bandera.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		caja.add_child(bandera)

	var nombre := Label.new()
	nombre.text = nombre_equipo
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.add_theme_color_override("font_color", UiTorneoHelper.COLOR_ENCABEZADO)
	caja.add_child(nombre)

	if RepositorioEquipos.es_anfitrion_mundial(nombre_equipo):
		var etiqueta := Label.new()
		etiqueta.text = "Anfitrión"
		etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiqueta.add_theme_font_size_override("font_size", 12)
		etiqueta.add_theme_color_override("font_color", Color(0.75, 0.9, 0.78, 1.0))
		caja.add_child(etiqueta)

	panel.add_child(caja)
	return panel
