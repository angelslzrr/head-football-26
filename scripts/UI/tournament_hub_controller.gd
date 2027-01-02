class_name TournamentHubController
extends Control
## Hub principal del modo torneo: tablas, fixture, previa, simulación y Resto del Mundo.

const RUTA_MAIN_MENU := "res://escenas/UI/MainMenu.tscn"
const RUTA_CANCHA := "res://escenas/cancha.tscn"
const RUTA_GLOBAL_HUB := "res://escenas/UI/GlobalHub.tscn"

var _titulo: Label

var _panel_detalles_equipo: Control
var _mapa_region_fondo: TextureRect
var _preview_bandera: TextureRect
var _preview_nombre: Label
var _preview_estrellas: HBoxContainer
var _preview_cabeza: TextureRect
var _preview_camiseta: TextureRect

var _contenedor_posiciones: VBoxContainer
var _lista_fixture: VBoxContainer
var _mensaje_partido_jugador: Label
var _btn_simular_jornada: Button
var _btn_volver: Button
var _btn_ver_mundo: Button

var _panel_previa: Control
var _cabeza_local: TextureRect
var _cabeza_visitante: TextureRect
var _nombres_previa: Label

var _estado: TournamentState
var _equipos: Array[TeamData] = []
var _renderizador_actual: RenderizadorFase

var _pestanas: TabContainer
var _dialogo_repechaje: AcceptDialog

var _dropdown_historial: OptionButton
var _indice_fase_visualizada: int = 0


func _ready() -> void:
	var musica := get_node_or_null("/root/MusicaGlobal") as AudioStreamPlayer
	if musica != null and not musica.playing:
		musica.play()

	_titulo = get_node_or_null("Layout/Titulo") as Label
	_pestanas = get_node_or_null("Layout/Pestanas") as TabContainer
	_dialogo_repechaje = get_node_or_null("DialogoRepechaje") as AcceptDialog
	_dropdown_historial = get_node_or_null("Layout/DropdownHistorial") as OptionButton

	_panel_detalles_equipo = get_node_or_null("Layout/Pestanas/Posiciones/ContenedorPosiciones/PanelDetallesEquipo") as Control
	_mapa_region_fondo = get_node_or_null("Layout/Pestanas/Posiciones/ContenedorPosiciones/PanelDetallesEquipo/MapaRegionFondo") as TextureRect
	_preview_bandera = get_node_or_null("Layout/Pestanas/Posiciones/ContenedorPosiciones/PanelDetallesEquipo/ContenidoDetalles/PreviewBandera") as TextureRect
	_preview_nombre = get_node_or_null("Layout/Pestanas/Posiciones/ContenedorPosiciones/PanelDetallesEquipo/ContenidoDetalles/PreviewNombre") as Label
	_preview_estrellas = get_node_or_null("Layout/Pestanas/Posiciones/ContenedorPosiciones/PanelDetallesEquipo/ContenidoDetalles/PreviewEstrellas") as HBoxContainer
	_preview_cabeza = get_node_or_null("Layout/Pestanas/Posiciones/ContenedorPosiciones/PanelDetallesEquipo/ContenidoDetalles/ComposicionSprite/PreviewCabeza") as TextureRect
	_preview_camiseta = get_node_or_null("Layout/Pestanas/Posiciones/ContenedorPosiciones/PanelDetallesEquipo/ContenidoDetalles/ComposicionSprite/PreviewCamiseta") as TextureRect

	_contenedor_posiciones = get_node_or_null("Layout/Pestanas/Posiciones/ContenedorPosiciones/FondoTabla/ScrollPosiciones/ContenedorDinamicoPosiciones") as VBoxContainer
	_lista_fixture = get_node_or_null("Layout/Pestanas/Fixture/ContenedorFixture/FondoFixture/ScrollFixture/ListaFixture") as VBoxContainer

	_panel_previa = get_node_or_null("Layout/Pestanas/Fixture/ContenedorFixture/PanelPrevia") as Control
	_cabeza_local = get_node_or_null("Layout/Pestanas/Fixture/ContenedorFixture/PanelPrevia/ContenidoPrevia/DueloCabezones/CabezaLocal") as TextureRect
	_cabeza_visitante = get_node_or_null("Layout/Pestanas/Fixture/ContenedorFixture/PanelPrevia/ContenidoPrevia/DueloCabezones/CabezaVisitante") as TextureRect
	_nombres_previa = get_node_or_null("Layout/Pestanas/Fixture/ContenedorFixture/PanelPrevia/ContenidoPrevia/NombresPrevia") as Label

	_mensaje_partido_jugador = get_node_or_null("Layout/MensajePartidoJugador") as Label
	_btn_simular_jornada = get_node_or_null("Layout/BarraInferior/BtnSimularJornada") as Button
	_btn_volver = get_node_or_null("Layout/BarraInferior/BtnVolver") as Button
	_btn_ver_mundo = get_node_or_null("Layout/BarraInferior/BtnVerMundo") as Button

	if _btn_simular_jornada != null:
		_btn_simular_jornada.pressed.connect(_avanzar_simulacion)
	if _btn_volver != null:
		_btn_volver.pressed.connect(_ir_a_menu_principal)
	if _btn_ver_mundo != null:
		_btn_ver_mundo.pressed.connect(_ir_a_global_hub)

	_estado = GestorGuardado.cargar_torneo()
	if _estado == null:
		push_error("No hay ningún torneo guardado. Volviendo al menú.")
		_ir_a_menu_principal()
		return

	_estado.region = RepositorioFormatos.normalizar_region(_estado.region)
	_equipos = RepositorioEquipos.obtener_equipos_por_region(_estado.region)

	if PuenteTorneo.partido_de_torneo:
		_resolver_partido_jugador()
		PuenteTorneo.finalizar_partido_de_torneo()

	if _estado.fases.is_empty():
		var fases: Array[FaseTorneo] = RepositorioFormatos.obtener_formato_por_region(_estado.region)
		var nombres_equipos: Array[String] = []
		for eq: TeamData in _equipos:
			nombres_equipos.append(eq.team_name)
		GestorTorneo.iniciar_torneo(_estado, fases, nombres_equipos)
		GestorGuardado.guardar_torneo(_estado)

	_cargar_panel_jugador()
	_sincronizar_dropdown_con_presente()
	if _dropdown_historial != null:
		_dropdown_historial.item_selected.connect(_on_fase_historial_seleccionada)
	_redibujar_todo()


