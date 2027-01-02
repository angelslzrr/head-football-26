class_name TournamentState
extends RefCounted
## Objeto raíz del estado del juego. Contiene una lista ordenada de fases,
## cada una autocontenida con su propio tipo.

var nombre_equipo_jugador: String = ""
var region: String = ""
var fecha_guardado: String = ""

var version_guardado: int = 2

var fases: Array[FaseTorneo] = []
var fase_actual_indice: int = 0
var jugador_eliminado: bool = false
var repechaje_mostrado: bool = false

var resto_del_mundo: Array[EliminatoriaRegion] = []
var mundo_simulado: bool = false
var clasificados_directo_al_mundial: Array[String] = []
var jugador_clasifico_directo: bool = false

## Propiedad calculada de conveniencia (excluida explícitamente de to_dict()).
var fase_actual: FaseTorneo:
	get:
		if fase_actual_indice >= 0 and fase_actual_indice < fases.size():
			return fases[fase_actual_indice]
		return null


func agregar_clasificado_directo_unico(nombre_equipo: String) -> void:
	if nombre_equipo.is_empty():
		return
	if not clasificados_directo_al_mundial.has(nombre_equipo):
		clasificados_directo_al_mundial.append(nombre_equipo)


## Consolida sin duplicados los 3 anfitriones al inicio seguidos por los
## clasificados directos de la región del jugador y del resto del mundo.
## Excluido de to_dict().
func obtener_todos_los_clasificados_mundial() -> Array[String]:
	var todos: Array[String] = []

	for anfitrion: String in RepositorioEquipos.obtener_nombres_anfitriones_mundial():
		if not anfitrion.is_empty() and not todos.has(anfitrion):
			todos.append(anfitrion)

	for eq: String in clasificados_directo_al_mundial:
		if not eq.is_empty() and not todos.has(eq):
			todos.append(eq)

	for elim: EliminatoriaRegion in resto_del_mundo:
		if elim == null:
			continue
		for eq: String in elim.clasificados_directo_al_mundial:
			if not eq.is_empty() and not todos.has(eq):
				todos.append(eq)

	return todos


func to_dict() -> Dictionary:
	var fases_arr: Array = []
	for fase: FaseTorneo in fases:
		if fase != null:
			fases_arr.append(fase.to_dict())

	var mundo_arr: Array = []
	for elim: EliminatoriaRegion in resto_del_mundo:
		if elim != null:
			mundo_arr.append(elim.to_dict())

	return {
		"NombreEquipoJugador": nombre_equipo_jugador,
		"Region": region,
		"FechaGuardado": fecha_guardado,
		"VersionGuardado": version_guardado,
		"Fases": fases_arr,
		"FaseActualIndice": fase_actual_indice,
		"JugadorEliminado": jugador_eliminado,
		"RepechajeMostrado": repechaje_mostrado,
		"RestoDelMundo": mundo_arr,
		"MundoSimulado": mundo_simulado,
		"ClasificadosDirectoAlMundial": clasificados_directo_al_mundial.duplicate(),
		"JugadorClasificoDirecto": jugador_clasifico_directo,
	}


static func from_dict(data: Dictionary) -> TournamentState:
	var estado := TournamentState.new()
	var nombre_raw: Variant = data.get("NombreEquipoJugador", "")
	var region_raw: Variant = data.get("Region", "")
	var fecha_raw: Variant = data.get("FechaGuardado", "")
	var version_raw: Variant = data.get("VersionGuardado", 2)
	var indice_raw: Variant = data.get("FaseActualIndice", 0)
	var elim_raw: Variant = data.get("JugadorEliminado", false)
	var rep_raw: Variant = data.get("RepechajeMostrado", false)
	var mundo_sim_raw: Variant = data.get("MundoSimulado", false)
	var clasif_jug_raw: Variant = data.get("JugadorClasificoDirecto", false)

	var region_str: String = str(region_raw) if region_raw != null else ""
	estado.nombre_equipo_jugador = str(nombre_raw) if nombre_raw != null else ""
	estado.region = "Oceanía" if region_str == "Oceania" else region_str
	estado.fecha_guardado = str(fecha_raw) if fecha_raw != null else ""
	estado.version_guardado = int(version_raw) if (version_raw is int or version_raw is float) else 2
	estado.fase_actual_indice = int(indice_raw) if (indice_raw is int or indice_raw is float) else 0
	estado.jugador_eliminado = bool(elim_raw) if elim_raw != null else false
	estado.repechaje_mostrado = bool(rep_raw) if rep_raw != null else false
	estado.mundo_simulado = bool(mundo_sim_raw) if mundo_sim_raw != null else false
	estado.jugador_clasifico_directo = bool(clasif_jug_raw) if clasif_jug_raw != null else false

	var fases_raw: Variant = data.get("Fases", [])
	if fases_raw is Array:
		for item: Variant in fases_raw:
			if item is Dictionary:
				estado.fases.append(FaseTorneo.from_dict(item))

	var mundo_raw: Variant = data.get("RestoDelMundo", [])
	if mundo_raw is Array:
		for item: Variant in mundo_raw:
			if item is Dictionary:
				estado.resto_del_mundo.append(EliminatoriaRegion.from_dict(item))

	var clasif_raw: Variant = data.get("ClasificadosDirectoAlMundial", [])
	if clasif_raw is Array:
		for item: Variant in clasif_raw:
			if item != null:
				estado.clasificados_directo_al_mundial.append(str(item))

	return estado
