class_name RenderizadorEliminacion
extends RenderizadorFase
## Renderizador de árbol visual de llaves de eliminación directa (única o ida y vuelta).

const ANCHO_CAJA := 260
const ANCHO_CAJA_IDA_Y_VUELTA := 340
const ALTO_CAJA := 60
const SEPARACION_BASE := 16


func oculta_panel_detalle_equipo() -> bool:
	return true


func dibujar_posiciones(
	contenedor_posiciones: Control,
	fase: FaseTorneo,
	nombre_equipo_jugador: String
) -> void:
	for hijo: Node in contenedor_posiciones.get_children():
		hijo.queue_free()

	if fase.llaves.is_empty():
		return

	if fase.cantidad_llaves_finales > 1:
		_dibujar_llaves_paralelas(contenedor_posiciones, fase, nombre_equipo_jugador)
		return

	var filas := HBoxContainer.new()
	filas.add_theme_constant_override("separation", 40)
	contenedor_posiciones.add_child(filas)

	var ronda_maxima: int = 1
	for l: LlaveEliminacion in fase.llaves:
		if l.ronda > ronda_maxima:
			ronda_maxima = l.ronda

	for ronda: int in range(1, ronda_maxima + 1):
		var llaves_ronda: Array[LlaveEliminacion] = []
		for l: LlaveEliminacion in fase.llaves:
			if l.ronda == ronda:
				llaves_ronda.append(l)

		llaves_ronda.sort_custom(func(a: LlaveEliminacion, b: LlaveEliminacion) -> bool:
			return a.posicion < b.posicion
		)

		var es_ida_y_vuelta: bool = not llaves_ronda.is_empty() and llaves_ronda[0].ida_y_vuelta
		var ancho_usado: int = ANCHO_CAJA_IDA_Y_VUELTA if es_ida_y_vuelta else ANCHO_CAJA

		var columna := VBoxContainer.new()
		columna.custom_minimum_size = Vector2(float(ancho_usado), 0.0)

		var separacion: float = float(SEPARACION_BASE) * pow(2.0, float(ronda - 1))
		columna.add_theme_constant_override("separation", int(separacion))

		var titulo := Label.new()
		titulo.text = _nombre_de_ronda(ronda, ronda_maxima)
		titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titulo.add_theme_color_override("font_color", UiTorneoHelper.COLOR_ENCABEZADO)
		titulo.add_theme_font_size_override("font_size", 16)
		columna.add_child(titulo)

		if ronda > 1:
			var espaciador := Control.new()
			espaciador.custom_minimum_size = Vector2(0.0, separacion / 2.0)
			columna.add_child(espaciador)

		var es_ronda_final: bool = fase.ronda_unica or (ronda == ronda_maxima and llaves_ronda.size() <= 1)
		for llave: LlaveEliminacion in llaves_ronda:
			columna.add_child(_crear_caja_llave(llave, ancho_usado, nombre_equipo_jugador, fase, es_ronda_final))

		filas.add_child(columna)