func _ir_a_menu_principal() -> void:
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.change_scene_to_file(RUTA_MAIN_MENU)


func _ir_a_global_hub() -> void:
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.change_scene_to_file(RUTA_GLOBAL_HUB)


func _es_equipo_del_jugador(nombre_equipo: String) -> bool:
	return _estado != null and nombre_equipo == _estado.nombre_equipo_jugador


func _buscar_equipo_local(nombre_equipo: String) -> TeamData:
	for eq: TeamData in _equipos:
		if eq.team_name == nombre_equipo:
			return eq
	return null


func _resolver_partido_jugador() -> void:
	var jugador_es_local: bool = PuenteTorneo.jugador_es_local
	var goles_local: int = PuenteTorneo.goles_jugador if jugador_es_local else PuenteTorneo.goles_rival
	var goles_visitante: int = PuenteTorneo.goles_rival if jugador_es_local else PuenteTorneo.goles_jugador

	var local: String = _estado.nombre_equipo_jugador if jugador_es_local else PuenteTorneo.equipo_rival
	var visitante: String = PuenteTorneo.equipo_rival if jugador_es_local else _estado.nombre_equipo_jugador

	var fase_del_partido: FaseTorneo = _estado.fase_actual

	GestorTorneo.procesar_resultado(_estado, local, visitante, goles_local, goles_visitante)
	_detectar_eliminacion_inmediata(fase_del_partido)

	GestorTorneo.avanzar_fase_si_corresponde(_estado)
	_detectar_eliminacion_por_clasificacion(fase_del_partido)

	GestorGuardado.guardar_torneo(_estado)


