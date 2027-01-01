class_name EliminatoriaRegion
extends RefCounted
## Representa las eliminatorias de una confederación del resto del mundo.

var region: String = ""
var fases: Array[FaseTorneo] = []

## Equipos que ya clasificaron directo al Mundial en esta región.
var clasificados_directo_al_mundial: Array[String] = []


func to_dict() -> Dictionary:
	var fases_arr: Array = []
	for fase: FaseTorneo in fases:
		if fase != null:
			fases_arr.append(fase.to_dict())

	return {
		"Region": region,
		"Fases": fases_arr,
		"ClasificadosDirectoAlMundial": clasificados_directo_al_mundial.duplicate(),
	}


static func from_dict(data: Dictionary) -> EliminatoriaRegion:
	var elim := EliminatoriaRegion.new()
	var region_raw: Variant = data.get("Region", "")
	var region_str: String = str(region_raw) if region_raw != null else ""
	elim.region = "Oceanía" if region_str == "Oceania" else region_str

	var fases_raw: Variant = data.get("Fases", [])
	if fases_raw is Array:
		for item: Variant in fases_raw:
			if item is Dictionary:
				elim.fases.append(FaseTorneo.from_dict(item))

	var clasif_raw: Variant = data.get("ClasificadosDirectoAlMundial", [])
	if clasif_raw is Array:
		for item: Variant in clasif_raw:
			if item != null:
				elim.clasificados_directo_al_mundial.append(str(item))

	return elim
