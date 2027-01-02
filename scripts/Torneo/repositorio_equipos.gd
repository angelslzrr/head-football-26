class_name RepositorioEquipos
extends RefCounted
## Repositorio cacheado de las 210 selecciones activas (207 en eliminatorias + 3 anfitriones).
## Evita reconstruir instancias TeamData y recargar texturas en cada consulta.

static var _cache_por_region: Dictionary = {}
static var _cache_por_nombre: Dictionary = {}
static var _cache_anfitriones: Array[TeamData] = []
static var _cache_completo: bool = false


static func limpiar_cache() -> void:
	_cache_por_region.clear()
	_cache_por_nombre.clear()
	_cache_anfitriones.clear()
	_cache_completo = false


static func obtener_equipos_por_region(region: String) -> Array[TeamData]:
	var clave: String = RepositorioFormatos.normalizar_region(region)
	if _cache_por_region.has(clave):
		var cacheado: Variant = _cache_por_region[clave]
		return cacheado as Array[TeamData]

	var equipos: Array[TeamData] = []
	match clave:
		"Sudamérica":
			equipos = _construir_equipos("Sudamérica", "conmebol", _definiciones_conmebol())
		"Oceanía":
			equipos = _construir_equipos("Oceanía", "ofc", _definiciones_ofc())
		"Norte y Centroamérica":
			equipos = _construir_equipos("Norte y Centroamérica", "concacaf", _definiciones_concacaf())
		"África":
			equipos = _construir_equipos("África", "caf", _definiciones_caf())
		"Asia":
			equipos = _construir_equipos("Asia", "afc", _definiciones_afc())
		"Europa":
			equipos = _construir_equipos("Europa", "uefa", _definiciones_uefa())
		_:
			return []

	_cache_por_region[clave] = equipos
	for eq: TeamData in equipos:
		_cache_por_nombre[eq.team_name] = eq

	return equipos


static func obtener_equipos_conmebol() -> Array[TeamData]:
	return obtener_equipos_por_region("Sudamérica")


static func obtener_equipos_ofc() -> Array[TeamData]:
	return obtener_equipos_por_region("Oceanía")


static func obtener_equipos_concacaf() -> Array[TeamData]:
	return obtener_equipos_por_region("Norte y Centroamérica")


static func obtener_equipos_caf() -> Array[TeamData]:
	return obtener_equipos_por_region("África")


static func obtener_equipos_afc() -> Array[TeamData]:
	return obtener_equipos_por_region("Asia")


static func obtener_equipos_uefa() -> Array[TeamData]:
	return obtener_equipos_por_region("Europa")


static func obtener_anfitriones_mundial() -> Array[TeamData]:
	if not _cache_anfitriones.is_empty():
		return _cache_anfitriones

	_cache_anfitriones = _construir_equipos(
		"Norte y Centroamérica",
		"concacaf",
		_definiciones_anfitriones_concacaf()
	)
	for eq: TeamData in _cache_anfitriones:
		_cache_por_nombre[eq.team_name] = eq

	return _cache_anfitriones


static func obtener_nombres_anfitriones_mundial() -> Array[String]:
	return ["Canadá", "Estados Unidos", "México"]


static func es_anfitrion_mundial(nombre_equipo: String) -> bool:
	return obtener_nombres_anfitriones_mundial().has(nombre_equipo)


static func obtener_todos_los_equipos_activos() -> Array[TeamData]:
	var todos: Array[TeamData] = []
	for region: String in RepositorioFormatos.TODAS_LAS_REGIONES:
		todos.append_array(obtener_equipos_por_region(region))
	todos.append_array(obtener_anfitriones_mundial())
	return todos


static func buscar_equipo(nombre_equipo: String) -> TeamData:
	if _cache_por_nombre.has(nombre_equipo):
		var encontrado: Variant = _cache_por_nombre[nombre_equipo]
		return encontrado as TeamData

	if not _cache_completo:
		for region: String in RepositorioFormatos.TODAS_LAS_REGIONES:
			obtener_equipos_por_region(region)
		obtener_anfitriones_mundial()
		_cache_completo = true

	if _cache_por_nombre.has(nombre_equipo):
		var encontrado_tras_carga: Variant = _cache_por_nombre[nombre_equipo]
		return encontrado_tras_carga as TeamData

	return null


