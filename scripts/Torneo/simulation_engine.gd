class_name SimulationEngine
extends RefCounted
## Motor de simulación de partidos basado en distribución de Poisson ponderada por estrellas.

const VENTAJA_LOCALIA := 0.15
const PESO_DIFERENCIA_ESTRELLAS := 0.22


## Devuelve Vector2i(goles_local, goles_visitante).
static func simular_partido(estrellas_local: float, estrellas_visitante: float) -> Vector2i:
	var diferencia: float = estrellas_local - estrellas_visitante
	var lambda_local: float = clampf(1.3 + (diferencia * PESO_DIFERENCIA_ESTRELLAS) + VENTAJA_LOCALIA, 0.2, 4.0)
	var lambda_visitante: float = clampf(1.3 - (diferencia * PESO_DIFERENCIA_ESTRELLAS), 0.2, 4.0)

	var goles_local: int = _muestrear_poisson(lambda_local)
	var goles_visitante: int = _muestrear_poisson(lambda_visitante)
	return Vector2i(goles_local, goles_visitante)


## Si el marcador está empatado, desempata por mejor posición en Ranking FIFA.
## Devuelve Vector2i(goles_local, goles_visitante).
static func resolver_empate_si_corresponde(
	equipo_local: String,
	equipo_visitante: String,
	goles_local: int,
	goles_visitante: int
) -> Vector2i:
	if goles_local != goles_visitante:
		return Vector2i(goles_local, goles_visitante)

	var puesto_local: int = RankingFifaProvider.obtener_posicion(equipo_local)
	var puesto_visitante: int = RankingFifaProvider.obtener_posicion(equipo_visitante)

	if puesto_local <= puesto_visitante:
		goles_local += 1
	else:
		goles_visitante += 1

	return Vector2i(goles_local, goles_visitante)


static func _muestrear_poisson(lambda_val: float) -> int:
	var limite: float = exp(-lambda_val)
	var goles: int = -1
	var producto_acumulado: float = 1.0

	while true:
		goles += 1
		producto_acumulado *= randf()
		if producto_acumulado <= limite:
			break

	return goles
