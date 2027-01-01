class_name Cancha
extends Node2D
## Controlador principal de la escena de juego 2D.
## Orquesta el ciclo de vida del partido, la inyección de equipos, pausas de gol
## y reposición física segura mediante PhysicsServer2D.

@export var pelota: RigidBody2D
@export var posicion_inicial_pelota: Vector2 = Vector2(640.0, 300.0)

@export var jugador_1: CharacterBody2D
@export var posicion_inicial_jugador_1: Vector2 = Vector2(946.0, 618.0)

@export var rival: CharacterBody2D
@export var posicion_inicial_rival: Vector2 = Vector2(334.0, 618.0)

var _gol_en_proceso: bool = false

var _silbato_inicio: AudioStreamPlayer
var _grito_gol: AudioStreamPlayer


func _ready() -> void:
	var musica_global := get_node_or_null("/root/MusicaGlobal") as AudioStreamPlayer
	if musica_global != null:
		musica_global.stop()

	GameManager.reiniciar_partido()

	_silbato_inicio = get_node_or_null("SilbatoInicio") as AudioStreamPlayer
	_grito_gol = get_node_or_null("GritoGol") as AudioStreamPlayer

	if PuenteTorneo.partido_de_torneo:
		_configurar_equipos_de_torneo()

	GameManager.juego_pausado = true
	if _silbato_inicio != null:
		_silbato_inicio.play()

	var tree: SceneTree = get_tree()
	if tree == null:
		return

	await tree.create_timer(0.1).timeout

	if not is_instance_valid(self) or not is_inside_tree():
		return

	if not GameManager.partido_terminado:
		GameManager.juego_pausado = false


func _configurar_equipos_de_torneo() -> void:
	var equipo_jugador: TeamData = RepositorioEquipos.buscar_equipo(PuenteTorneo.equipo_jugador)
	var equipo_rival: TeamData = RepositorioEquipos.buscar_equipo(PuenteTorneo.equipo_rival)

	if jugador_1 is Futbolista:
		(jugador_1 as Futbolista).aplicar_equipo(equipo_jugador)

	if rival is Futbolista:
		(rival as Futbolista).aplicar_equipo(equipo_rival)

	if rival is FutbolistaIA and equipo_rival != null:
		(rival as FutbolistaIA).aplicar_dificultad(equipo_rival.star_rating)


func _on_porteria_izquierda_body_entered(body: Node2D) -> void:
	if body is RigidBody2D and not _gol_en_proceso and not GameManager.partido_terminado:
		_procesar_gol(2)


func _on_porteria_derecha_body_entered(body: Node2D) -> void:
	if body is RigidBody2D and not _gol_en_proceso and not GameManager.partido_terminado:
		_procesar_gol(1)


func _procesar_gol(equipo: int) -> void:
	_gol_en_proceso = true

	if _grito_gol != null and is_instance_valid(_grito_gol):
		_grito_gol.volume_db = -7.0
		_grito_gol.play()

		var tween: Tween = create_tween()
		tween.tween_property(_grito_gol, "volume_db", -30.0, 2.0)

	GameManager.anotar_gol(equipo)
	GameManager.juego_pausado = true

	var tree: SceneTree = get_tree()
	if tree == null:
		_gol_en_proceso = false
		return

	await tree.create_timer(1.5).timeout

	if not is_instance_valid(self) or not is_inside_tree():
		return

	if pelota != null and is_instance_valid(pelota):
		var nueva_posicion := Transform2D(0.0, posicion_inicial_pelota)
		PhysicsServer2D.body_set_state(pelota.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, nueva_posicion)
		PhysicsServer2D.body_set_state(pelota.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
		PhysicsServer2D.body_set_state(pelota.get_rid(), PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY, 0.0)

	if jugador_1 != null and is_instance_valid(jugador_1):
		jugador_1.global_position = posicion_inicial_jugador_1
		jugador_1.velocity = Vector2.ZERO

	if rival != null and is_instance_valid(rival):
		rival.global_position = posicion_inicial_rival
		rival.velocity = Vector2.ZERO

	if _grito_gol != null and is_instance_valid(_grito_gol):
		_grito_gol.stop()

	if not GameManager.partido_terminado:
		if _silbato_inicio != null and is_instance_valid(_silbato_inicio):
			_silbato_inicio.play()

		var tree_reanudar: SceneTree = get_tree()
		if tree_reanudar != null:
			await tree_reanudar.create_timer(0.1).timeout

		if not is_instance_valid(self) or not is_inside_tree():
			return

		if not GameManager.partido_terminado:
			GameManager.juego_pausado = false

	_gol_en_proceso = false