static func _construir_equipos(region: String, carpeta_assets: String, definiciones: Array[Dictionary]) -> Array[TeamData]:
	var equipos: Array[TeamData] = []

	for def: Dictionary in definiciones:
		var nombre: String = str(def["nombre"])
		var fifa_code: String = str(def["fifa_code"])
		var archivo_cabeza: String = str(def["archivo_cabeza"])
		var archivo_camiseta: String = str(def["archivo_camiseta"])
		var archivo_bandera: String = str(def["archivo_bandera"])

		var team := TeamData.new()
		team.team_name = nombre
		team.region = region
		team.fifa_code = fifa_code
		team.star_rating = _calcular_star_rating_por_ranking(nombre)
		team.flag_texture = _cargar_textura_segura("res://img/banderas/%s/%s" % [carpeta_assets, archivo_bandera])
		team.cabeza_texture = _cargar_textura_segura("res://img/cabezones/%s/%s" % [carpeta_assets, archivo_cabeza])
		team.camiseta_texture = _cargar_textura_segura("res://img/camisetas/%s/%s" % [carpeta_assets, archivo_camiseta])
		team.chimpun_texture = _obtener_chimpun_aleatorio()
		equipos.append(team)

	return equipos


static func _calcular_star_rating_por_ranking(nombre_equipo: String) -> float:
	var puesto: int = RankingFifaProvider.obtener_posicion(nombre_equipo)

	if puesto <= 5:
		return 5.0
	if puesto <= 15:
		return 4.5
	if puesto <= 30:
		return 4.0
	if puesto <= 55:
		return 3.5
	if puesto <= 85:
		return 3.0
	if puesto <= 115:
		return 2.5
	if puesto <= 145:
		return 2.0
	if puesto <= 175:
		return 1.5
	if puesto <= 200:
		return 1.0
	return 0.5


static func _cargar_textura_segura(ruta: String) -> Texture2D:
	if ruta.is_empty() or not ResourceLoader.exists(ruta):
		return null
	return load(ruta) as Texture2D


static func _obtener_chimpun_aleatorio() -> Texture2D:
	var random_num: int = randi_range(1, 15)
	return _cargar_textura_segura("res://img/chimpunes/chimpun%d.png" % random_num)


static func _def(nombre: String, fifa_code: String, cabeza: String, camiseta: String, bandera: String) -> Dictionary:
	return {
		"nombre": nombre,
		"fifa_code": fifa_code,
		"archivo_cabeza": cabeza,
		"archivo_camiseta": camiseta,
		"archivo_bandera": bandera,
	}


static func _definiciones_conmebol() -> Array[Dictionary]:
	return [
		_def("Argentina", "ARG", "cabezon_Messi_Arg.png", "camiseta_Argentina.png", "bandera_Argentina.png"),
		_def("Brasil", "BRA", "cabezon_Neymar_Bra.png", "camiseta_Brasil.png", "bandera_Brasil.png"),
		_def("Colombia", "COL", "cabezon_LuisDiaz_Col.png", "camiseta_Colombia.png", "bandera_Colombia.png"),
		_def("Uruguay", "URU", "cabezon_Darwin_Uru.png", "camiseta_Uruguay.png", "bandera_Uruguay.png"),
		_def("Ecuador", "ECU", "cabezon_Caicedo_Ecu.png", "camiseta_Ecuador.png", "bandera_Ecuador.png"),
		_def("Paraguay", "PAR", "cabezon_Enciso_Par.png", "camiseta_Paraguay.png", "bandera_Paraguay.png"),
		_def("Venezuela", "VEN", "cabezon_Soteldo_Ven.png", "camiseta_Venezuela.png", "bandera_Venezuela.png"),
		_def("Chile", "CHI", "cabezon_Brereton_Chi.png", "camiseta_Chile.png", "bandera_Chile.png"),
		_def("Perú", "PER", "cabezon_Guerrero_Per.png", "camiseta_Peru.png", "bandera_Peru.png"),
		_def("Bolivia", "BOL", "cabezon_Terceros_Bol.png", "camiseta_Bolivia.png", "bandera_Bolivia.png"),
	]


static func _definiciones_ofc() -> Array[Dictionary]:
	return [
		_def("Nueva Zelanda", "NZL", "cabezon_Wood_Nzl.png", "camiseta_NuevaZelanda.png", "bandera_NuevaZelanda.png"),
		_def("Nueva Caledonia", "NCL", "cabezon_Fulgini_Ncl.png", "camiseta_NuevaCaledonia.png", "bandera_NuevaCaledonia.png"),
		_def("Islas Salomon", "SOL", "cabezon_Lea'i_Sol.png", "camiseta_IslasSalomon.png", "bandera_IslasSalomon.png"),
		_def("Fiyi", "FIJ", "cabezon_Krishna_Fij.png", "camiseta_Fiyi.png", "bandera_Fiyi.png"),
		_def("Tahiti", "TAH", "cabezon_Tehau_Tah.png", "camiseta_Tahiti.png", "bandera_Tahiti.png"),
		_def("Vanuatu", "VAN", "cabezon_Kaltak_Van.png", "camiseta_Vanuatu.png", "bandera_Vanuatu.png"),
		_def("Papua Nueva Guinea", "PNG", "cabezon_Gunemba_Png.png", "camiseta_PapuaNuevaGuinea.png", "bandera_PapuaNuevaGuinea.png"),
		_def("Islas Cook", "COK", "cabezon_Saghabi_Cok.png", "camiseta_IslasCook.png", "bandera_IslasCook.png"),
		_def("Samoa", "SAM", "cabezon_Setefano_Sam.png", "camiseta_Samoa.png", "bandera_Samoa.png"),
		_def("Samoa Americana", "ASA", "cabezon_Salapu_Asa.png", "camiseta_SamoaAmericana.png", "bandera_SamoaAmericana.png"),
		_def("Tonga", "TGA", "cabezon_Polovili_Tga.png", "camiseta_Tonga.png", "bandera_Tonga.png"),
	]


