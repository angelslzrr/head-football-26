class_name FaseTorneo
extends RefCounted
## Representa UNA fase dentro de un torneo. Combina configuración de reglas
## con el estado en tiempo real de esa fase.

var nombre: String = ""
var tipo: int = TipoFormato.ROUND_ROBIN
var completada: bool = false

# --- Parámetros de reglas ---
var clasifican_por_grupo: int = 2
var equipos_por_grupo: int = 4
var sorteo_aleatorio: bool = true
var ronda_unica: bool = false
var ida_y_vuelta: bool = false
var llaves_ida_y_vuelta: bool = false
var divide_clasificados: bool = false
var cantidad_clasificados_extra: int = 0

## Solo aplica a fases tipo RoundRobin (como CONMEBOL).
## Cuántos puestos de la tabla general son verdes (directo) y cuántos azules (repechaje).
var zona_directa_cantidad: int = 0
var zona_repechaje_cantidad: int = 0

## Solo aplica a fases tipo Eliminacion (ej: Ronda 2 de África).
## Si es true, el que gana la final de esa llave se pinta de azul (repechaje) en vez de verde.
var ganador_es_repechaje: bool = false
## Si es true, el perdedor de la ronda final se pinta de azul (repechaje).
var perdedor_es_repechaje: bool = false

## Equipos que entran directamente a esta fase.
var equipos_directos: Array[String] = []

## Cuántos equipos totales participan inicialmente (0 = todos).
var equipos_participantes_iniciales: int = 0

## Cuántos de los clasificados avanzan (-1 = todos).
var clasifican_a_siguiente_fase: int = -1

## Solo aplica a fases tipo Grupos donde el reparto es interno a cada grupo (ej: Asia Ronda 3).
var repechaje_por_grupo: int = 0

## Si es > 0, fija el número exacto de grupos (ej: UEFA Fase 1 = 12 grupos: 6 de 4 y 6 de 5).
var numero_grupos_fijo: int = 0

## Si es true, compara grupos de tamaño desigual descartando resultados contra el último puesto.
var comparar_grupos_con_tabla_ajustada: bool = false

## Si es true, divide los equipos en Bombo 1 (local) y Bombo 2 (visitante) y mezcla ambos por separado.
var sorteo_por_bombos: bool = false

## Cantidad de llaves independientes que definen el fin de una fase de eliminación (ej: UEFA Play-offs = 4).
var cantidad_llaves_finales: int = 1

# --- Estado: RoundRobin ---
var jornada_actual: int = 1
var calendario: Array[PartidoFixture] = []
var tabla_posiciones: Array[EstadisticasEquipoGuardado] = []

# --- Estado: Grupos ---
var grupos: Array[GrupoTorneo] = []

# --- Estado: Eliminación ---
var llaves: Array[LlaveEliminacion] = []


func to_dict() -> Dictionary:
	var calendario_arr: Array = []
	for partido: PartidoFixture in calendario:
		if partido != null:
			calendario_arr.append(partido.to_dict())

	var tabla_arr: Array = []
	for stats: EstadisticasEquipoGuardado in tabla_posiciones:
		if stats != null:
			tabla_arr.append(stats.to_dict())

	var grupos_arr: Array = []
	for grupo: GrupoTorneo in grupos:
		if grupo != null:
			grupos_arr.append(grupo.to_dict())

	var llaves_arr: Array = []
	for llave: LlaveEliminacion in llaves:
		if llave != null:
			llaves_arr.append(llave.to_dict())

	return {
		"Nombre": nombre,
		"Tipo": tipo,
		"Completada": completada,
		"ClasificanPorGrupo": clasifican_por_grupo,
		"EquiposPorGrupo": equipos_por_grupo,
		"SorteoAleatorio": sorteo_aleatorio,
		"RondaUnica": ronda_unica,
		"IdaYVuelta": ida_y_vuelta,
		"LlavesIdaYVuelta": llaves_ida_y_vuelta,
		"DivideClasificados": divide_clasificados,
		"CantidadClasificadosExtra": cantidad_clasificados_extra,
		"ZonaDirectaCantidad": zona_directa_cantidad,
		"ZonaRepechajeCantidad": zona_repechaje_cantidad,
		"GanadorEsRepechaje": ganador_es_repechaje,
		"PerdedorEsRepechaje": perdedor_es_repechaje,
		"EquiposDirectos": equipos_directos.duplicate(),
		"EquiposParticipantesIniciales": equipos_participantes_iniciales,
		"ClasificanASiguienteFase": clasifican_a_siguiente_fase,
		"RepechajePorGrupo": repechaje_por_grupo,
		"NumeroGruposFijo": numero_grupos_fijo,
		"CompararGruposConTablaAjustada": comparar_grupos_con_tabla_ajustada,
		"SorteoPorBombos": sorteo_por_bombos,
		"CantidadLlavesFinales": cantidad_llaves_finales,
		"JornadaActual": jornada_actual,
		"Calendario": calendario_arr,
		"TablaPosiciones": tabla_arr,
		"Grupos": grupos_arr,
		"Llaves": llaves_arr,
	}


