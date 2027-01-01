class_name FutbolistaIA
extends Futbolista
## Controlador automatizado de IA que hereda la estructura física de Futbolista.
## Intercepta los métodos virtuales de input con una máquina de estados reactiva
## y fallos probabilísticos escalados al star_rating del equipo.

enum EstadoIA {
	PERSEGUIR,
	SALTAR,
	PATEAR,
	DEFENDER,
}

const POSICION_ARCO_PROPIO := 70.0

@export var distancia_patada: float = 60.0
@export var distancia_salto_x: float = 120.0
@export var umbral_salto_y: float = 10.0

@export var zona_muerta_x: float = 15.0

@export var limite_avance_suelo: float = 1000.0
@export var nivel_suelo_pelota: float = 685.0
@export var altura_aire_minima: float = 40.0

@export var reaccion_equipo_fuerte: float = 0.03
@export var reaccion_equipo_debil: float = 0.35

@export var error_prediccion_equipo_fuerte: float = 0.0
@export var error_prediccion_equipo_debil: float = 70.0

@export var probabilidad_fallo_equipo_fuerte: float = 0.02
@export var probabilidad_fallo_equipo_debil: float = 0.35
@export var duracion_compromiso_patada: float = 0.2

var star_rating: float = 3.0

var _bloqueo_patada_restante: float = 0.0
var _estado_actual: EstadoIA = EstadoIA.PERSEGUIR

var _pelota: RigidBody2D
var _timer_reaccion: Timer

var _direccion_decidida: float = 0.0
var _saltar_decidido: bool = false
var _patear_decidido: bool = false


func _ready() -> void:
	super._ready()

	_pelota = get_tree().get_first_node_in_group("pelota") as RigidBody2D

	_timer_reaccion = Timer.new()
	_timer_reaccion.wait_time = lerpf(reaccion_equipo_debil, reaccion_equipo_fuerte, _normalizar_estrellas())
	_timer_reaccion.autostart = true
	_timer_reaccion.timeout.connect(_decidir_comportamiento)
	add_child(_timer_reaccion)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)

	if _bloqueo_patada_restante > 0.0:
		_bloqueo_patada_restante -= delta


func aplicar_dificultad(p_star_rating: float) -> void:
	star_rating = p_star_rating

	if _timer_reaccion != null:
		_timer_reaccion.wait_time = lerpf(reaccion_equipo_debil, reaccion_equipo_fuerte, _normalizar_estrellas())


func _normalizar_estrellas() -> float:
	return clampf((star_rating - 0.5) / 4.5, 0.0, 1.0)


## Ecuación cinemática parabólica para predecir la posición futura de la pelota.
func _predecir_posicion_pelota() -> Vector2:
	var horizonte: float = lerpf(0.15, 0.45, _normalizar_estrellas())

	var gravedad_vec_raw: Variant = ProjectSettings.get_setting("physics/2d/default_gravity_vector")
	var gravedad_mag_raw: Variant = ProjectSettings.get_setting("physics/2d/default_gravity")
	var gravedad_mundo: Vector2 = (gravedad_vec_raw as Vector2) * float(gravedad_mag_raw)

	var posicion_futura: Vector2 = _pelota.global_position \
		+ (_pelota.linear_velocity * horizonte) \
		+ (0.5 * gravedad_mundo * horizonte * horizonte)

	var margen_error: float = lerpf(error_prediccion_equipo_debil, error_prediccion_equipo_fuerte, _normalizar_estrellas())
	posicion_futura.x += randf_range(-margen_error, margen_error)

	return posicion_futura


