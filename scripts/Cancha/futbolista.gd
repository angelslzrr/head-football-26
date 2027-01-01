class_name Futbolista
extends CharacterBody2D
## Clase base para las entidades físicas de los jugadores (CharacterBody2D).
## Implementa movimiento, salto, patada por rotación de Area2D y colisiones con el balón.

@export var velocidad: float = 250.0
@export var fuerza_salto: float = 450.0
@export var gravedad: float = 950.0

@export var fuerza_patada: float = 600.0
@export var angulo_maximo: float = 90.0
@export var velocidad_subida: float = 600.0
@export var velocidad_bajada: float = 450.0

@export var sensibilidad_vertical_patada: float = 1.8
@export var elevacion_minima: float = 0.2

@export var impulso_maximo_colision: float = 900.0

@export var direccion_jugador: float = -1.0

@export var textura_cabeza: Texture2D
@export var textura_camiseta: Texture2D
@export var textura_chimpun: Texture2D

var _chimpun: Area2D
var _ya_golpeo_esta_patada: bool = false


func _ready() -> void:
	_chimpun = get_node_or_null("Chimpun") as Area2D
	_aplicar_texturas(textura_cabeza, textura_camiseta, textura_chimpun)
	safe_margin = 0.5


## Interfaz pública para aplicar los assets dinámicos de un TeamData.
func aplicar_equipo(equipo: TeamData) -> void:
	if equipo == null:
		return

	_aplicar_texturas(equipo.cabeza_texture, equipo.camiseta_texture, equipo.chimpun_texture)


func _aplicar_texturas(cabeza: Texture2D, camiseta: Texture2D, chimpun: Texture2D) -> void:
	if cabeza != null:
		var sprite_cabeza := get_node_or_null("CabezaSprite") as Sprite2D
		if sprite_cabeza != null:
			sprite_cabeza.texture = cabeza

	if camiseta != null:
		var sprite_camiseta := get_node_or_null("CamisetaSprite") as Sprite2D
		if sprite_camiseta != null:
			sprite_camiseta.texture = camiseta

	if chimpun != null:
		var sprite_chimpun := get_node_or_null("Chimpun/ChimpunSprite") as Sprite2D
		if sprite_chimpun != null:
			sprite_chimpun.texture = chimpun


func _physics_process(delta: float) -> void:
	var vel: Vector2 = velocity

	if not is_on_floor():
		vel.y += gravedad * delta

	# Detiene el movimiento horizontal de inmediato si el estado global indica pausa o fin.
	if GameManager != null and (GameManager.juego_pausado or GameManager.partido_terminado):
		vel.x = 0.0
		velocity = vel
		move_and_slide()

		if _chimpun != null and _chimpun.rotation_degrees > 0.0:
			_chimpun.rotation_degrees = maxf(_chimpun.rotation_degrees - velocidad_bajada * delta, 0.0)
		return

	if is_on_floor() and _obtener_saltar():
		vel.y = -fuerza_salto

	# Limita la velocidad de rebote vertical hacia arriba.
	if vel.y < -fuerza_salto * 1.2:
		vel.y = -fuerza_salto * 1.2

	var direccion: float = _obtener_direccion()
	vel.x = direccion * velocidad

	var velocidad_antes_de_chocar: Vector2 = vel
	velocity = vel

	move_and_slide()

	if velocity.y < -fuerza_salto * 1.3:
		velocity = Vector2(velocity.x, -fuerza_salto * 1.3)

	# Resolución personalizada de colisiones contra el balón (RigidBody2D).
	for i: int in range(get_slide_collision_count()):
		var colision: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = colision.get_collider()

		if collider is RigidBody2D:
			var pelota_body := collider as RigidBody2D
			var normal: Vector2 = colision.get_normal()
			var aterrizaje_sobre_pelota: bool = normal.y < -0.7 and velocidad_antes_de_chocar.y >= 0.0

			if aterrizaje_sobre_pelota:
				var v_corregida: Vector2 = velocity
				if v_corregida.y < 0.0:
					v_corregida.y = 0.0
				velocity = v_corregida
			else:
				if normal.y > -0.5:
					velocity = velocidad_antes_de_chocar

				var direccion_impacto: Vector2 = -normal
				var fuerza_impacto: float = minf(
					maxf(velocidad_antes_de_chocar.length() * 0.8, 150.0),
					impulso_maximo_colision
				)
				pelota_body.apply_central_impulse(direccion_impacto * fuerza_impacto)

	_procesar_movimiento_pie(delta)


func _procesar_movimiento_pie(delta: float) -> void:
	if _chimpun == null:
		return

	var angulo_actual: float = _chimpun.rotation_degrees

	if _obtener_patear():
		if angulo_actual < angulo_maximo:
			_chimpun.rotation_degrees = minf(angulo_actual + velocidad_subida * delta, angulo_maximo)
		_revisar_impacto_patada()
	else:
		if angulo_actual > 0.0:
			_chimpun.rotation_degrees = maxf(angulo_actual - velocidad_bajada * delta, 0.0)
		else:
			_ya_golpeo_esta_patada = false


func _revisar_impacto_patada() -> void:
	if _chimpun == null:
		return

	for body: Node2D in _chimpun.get_overlapping_bodies():
		if body is RigidBody2D:
			var pelota_body := body as RigidBody2D
			var offset_impacto: Vector2 = pelota_body.global_position - _chimpun.global_position

			offset_impacto.y *= sensibilidad_vertical_patada
			var direccion_impacto: Vector2 = offset_impacto.normalized()

			if direccion_impacto.y > -elevacion_minima:
				direccion_impacto.y = -elevacion_minima
				direccion_impacto = direccion_impacto.normalized()

			if not _ya_golpeo_esta_patada:
				pelota_body.linear_velocity = pelota_body.linear_velocity * 0.3
				var impulso_del_jugador: Vector2 = velocity * 0.6
				var impulso_total: Vector2 = (direccion_impacto * fuerza_patada) + impulso_del_jugador

				if impulso_total.length() > impulso_maximo_colision:
					impulso_total = impulso_total.normalized() * impulso_maximo_colision

				pelota_body.apply_central_impulse(impulso_total)
				_ya_golpeo_esta_patada = true
			else:
				pelota_body.apply_central_impulse(direccion_impacto * 15.0)
			break


# Métodos virtuales que permiten a las clases hijas (IA) inyectar sus decisiones.
func _obtener_direccion() -> float:
	return Input.get_axis("mover_izquierda", "mover_derecha")


func _obtener_saltar() -> bool:
	return Input.is_action_just_pressed("saltar")


func _obtener_patear() -> bool:
	return Input.is_action_pressed("patear")
