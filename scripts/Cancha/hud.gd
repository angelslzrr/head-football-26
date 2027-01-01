class_name Hud
extends CanvasLayer
## Controla el marcador, cronómetro, Gol de Oro y transición de fin de partido.
## Convención de cancha:
## - Equipo 1 (izquierda / Rival IA): goles_equipo_1, Bandera1, NombreEquipo1
## - Equipo 2 (derecha / Jugador1 humano): goles_equipo_2, Bandera2, NombreEquipo2

const RUTA_TOURNAMENT_HUB := "res://escenas/UI/TournamentHub.tscn"
const RUTA_MAIN_MENU := "res://escenas/UI/MainMenu.tscn"

@export var duracion_partido_segundos: int = 45
@export var espera_fin_partido: float = 4.0

var _label_goles_1: Label
var _label_goles_2: Label
var _label_tiempo: Label
var _timer_partido: Timer
var _silbato_final: AudioStreamPlayer

var _tiempo_restante: int = 0
var _en_gol_de_oro: bool = false
var _salida_en_proceso: bool = false


func _ready() -> void:
	GameManager.reiniciar_partido()

	_label_goles_1 = get_node_or_null("FondoMarcador/LabelGoles1") as Label
	_label_goles_2 = get_node_or_null("FondoMarcador/LabelGoles2") as Label
	_label_tiempo = get_node_or_null("FondoMarcador/LabelTiempo") as Label
	_timer_partido = get_node_or_null("TimerPartido") as Timer
	_silbato_final = get_node_or_null("SilbatoFinal") as AudioStreamPlayer

	if _label_tiempo != null and _label_tiempo.label_settings != null:
		_label_tiempo.label_settings.font_size = 29

	var btn_pausa := get_node_or_null("BtnPausa") as TextureButton
	if btn_pausa != null:
		btn_pausa.pressed.connect(_on_btn_pausa_pressed)

	_tiempo_restante = duracion_partido_segundos
	_en_gol_de_oro = false
	_salida_en_proceso = false

	GameManager.gol_anotado.connect(_on_gol_anotado)
	if _timer_partido != null:
		_timer_partido.timeout.connect(_on_segundo_pasado)

	if PuenteTorneo.partido_de_torneo:
		_configurar_datos_torneo()

	_actualizar_marcador()
	_actualizar_tiempo()


func _exit_tree() -> void:
	if GameManager != null and GameManager.gol_anotado.is_connected(_on_gol_anotado):
		GameManager.gol_anotado.disconnect(_on_gol_anotado)


func _on_btn_pausa_pressed() -> void:
	var padre: Node = get_parent()
	if padre == null:
		return

	var menu_pausa: Node = padre.get_node_or_null("MenuPausa")
	if menu_pausa != null and menu_pausa.has_method("alternar_pausa"):
		menu_pausa.call("alternar_pausa")


func _configurar_datos_torneo() -> void:
	var equipo_jugador: TeamData = RepositorioEquipos.buscar_equipo(PuenteTorneo.equipo_jugador)
	var equipo_rival: TeamData = RepositorioEquipos.buscar_equipo(PuenteTorneo.equipo_rival)

	if equipo_rival != null:
		var bandera_1 := get_node_or_null("FondoMarcador/Bandera1") as TextureRect
		var nombre_1 := get_node_or_null("FondoMarcador/NombreEquipo1") as Label
		if bandera_1 != null:
			bandera_1.texture = equipo_rival.flag_texture
		if nombre_1 != null:
			nombre_1.text = equipo_rival.fifa_code

	if equipo_jugador != null:
		var bandera_2 := get_node_or_null("FondoMarcador/Bandera2") as TextureRect
		var nombre_2 := get_node_or_null("FondoMarcador/NombreEquipo2") as Label
		if bandera_2 != null:
			bandera_2.texture = equipo_jugador.flag_texture
		if nombre_2 != null:
			nombre_2.text = equipo_jugador.fifa_code


func _on_gol_anotado(_equipo: int) -> void:
	_actualizar_marcador()

	if not _en_gol_de_oro or _salida_en_proceso:
		return

	GameManager.partido_terminado = true
	if _silbato_final != null:
		_silbato_final.play()

	print("¡GOL DE ORO! Partido decidido en muerte súbita.")
	_finalizar_partido_y_salir()


func _on_segundo_pasado() -> void:
	if GameManager.partido_terminado or _en_gol_de_oro:
		return

	_tiempo_restante -= 1
	_actualizar_tiempo()

	if _tiempo_restante <= 0:
		var hay_empate: bool

		if PuenteTorneo.es_partido_de_vuelta:
			var global_jugador: int = GameManager.goles_equipo_2 + PuenteTorneo.goles_global_previos
			var global_rival: int = GameManager.goles_equipo_1 + PuenteTorneo.goles_global_previos_rival
			hay_empate = global_jugador == global_rival
		else:
			hay_empate = GameManager.goles_equipo_1 == GameManager.goles_equipo_2

		var aplica_gol_de_oro: bool = PuenteTorneo.partido_de_torneo \
			and PuenteTorneo.es_fase_eliminacion \
			and hay_empate

		if aplica_gol_de_oro:
			_iniciar_gol_de_oro()
			return

		if _timer_partido != null:
			_timer_partido.stop()
		GameManager.partido_terminado = true

		if _silbato_final != null:
			_silbato_final.play()
		print("¡Fin del partido!")

		_finalizar_partido_y_salir()


func _finalizar_partido_y_salir() -> void:
	if _salida_en_proceso:
		return
	_salida_en_proceso = true

	var es_torneo: bool = PuenteTorneo.partido_de_torneo
	var tree: SceneTree = get_tree()
	if tree == null:
		return

	await tree.create_timer(espera_fin_partido).timeout

	if not is_instance_valid(self) or not is_inside_tree():
		return

	var tree_actual: SceneTree = get_tree()
	if tree_actual == null:
		return

	if es_torneo:
		# Orden obligatorio: (goles_jugador = equipo 2, goles_rival = equipo 1).
		PuenteTorneo.guardar_resultado(
			GameManager.goles_equipo_2,
			GameManager.goles_equipo_1
		)
		tree_actual.change_scene_to_file(RUTA_TOURNAMENT_HUB)
	else:
		tree_actual.change_scene_to_file(RUTA_MAIN_MENU)


func _iniciar_gol_de_oro() -> void:
	_en_gol_de_oro = true
	if _timer_partido != null:
		_timer_partido.stop()

	if _label_tiempo != null:
		_label_tiempo.text = "GOL DE ORO"
		if _label_tiempo.label_settings != null:
			_label_tiempo.label_settings.font_size = 20


func _actualizar_marcador() -> void:
	if _label_goles_1 != null:
		_label_goles_1.text = str(GameManager.goles_equipo_1)
	if _label_goles_2 != null:
		_label_goles_2.text = str(GameManager.goles_equipo_2)


@warning_ignore("integer_division")
func _actualizar_tiempo() -> void:
	if _label_tiempo == null:
		return

	var minutos: int = maxi(_tiempo_restante, 0) / 60
	var segundos: int = maxi(_tiempo_restante, 0) % 60
	_label_tiempo.text = "%d:%02d" % [minutos, segundos]