func _redibujar_todo() -> void:
	var fase_a_mostrar: FaseTorneo = _obtener_fase_visualizada()

	if fase_a_mostrar == null:
		if _contenedor_posiciones != null:
			for hijo: Node in _contenedor_posiciones.get_children():
				hijo.queue_free()
		if _lista_fixture != null:
			for hijo: Node in _lista_fixture.get_children():
				hijo.queue_free()
		if _titulo != null:
			_titulo.text = "%s — Torneo finalizado" % _estado.region
		_actualizar_interfaz_fase()
		if _panel_previa != null:
			_panel_previa.visible = false
		return

	_renderizador_actual = RenderizadorFactory.obtener_renderizador(fase_a_mostrar.tipo)
	if _panel_detalles_equipo != null and _renderizador_actual != null:
		_panel_detalles_equipo.visible = not _renderizador_actual.oculta_panel_detalle_equipo()
	_aplicar_visibilidad_pestanas(fase_a_mostrar.tipo)

	if _renderizador_actual != null:
		if _contenedor_posiciones != null:
			_renderizador_actual.dibujar_posiciones(_contenedor_posiciones, fase_a_mostrar, _estado.nombre_equipo_jugador)
		if _lista_fixture != null:
			_renderizador_actual.dibujar_fixture(_lista_fixture, fase_a_mostrar, _estado.nombre_equipo_jugador)

	var sufijo: String = "" if _esta_viendo_presente() else "  (Historial)"
	if _titulo != null:
		_titulo.text = "%s — %s%s" % [_estado.region, fase_a_mostrar.nombre, sufijo]

	_actualizar_interfaz_fase()
	_actualizar_panel_previa()
	_detectar_y_mostrar_repechaje()
	_simular_mundo_si_corresponde()
	if _btn_ver_mundo != null:
		_btn_ver_mundo.visible = _estado.mundo_simulado


func _actualizar_interfaz_fase() -> void:
	if not _esta_viendo_presente():
		if _btn_simular_jornada != null:
			_btn_simular_jornada.visible = false
		if _mensaje_partido_jugador != null:
			_mensaje_partido_jugador.visible = true
			_mensaje_partido_jugador.text = (
				"Estás viendo el historial de una fase anterior. "
				+ "Selecciona la fase (Actual) en el menú para volver a jugar."
			)
		return

	if _btn_simular_jornada != null:
		_btn_simular_jornada.visible = true

	var fase: FaseTorneo = _estado.fase_actual
	if fase == null or GestorTorneo.torneo_finalizado(_estado):
		if _btn_simular_jornada != null:
			_btn_simular_jornada.disabled = true
			_btn_simular_jornada.text = "Torneo Finalizado"
		if _mensaje_partido_jugador != null:
			_mensaje_partido_jugador.visible = true
			if _estado.clasificados_directo_al_mundial.has(_estado.nombre_equipo_jugador):
				_mensaje_partido_jugador.text = "¡Felicidades! Clasificaste directo al Mundial 2026."
			elif _estado.jugador_eliminado:
				_mensaje_partido_jugador.text = "El torneo terminó. Revisa el árbol para ver quiénes clasificaron."
			else:
				_mensaje_partido_jugador.text = "¡El torneo ha concluido!"
		return

	if _estado.jugador_clasifico_directo:
		if _btn_simular_jornada != null:
			_btn_simular_jornada.disabled = false
			_btn_simular_jornada.text = "Simular resto del torneo"
		if _mensaje_partido_jugador != null:
			_mensaje_partido_jugador.visible = true
			_mensaje_partido_jugador.text = (
				"¡Clasificaste DIRECTO al Mundial!\n"
				+ "Simula el resto del torneo para definir los últimos cupos."
			)
		return

	if _estado.jugador_eliminado:
		if _btn_simular_jornada != null:
			_btn_simular_jornada.disabled = false
			_btn_simular_jornada.text = "Simular resto del torneo"
		if _mensaje_partido_jugador != null:
			_mensaje_partido_jugador.visible = true
			_mensaje_partido_jugador.text = "Fuiste eliminado de la competencia. Simula el resto para ver quién gana."
		return

	if _btn_simular_jornada != null:
		_btn_simular_jornada.disabled = false

	var unidad_pendiente: Array[Dictionary] = GestorTorneo.obtener_unidad_pendiente(fase)
	var partido_jugador: Dictionary = _buscar_partido_jugador(unidad_pendiente)

	if not partido_jugador.is_empty():
		if _btn_simular_jornada != null:
			_btn_simular_jornada.text = "Jugar partido"
		if _mensaje_partido_jugador != null:
			_mensaje_partido_jugador.visible = true
			_mensaje_partido_jugador.text = "Te toca jugar: %s vs %s." % [str(partido_jugador["local"]), str(partido_jugador["visitante"])]
	else:
		if _btn_simular_jornada != null:
			_btn_simular_jornada.text = "Simular ronda" if fase.tipo == TipoFormato.ELIMINACION else "Simular jornada"
		if _mensaje_partido_jugador != null:
			_mensaje_partido_jugador.visible = false


func _buscar_partido_jugador(partidos: Array[Dictionary]) -> Dictionary:
	for p: Dictionary in partidos:
		var local: String = str(p["local"])
		var visitante: String = str(p["visitante"])
		if _es_equipo_del_jugador(local) or _es_equipo_del_jugador(visitante):
			return p
	return {}


