class_name EstiloComunV7
extends RefCounted
## ESTILO COMÚN (6/12/2026, a petición de Pablo: «tenemos muchos packs con estilos distintos, unifícalos»).
## Un solo embudo de materiales para piezas de CUALQUIER pack: cada superficie se clasifica en una familia (follaje, corteza, piedra, objeto)
## y recibe el material de esa familia, con la carta de color y la respuesta a la luz del piloto V7. El material original solo aporta su textura.
##   EstiloComunV7.unificar(nodo)                 # toda la pieza
##   EstiloComunV7.material(original, pista, mi)  # una superficie
## Lo que emite luz, lo que no recibe luz y lo translúcido de verdad (cristal, llama) se deja como está.

const V7 := "res://presentacion/estilo_comun/"
const CARTA: Dictionary = {
	"follaje": [Color(0.04, 0.13, 0.06), Color(0.14, 0.34, 0.11), Color(0.44, 0.60, 0.16)],
	"helecho": [Color(0.03, 0.12, 0.10), Color(0.07, 0.32, 0.21), Color(0.28, 0.60, 0.33)],
	"piedra": [Color(0.34, 0.32, 0.27), Color(0.84, 0.77, 0.56)],
	"corteza": [Color(0.20, 0.13, 0.09), Color(0.60, 0.40, 0.23)],
	"madera": Color(0.62, 0.40, 0.22),
	"metal": Color(0.50, 0.50, 0.52),
}
const P_PIEDRA := ["rock", "stone", "wall", "brick", "cliff", "roca", "piedra", "muro", "pillar", "stair", "floor", "rubble", "arch", "menhir", "talud", "castro", "granite",
	"cobble", "tower", "ruin", "losa", "petroglifo", "bloque", "escombro", "puente", "bridge", "runico", "boulder"]
const P_CORTEZA := ["bark", "trunk", "log", "stump", "tronco", "branch", "tocon", "smallroot", "raiz", "raices"]
const P_MADERA := ["wood", "barrel", "chest", "door", "plank", "beam", "box", "crate", "cofre", "barril", "caja", "madera", "trolley", "cart", "fence", "valla"]
const P_METAL := ["metal", "iron", "steel", "sword", "shield", "hierro", "torch", "lantern", "chain"]
const P_FLOR := ["flower", "flor", "lupin", "lavender", "daisy", "mushroom", "seta", "petal", "lily", "crystal", "cristal"]
const P_HELECHO := ["fern", "helecho", "elephant", "plant", "vine", "ivy", "grass"]
const P_ARBOL := ["tree", "oak", "birch", "pine", "fir", "elm", "arbol", "roble", "abedul", "olmo", "palm"]

static var _cache: Dictionary = {}
static var _ruido: Texture2D
static var _musgo: Texture2D
static var recuento: Dictionary = {}


static func _tiene(texto: String, palabras: Array) -> bool:
	for p in palabras:
		if texto.contains(p):
			return true
	return false


## Lo que se aprovecha del material original, sea estándar o uno de los shaders portados de los packs (bk_*, piedra_stylescape…).
static func leer(original: Material) -> Dictionary:
	var d := {"tex": null, "color": Color.WHITE, "alfa": false, "vcol": false, "nombres": ""}
	if original is BaseMaterial3D:
		var b := original as BaseMaterial3D
		d["tex"] = b.albedo_texture
		d["color"] = b.albedo_color
		d["alfa"] = b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
		d["vcol"] = b.vertex_color_use_as_albedo
		d["nombres"] = b.resource_name
	elif original is ShaderMaterial and (original as ShaderMaterial).shader != null:
		var sm := original as ShaderMaterial
		var camino := sm.shader.resource_path.get_file()
		for nombre in ["albedo", "tex_color", "textura", "albedo_tex", "texture_albedo"]:
			var v = sm.get_shader_parameter(nombre)
			if v is Texture2D:
				d["tex"] = v
				break
		d["alfa"] = camino.contains("follaje") or camino.contains("alpha") or camino.contains("hoja")
		d["nombres"] = camino
	if d["tex"] != null:
		d["nombres"] += " " + (d["tex"] as Texture2D).resource_path.get_file()
	return d


