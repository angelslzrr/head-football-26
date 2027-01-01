class_name RenderizadorFactory
extends RefCounted
## Fábrica polimórfica que devuelve el renderizador correspondiente al TipoFormato.


static func obtener_renderizador(tipo: int) -> RenderizadorFase:
	match tipo:
		TipoFormato.ROUND_ROBIN:
			return RenderizadorRoundRobin.new()
		TipoFormato.GRUPOS:
			return RenderizadorGrupos.new()
		TipoFormato.ELIMINACION:
			return RenderizadorEliminacion.new()
		_:
			push_error("Tipo de formato sin renderizador: %d" % tipo)
			return null