static func from_dict(data: Dictionary) -> FaseTorneo:
	var fase := FaseTorneo.new()
	var nombre_raw: Variant = data.get("Nombre", "")
	var tipo_raw: Variant = data.get("Tipo", TipoFormato.ROUND_ROBIN)
	var completada_raw: Variant = data.get("Completada", false)
	var clasif_grupo_raw: Variant = data.get("ClasificanPorGrupo", 2)
	var eq_grupo_raw: Variant = data.get("EquiposPorGrupo", 4)
	var sorteo_raw: Variant = data.get("SorteoAleatorio", true)
	var ronda_unica_raw: Variant = data.get("RondaUnica", false)
	var ida_vuelta_raw: Variant = data.get("IdaYVuelta", false)
	var llaves_iv_raw: Variant = data.get("LlavesIdaYVuelta", false)
	var divide_raw: Variant = data.get("DivideClasificados", false)
	var extra_raw: Variant = data.get("CantidadClasificadosExtra", 0)
	var zona_dir_raw: Variant = data.get("ZonaDirectaCantidad", 0)
	var zona_rep_raw: Variant = data.get("ZonaRepechajeCantidad", 0)
	var gan_rep_raw: Variant = data.get("GanadorEsRepechaje", false)
	var per_rep_raw: Variant = data.get("PerdedorEsRepechaje", false)
	var eq_ini_raw: Variant = data.get("EquiposParticipantesIniciales", 0)
	var clasif_sig_raw: Variant = data.get("ClasificanASiguienteFase", -1)
	var rep_grupo_raw: Variant = data.get("RepechajePorGrupo", 0)
	var num_grupos_fijo_raw: Variant = data.get("NumeroGruposFijo", 0)
	var comp_ajustada_raw: Variant = data.get("CompararGruposConTablaAjustada", false)
	var sorteo_bombos_raw: Variant = data.get("SorteoPorBombos", false)
	var cant_llaves_finales_raw: Variant = data.get("CantidadLlavesFinales", 1)
	var jornada_raw: Variant = data.get("JornadaActual", 1)

	fase.nombre = str(nombre_raw) if nombre_raw != null else ""
	fase.tipo = int(tipo_raw) if (tipo_raw is int or tipo_raw is float) else TipoFormato.ROUND_ROBIN
	fase.completada = bool(completada_raw) if completada_raw != null else false
	fase.clasifican_por_grupo = int(clasif_grupo_raw) if (clasif_grupo_raw is int or clasif_grupo_raw is float) else 2
	fase.equipos_por_grupo = int(eq_grupo_raw) if (eq_grupo_raw is int or eq_grupo_raw is float) else 4
	fase.sorteo_aleatorio = bool(sorteo_raw) if sorteo_raw != null else true
	fase.ronda_unica = bool(ronda_unica_raw) if ronda_unica_raw != null else false
	fase.ida_y_vuelta = bool(ida_vuelta_raw) if ida_vuelta_raw != null else false
	fase.llaves_ida_y_vuelta = bool(llaves_iv_raw) if llaves_iv_raw != null else false
	fase.divide_clasificados = bool(divide_raw) if divide_raw != null else false
	fase.cantidad_clasificados_extra = int(extra_raw) if (extra_raw is int or extra_raw is float) else 0
	fase.zona_directa_cantidad = int(zona_dir_raw) if (zona_dir_raw is int or zona_dir_raw is float) else 0
	fase.zona_repechaje_cantidad = int(zona_rep_raw) if (zona_rep_raw is int or zona_rep_raw is float) else 0
	fase.ganador_es_repechaje = bool(gan_rep_raw) if gan_rep_raw != null else false
	fase.perdedor_es_repechaje = bool(per_rep_raw) if per_rep_raw != null else false
	fase.equipos_participantes_iniciales = int(eq_ini_raw) if (eq_ini_raw is int or eq_ini_raw is float) else 0
	fase.clasifican_a_siguiente_fase = int(clasif_sig_raw) if (clasif_sig_raw is int or clasif_sig_raw is float) else -1
	fase.repechaje_por_grupo = int(rep_grupo_raw) if (rep_grupo_raw is int or rep_grupo_raw is float) else 0
	fase.numero_grupos_fijo = int(num_grupos_fijo_raw) if (num_grupos_fijo_raw is int or num_grupos_fijo_raw is float) else 0
	fase.comparar_grupos_con_tabla_ajustada = bool(comp_ajustada_raw) if comp_ajustada_raw != null else false
	fase.sorteo_por_bombos = bool(sorteo_bombos_raw) if sorteo_bombos_raw != null else false
	fase.cantidad_llaves_finales = int(cant_llaves_finales_raw) if (cant_llaves_finales_raw is int or cant_llaves_finales_raw is float) else 1
	fase.jornada_actual = int(jornada_raw) if (jornada_raw is int or jornada_raw is float) else 1

	var directos_raw: Variant = data.get("EquiposDirectos", [])
	if directos_raw is Array:
		for item: Variant in directos_raw:
			if item != null:
				fase.equipos_directos.append(str(item))

	var calendario_raw: Variant = data.get("Calendario", [])
	if calendario_raw is Array:
		for item: Variant in calendario_raw:
			if item is Dictionary:
				fase.calendario.append(PartidoFixture.from_dict(item))

	var tabla_raw: Variant = data.get("TablaPosiciones", [])
	if tabla_raw is Array:
		for item: Variant in tabla_raw:
			if item is Dictionary:
				fase.tabla_posiciones.append(EstadisticasEquipoGuardado.from_dict(item))

	var grupos_raw: Variant = data.get("Grupos", [])
	if grupos_raw is Array:
		for item: Variant in grupos_raw:
			if item is Dictionary:
				fase.grupos.append(GrupoTorneo.from_dict(item))

	var llaves_raw: Variant = data.get("Llaves", [])
	if llaves_raw is Array:
		for item: Variant in llaves_raw:
			if item is Dictionary:
				fase.llaves.append(LlaveEliminacion.from_dict(item))

	return fase
