extends RefCounted
## Las recompensas de la pantalla de tarjetas: qué puede dar un cofre de cada calidad. Sigue el reparto aprobado de la ruta (docs/PROPUESTA_REPARTO_COFRES_2026-12-27.md):
##   · común: oro y algún ingrediente · raro: materiales y consumibles avanzados · épico: fragmentos de savia y de tintero, equipo · legendario: el glifo, solo.
##
## Lo elegido vive en la receta, en la sala: `cofres: {clave: {"cal": calidad, "da": premio}}` (el generador ignora esa clave) y `aplicar` lo escribe en las líneas del mapa ya
## generado. Así vale para cualquier cofre (de un puzle, puesto a mano, del tesoro o del jefe) sin tocar las tablas del generador, que no tienen el raro.

const ORDEN: Array[String] = ["comun", "raro", "epico", "legendario"]
const TITULO: Dictionary = {"comun": "Común", "raro": "Raro", "epico": "Épico", "legendario": "Legendario"}
const PREMIOS: Dictionary = {
	"comun": ["oro:20+seta:2+musgo_cueva:1", "oro:20+esquirla_cristal:2", "oro:20+raiz:2", "oro:20+resina:2", "oro:20+carbon:2", "oro:25+pocion:1", "oro:15+tonico_tinta:1", "oro:30"],
	"raro": ["esporas_luminosas:1+bulbo_luz:1", "pigmento_carmesi:1", "pigmento_rocio:1+pocion:1", "pigmento_ocre:1", "bomba_resina:1+bomba_humo:1", "cebo_miel:1+bomba_resina:1",
		"balsamo_protector:1+infusion_brezo:1", "tonico_tinta:2"],
	"epico": ["fragmento_savia:1", "fragmento_tintero:1", "nucleo_eco:1", "frasco_vacio:1", "engarce_glifo:1", "hoja_grimorio:1", "tunica_salamandra:1", "capucha_musgo:1", "capa_escarcha:1"],
	"legendario": ["glifo:haz", "glifo:muro", "glifo:barrera", "glifo:raido", "glifo:permanencia"],
}


## Lo que se apunta en vez de un premio cuando la sala va sin el cofre de su plantilla (el jefe, si el premio lo suelta él).
const QUITADO: String = "nada"


## La clave de un cofre dentro de su sala: no cambia aunque cambie el número de la sala. `puestos` = los cofres puestos a mano de esa sala, en orden.
static func clave(cid: String, puestos: Array) -> String:
	if cid.begins_with("cofre_m"):
		return "m%d" % puestos.find(cid)
	if cid.begins_with("cat") and cid.contains("_"):
		return cid.get_slice("_", 1) if cid.get_slice_count("_") == 2 else cid.substr(cid.find("_") + 1)
	return "sala_" + cid.get_slice("_", cid.get_slice_count("_") - 1)


## La línea `; pieza … cofre …` con esa calidad y ese premio (el resto de sus claves, igual).
static func linea(l: String, cal: String, premio: String) -> String:
	var t: Array = Array(l.split(" ", false)).filter(func(x: String) -> bool: return not (x.begins_with("modelo=") or x.begins_with("da=") or x.begins_with("glifo=")))
	if cal != "comun":
		t.append("modelo=" + cal)
	t.append("glifo=" + premio.substr(6) if premio.begins_with("glifo:") else "da=" + premio)
	return " ".join(PackedStringArray(t))


## Cambia en `lineas` los cofres de `pedidos` ({id de pieza: {cal, da}}). Devuelve las líneas nuevas.
static func en_lineas(lineas: Variant, pedidos: Dictionary) -> Array:
	var res: Array = []
	for l in lineas:
		var t: PackedStringArray = String(l).split(" ", false)
		if t.size() > 4 and t[1] == "pieza" and t[3] == "cofre" and pedidos.has(t[2]):
			if String(pedidos[t[2]]["da"]) == QUITADO:
				continue
			l = linea(l, String(pedidos[t[2]]["cal"]), String(pedidos[t[2]]["da"]))
		res.append(l)
	return res
