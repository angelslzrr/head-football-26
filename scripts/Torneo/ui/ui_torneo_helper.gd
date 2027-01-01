class_name UiTorneoHelper
extends RefCounted
## Helpers compartidos para tablas, filas de partidos, estrellas y mapas regionales.

const COLOR_FILA_PAR := Color(0.06, 0.12, 0.07, 0.5)
const COLOR_FILA_IMPAR := Color(0.03, 0.07, 0.04, 0.5)
const COLOR_FILA_JUGADOR := Color(0.87, 0.73, 0.0, 0.16)
const COLOR_BORDE_JUGADOR := Color(0.9, 0.78, 0.15, 1.0)
const COLOR_ENCABEZADO := Color(0.9, 0.78, 0.15, 1.0)
const COLOR_TRANSPARENTE := Color(0.0, 0.0, 0.0, 0.0)
const COLOR_FILA_DIRECTA := Color(0.13, 0.45, 0.2, 0.4)   # Verde
const COLOR_FILA_REPECHAJE := Color(0.15, 0.4, 0.6, 0.4)  # Azul

const RUTA_ESTRELLA_LLENA := "res://img/estrellaCompleta.png"
const RUTA_ESTRELLA_MEDIA := "res://img/estrellaMitad.png"

static var _estrellas_cargadas: bool = false
static var _tex_estrella_llena: Texture2D
static var _tex_estrella_media: Texture2D


static func _cargar_texturas_estrellas_si_hace_falta() -> void:
	if _estrellas_cargadas:
		return
	_estrellas_cargadas = true

	if ResourceLoader.exists(RUTA_ESTRELLA_LLENA):
		_tex_estrella_llena = load(RUTA_ESTRELLA_LLENA) as Texture2D
	if ResourceLoader.exists(RUTA_ESTRELLA_MEDIA):
		_tex_estrella_media = load(RUTA_ESTRELLA_MEDIA) as Texture2D


static func obtener_textura_mapa_region(region: String) -> Texture2D:
	var ruta: String = ""
	match RepositorioFormatos.normalizar_region(region):
		"Sudamérica":
			ruta = "res://img/mapas/mapaConmebol.png"
		"Oceanía":
			ruta = "res://img/mapas/mapaOfc.png"
		"Norte y Centroamérica":
			ruta = "res://img/mapas/mapaConcacaf.png"
		"África":
			ruta = "res://img/mapas/mapaCaf.png"
		"Asia":
			ruta = "res://img/mapas/mapaAfc.png"
		"Europa":
			ruta = "res://img/mapas/mapaUefa.png"
		_:
			return null

	if ResourceLoader.exists(ruta):
		return load(ruta) as Texture2D
	return null


static func dibujar_estrellas(contenedor: Control, calificacion: float) -> void:
	if contenedor == null:
		return

	_cargar_texturas_estrellas_si_hace_falta()

	for hijo: Node in contenedor.get_children():
		hijo.queue_free()

	for i: int in range(1, 6):
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(24.0, 24.0)

		if calificacion >= float(i):
			slot.add_child(_crear_capa_estrella(_tex_estrella_llena, Color.WHITE))
		elif calificacion >= float(i) - 0.5:
			slot.add_child(_crear_capa_estrella(_tex_estrella_llena, Color(0.0, 0.0, 0.0, 0.4)))
			slot.add_child(_crear_capa_estrella(_tex_estrella_media, Color.WHITE))
		else:
			slot.add_child(_crear_capa_estrella(_tex_estrella_llena, Color(0.0, 0.0, 0.0, 0.4)))

		contenedor.add_child(slot)


static func _crear_capa_estrella(textura: Texture2D, color_filtro: Color) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = textura
	rect.custom_minimum_size = Vector2(24.0, 24.0)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.modulate = color_filtro
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	return rect


