class_name RenderizadorRoundRobin
extends RenderizadorFase
## Renderizador para fases todos contra todos (ej: CONMEBOL).


func dibujar_posiciones(
	contenedor_posiciones: Control,
	fase: FaseTorneo,
	nombre_equipo_jugador: String
) -> void:
	for hijo: Node in contenedor_posiciones.get_children():
		hijo.queue_free()

	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	contenedor_posiciones.add_child(grid)

	var zonas: Dictionary = ZonasClasificacionHelper.obtener_zonas(fase)
	var directos: Array[String] = []
	var repechaje: Array[String] = []
	directos.assign(zonas["directos"])
	repechaje.assign(zonas["repechaje"])

	UiTorneoHelper.dibujar_tabla(grid, fase.tabla_posiciones, nombre_equipo_jugador, directos, repechaje)


func dibujar_fixture(
	contenedor_fixture: Control,
	fase: FaseTorneo,
	nombre_equipo_jugador: String
) -> void:
	for hijo: Node in contenedor_fixture.get_children():
		hijo.queue_free()

	var por_jornada: Dictionary = {}
	for p: PartidoFixture in fase.calendario:
		if not por_jornada.has(p.jornada):
			por_jornada[p.jornada] = []
		var lista: Variant = por_jornada[p.jornada]
		if lista is Array:
			lista.append(p)

	var jornadas: Array[int] = []
	for key: Variant in por_jornada.keys():
		jornadas.append(int(key))
	jornadas.sort()

	var filas_para_animar: Array[Control] = []

	for jornada: int in jornadas:
		contenedor_fixture.add_child(UiTorneoHelper.crear_encabezado_seccion("Jornada %d" % jornada))

		var partidos_jornada: Variant = por_jornada[jornada]
		if partidos_jornada is Array:
			for p_var: Variant in partidos_jornada:
				var p := p_var as PartidoFixture
				if p == null:
					continue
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