static func _definiciones_concacaf() -> Array[Dictionary]:
	return [
		_def("Panamá", "PAN", "cabezon_Waterman_Pan.png", "camiseta_Panama.png", "bandera_Panama.png"),
		_def("Costa Rica", "CRC", "cabezon_Campbell_Crc.png", "camiseta_CostaRica.png", "bandera_CostaRica.png"),
		_def("Honduras", "HON", "cabezon_Palma_Hon.png", "camiseta_Honduras.png", "bandera_Honduras.png"),
		_def("Jamaica", "JAM", "cabezon_Bailey_Jam.png", "camiseta_Jamaica.png", "bandera_Jamaica.png"),
		_def("Curazao", "CUW", "cabezon_Chong_Cuw.png", "camiseta_Curazao.png", "bandera_Curazao.png"),
		_def("Haití", "HAI", "cabezon_Isidor_Hai.png", "camiseta_Haiti.png", "bandera_Haiti.png"),
		_def("Guatemala", "GUA", "cabezon_Mendez-Laing_Gua.png", "camiseta_Guatemala.png", "bandera_Guatemala.png"),
		_def("El Salvador", "SLV", "cabezon_Ordaz_Slv.png", "camiseta_ElSalvador.png", "bandera_ElSalvador.png"),
		_def("Trinidad y Tobago", "TRI", "cabezon_LeviGarcia_Tri.png", "camiseta_TrinidadYTobago.png", "bandera_TrinidadYTobago.png"),
		_def("Surinam", "SUR", "cabezon_Becker_Sur.png", "camiseta_Surinam.png", "bandera_Surinam.png"),
		_def("Nicaragua", "NCA", "cabezon_Barrera_Nca.png", "camiseta_Nicaragua.png", "bandera_Nicaragua.png"),
		_def("República Dominicana", "DOM", "cabezon_MarianoDiaz_Dom.png", "camiseta_RepublicaDominicana.png", "bandera_RepublicaDominicana.png"),
		_def("Guyana", "GUY", "cabezon_Jones_Guy.png", "camiseta_Guyana.png", "bandera_Guyana.png"),
		_def("San Cristóbal y Nieves", "SKN", "cabezon_Sawyers_Skn.png", "camiseta_SanCristobalYNieves.png", "bandera_SanCristobalYNieves.png"),
		_def("Puerto Rico", "PUR", "cabezon_DeLeon_Pur.png", "camiseta_PuertoRico.png", "bandera_PuertoRico.png"),
		_def("Antigua y Barbuda", "ATG", "cabezon_Griffith_Atg.png", "camiseta_AntiguaYBarbuda.png", "bandera_AntiguaYBarbuda.png"),
		_def("Granada", "GRN", "cabezon_Charles-Cook_Grn.png", "camiseta_Granada.png", "bandera_Granada.png"),
		_def("Cuba", "CUB", "cabezon_Hernandez_Cub.png", "camiseta_Cuba.png", "bandera_Cuba.png"),
		_def("Santa Lucía", "LCA", "cabezon_Elva_Lca.png", "camiseta_SantaLucia.png", "bandera_SantaLucia.png"),
		_def("Bermudas", "BER", "cabezon_Wells_Ber.png", "camiseta_Bermudas.png", "bandera_Bermudas.png"),
		_def("San Vicente y las Granadinas", "VIN", "cabezon_Anderson_Vin.png", "camiseta_SanVicenteYLasGranadinas.png", "bandera_SanVicenteYLasGranadinas.png"),
		_def("Montserrat", "MSR", "cabezon_Taylor_Msr.png", "camiseta_Montserrat.png", "bandera_Montserrat.png"),
		_def("Barbados", "BRB", "cabezon_Gale_Brb.png", "camiseta_Barbados.png", "bandera_Barbados.png"),
		_def("Belice", "BLZ", "cabezon_Bernardez_Blz.png", "camiseta_Belice.png", "bandera_Belice.png"),
		_def("Dominica", "DMA", "cabezon_Laville_Dma.png", "camiseta_Dominica.png", "bandera_Dominica.png"),
		_def("Aruba", "ARU", "cabezon_Ostiana_Aru.png", "camiseta_Aruba.png", "bandera_Aruba.png"),
		_def("Islas Caimán", "CAY", "cabezon_Seymour_Cay.png", "camiseta_IslasCaiman.png", "bandera_IslasCaiman.png"),
		_def("Islas Turcas y Caicos", "TCA", "cabezon_Forbes_Tca.png", "camiseta_IslasTurcasYCaicos.png", "bandera_IslasTurcasYCaicos.png"),
		_def("Bahamas", "BAH", "cabezon_StFleur_Bah.png", "camiseta_Bahamas.png", "bandera_Bahamas.png"),
		_def("Islas Vírgenes Estadounidenses", "VIR", "cabezon_Ramos_Vir.png", "camiseta_IslasVirgenesEstadounidenses.png", "bandera_IslasVirgenesEstadounidenses.png"),
		_def("Islas Vírgenes Británicas", "VGB", "cabezon_Javier_Vgb.png", "camiseta_IslasVirgenesBritanicas.png", "bandera_IslasVirgenesBritanicas.png"),
		_def("Anguila", "AIA", "cabezon_Scipio_Aia.png", "camiseta_Anguila.png", "bandera_Anguila.png"),
	]


