class_name Pelota
extends RigidBody2D
## Control de integración de fuerzas para la entidad RigidBody2D del balón.
## Impide fallos cinemáticos limitando la velocidad máxima ante impulsos extremos.

@export var umbral_velocidad: float = 200.0
@export var velocidad_maxima: float = 1400.0

var _sonido_rebote: AudioStreamPlayer2D


func _ready() -> void:
	_sonido_rebote = get_node_or_null("SonidoRebote") as AudioStreamPlayer2D


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if state.linear_velocity.length() > velocidad_maxima:
		state.linear_velocity = state.linear_velocity.normalized() * velocidad_maxima


func _on_body_entered(_body: Node) -> void:
	if _sonido_rebote != null and linear_velocity.length() > umbral_velocidad:
		# Variación dinámica del tono para dar naturalidad en choques sucesivos.
		_sonido_rebote.pitch_scale = randf_range(0.9, 1.1)
		_sonido_rebote.stop()
		_sonido_rebote.play()