static func agregar_celda(
	grid: GridContainer,
	texto: String,
	color_fondo: Color,
	ancho_minimo: int,
	es_encabezado: bool = false,
	borde_izquierdo: bool = false,
	alineacion: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
) -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color_fondo
	estilo.content_margin_left = 6
	estilo.content_margin_right = 6
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8

	if es_encabezado:
		estilo.border_color = Color(COLOR_ENCABEZADO.r, COLOR_ENCABEZADO.g, COLOR_ENCABEZADO.b, 0.6)
		estilo.border_width_bottom = 2

	if borde_izquierdo:
		estilo.border_color = COLOR_BORDE_JUGADOR
		estilo.border_width_left = 2
		estilo.border_width_right = 2
		estilo.border_width_top = 2
		estilo.border_width_bottom = 2

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", estilo)
	panel.custom_minimum_size = Vector2(float(ancho_minimo), 0.0)

	var label := Label.new()
	label.text = texto
	label.horizontal_alignment = alineacion
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if es_encabezado:
		label.add_theme_color_override("font_color", COLOR_ENCABEZADO)

	panel.add_child(label)
	grid.add_child(panel)


static func dibujar_tabla(
	grid: GridContainer,
	tabla: Array[EstadisticasEquipoGuardado],
	nombre_equipo_jugador: String,
	zona_directa: Array[String] = [],
	zona_repechaje: Array[String] = []
) -> void:
	for hijo: Node in grid.get_children():
		hijo.queue_free()

	var encabezados: Array[String] = ["#", "Equipo", "PJ", "G", "E", "P", "DG", "Pts"]
	var anchos: Array[int] = [50, 240, 55, 55, 55, 55, 60, 55]

	for i: int in range(encabezados.size()):
		agregar_celda(grid, encabezados[i], COLOR_TRANSPARENTE, anchos[i], true)

	var ordenados: Array[EstadisticasEquipoGuardado] = EstadisticasHelper.ordenar_por_criterio_fifa(tabla)
	var celdas_para_animar: Array[Control] = []

	for i: int in range(ordenados.size()):
		var equipo: EstadisticasEquipoGuardado = ordenados[i]
		var es_jugador: bool = equipo.nombre_equipo == nombre_equipo_jugador

		# Prioriza el color de zona, pero conserva el borde dorado si es el jugador.
		var color_fila: Color
		if zona_directa.has(equipo.nombre_equipo):
			color_fila = COLOR_FILA_DIRECTA
		elif zona_repechaje.has(equipo.nombre_equipo):
			color_fila = COLOR_FILA_REPECHAJE
		elif es_jugador:
			color_fila = COLOR_FILA_JUGADOR
		else:
			color_fila = COLOR_FILA_PAR if (i % 2 == 0) else COLOR_FILA_IMPAR

		var inicio_fila: int = grid.get_child_count()

		agregar_celda(grid, str(i + 1), color_fila, anchos[0])
		agregar_celda(grid, equipo.nombre_equipo, color_fila, anchos[1], false, es_jugador, HORIZONTAL_ALIGNMENT_CENTER)
		agregar_celda(grid, str(equipo.jugados), color_fila, anchos[2])
		agregar_celda(grid, str(equipo.ganados), color_fila, anchos[3])
		agregar_celda(grid, str(equipo.empatados), color_fila, anchos[4])
		agregar_celda(grid, str(equipo.perdidos), color_fila, anchos[5])
		agregar_celda(grid, str(equipo.diferencia_goles), color_fila, anchos[6])
		agregar_celda(grid, str(equipo.puntos), color_fila, anchos[7])

		for c: int in range(inicio_fila, grid.get_child_count()):
			var celda := grid.get_child(c) as Control
			if celda != null:
				celdas_para_animar.append(celda)

	animar_aparicion_escalonada(celdas_para_animar, 8)