## Familia de una superficie. Manda el nombre de la malla o del material (tronco, copa, hojas); después, el de la pieza.
static func familia(d: Dictionary, pista: String, malla: String = "") -> String:
	var m := (malla + " " + String(d["nombres"])).to_lower().replace("root scene", "").replace("flora", "")
	var t := pista.to_lower()
	if m.contains("copa"):
		return "copa"
	if _tiene(t, P_FLOR) or _tiene(m, P_FLOR):
		return "objeto"
	if d["alfa"]:
		return "helecho" if _tiene(t, P_HELECHO) or _tiene(m, P_HELECHO) else "follaje"
	if _tiene(m, P_CORTEZA):
		return "corteza"
	for par in [[P_MADERA, "madera"], [P_PIEDRA, "piedra"], [P_CORTEZA, "corteza"], [P_ARBOL, "corteza"], [P_METAL, "metal"]]:
		if _tiene(t, par[0]):
			return par[1]
	for par in [[P_MADERA, "madera"], [P_PIEDRA, "piedra"], [P_METAL, "metal"]]:
		if _tiene(m, par[0]):
			return par[1]
	return "objeto"


static func _recursos() -> void:
	if _ruido == null:
		var r := FastNoiseLite.new()
		r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		r.frequency = 0.02
		var canales: Array[Image] = []
		for i in 3:
			r.seed = 712 + i * 17
			r.frequency = 0.012 * pow(2.2, i)
			canales.append(r.get_seamless_image(256, 256))
		var img := Image.create_empty(256, 256, true, Image.FORMAT_RGB8)
		for y in 256:
			for x in 256:
				img.set_pixel(x, y, Color(canales[0].get_pixel(x, y).r, canales[1].get_pixel(x, y).r, canales[2].get_pixel(x, y).r))
		img.generate_mipmaps()
		_ruido = ImageTexture.create_from_image(img)
	if _musgo == null:
		_musgo = load("res://arte/pure_nature/texturas/PureNature_FantasyForest__T_Moss01_a.png")


## ¿Se deja como está? Lo que emite, lo que no recibe luz y lo translúcido por mezcla (no por recorte).
static func intocable(original: Material) -> bool:
	if original is ShaderMaterial:
		var sh: Shader = (original as ShaderMaterial).shader
		# Los shaders portados de los packs sí se sustituyen; los del juego (agua, personajes, efectos, los v7_*) no.
		return sh == null or not (sh.resource_path.get_file().begins_with("bk_") or sh.resource_path.get_file() == "piedra_stylescape.gdshader")
	if not (original is BaseMaterial3D):
		return true
	var b := original as BaseMaterial3D
	return b.emission_enabled or b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and b.albedo_color.a < 0.95


