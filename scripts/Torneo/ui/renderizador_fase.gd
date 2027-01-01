class_name RenderizadorFase
extends RefCounted
## Clase base polimórfica (equivalente a IRenderizadorFase) para dibujar fases de torneo.


func oculta_panel_detalle_equipo() -> bool:
	return false


func dibujar_posiciones(
	_contenedor_posiciones: Control,
	_fase: FaseTorneo,
	_nombre_equipo_jugador: String
) -> void:
	push_error("RenderizadorFase.dibujar_posiciones() debe sobrescribirse.")


func dibujar_fixture(
	_contenedor_fixture: Control,
	_fase: FaseTorneo,
	_nombre_equipo_jugador: String
) -> void:
	push_error("RenderizadorFase.dibujar_fixture() debe sobrescribirse.")