static func crear_fila_partido(
	equipo_local: String,
	equipo_visitante: String,
	jugado: bool,
	goles_local: int,
	goles_visitante: int,
	nombre_equipo_jugador: String
) -> Control:
	var jugador_local: bool = equipo_local == nombre_equipo_jugador
	var jugador_visitante: bool = equipo_visitante == nombre_equipo_jugador
	var es_partido_jugador: bool = jugador_local or jugador_visitante

	var estilo_fila := StyleBoxFlat.new()
	estilo_fila.bg_color = COLOR_FILA_JUGADOR if es_partido_jugador else COLOR_TRANSPARENTE
	estilo_fila.content_margin_left = 8
	estilo_fila.content_margin_right = 8
	estilo_fila.content_margin_top = 8
	estilo_fila.content_margin_bottom = 8
	if es_partido_jugador:
		estilo_fila.border_color = COLOR_BORDE_JUGADOR
		estilo_fila.border_width_left = 3

	var panel_fila := PanelContainer.new()
	panel_fila.add_theme_stylebox_override("panel", estilo_fila)
	panel_fila.custom_minimum_size = Vector2(550.0, 0.0)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)

	var label_local := Label.new()
	label_local.text = equipo_local
	label_local.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label_local.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if jugador_local:
		label_local.add_theme_color_override("font_color", COLOR_BORDE_JUGADOR)

	var label_visitante := Label.new()
	label_visitante.text = equipo_visitante
	label_visitante.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label_visitante.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if jugador_visitante:
		label_visitante.add_theme_color_override("font_color", COLOR_BORDE_JUGADOR)

	var contenedor_marcador := PanelContainer.new()
	contenedor_marcador.custom_minimum_size = Vector2(64.0, 0.0)
	var estilo_marcador := StyleBoxFlat.new()
	estilo_marcador.bg_color = Color(0.02, 0.05, 0.03, 0.6)
	estilo_marcador.corner_radius_top_left = 6
	estilo_marcador.corner_radius_top_right = 6
	estilo_marcador.corner_radius_bottom_left = 6
	estilo_marcador.corner_radius_bottom_right = 6
	estilo_marcador.content_margin_top = 3
	estilo_marcador.content_margin_bottom = 3
	contenedor_marcador.add_theme_stylebox_override("panel", estilo_marcador)

	var label_marcador := Label.new()
	label_marcador.text = ("%d - %d" % [goles_local, goles_visitante]) if jugado else "vs"
	label_marcador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if jugado:
		label_marcador.add_theme_font_size_override("font_size", 16)
		label_marcador.add_theme_color_override("font_color", COLOR_ENCABEZADO)
	else:
		label_marcador.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.5))

	contenedor_marcador.add_child(label_marcador)
	fila.add_child(label_local)
	fila.add_child(contenedor_marcador)
	fila.add_child(label_visitante)
	panel_fila.add_child(fila)
	return panel_fila


static func crear_encabezado_seccion(texto: String) -> Control:
	var contenedor := VBoxContainer.new()
	contenedor.add_theme_constant_override("separation", 3)

	var label := Label.new()
	label.text = texto
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", COLOR_ENCABEZADO)

	var linea := HSeparator.new()
	var estilo_linea := StyleBoxFlat.new()
	estilo_linea.bg_color = Color(COLOR_ENCABEZADO.r, COLOR_ENCABEZADO.g, COLOR_ENCABEZADO.b, 0.35)
	estilo_linea.content_margin_top = 1
	estilo_linea.content_margin_bottom = 1
	linea.add_theme_stylebox_override("separator", estilo_linea)

	contenedor.add_child(label)
	contenedor.add_child(linea)
	return contenedor


@warning_ignore("integer_division")
static func animar_aparicion_escalonada(elementos: Array[Control], celdas_por_fila: int) -> void:
	if celdas_por_fila <= 0:
		return

	for i: int in range(elementos.size()):
		var elemento: Control = elementos[i]
		if not is_instance_valid(elemento) or not elemento.is_inside_tree():
			continue

		var fila: int = i / celdas_por_fila
		elemento.modulate = Color(1.0, 1.0, 1.0, 0.0)
		var tween: Tween = elemento.create_tween()
		if tween != null:
			tween.tween_interval(float(fila) * 0.025)
			tween.tween_property(elemento, "modulate:a", 1.0, 0.2)