static func _definiciones_caf() -> Array[Dictionary]:
	return [
		_def("Marruecos", "MAR", "cabezon_Hakimi_Mar.png", "camiseta_Marruecos.png", "bandera_Marruecos.png"),
		_def("Senegal", "SEN", "cabezon_Mane_Sen.png", "camiseta_Senegal.png", "bandera_Senegal.png"),
		_def("Nigeria", "NGA", "cabezon_Osimhen_Nga.png", "camiseta_Nigeria.png", "bandera_Nigeria.png"),
		_def("Argelia", "ALG", "cabezon_Mahrez_Alg.png", "camiseta_Argelia.png", "bandera_Argelia.png"),
		_def("Egipto", "EGY", "cabezon_Salah_Egy.png", "camiseta_Egipto.png", "bandera_Egipto.png"),
		_def("Costa de Marfil", "CIV", "cabezon_Kessie_Civ.png", "camiseta_CostaDeMarfil.png", "bandera_CostaDeMarfil.png"),
		_def("Camerún", "CMR", "cabezon_Mbeumo_Cmr.png", "camiseta_Camerun.png", "bandera_Camerun.png"),
		_def("Túnez", "TUN", "cabezon_Skhiri_Tun.png", "camiseta_Tunez.png", "bandera_Tunez.png"),
		_def("RD Congo", "COD", "cabezon_Wissa_Cod.png", "camiseta_RdCongo.png", "bandera_RdCongo.png"),
		_def("Malí", "MLI", "cabezon_Bissouma_Mli.png", "camiseta_Mali.png", "bandera_Mali.png"),
		_def("Sudáfrica", "RSA", "cabezon_Foster_Rsa.png", "camiseta_Sudafrica.png", "bandera_Sudafrica.png"),
		_def("Burkina Faso", "BFA", "cabezon_Tapsoba_Bfa.png", "camiseta_BurkinaFaso.png", "bandera_BurkinaFaso.png"),
		_def("Cabo Verde", "CPV", "cabezon_Vozinha_Cpv.png", "camiseta_CaboVerde.png", "bandera_CaboVerde.png"),
		_def("Ghana", "GHA", "cabezon_Ayew_Gha.png", "camiseta_Ghana.png", "bandera_Ghana.png"),
		_def("Guinea", "GUI", "cabezon_Guirassy_Gui.png", "camiseta_Guinea.png", "bandera_Guinea.png"),
		_def("Gabón", "GAB", "cabezon_Aubameyang_Gab.png", "camiseta_Gabon.png", "bandera_Gabon.png"),
		_def("Angola", "ANG", "cabezon_Nzola_Ang.png", "camiseta_Angola.png", "bandera_Angola.png"),
		_def("Uganda", "UGA", "cabezon_Aucho_Uga.png", "camiseta_Uganda.png", "bandera_Uganda.png"),
		_def("Zambia", "ZAM", "cabezon_Daka_Zam.png", "camiseta_Zambia.png", "bandera_Zambia.png"),
		_def("Benín", "BEN", "cabezon_Mounie_Ben.png", "camiseta_Benin.png", "bandera_Benin.png"),
		_def("Mozambique", "MOZ", "cabezon_Reinildo_Moz.png", "camiseta_Mozambique.png", "bandera_Mozambique.png"),
		_def("Madagascar", "MAD", "cabezon_Raveloson_Mad.png", "camiseta_Madagascar.png", "bandera_Madagascar.png"),
		_def("Guinea Ecuatorial", "EQG", "cabezon_Nsue_Eqg.png", "camiseta_GuineaEcuatorial.png", "bandera_GuineaEcuatorial.png"),
		_def("Comoras", "COM", "cabezon_Maolida_Com.png", "camiseta_Comoras.png", "bandera_Comoras.png"),
		_def("Kenia", "KEN", "cabezon_Olunga_Ken.png", "camiseta_Kenia.png", "bandera_Kenia.png"),
		_def("Libia", "LBY", "cabezon_Al-Musrati_Lby.png", "camiseta_Libia.png", "bandera_Libia.png"),
		_def("Tanzania", "TAN", "cabezon_Samatta_Tan.png", "camiseta_Tanzania.png", "bandera_Tanzania.png"),
		_def("Mauritania", "MTN", "cabezon_Gassama_Mtn.png", "camiseta_Mauritania.png", "bandera_Mauritania.png"),
		_def("Níger", "NIG", "cabezon_Adebayor_Nig.png", "camiseta_Niger.png", "bandera_Niger.png"),
		_def("Gambia", "GAM", "cabezon_Minteh_Gam.png", "camiseta_Gambia.png", "bandera_Gambia.png"),
		_def("Sudán", "SDN", "cabezon_Abdelrahman_Sdn.png", "camiseta_Sudan.png", "bandera_Sudan.png"),
		_def("Togo", "TOG", "cabezon_Dakonam_Tog.png", "camiseta_Togo.png", "bandera_Togo.png"),
		_def("Namibia", "NAM", "cabezon_Shalulile_Nam.png", "camiseta_Namibia.png", "bandera_Namibia.png"),
		_def("Sierra Leona", "SLE", "cabezon_Kamara_Sle.png", "camiseta_SierraLeona.png", "bandera_SierraLeona.png"),
		_def("Ruanda", "RWA", "cabezon_Bizimana_Rwa.png", "camiseta_Ruanda.png", "bandera_Ruanda.png"),
		_def("Malaui", "MWI", "cabezon_Mhango_Mwi.png", "camiseta_Malaui.png", "bandera_Malaui.png"),
		_def("Zimbabue", "ZIM", "cabezon_Nakamba_Zim.png", "camiseta_Zimbabue.png", "bandera_Zimbabue.png"),
		_def("Guinea-Bisáu", "GNB", "cabezon_Beto_Gnb.png", "camiseta_Guinea-Bisau.png", "bandera_Guinea-Bisau.png"),
		_def("Congo", "CGO", "cabezon_Makosso_Cgo.png", "camiseta_Congo.png", "bandera_Congo.png"),
		_def("República Centroafricana", "CTA", "cabezon_Kondogbia_Cta.png", "camiseta_RepublicaCentroafricana.png", "bandera_RepublicaCentroafricana.png"),
		_def("Liberia", "LBR", "cabezon_Dorley_Lbr.png", "camiseta_Liberia.png", "bandera_Liberia.png"),
		_def("Burundi", "BDI", "cabezon_Ndayishimiye_Bdi.png", "camiseta_Burundi.png", "bandera_Burundi.png"),
		_def("Etiopía", "ETH", "cabezon_Nassir_Eth.png", "camiseta_Etiopia.png", "bandera_Etiopia.png"),
		_def("Lesoto", "LES", "cabezon_Motebang_Les.png", "camiseta_Lesoto.png", "bandera_Lesoto.png"),
		_def("Botsuana", "BOT", "cabezon_Ditlhokwe_Bot.png", "camiseta_Botsuana.png", "bandera_Botsuana.png"),
		_def("Suazilandia", "SWZ", "cabezon_Figuareido_Swz.png", "camiseta_Suazilandia.png", "bandera_Suazilandia.png"),
		_def("Sudán del Sur", "SSD", "cabezon_Okello_Ssd.png", "camiseta_SudanDelSur.png", "bandera_SudanDelSur.png"),
		_def("Mauricio", "MRI", "cabezon_Rose_Mri.png", "camiseta_Mauricio.png", "bandera_Mauricio.png"),
		_def("Chad", "CHA", "cabezon_Ninga_Cha.png", "camiseta_Chad.png", "bandera_Chad.png"),
		_def("Eritrea", "ERI", "cabezon_Sulieman_Eri.png", "camiseta_Eritrea.png", "bandera_Eritrea.png"),
		_def("Santo Tomé y Príncipe", "STP", "cabezon_Leal_Stp.png", "camiseta_SantoTomeYPrincipe.png", "bandera_SantoTomeYPrincipe.png"),
		_def("Yibuti", "DJI", "cabezon_Akinbinu_Dji.png", "camiseta_Yibuti.png", "bandera_Yibuti.png"),
		_def("Somalia", "SOM", "cabezon_Bwana_Som.png", "camiseta_Somalia.png", "bandera_Somalia.png"),
		_def("Seychelles", "SEY", "cabezon_Hausl_Sey.png", "camiseta_Seychelles.png", "bandera_Seychelles.png"),
	]