func _avanzar_simulacion() -> void:
	if _estado.jugador_eliminado or _estado.jugador_clasifico_directo:
		_simular_resto_del_torneo()
		return

	var fase: FaseTorneo = _estado.fase_actual
	if fase == null:
		return

	var unidad_pendiente: Array[Dictionary] = GestorTorneo.obtener_unidad_pendiente(fase)
	var partido_jugador: Dictionary = _buscar_partido_jugador(unidad_pendiente)

	if not partido_jugador.is_empty():
		var local_p: String = str(partido_jugador["local"])
		var visitante_p: String = str(partido_jugador["visitante"])
		var jugador_es_local: bool = _es_equipo_del_jugador(local_p)
		var rival: String = visitante_p if jugador_es_local else local_p

		for partido: Dictionary in unidad_pendiente:
			var l: String = str(partido["local"])
			var v: String = str(partido["visitante"])
			if _es_equipo_del_jugador(l) or _es_equipo_del_jugador(v):
				continue
			GestorTorneo.simular_y_registrar_partido(_estado, l, v, _equipos)

		GestorGuardado.guardar_torneo(_estado)

		var es_eliminacion: bool = fase.tipo == TipoFormato.ELIMINACION
		var es_partido_de_vuelta: bool = false
		var goles_global_jugador: int = 0
		var goles_global_rival: int = 0

		if es_eliminacion:
			for llave: LlaveEliminacion in fase.llaves:
				if llave.jugado:
					continue
				var coincide_directo: bool = llave.equipo_local == _estado.nombre_equipo_jugador and llave.equipo_visitante == rival
				var coincide_inverso: bool = llave.equipo_local == rival and llave.equipo_visitante == _estado.nombre_equipo_jugador
				if coincide_directo or coincide_inverso:
					if llave.ida_y_vuelta and llave.jugado_ida:
						es_partido_de_vuelta = true
						var jugador_es_local_original: bool = llave.equipo_local == _estado.nombre_equipo_jugador
						goles_global_jugador = llave.goles_global_local if jugador_es_local_original else llave.goles_global_visitante
						goles_global_rival = llave.goles_global_visitante if jugador_es_local_original else llave.goles_global_local
					break

		PuenteTorneo.iniciar_partido_de_torneo(
			_estado.nombre_equipo_jugador,
			rival,
			jugador_es_local,
			es_eliminacion,
			es_partido_de_vuelta,
			goles_global_jugador,
			goles_global_rival
		)

		var tree: SceneTree = get_tree()
		if tree != null:
			tree.change_scene_to_file(RUTA_CANCHA)
		return

	for partido: Dictionary in unidad_pendiente:
		GestorTorneo.simular_y_registrar_partido(_estado, str(partido["local"]), str(partido["visitante"]), _equipos)

	var fase_antes_de_avanzar: FaseTorneo = fase
	GestorTorneo.avanzar_fase_si_corresponde(_estado)
	_detectar_eliminacion_por_clasificacion(fase_antes_de_avanzar)

	GestorGuardado.guardar_torneo(_estado)
	_sincronizar_dropdown_con_presente()
	_redibujar_todo()


func _cargar_panel_jugador() -> void:
	var mi_equipo: TeamData = _buscar_equipo_local(_estado.nombre_equipo_jugador)
	if mi_equipo == null:
		return

	if _preview_nombre != null:
		_preview_nombre.text = mi_equipo.team_name
	if _preview_bandera != null:
		_preview_bandera.texture = mi_equipo.flag_texture
	if _preview_cabeza != null:
		_preview_cabeza.texture = mi_equipo.cabeza_texture
	if _preview_camiseta != null:
		_preview_camiseta.texture = mi_equipo.camiseta_texture
	if _mapa_region_fondo != null:
		_mapa_region_fondo.texture = UiTorneoHelper.obtener_textura_mapa_region(_estado.region)

	UiTorneoHelper.dibujar_estrellas(_preview_estrellas, mi_equipo.star_rating)


