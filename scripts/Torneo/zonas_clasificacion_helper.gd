class_name ZonasClasificacionHelper
extends RefCounted
## Calcula qué equipos están en zona de Clasificación Directa o Repechaje.


## Devuelve {"directos": Array[String], "repechaje": Array[String]}.
static func obtener_zonas(fase: FaseTorneo) -> Dictionary:
	var directos: Array[String] = []
	var repechaje: Array[String] = []

	match fase.tipo:
		TipoFormato.ROUND_ROBIN:
			_calcular_zonas_round_robin(fase, directos, repechaje)
		TipoFormato.GRUPOS:
			_calcular_zonas_grupos(fase, directos, repechaje)

	return {
		"directos": directos,
		"repechaje": repechaje,
	}


static func _agregar_unico(destino: Array[String], equipo: String) -> void:
	if not destino.has(equipo):
		destino.append(equipo)


static func _calcular_zonas_round_robin(fase: FaseTorneo, directos: Array[String], repechaje: Array[String]) -> void:
	if fase.zona_directa_cantidad <= 0:
		return

	var tabla_ordenada: Array[String] = EstadisticasHelper.ordenar_tabla(fase.tabla_posiciones)
	var total: int = tabla_ordenada.size()

	var fin_directos: int = mini(fase.zona_directa_cantidad, total)
	for i: int in range(fin_directos):
		_agregar_unico(directos, tabla_ordenada[i])

	var fin_repechaje: int = mini(fin_directos + maxi(fase.zona_repechaje_cantidad, 0), total)
	for i: int in range(fin_directos, fin_repechaje):
		_agregar_unico(repechaje, tabla_ordenada[i])


static func _calcular_zonas_grupos(fase: FaseTorneo, directos: Array[String], repechaje: Array[String]) -> void:
	if fase.comparar_grupos_con_tabla_ajustada:
		# Caso UEFA: 12 líderes directos + 12 segundos y 4 mejores terceros (tabla ajustada a 6 partidos).
		var generador := GeneradorGrupos.new()
		var resultado: Dictionary = generador.obtener_clasificados_con_tabla_ajustada(fase)
		var lideres_uefa: Variant = resultado["directos"]
		var playoff_uefa: Variant = resultado["playoff"]

		if lideres_uefa is Array:
			for equipo: Variant in lideres_uefa:
				_agregar_unico(directos, str(equipo))
		if playoff_uefa is Array:
			for equipo: Variant in playoff_uefa:
				_agregar_unico(repechaje, str(equipo))
	elif fase.divide_clasificados:
		# Caso CAF / CONCACAF R3: comparación cruzada entre grupos.
		var generador := GeneradorGrupos.new()
		var resultado: Dictionary = generador.obtener_clasificados_con_repechaje(fase, fase.cantidad_clasificados_extra)
		var lideres: Variant = resultado["directos"]
		var mejores_segundos: Variant = resultado["mejores_segundos"]

		if lideres is Array:
			for equipo: Variant in lideres:
				_agregar_unico(directos, str(equipo))
		if mejores_segundos is Array:
			for equipo: Variant in mejores_segundos:
				_agregar_unico(repechaje, str(equipo))
	elif fase.repechaje_por_grupo > 0:
		# Caso Asia: reparto interno, sin comparar entre grupos.
		var generador := GeneradorGrupos.new()
		var resultado: Dictionary = generador.obtener_clasificados_por_grupo(fase)
		var directos_calc: Variant = resultado["directos"]
		var repechaje_calc: Variant = resultado["repechaje"]

		if directos_calc is Array:
			for equipo: Variant in directos_calc:
				_agregar_unico(directos, str(equipo))
		if repechaje_calc is Array:
			for equipo: Variant in repechaje_calc:
				_agregar_unico(repechaje, str(equipo))
	else:
		# Caso simple (CONCACAF R2, OFC R2).
		for grupo: GrupoTorneo in fase.grupos:
			var tabla_ordenada: Array[String] = EstadisticasHelper.ordenar_tabla(grupo.tabla_posiciones)
			var limite: int = mini(fase.clasifican_por_grupo, tabla_ordenada.size())
			for i: int in range(limite):
				_agregar_unico(directos, tabla_ordenada[i])
