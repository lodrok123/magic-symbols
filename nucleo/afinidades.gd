extends RefCounted

## Orden fijo Fuego, Agua, Tierra, Viento. Cuatro puntos por grado de potencia.
const EJES := ["fuego", "agua", "tierra", "viento"]
const PERFILES := {
	Vector4i(4,0,0,0): ["seta_asada","flor_ardiente","resina"],
	Vector4i(0,4,0,0): ["seta_humeda","flor_rocio","alga_cueva","baba_limo","gota_veneno"],
	Vector4i(0,0,4,0): ["piedra","cristal_tierra","corteza","colmillo_goblin","polvo_golem"],
	Vector4i(0,0,0,4): ["pluma","esporas","petalos","pluma_chaman"],
	Vector4i(2,0,2,0): ["alga_seca","raiz_cenizas","carbon","basalto","obsidiana","jiron_escudo"],
	Vector4i(0,2,2,0): ["seta","helecho","helecho_cueva","raiz_hinchada","espadana","savia_elemental"],
	Vector4i(2,0,0,2): ["seta_electrificada","flor_chispa","cristal_cargado","brote_chispa"],
	Vector4i(0,2,0,2): ["seta_helada","flor_escarcha","cristal_escarcha","seta_cristalizada","seda","pelaje_loberno"],
	Vector4i(0,3,1,0): ["baya","seta_palida","musgo_cueva","nenufar"],
	Vector4i(0,1,3,0): ["raiz"],
	Vector4i(0,1,0,3): ["lavanda","flor_silvestre","flor_luna"],
	Vector4i(0,1,1,2): ["seta_resonante"],
	Vector4i(1,0,0,3): ["esporas_luminosas","nucleo_eco"],
	Vector4i(2,1,0,1): ["alga_cargada"],
	Vector4i(2,0,1,1): ["raiz_magnetica"],
	Vector4i(1,1,2,0): ["panal"],
	Vector4i(0,0,3,1): ["mineral_veta","esquirla_cristal","geoda_resonante","ceniza_geoda"],
	Vector4i(0,0,1,3): ["polvo_cristal","garra_canouro"]
}

static func aporte(id: String) -> Vector4i:
	for perfil: Vector4i in PERFILES:
		if id in PERFILES[perfil]:
			return perfil * Objetos.potencia(id)
	return Vector4i.ZERO

static func describir(v: Vector4i) -> String:
	return "Fuego %d · Agua %d · Tierra %d · Viento %d" % [v.x,v.y,v.z,v.w]

static func mezclar(eleccion: Dictionary) -> Dictionary:
	var bruto := Vector4i.ZERO
	for id in eleccion:
		bruto += aporte(id) * maxi(0, int(eleccion[id]))
	var neto := bruto
	for i in [0,2]:
		var comun := mini(neto[i],neto[i+1])
		neto[i] -= comun
		neto[i+1] -= comun
	var activos: Array[int] = []
	for i in 4:
		if neto[i] > 0:
			activos.append(i)
	var elemento := ""
	if activos.size() == 1:
		elemento = EJES[activos[0]]
	elif activos.size() == 2:
		var a := activos[0]
		var b := activos[1]
		if maxi(neto[a],neto[b]) <= 2 * mini(neto[a],neto[b]):
			elemento = CombosSellos.resolver(EJES[a],EJES[b])
		else:
			elemento = EJES[a if neto[a] > neto[b] else b]
	return {"bruto":bruto, "neto":neto, "elemento":elemento}