static func _definiciones_afc() -> Array[Dictionary]:
	return [
		_def("Japón", "JPN", "cabezon_Kubo_Jpn.png", "camiseta_Japon.png", "bandera_Japon.png"),
		_def("Irán", "IRN", "cabezon_Taremi_Irn.png", "camiseta_Iran.png", "bandera_Iran.png"),
		_def("Corea del Sur", "KOR", "cabezon_Son_Kor.png", "camiseta_CoreaDelSur.png", "bandera_CoreaDelSur.png"),
		_def("Australia", "AUS", "cabezon_Souttar_Aus.png", "camiseta_Australia.png", "bandera_Australia.png"),
		_def("Uzbekistán", "UZB", "cabezon_Khusanov_Uzb.png", "camiseta_Uzbekistan.png", "bandera_Uzbekistan.png"),
		_def("Qatar", "QAT", "cabezon_Afif_Qat.png", "camiseta_Qatar.png", "bandera_Qatar.png"),
		_def("Irak", "IRQ", "cabezon_generico.png", "camiseta_Irak.png", "bandera_Irak.png"),
		_def("Arabia Saudita", "KSA", "cabezon_generico.png", "camiseta_ArabiaSaudita.png", "bandera_ArabiaSaudita.png"),
		_def("Jordania", "JOR", "cabezon_generico.png", "camiseta_Jordania.png", "bandera_Jordania.png"),
		_def("Emiratos Árabes Unidos", "UAE", "cabezon_generico.png", "camiseta_EmiratosArabesUnidos.png", "bandera_EmiratosArabesUnidos.png"),
		_def("Omán", "OMA", "cabezon_generico.png", "camiseta_Oman.png", "bandera_Oman.png"),
		_def("Siria", "SYR", "cabezon_generico.png", "camiseta_Siria.png", "bandera_Siria.png"),
		_def("RP China", "CHN", "cabezon_generico.png", "camiseta_RpChina.png", "bandera_RpChina.png"),
		_def("Bahréin", "BHR", "cabezon_generico.png", "camiseta_Bahrein.png", "bandera_Bahrein.png"),
		_def("Tailandia", "THA", "cabezon_generico.png", "camiseta_Tailandia.png", "bandera_Tailandia.png"),
		_def("Palestina", "PLE", "cabezon_generico.png", "camiseta_Palestina.png", "bandera_Palestina.png"),
		_def("Vietnam", "VIE", "cabezon_generico.png", "camiseta_Vietnam.png", "bandera_Vietnam.png"),
		_def("Tayikistán", "TJK", "cabezon_generico.png", "camiseta_Tayikistan.png", "bandera_Tayikistan.png"),
		_def("Kirguistán", "KGZ", "cabezon_generico.png", "camiseta_Kirguistan.png", "bandera_Kirguistan.png"),
		_def("Líbano", "LBN", "cabezon_generico.png", "camiseta_Libano.png", "bandera_Libano.png"),
		_def("Indonesia", "IDN", "cabezon_generico.png", "camiseta_Indonesia.png", "bandera_Indonesia.png"),
		_def("Corea del Norte", "PRK", "cabezon_generico.png", "camiseta_CoreaDelNorte.png", "bandera_CoreaDelNorte.png"),
		_def("Kuwait", "KUW", "cabezon_generico.png", "camiseta_Kuwait.png", "bandera_Kuwait.png"),
		_def("Filipinas", "PHI", "cabezon_generico.png", "camiseta_Filipinas.png", "bandera_Filipinas.png"),
		_def("Malasia", "MAS", "cabezon_generico.png", "camiseta_Malasia.png", "bandera_Malasia.png"),
		_def("India", "IND", "cabezon_generico.png", "camiseta_India.png", "bandera_India.png"),
		_def("Turkmenistán", "TKM", "cabezon_generico.png", "camiseta_Turkmenistan.png", "bandera_Turkmenistan.png"),
		_def("Yemen", "YEM", "cabezon_generico.png", "camiseta_Yemen.png", "bandera_Yemen.png"),
		_def("Singapur", "SGP", "cabezon_generico.png", "camiseta_Singapur.png", "bandera_Singapur.png"),
		_def("Hong Kong", "HKG", "cabezon_generico.png", "camiseta_HongKong.png", "bandera_HongKong.png"),
		_def("Myanmar", "MYA", "cabezon_generico.png", "camiseta_Myanmar.png", "bandera_Myanmar.png"),
		_def("Afganistán", "AFG", "cabezon_generico.png", "camiseta_Afganistan.png", "bandera_Afganistan.png"),
		_def("Maldivas", "MDV", "cabezon_generico.png", "camiseta_Maldivas.png", "bandera_Maldivas.png"),
		_def("China Taipéi", "TPE", "cabezon_generico.png", "camiseta_ChinaTaipei.png", "bandera_ChinaTaipei.png"),
		_def("Camboya", "CAM", "cabezon_generico.png", "camiseta_Camboya.png", "bandera_Camboya.png"),
		_def("Nepal", "NEP", "cabezon_generico.png", "camiseta_Nepal.png", "bandera_Nepal.png"),
		_def("Bangladesh", "BAN", "cabezon_generico.png", "camiseta_Bangladesh.png", "bandera_Bangladesh.png"),
		_def("Laos", "LAO", "cabezon_generico.png", "camiseta_Laos.png", "bandera_Laos.png"),
		_def("Sri Lanka", "SRI", "cabezon_generico.png", "camiseta_SriLanka.png", "bandera_SriLanka.png"),
		_def("Mongolia", "MNG", "cabezon_generico.png", "camiseta_Mongolia.png", "bandera_Mongolia.png"),
		_def("Bután", "BHU", "cabezon_generico.png", "camiseta_Butan.png", "bandera_Butan.png"),
		_def("Macao", "MAC", "cabezon_generico.png", "camiseta_Macao.png", "bandera_Macao.png"),
		_def("Brunéi Darusalam", "BRU", "cabezon_generico.png", "camiseta_Brunei.png", "bandera_Brunei.png"),
		_def("Pakistán", "PAK", "cabezon_generico.png", "camiseta_Pakistan.png", "bandera_Pakistan.png"),
		_def("Timor Oriental", "TLS", "cabezon_generico.png", "camiseta_TimorOriental.png", "bandera_TimorOriental.png"),
		_def("Guam", "GUM", "cabezon_generico.png", "camiseta_Guam.png", "bandera_Guam.png"),
	]