func _dibujar_llaves_paralelas(
	contenedor_posiciones: Control,
	fase: FaseTorneo,
	nombre_equipo_jugador: String
) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 28)
	flow.add_theme_constant_override("v_separation", 24)
	contenedor_posiciones.add_child(flow)

	for k: int in range(fase.cantidad_llaves_finales):
		var seccion := VBoxContainer.new()
		seccion.add_theme_constant_override("separation", 10)
		seccion.add_child(UiTorneoHelper.crear_encabezado_seccion(
			"Llave %s — Cupo al Mundial" % String.chr(65 + k)
		))

		var filas := HBoxContainer.new()
		filas.add_theme_constant_override("separation", 30)

		var semis: Array[LlaveEliminacion] = []
		var final_llave: LlaveEliminacion = null
		for l: LlaveEliminacion in fase.llaves:
			if l.ronda == 1 and (l.posicion == k * 2 or l.posicion == k * 2 + 1):
				semis.append(l)
			elif l.ronda == 2 and l.posicion == k:
				final_llave = l

		semis.sort_custom(func(a: LlaveEliminacion, b: LlaveEliminacion) -> bool:
			return a.posicion < b.posicion
		)

		var es_ida_y_vuelta: bool = fase.llaves_ida_y_vuelta
		var ancho_usado: int = ANCHO_CAJA_IDA_Y_VUELTA if es_ida_y_vuelta else ANCHO_CAJA

		var col_semis := VBoxContainer.new()
		col_semis.custom_minimum_size = Vector2(float(ancho_usado), 0.0)
		col_semis.add_theme_constant_override("separation", SEPARACION_BASE)
		var titulo_semis := Label.new()
		titulo_semis.text = "Semifinales"
		titulo_semis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titulo_semis.add_theme_color_override("font_color", UiTorneoHelper.COLOR_ENCABEZADO)
		titulo_semis.add_theme_font_size_override("font_size", 15)
		col_semis.add_child(titulo_semis)

		for semi: LlaveEliminacion in semis:
			col_semis.add_child(_crear_caja_llave(semi, ancho_usado, nombre_equipo_jugador, fase, false))

		var col_final := VBoxContainer.new()
		col_final.custom_minimum_size = Vector2(float(ancho_usado), 0.0)
		col_final.add_theme_constant_override("separation", SEPARACION_BASE)
		var titulo_final := Label.new()
		titulo_final.text = "Final"
		titulo_final.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titulo_final.add_theme_color_override("font_color", UiTorneoHelper.COLOR_ENCABEZADO)
		titulo_final.add_theme_font_size_override("font_size", 15)
		col_final.add_child(titulo_final)

		var espaciador := Control.new()
		espaciador.custom_minimum_size = Vector2(0.0, float(ALTO_CAJA) / 2.0)
		col_final.add_child(espaciador)

		if final_llave == null:
			var placeholder := LlaveEliminacion.new()
			placeholder.ronda = 2
			placeholder.posicion = k
			placeholder.ida_y_vuelta = es_ida_y_vuelta
			col_final.add_child(_crear_caja_llave(placeholder, ancho_usado, nombre_equipo_jugador, fase, true))
		else:
			col_final.add_child(_crear_caja_llave(final_llave, ancho_usado, nombre_equipo_jugador, fase, true))

		filas.add_child(col_semis)
		filas.add_child(col_final)
		seccion.add_child(filas)
		flow.add_child(seccion)


func _nombre_de_ronda(ronda: int, ronda_maxima: int) -> String:
	match ronda_maxima - ronda:
		0:
			return "Final"
		1:
			return "Semifinales"
		2:
			return "Cuartos de Final"
		_:
			return "Ronda %d" % ronda


func _crear_caja_llave(
	llave: LlaveEliminacion,
	ancho: int,
	nombre_equipo_jugador: String,
	fase: FaseTorneo,
	es_ronda_final: bool
) -> Control:
	var es_partido_jugador: bool = llave.equipo_local == nombre_equipo_jugador or llave.equipo_visitante == nombre_equipo_jugador

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.03, 0.07, 0.04, 0.6)
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.content_margin_top = 6
	estilo.content_margin_bottom = 6
	estilo.corner_radius_top_left = 6
	estilo.corner_radius_top_right = 6
	estilo.corner_radius_bottom_left = 6
	estilo.corner_radius_bottom_right = 6
	if es_partido_jugador:
		estilo.border_color = UiTorneoHelper.COLOR_BORDE_JUGADOR
		estilo.border_width_left = 3

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(float(ancho), float(ALTO_CAJA))
	panel.add_theme_stylebox_override("panel", estilo)

	var caja := VBoxContainer.new()
	caja.add_child(_crear_fila_equipo(llave, true, fase, es_ronda_final, nombre_equipo_jugador))
	caja.add_child(_crear_fila_equipo(llave, false, fase, es_ronda_final, nombre_equipo_jugador))

	panel.add_child(caja)
	return panel