func _actualizar_panel_previa() -> void:
	if _panel_previa == null:
		return

	if not _esta_viendo_presente():
		_panel_previa.visible = false
		return

	var fase: FaseTorneo = _estado.fase_actual
	if fase == null:
		_panel_previa.visible = false
		return

	var pendientes: Array[Dictionary] = GestorTorneo.obtener_partidos_pendientes(fase)
	var proximo: Dictionary = _buscar_partido_jugador(pendientes)
	if proximo.is_empty():
		_panel_previa.visible = false
		return

	var local: String = str(proximo["local"])
	var visitante: String = str(proximo["visitante"])
	_panel_previa.visible = true
	if _nombres_previa != null:
		_nombres_previa.text = "%s vs %s" % [local, visitante]

	var equipo_local: TeamData = _buscar_equipo_local(local)
	var equipo_visitante: TeamData = _buscar_equipo_local(visitante)

	if _cabeza_local != null:
		_cabeza_local.texture = equipo_local.cabeza_texture if equipo_local != null else null
	if _cabeza_visitante != null:
		_cabeza_visitante.texture = equipo_visitante.cabeza_texture if equipo_visitante != null else null


func _detectar_eliminacion_inmediata(fase_del_partido: FaseTorneo) -> void:
	if fase_del_partido == null or fase_del_partido.tipo != TipoFormato.ELIMINACION:
		return

	var llave_jugador: LlaveEliminacion = null
	var ronda_mas_alta: int = -1

	for l: LlaveEliminacion in fase_del_partido.llaves:
		if l.equipo_local == _estado.nombre_equipo_jugador or l.equipo_visitante == _estado.nombre_equipo_jugador:
			if l.ronda > ronda_mas_alta:
				ronda_mas_alta = l.ronda
				llave_jugador = l

	if llave_jugador == null or not llave_jugador.jugado:
		return

	if llave_jugador.ganador != _estado.nombre_equipo_jugador:
		_estado.jugador_eliminado = true


func _detectar_eliminacion_por_clasificacion(fase_antes_de_avanzar: FaseTorneo) -> void:
	if _estado.jugador_eliminado or _estado.jugador_clasifico_directo:
		return
	if fase_antes_de_avanzar == null or not fase_antes_de_avanzar.completada:
		return
	if fase_antes_de_avanzar.tipo == TipoFormato.ELIMINACION:
		return

	if _estado.clasificados_directo_al_mundial.has(_estado.nombre_equipo_jugador):
		_estado.jugador_clasifico_directo = true
		return

	var sigue_vivo: bool = _estado.fase_actual != null \
		and _equipo_esta_en_fase(_estado.nombre_equipo_jugador, _estado.fase_actual)
	if not sigue_vivo:
		_estado.jugador_eliminado = true


func _equipo_esta_en_fase(equipo: String, fase: FaseTorneo) -> bool:
	match fase.tipo:
		TipoFormato.ROUND_ROBIN:
			for e: EstadisticasEquipoGuardado in fase.tabla_posiciones:
				if e.nombre_equipo == equipo:
					return true
			return false
		TipoFormato.GRUPOS:
			for g: GrupoTorneo in fase.grupos:
				if g.equipos.has(equipo):
					return true
			return false
		TipoFormato.ELIMINACION:
			for l: LlaveEliminacion in fase.llaves:
				if l.equipo_local == equipo or l.equipo_visitante == equipo:
					return true
			return false
		_:
			return false


func _simular_resto_del_torneo() -> void:
	GestorTorneo.simular_torneo_completo(_estado, _equipos)
	GestorGuardado.guardar_torneo(_estado)
	_sincronizar_dropdown_con_presente()
	_redibujar_todo()


func _aplicar_visibilidad_pestanas(tipo: int) -> void:
	if _pestanas == null:
		return

	var es_eliminacion: bool = tipo == TipoFormato.ELIMINACION
	_pestanas.tabs_visible = not es_eliminacion
	_pestanas.set_tab_title(0, "Llaves" if es_eliminacion else "Posiciones")
	_pestanas.set_tab_title(1, "Fixture")

	if es_eliminacion:
		_pestanas.current_tab = 0


