class_name RenderizadorGrupos
extends RenderizadorFase
## Renderizador para fases divididas en grupos con tabla y fixture independientes.


func dibujar_posiciones(
	contenedor_posiciones: Control,
	fase: FaseTorneo,
	nombre_equipo_jugador: String
) -> void:
	for hijo: Node in contenedor_posiciones.get_children():
		hijo.queue_free()

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 20)
	flow.add_theme_constant_override("v_separation", 20)
	contenedor_posiciones.add_child(flow)

	var zonas: Dictionary = ZonasClasificacionHelper.obtener_zonas(fase)
	var directos: Array[String] = []
	var repechaje: Array[String] = []
	directos.assign(zonas["directos"])
	repechaje.assign(zonas["repechaje"])

	for grupo: GrupoTorneo in fase.grupos:
		var columna := VBoxContainer.new()
		columna.custom_minimum_size = Vector2(420.0, 0.0)

		var titulo := Label.new()
		titulo.text = grupo.nombre
		titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		titulo.add_theme_font_size_override("font_size", 18)
		titulo.add_theme_color_override("font_color", UiTorneoHelper.COLOR_ENCABEZADO)
		columna.add_child(titulo)

		var grid := GridContainer.new()
		grid.columns = 8
		columna.add_child(grid)

		flow.add_child(columna)
		UiTorneoHelper.dibujar_tabla(grid, grupo.tabla_posiciones, nombre_equipo_jugador, directos, repechaje)


func dibujar_fixture(
	contenedor_fixture: Control,
	fase: FaseTorneo,
	nombre_equipo_jugador: String
) -> void:
	for hijo: Node in contenedor_fixture.get_children():
		hijo.queue_free()

	var filas_para_animar: Array[Control] = []

	for grupo: GrupoTorneo in fase.grupos:
		contenedor_fixture.add_child(UiTorneoHelper.crear_encabezado_seccion(grupo.nombre))

		for p: PartidoFixture in grupo.calendario:
			var fila: Control = UiTorneoHelper.crear_fila_partido(
				p.equipo_local,
				p.equipo_visitante,
				p.jugado,
				p.goles_local,
				p.goles_visitante,
				nombre_equipo_jugador
			)
			contenedor_fixture.add_child(fila)
			filas_para_animar.append(fila)

		var espaciador := Control.new()
		espaciador.custom_minimum_size = Vector2(0.0, 8.0)
		contenedor_fixture.add_child(espaciador)

	UiTorneoHelper.animar_aparicion_escalonada(filas_para_animar, 1)