static func _definiciones_anfitriones_concacaf() -> Array[Dictionary]:
	return [
		_def("Canadá", "CAN", "cabezon_Davies_Can.png", "camiseta_Canada.png", "bandera_Canada.png"),
		_def("Estados Unidos", "USA", "cabezon_Pulisic_Usa.png", "camiseta_EstadosUnidos.png", "bandera_EstadosUnidos.png"),
		_def("México", "MEX", "cabezon_Jimenez_Mex.png", "camiseta_Mexico.png", "bandera_Mexico.png"),
	]


static func _definiciones_uefa() -> Array[Dictionary]:
	return [
		_def("España", "ESP", "cabezon_generico.png", "camiseta_Espana.png", "bandera_Espana.png"),
		_def("Francia", "FRA", "cabezon_generico.png", "camiseta_Francia.png", "bandera_Francia.png"),
		_def("Inglaterra", "ENG", "cabezon_generico.png", "camiseta_Inglaterra.png", "bandera_Inglaterra.png"),
		_def("Portugal", "POR", "cabezon_generico.png", "camiseta_Portugal.png", "bandera_Portugal.png"),
		_def("Países Bajos", "NED", "cabezon_generico.png", "camiseta_PaisesBajos.png", "bandera_PaisesBajos.png"),
		_def("Bélgica", "BEL", "cabezon_generico.png", "camiseta_Belgica.png", "bandera_Belgica.png"),
		_def("Alemania", "GER", "cabezon_generico.png", "camiseta_Alemania.png", "bandera_Alemania.png"),
		_def("Croacia", "CRO", "cabezon_generico.png", "camiseta_Croacia.png", "bandera_Croacia.png"),
		_def("Italia", "ITA", "cabezon_generico.png", "camiseta_Italia.png", "bandera_Italia.png"),
		_def("Suiza", "SUI", "cabezon_generico.png", "camiseta_Suiza.png", "bandera_Suiza.png"),
		_def("Dinamarca", "DEN", "cabezon_generico.png", "camiseta_Dinamarca.png", "bandera_Dinamarca.png"),
		_def("Turquía", "TUR", "cabezon_generico.png", "camiseta_Turquia.png", "bandera_Turquia.png"),
		_def("Austria", "AUT", "cabezon_generico.png", "camiseta_Austria.png", "bandera_Austria.png"),
		_def("Noruega", "NOR", "cabezon_generico.png", "camiseta_Noruega.png", "bandera_Noruega.png"),
		_def("Ucrania", "UKR", "cabezon_generico.png", "camiseta_Ucrania.png", "bandera_Ucrania.png"),
		_def("Polonia", "POL", "cabezon_generico.png", "camiseta_Polonia.png", "bandera_Polonia.png"),
		_def("Gales", "WAL", "cabezon_generico.png", "camiseta_Gales.png", "bandera_Gales.png"),
		_def("Suecia", "SWE", "cabezon_generico.png", "camiseta_Suecia.png", "bandera_Suecia.png"),
		_def("Hungría", "HUN", "cabezon_generico.png", "camiseta_Hungria.png", "bandera_Hungria.png"),
		_def("República Checa", "CZE", "cabezon_generico.png", "camiseta_RepublicaCheca.png", "bandera_RepublicaCheca.png"),
		_def("Escocia", "SCO", "cabezon_generico.png", "camiseta_Escocia.png", "bandera_Escocia.png"),
		_def("Serbia", "SRB", "cabezon_generico.png", "camiseta_Serbia.png", "bandera_Serbia.png"),
		_def("Eslovaquia", "SVK", "cabezon_generico.png", "camiseta_Eslovaquia.png", "bandera_Eslovaquia.png"),
		_def("Grecia", "GRE", "cabezon_generico.png", "camiseta_Grecia.png", "bandera_Grecia.png"),
		_def("Rumania", "ROU", "cabezon_generico.png", "camiseta_Rumania.png", "bandera_Rumania.png"),
		_def("Irlanda", "IRL", "cabezon_generico.png", "camiseta_Irlanda.png", "bandera_Irlanda.png"),
		_def("Eslovenia", "SVN", "cabezon_generico.png", "camiseta_Eslovenia.png", "bandera_Eslovenia.png"),
		_def("Bosnia y Herzegovina", "BIH", "cabezon_generico.png", "camiseta_BosniaYHerzegovina.png", "bandera_BosniaYHerzegovina.png"),
		_def("Albania", "ALB", "cabezon_generico.png", "camiseta_Albania.png", "bandera_Albania.png"),
		_def("Macedonia del Norte", "MKD", "cabezon_generico.png", "camiseta_MacedoniaDelNorte.png", "bandera_MacedoniaDelNorte.png"),
		_def("Irlanda del Norte", "NIR", "cabezon_generico.png", "camiseta_IrlandaDelNorte.png", "bandera_IrlandaDelNorte.png"),
		_def("Georgia", "GEO", "cabezon_generico.png", "camiseta_Georgia.png", "bandera_Georgia.png"),
		_def("Islandia", "ISL", "cabezon_generico.png", "camiseta_Islandia.png", "bandera_Islandia.png"),
		_def("Finlandia", "FIN", "cabezon_generico.png", "camiseta_Finlandia.png", "bandera_Finlandia.png"),
		_def("Israel", "ISR", "cabezon_generico.png", "camiseta_Israel.png", "bandera_Israel.png"),
		_def("Kosovo", "KOS", "cabezon_generico.png", "camiseta_Kosovo.png", "bandera_Kosovo.png"),
		_def("Montenegro", "MNE", "cabezon_generico.png", "camiseta_Montenegro.png", "bandera_Montenegro.png"),
		_def("Bulgaria", "BUL", "cabezon_generico.png", "camiseta_Bulgaria.png", "bandera_Bulgaria.png"),
		_def("Bielorrusia", "BLR", "cabezon_generico.png", "camiseta_Bielorrusia.png", "bandera_Bielorrusia.png"),
		_def("Luxemburgo", "LUX", "cabezon_generico.png", "camiseta_Luxemburgo.png", "bandera_Luxemburgo.png"),
		_def("Armenia", "ARM", "cabezon_generico.png", "camiseta_Armenia.png", "bandera_Armenia.png"),
		_def("Kazajistán", "KAZ", "cabezon_generico.png", "camiseta_Kazajistan.png", "bandera_Kazajistan.png"),
		_def("Islas Feroe", "FRO", "cabezon_generico.png", "camiseta_IslasFeroe.png", "bandera_IslasFeroe.png"),
		_def("Chipre", "CYP", "cabezon_generico.png", "camiseta_Chipre.png", "bandera_Chipre.png"),
		_def("Azerbaiyán", "AZE", "cabezon_generico.png", "camiseta_Azerbaiyan.png", "bandera_Azerbaiyan.png"),
		_def("Estonia", "EST", "cabezon_generico.png", "camiseta_Estonia.png", "bandera_Estonia.png"),
		_def("Letonia", "LVA", "cabezon_generico.png", "camiseta_Letonia.png", "bandera_Letonia.png"),
		_def("Lituania", "LTU", "cabezon_generico.png", "camiseta_Lituania.png", "bandera_Lituania.png"),
		_def("Moldavia", "MDA", "cabezon_generico.png", "camiseta_Moldavia.png", "bandera_Moldavia.png"),
		_def("Malta", "MLT", "cabezon_generico.png", "camiseta_Malta.png", "bandera_Malta.png"),
		_def("Andorra", "AND", "cabezon_generico.png", "camiseta_Andorra.png", "bandera_Andorra.png"),
		_def("Gibraltar", "GIB", "cabezon_generico.png", "camiseta_Gibraltar.png", "bandera_Gibraltar.png"),
		_def("Liechtenstein", "LIE", "cabezon_generico.png", "camiseta_Liechtenstein.png", "bandera_Liechtenstein.png"),
		_def("San Marino", "SMR", "cabezon_generico.png", "camiseta_SanMarino.png", "bandera_SanMarino.png"),
	]
