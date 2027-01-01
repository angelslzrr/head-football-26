class_name GeneradorFormato
extends RefCounted
## Clase base polimórfica (equivalente a IGeneradorFormato) para formatos de fase.


func generar_estructura(_fase: FaseTorneo, _equipos: Array[String]) -> void:
	push_error("GeneradorFormato.generar_estructura() debe sobrescribirse.")


func procesar_resultado(
	_fase: FaseTorneo,
	_equipo_local: String,
	_equipo_visitante: String,
	_goles_local: int,
	_goles_visitante: int
) -> void:
	push_error("GeneradorFormato.procesar_resultado() debe sobrescribirse.")


func fase_completa(_fase: FaseTorneo) -> bool:
	push_error("GeneradorFormato.fase_completa() debe sobrescribirse.")
	return false


func obtener_clasificados(_fase: FaseTorneo) -> Array[String]:
	push_error("GeneradorFormato.obtener_clasificados() debe sobrescribirse.")
	return []