static func material(original: Material, pista: String, mi: MeshInstance3D = null, ruido: Texture2D = null, plano: bool = false) -> Material:
	if intocable(original):
		return original
	_recursos()
	var d := leer(original)
	var fam := familia(d, pista, (String(mi.name) + " " + mi.mesh.resource_name) if mi != null else "")
	if plano and (fam == "follaje" or fam == "helecho"):
		fam = "objeto"   # hojarasca y plantas rasas: sin volumen de copa; conservan su color, normalizado
	recuento[fam] = int(recuento.get(fam, 0)) + 1
	var con_copa := fam == "follaje" or fam == "helecho"
	var tex: Texture2D = d["tex"]
	var clave := "%s|%s|%s|%s" % [original.resource_path, original.get_instance_id() if original.resource_path == "" else 0, fam, mi.mesh.get_instance_id() if con_copa and mi != null else 0]
	if _cache.has(clave):
		return _cache[clave]
	var sm := ShaderMaterial.new()
	var nz := ruido if ruido != null else _ruido
	if con_copa:
		sm.shader = load(V7 + "v7_follaje.gdshader")
		var tonos: Array = CARTA[fam]
		sm.set_shader_parameter("tono_sombra", tonos[0])
		sm.set_shader_parameter("tono_medio", tonos[1])
		sm.set_shader_parameter("tono_luz", tonos[2])
		sm.set_shader_parameter("textura", tex)
		sm.set_shader_parameter("ruido", nz)
		if mi != null:
			var caja: AABB = mi.mesh.get_aabb()
			var arriba := (mi.global_transform.basis.inverse() * Vector3.UP).normalized() if mi.is_inside_tree() else Vector3.UP
			sm.set_shader_parameter("arriba_local", arriba)
			sm.set_shader_parameter("centro_copa", caja.get_center())
			sm.set_shader_parameter("radio_copa", maxf(caja.size.dot(arriba.abs()) * 0.5, 0.01))
		sm.set_shader_parameter("esferica", 0.80)
	elif fam == "copa":
		sm.shader = load(V7 + "v7_copa.gdshader")
		var tc: Array = CARTA["follaje"]
		sm.set_shader_parameter("ruido", nz)
		sm.set_shader_parameter("tono_sombra", tc[0])
		sm.set_shader_parameter("tono_medio", tc[1])
		sm.set_shader_parameter("tono_luz", tc[2])
	elif fam == "corteza":
		sm.shader = load(V7 + "v7_corteza.gdshader")
		sm.set_shader_parameter("textura", tex)
		sm.set_shader_parameter("usa_textura", tex != null)
		sm.set_shader_parameter("usa_normal", false)
		sm.set_shader_parameter("ruido", nz)
		sm.set_shader_parameter("tono_oscuro", (CARTA["corteza"] as Array)[0])
		sm.set_shader_parameter("tono_claro", (CARTA["corteza"] as Array)[1])
		sm.set_shader_parameter("tono_musgo", Color(0.16, 0.30, 0.10))
		sm.set_shader_parameter("musgo", 0.30)
	elif fam == "piedra":
		sm.shader = load(V7 + "v7_piedra.gdshader")
		sm.set_shader_parameter("ruido", nz)
		sm.set_shader_parameter("textura_musgo", _musgo)
		sm.set_shader_parameter("textura", tex)
		sm.set_shader_parameter("usa_textura", tex != null)
		sm.set_shader_parameter("usa_color", tex == null and mi != null and mi.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR != 0)
		sm.set_shader_parameter("usa_normal", false)
		sm.set_shader_parameter("tono_oscuro", (CARTA["piedra"] as Array)[0])
		sm.set_shader_parameter("tono_claro", (CARTA["piedra"] as Array)[1])
		sm.set_shader_parameter("tono_musgo_a", Color(0.13, 0.26, 0.10))
		sm.set_shader_parameter("tono_musgo_b", Color(0.44, 0.54, 0.18))
		sm.set_shader_parameter("tono_liquen", Color(0.84, 0.78, 0.50))
		sm.set_shader_parameter("musgo", 0.38)
		sm.set_shader_parameter("liquen", 0.22)
		sm.set_shader_parameter("humedad", 0.0)
		sm.set_shader_parameter("color_cielo", Vector3(0.56, 0.58, 0.80))
	else:
		sm.shader = load(V7 + "v7_objeto.gdshader")
		sm.set_shader_parameter("textura", tex)
		sm.set_shader_parameter("usa_textura", tex != null)
		sm.set_shader_parameter("color_base", d["color"])
		sm.set_shader_parameter("usa_color_vertice", d["vcol"])
		sm.set_shader_parameter("corte", 0.42 if d["alfa"] else 0.0)
		if fam == "madera":
			sm.set_shader_parameter("tinte", CARTA["madera"])
			sm.set_shader_parameter("fuerza_tinte", 0.55)
			sm.set_shader_parameter("sat_max", 0.58)
		elif fam == "metal":
			sm.set_shader_parameter("tinte", CARTA["metal"])
			sm.set_shader_parameter("fuerza_tinte", 0.45)
			sm.set_shader_parameter("sat_max", 0.30)
		else:
			sm.set_shader_parameter("sat_max", 0.66)
	sm.set_meta("familia", fam)
	if OS.has_environment("ESTILO_DEPURA"):
		print("ESTILO %s · %s · %s · [%s | %s]" % [pista, (String(mi.name) if mi != null else ""), fam, mi.mesh.resource_name if mi != null else "", d["nombres"]])
	_cache[clave] = sm
	return sm


## Cambia todos los materiales estándar de `nodo` por los de su familia. Devuelve cuántas superficies cambió.
static func unificar(nodo: Node, pista: String = "", ruido: Texture2D = null) -> int:
	var n := 0
	var lista: Array = nodo.find_children("*", "MeshInstance3D", true, false)
	if nodo is MeshInstance3D:
		lista.append(nodo)
	for obj in lista:
		var mi := obj as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var original := mi.get_active_material(i)
			if original != null and not intocable(original):
				mi.set_surface_override_material(i, material(original, pista, mi, ruido))
				n += 1
	return n