## Generalizado para las 5 confederaciones según los metadatos de la fase final.
func _detectar_y_mostrar_repechaje() -> void:
	if _estado.repechaje_mostrado:
		return
	if not GestorTorneo.torneo_finalizado(_estado):
		return

	var fase_final: FaseTorneo = _estado.fase_actual
	if fase_final == null:
		return

	var jugador_en_repechaje: bool = false
	var mensaje: String = ""

	match fase_final.tipo:
		TipoFormato.ROUND_ROBIN, TipoFormato.GRUPOS:
			var zonas: Dictionary = ZonasClasificacionHelper.obtener_zonas(fase_final)
			var repechaje_raw: Variant = zonas["repechaje"]
			if repechaje_raw is Array:
				for eq: Variant in repechaje_raw:
					if str(eq) == _estado.nombre_equipo_jugador:
						jugador_en_repechaje = true
						break
			if jugador_en_repechaje:
				mensaje = "%s aseguró su lugar en el repechaje.\n¡A seguir peleando por el Mundial!" % _estado.nombre_equipo_jugador

		TipoFormato.ELIMINACION:
			if fase_final.llaves.is_empty():
				return
			var ronda_maxima: int = -1
			var final_llave: LlaveEliminacion = null
			for l: LlaveEliminacion in fase_final.llaves:
				if l.ronda > ronda_maxima:
					ronda_maxima = l.ronda
					final_llave = l
			if final_llave == null or not final_llave.jugado:
				return

			var jugador_en_la_final: bool = _es_equipo_del_jugador(final_llave.equipo_local) or _es_equipo_del_jugador(final_llave.equipo_visitante)
			var jugador_gano_final: bool = jugador_en_la_final and _es_equipo_del_jugador(final_llave.ganador)
			var jugador_perdio_final: bool = jugador_en_la_final and not jugador_gano_final

			if fase_final.perdedor_es_repechaje and jugador_perdio_final:
				jugador_en_repechaje = true
				mensaje = "%s terminó subcampeón de %s.\n¡Clasificaste al Repechaje Intercontinental!" % [_estado.nombre_equipo_jugador, _estado.region]
			elif fase_final.ganador_es_repechaje and jugador_gano_final:
				jugador_en_repechaje = true
				mensaje = "%s ganó el play-off de %s.\n¡Clasificaste al Repechaje Intercontinental!" % [_estado.nombre_equipo_jugador, _estado.region]

	if jugador_en_repechaje and _dialogo_repechaje != null:
		_dialogo_repechaje.dialog_text = mensaje
		_dialogo_repechaje.popup_centered()

	_estado.repechaje_mostrado = true
	GestorGuardado.guardar_torneo(_estado)


func _obtener_fase_visualizada() -> FaseTorneo:
	if _indice_fase_visualizada >= 0 and _indice_fase_visualizada < _estado.fases.size():
		return _estado.fases[_indice_fase_visualizada]
	return null


func _esta_viendo_presente() -> bool:
	return _indice_fase_visualizada == _estado.fase_actual_indice


func _poblar_dropdown_historial() -> void:
	if _dropdown_historial == null:
		return

	_dropdown_historial.clear()
	var maximo_indice: int = mini(_estado.fase_actual_indice, _estado.fases.size() - 1)

	for i: int in range(maximo_indice + 1):
		var etiqueta: String = _estado.fases[i].nombre
		if i == _estado.fase_actual_indice:
			etiqueta += "  (Actual)"
		_dropdown_historial.add_item(etiqueta)

	_dropdown_historial.select(_indice_fase_visualizada)


func _sincronizar_dropdown_con_presente() -> void:
	_indice_fase_visualizada = _estado.fase_actual_indice
	_poblar_dropdown_historial()


func _on_fase_historial_seleccionada(indice: int) -> void:
	_indice_fase_visualizada = indice
	_redibujar_todo()


func _simular_mundo_si_corresponde() -> void:
	if _estado.mundo_simulado:
		return
	if not GestorTorneo.torneo_finalizado(_estado):
		return

	var region_jugador: String = RepositorioFormatos.normalizar_region(_estado.region)

	for region_restante: String in RepositorioFormatos.TODAS_LAS_REGIONES:
		if region_restante == region_jugador:
			continue

		var fases_resto: Array[FaseTorneo] = RepositorioFormatos.obtener_formato_por_region(region_restante)
		var equipos_resto: Array[TeamData] = RepositorioEquipos.obtener_equipos_por_region(region_restante)
		var nombres_resto: Array[String] = []
		for eq: TeamData in equipos_resto:
			nombres_resto.append(eq.team_name)

		var estado_temporal := TournamentState.new()
		estado_temporal.region = region_restante
		GestorTorneo.iniciar_torneo(estado_temporal, fases_resto, nombres_resto)
		GestorTorneo.simular_torneo_completo(estado_temporal, equipos_resto)

		var eliminatoria := EliminatoriaRegion.new()
		eliminatoria.region = region_restante
		eliminatoria.fases = estado_temporal.fases
		eliminatoria.clasificados_directo_al_mundial = estado_temporal.clasificados_directo_al_mundial
		_estado.resto_del_mundo.append(eliminatoria)

		print("🌍 Macro-simulación completada para: %s" % region_restante)

	_estado.mundo_simulado = true
	GestorGuardado.guardar_torneo(_estado)
