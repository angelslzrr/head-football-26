extends Node
## Singleton global (Autoload). Gestiona el estado de sesión del partido actual.
## Desacopla la lógica de marcadores de la escena de Cancha, permitiendo que nodos UI (Hud)
## reaccionen al estado subyacente mediante señales.

signal gol_anotado(equipo: int)

var goles_equipo_1: int = 0
var goles_equipo_2: int = 0

var juego_pausado: bool = false
var partido_terminado: bool = false


func anotar_gol(equipo: int) -> void:
	if equipo == 1:
		goles_equipo_1 += 1
	else:
		goles_equipo_2 += 1

	gol_anotado.emit(equipo)
	print("¡Gooooool! Equipo %d — Marcador: %d - %d" % [equipo, goles_equipo_1, goles_equipo_2])


## Inicializador fundamental al transitar entre escenas de torneos. Evita contaminación de estado.
func reiniciar_partido() -> void:
	goles_equipo_1 = 0
	goles_equipo_2 = 0
	partido_terminado = false
