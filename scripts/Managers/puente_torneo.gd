extends Node
## Singleton global (Autoload). Conecta TournamentHub con la escena de cancha en memoria.

var partido_de_torneo: bool = false

var equipo_jugador: String = ""
var equipo_rival: String = ""

var jugador_es_local: bool = true
var es_fase_eliminacion: bool = false

var es_partido_de_vuelta: bool = false
var goles_global_previos: int = 0       # Goles del JUGADOR en la ida
var goles_global_previos_rival: int = 0 # Goles del RIVAL en la ida

var goles_jugador: int = 0
var goles_rival: int = 0


func iniciar_partido_de_torneo(
	p_equipo_jugador: String,
	p_equipo_rival: String,
	p_jugador_es_local: bool,
	p_es_fase_eliminacion: bool,
	p_es_partido_de_vuelta: bool = false,
	p_goles_global_previos_jugador: int = 0,
	p_goles_global_previos_rival: int = 0
) -> void:
	partido_de_torneo = true
	equipo_jugador = p_equipo_jugador
	equipo_rival = p_equipo_rival
	jugador_es_local = p_jugador_es_local
	es_fase_eliminacion = p_es_fase_eliminacion
	es_partido_de_vuelta = p_es_partido_de_vuelta
	goles_global_previos = p_goles_global_previos_jugador
	goles_global_previos_rival = p_goles_global_previos_rival


func guardar_resultado(p_goles_jugador: int, p_goles_rival: int) -> void:
	goles_jugador = p_goles_jugador
	goles_rival = p_goles_rival


func finalizar_partido_de_torneo() -> void:
	partido_de_torneo = false
	equipo_jugador = ""
	equipo_rival = ""
	es_fase_eliminacion = false
	es_partido_de_vuelta = false
	goles_global_previos = 0
	goles_global_previos_rival = 0