func _decidir_comportamiento() -> void:
	if _pelota == null or not is_instance_valid(_pelota):
		return

	var distancia_pelota_al_arco: float = absf(_pelota.global_position.x - POSICION_ARCO_PROPIO)
	var distancia_ia_al_arco: float = absf(global_position.x - POSICION_ARCO_PROPIO)

	if distancia_pelota_al_arco < distancia_ia_al_arco:
		_aplicar_panico(distancia_pelota_al_arco)
		return

	# El rival IA siempre juega en la izquierda, cuyo marcador es goles_equipo_1.
	var esta_ganando: bool = false
	if GameManager != null:
		esta_ganando = GameManager.goles_equipo_1 > GameManager.goles_equipo_2

	var posicion_predicha: Vector2 = _predecir_posicion_pelota()
	var hacia_pelota: Vector2 = posicion_predicha - global_position
	var distancia_x: float = absf(hacia_pelota.x)
	var pelota_adelante: bool = signf(hacia_pelota.x) == signf(direccion_jugador)
	var pelota_baja: bool = hacia_pelota.y > -30.0

	var direccion_deseada: float = 0.0
	var estado_deseado: EstadoIA = EstadoIA.PERSEGUIR

	if esta_ganando and _pelota.global_position.x > 620.0:
		var posicion_defensiva_base: float = 120.0
		var distancia_al_punto: float = posicion_defensiva_base - global_position.x

		direccion_deseada = signf(distancia_al_punto) if absf(distancia_al_punto) > 20.0 else 0.0
		estado_deseado = EstadoIA.PERSEGUIR
	else:
		if not pelota_adelante and distancia_x > 30.0:
			direccion_deseada = -1.0

			if distancia_x < 80.0 and not pelota_baja:
				estado_deseado = EstadoIA.SALTAR
		else:
			direccion_deseada = 0.0 if distancia_x < zona_muerta_x else signf(hacia_pelota.x)

		if estado_deseado != EstadoIA.SALTAR:
			if distancia_x < _obtener_alcance_patada_efectivo() and pelota_adelante and pelota_baja:
				estado_deseado = EstadoIA.PATEAR
			elif distancia_x < distancia_salto_x and hacia_pelota.y < -umbral_salto_y:
				estado_deseado = EstadoIA.SALTAR

	# Zonificación: evita congelamiento cuando la pelota se va muy lejos al ataque rival.
	if _pelota.global_position.x > limite_avance_suelo:
		var posicion_espera: float = limite_avance_suelo - 150.0

		if global_position.x > posicion_espera:
			direccion_deseada = -1.0
		elif global_position.x < posicion_espera - 30.0:
			direccion_deseada = 1.0
		else:
			direccion_deseada = 0.0
	elif global_position.x >= limite_avance_suelo and direccion_deseada > 0.0:
		direccion_deseada = -1.0

	_aplicar_decision(direccion_deseada, estado_deseado)


func _aplicar_panico(distancia_pelota_al_arco: float) -> void:
	var direccion_deseada: float = signf(POSICION_ARCO_PROPIO - global_position.x)
	var estado_deseado: EstadoIA = EstadoIA.DEFENDER

	var pelota_alta: bool = (nivel_suelo_pelota - _pelota.global_position.y) > altura_aire_minima

	# Evita autogoles de barrida obligando a saltar si la pelota pasó rasante.
	if not pelota_alta:
		estado_deseado = EstadoIA.SALTAR
	else:
		var pelota_viaja_hacia_el_arco: bool = signf(_pelota.linear_velocity.x) == signf(POSICION_ARCO_PROPIO - _pelota.global_position.x)
		if pelota_viaja_hacia_el_arco and distancia_pelota_al_arco < distancia_salto_x:
			estado_deseado = EstadoIA.SALTAR

	_aplicar_decision(direccion_deseada, estado_deseado)


func _aplicar_decision(direccion_deseada: float, estado_deseado: EstadoIA) -> void:
	var solicita_patada: bool = estado_deseado == EstadoIA.PATEAR

	if _bloqueo_patada_restante > 0.0:
		_direccion_decidida = direccion_deseada
		_patear_decidido = true
		return

	var decision_de_salto: bool = estado_deseado == EstadoIA.SALTAR

	if decision_de_salto:
		var probabilidad_fallo: float = lerpf(
			probabilidad_fallo_equipo_debil,
			probabilidad_fallo_equipo_fuerte,
			_normalizar_estrellas()
		)
		if randf() < probabilidad_fallo:
			decision_de_salto = false

	_direccion_decidida = direccion_deseada
	_estado_actual = estado_deseado
	_saltar_decidido = decision_de_salto
	_patear_decidido = solicita_patada

	if solicita_patada:
		_bloqueo_patada_restante = duracion_compromiso_patada


func _obtener_alcance_patada_efectivo() -> float:
	return lerpf(distancia_patada * 0.75, distancia_patada * 1.25, _normalizar_estrellas())


# === MÉTODOS SOBRESCRITOS (INYECCIÓN DE IA A LA CLASE BASE) ===
func _obtener_direccion() -> float:
	return _direccion_decidida


func _obtener_saltar() -> bool:
	var resultado: bool = _saltar_decidido
	_saltar_decidido = false
	return resultado


func _obtener_patear() -> bool:
	return _patear_decidido