func _crear_fila_equipo(
	llave: LlaveEliminacion,
	es_local: bool,
	fase: FaseTorneo,
	es_ronda_final: bool,
	nombre_equipo_jugador: String
) -> Control:
	var nombre_equipo: String = llave.equipo_local if es_local else llave.equipo_visitante
	var es_ganador: bool = not llave.ganador.is_empty() and llave.ganador == nombre_equipo
	var es_equipo_del_jugador: bool = nombre_equipo == nombre_equipo_jugador

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)

	var nombre := Label.new()
	nombre.text = "Por definir" if nombre_equipo.is_empty() else nombre_equipo
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if es_equipo_del_jugador:
		nombre.add_theme_color_override("font_color", UiTorneoHelper.COLOR_ENCABEZADO)
	else:
		nombre.add_theme_color_override("font_color", Color.WHITE)

	fila.add_child(nombre)

	if llave.ida_y_vuelta:
		fila.add_child(_crear_celda_marcador(_obtener_goles_ida(llave, es_local), llave.jugado_ida))
		fila.add_child(_crear_celda_marcador(_obtener_goles_vuelta(llave, es_local), llave.jugado_vuelta))
		fila.add_child(VSeparator.new())
		fila.add_child(_crear_celda_marcador(_obtener_goles_global(llave, es_local), llave.jugado, true))
	else:
		fila.add_child(_crear_celda_marcador(_obtener_goles_global(llave, es_local), llave.jugado))

	var color_zona: Color = UiTorneoHelper.COLOR_TRANSPARENTE
	if llave.jugado:
		if es_ganador:
			var va_a_repechaje: bool = es_ronda_final and fase.ganador_es_repechaje
			color_zona = UiTorneoHelper.COLOR_FILA_REPECHAJE if va_a_repechaje else UiTorneoHelper.COLOR_FILA_DIRECTA
		elif es_ronda_final and fase.perdedor_es_repechaje:
			color_zona = UiTorneoHelper.COLOR_FILA_REPECHAJE

	var panel_fila := PanelContainer.new()
	var estilo_fila := StyleBoxFlat.new()
	estilo_fila.bg_color = color_zona
	estilo_fila.content_margin_left = 4
	estilo_fila.content_margin_right = 4
	estilo_fila.content_margin_top = 2
	estilo_fila.content_margin_bottom = 2
	estilo_fila.corner_radius_top_left = 4
	estilo_fila.corner_radius_top_right = 4
	estilo_fila.corner_radius_bottom_left = 4
	estilo_fila.corner_radius_bottom_right = 4
	panel_fila.add_theme_stylebox_override("panel", estilo_fila)
	panel_fila.add_child(fila)
	return panel_fila


func _obtener_goles_ida(l: LlaveEliminacion, es_local: bool) -> int:
	return l.goles_local_ida if es_local else l.goles_visitante_ida


func _obtener_goles_vuelta(l: LlaveEliminacion, es_local: bool) -> int:
	# En la vuelta los roles se invierten: el local original es visitante en la vuelta.
	return l.goles_visitante_vuelta if es_local else l.goles_local_vuelta


func _obtener_goles_global(l: LlaveEliminacion, es_local: bool) -> int:
	return l.goles_global_local if es_local else l.goles_global_visitante


func _crear_celda_marcador(goles: int, jugado: bool, es_global: bool = false) -> Control:
	var contenedor := PanelContainer.new()
	contenedor.custom_minimum_size = Vector2(28.0, 0.0)

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.87, 0.73, 0.0, 0.14) if es_global else Color(0.02, 0.05, 0.03, 0.6)
	estilo.content_margin_left = 3
	estilo.content_margin_right = 3
	estilo.content_margin_top = 2
	estilo.content_margin_bottom = 2
	estilo.corner_radius_top_left = 4
	estilo.corner_radius_top_right = 4
	estilo.corner_radius_bottom_left = 4
	estilo.corner_radius_bottom_right = 4
	contenedor.add_theme_stylebox_override("panel", estilo)

	var label := Label.new()
	label.text = str(goles) if jugado else "-"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if es_global:
		label.add_theme_color_override("font_color", UiTorneoHelper.COLOR_ENCABEZADO)

	contenedor.add_child(label)
	return contenedor


func dibujar_fixture(
	contenedor_fixture: Control,
	_fase: FaseTorneo,
	_nombre_equipo_jugador: String
) -> void:
	for hijo: Node in contenedor_fixture.get_children():
		hijo.queue_free()

	var label := Label.new()
	label.text = "El calendario de esta fase se muestra como árbol en la pestaña de Posiciones."
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenedor_fixture.add_child(label)
