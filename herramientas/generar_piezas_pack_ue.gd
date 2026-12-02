extends SceneTree

## GENERADOR GENERAL (2/12/2026) de piezas de un pack de Unreal que vino como proyecto entero, a partir de lo que dejan
## tools/ue_exportar_pack.py (Unreal) y tools/preparar_pack_ue.py (FBX, texturas a 1K y recetas.json). Packs que conoce:
##   fantasy_env    «Fantasy Environment» (East Gate of Stratholme)  -> arte/fantasy_env/piezas/fe_<malla>.tscn
##   stylescape_hd  «Stylescape HD» (naturaleza)                     -> arte/stylescape_hd/piezas/shd_<malla>.tscn
## Crea, sin tocar nada del juego:
##   arte/<pack>/materiales/<clave>.tres    StandardMaterial3D con la receta simple (color, relieve, rugosidad, oclusión, recorte)
##   arte/<pack>/mallas_res/<pieza>_<n>.res las mallas
##   arte/<pack>/piezas/<prefijo>_<malla>.tscn con el formato de arte/piezas: raíz con metadata y `modelo/malla_<n>`
##   arte/<pack>/indice.json                pieza -> ruta de Unreal, carpeta, caja, triángulos, materiales
## Los materiales son StandardMaterial3D A PROPÓSITO: es lo que el juego convierte a su material (el que se quema, se moja, se hiela).
## No llevan el grafo del maestro de Unreal (viento, translucidez de las hojas, musgo pintado por vértices): eso es portar cada maestro.
## Escala del juego: 0,575 u por metro (como Stylescape: Ruins y Pure Nature). Sin colisión (el bloqueo lo decide el mapa).
## Reejecutable: sobrescribe.
##   godot --headless --path . --script res://herramientas/generar_piezas_pack_ue.gd -- fantasy_env
##   godot --headless --path . --script res://herramientas/generar_piezas_pack_ue.gd -- stylescape_hd

const ESCALA: float = 0.575
## Poner las texturas de rugosidad y de metal del pack. Apagado el 3/12 (ver _material): rocas mojadas y metal negro en el juego.
const USAR_RUGOSIDAD_Y_METAL: bool = false
const PACKS: Dictionary = {
	"fantasy_env": {"prefijo": "fe", "origen": "Fantasy Environment (East Gate of Stratholme, Unreal)"},
	"stylescape_hd": {"prefijo": "shd", "origen": "Stylescape HD (Fab, Unreal)"},
}
const CANAL: Dictionary = {"r": BaseMaterial3D.TEXTURE_CHANNEL_RED, "g": BaseMaterial3D.TEXTURE_CHANNEL_GREEN,
	"b": BaseMaterial3D.TEXTURE_CHANNEL_BLUE, "a": BaseMaterial3D.TEXTURE_CHANNEL_ALPHA}

var _raiz: String = ""
var _recetas: Dictionary = {}
var _guardados: Dictionary = {}
var _sin_color: Dictionary = {}


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty() or not PACKS.has(args[0]):
		print("FALLO  di qué pack: -- ", ", ".join(PACKS.keys()))
		quit(1)
		return
	var pack: String = args[0]
	_raiz = "res://arte/%s/" % pack
	if not FileAccess.file_exists(_raiz + "recetas.json"):
		print("FALLO  no hay %srecetas.json: antes, tools/preparar_pack_ue.py %s e importar" % [_raiz, pack])
		quit(1)
		return
	var informe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_raiz + "informe.json"))
	_recetas = JSON.parse_string(FileAccess.get_file_as_string(_raiz + "recetas.json"))
	for d in ["materiales", "mallas_res", "piezas"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_raiz + d))
	var indice: Dictionary = {}
	var total: int = 0
	for ruta in informe["mallas"]:
		total += 1
		var r: Dictionary = _pieza(String(ruta), informe["mallas"][ruta], PACKS[pack])
		if not r.is_empty():
			indice[r["id"]] = r
	var f := FileAccess.open(_raiz + "indice.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(indice, " "))
	f.close()
	for k in _sin_color:
		print("AVISO  material sin textura de color (sale gris): %s  (maestro %s)" % [k, _sin_color[k]])
	print("RESULTADO %s piezas=%d de %d · materiales=%d · sin color=%d" % [pack, indice.size(), total, _guardados.size(), _sin_color.size()])
	quit(0 if indice.size() == total else 1)


func _tex(nombre) -> Texture2D:
	if nombre == null or String(nombre) == "":
		return null
	var ruta: String = _raiz + "texturas/" + String(nombre) + ".png"
	return load(ruta) if ResourceLoader.exists(ruta) else null


func _material(clave: String) -> Material:
	if _guardados.has(clave):
		return _guardados[clave]
	if not _recetas.has(clave):
		return null
	var r: Dictionary = _recetas[clave]
	var sm := StandardMaterial3D.new()
	sm.resource_name = clave
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sm.roughness = 0.85
	sm.albedo_texture = _tex(r["albedo"])
	if sm.albedo_texture == null:
		sm.albedo_color = Color(0.6, 0.6, 0.6)
		_sin_color[clave] = r["padre"]
	else:
		var t: Array = r["tinte"]
		sm.albedo_color = Color(float(t[0]), float(t[1]), float(t[2])).linear_to_srgb()   # los colores de Unreal son lineales
	var normal: Texture2D = _tex(r["normal"])
	if normal != null:
		sm.normal_enabled = true
		sm.normal_texture = normal
	# 3/12, visto en escenas/PruebaMazmorraPacks: con la textura de rugosidad del pack las rocas de Stylescape HD salían brillantes, como mojadas
	# (lo mismo que pasó con Stylescape: Ruins: su rugosidad es muy baja y en Unreal la corrige el maestro), y con la de metal los herrajes,
	# cofres y espadas de Fantasy salían NEGROS (el juego no tiene reflejos de entorno que les den color). Las dos se dejan sin poner: todo mate.
	if USAR_RUGOSIDAD_Y_METAL and r["rugosidad"] != null and _tex(r["rugosidad"][0]) != null:
		sm.roughness = 1.0
		sm.roughness_texture = _tex(r["rugosidad"][0])
		sm.roughness_texture_channel = CANAL[r["rugosidad"][1]]
	if r["oclusion"] != null and _tex(r["oclusion"][0]) != null:
		sm.ao_enabled = true
		sm.ao_texture = _tex(r["oclusion"][0])
		sm.ao_texture_channel = CANAL[r["oclusion"][1]]
	if USAR_RUGOSIDAD_Y_METAL and r["metal"] != null and _tex(r["metal"][0]) != null:
		sm.metallic = 1.0
		sm.metallic_texture = _tex(r["metal"][0])
		sm.metallic_texture_channel = CANAL[r["metal"][1]]
	if _tex(r["emision"]) != null:
		sm.emission_enabled = true
		sm.emission_texture = _tex(r["emision"])
	if r["recorte"]:
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		sm.alpha_scissor_threshold = 0.5
	if r["dos_caras"]:
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ruta: String = _raiz + "materiales/" + clave + ".tres"
	ResourceSaver.save(sm, ruta)
	_guardados[clave] = load(ruta)
	return _guardados[clave]


func _xf(n: Node, raiz: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != raiz:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func _pieza(ruta: String, d: Dictionary, conf: Dictionary) -> Dictionary:
	var partes: PackedStringArray = ruta.split("/")
	var carpeta_pack: String = partes[2]                            # StylescapeHD
	var nombre: String = partes[partes.size() - 1]                  # SM_Maple_01
	var id: String = "%s_%s" % [conf["prefijo"], nombre.trim_prefix("SM_").to_lower()]
	var carpeta: String = "/".join(partes.slice(3, partes.size() - 1))   # Foliage/Forest
	var ps: PackedScene = load(_raiz + "mallas/" + String(d["fbx"])) as PackedScene
	if ps == null:
		print("FALLO  no se importó ", d["fbx"])
		return {}
	var esc: Node = ps.instantiate()
	var raiz := Node3D.new()
	raiz.name = id
	raiz.set_meta("id", id)
	raiz.set_meta("bloquea", false)
	raiz.set_meta("reactivo", false)
	raiz.set_meta("origen", conf["origen"])
	raiz.set_meta("pack", carpeta_pack)
	raiz.set_meta("pieza_original", nombre)
	raiz.set_meta("carpeta", carpeta)
	var modelo := Node3D.new()
	modelo.name = "modelo"
	modelo.scale = Vector3.ONE * ESCALA
	raiz.add_child(modelo)
	modelo.owner = raiz
	var caja := AABB()
	var n: int = 0
	var tris: int = 0
	var mats_usados: Array = []
	var recorte: bool = false
	for mi_orig in esc.find_children("*", "MeshInstance3D", true, false):
		var malla: Mesh = (mi_orig as MeshInstance3D).mesh
		var xf: Transform3D = _xf(mi_orig, esc)
		var ruta_malla: String = _raiz + "mallas_res/%s_%d.res" % [id, n]
		ResourceSaver.save(malla, ruta_malla)
		malla = load(ruta_malla) as Mesh
		var mi := MeshInstance3D.new()
		mi.name = "malla_%d" % n
		mi.mesh = malla
		mi.transform = xf
		modelo.add_child(mi)
		mi.owner = raiz
		for s in range(malla.get_surface_count()):
			var orig: Material = malla.surface_get_material(s)
			var clave: String = carpeta_pack + "__" + (orig.resource_name if orig != null else "")
			var mat: Material = _material(clave)
			if mat != null:
				mi.set_surface_override_material(s, mat)
				recorte = recorte or bool(_recetas[clave]["recorte"])
			mats_usados.append(clave.trim_prefix(carpeta_pack + "__"))
			if malla is ArrayMesh:
				var num: int = (malla as ArrayMesh).surface_get_array_index_len(s)
				tris += (num if num > 0 else (malla as ArrayMesh).surface_get_array_len(s)) / 3
		var c: AABB = (modelo.transform * xf) * malla.get_aabb()
		caja = c if n == 0 else caja.merge(c)
		n += 1
	esc.free()
	raiz.set_meta("inflamable", recorte)      # lo que lleva hojas o hierba; provisional, lo decide el uso
	raiz.set_meta("caja", caja)
	var emp := PackedScene.new()
	emp.pack(raiz)
	var err: int = ResourceSaver.save(emp, _raiz + "piezas/" + id + ".tscn")
	raiz.free()
	if err != OK or n == 0:
		print("FALLO  no se pudo guardar %s (mallas %d)" % [id, n])
		return {}
	print("OK     %-40s %6.2f x %6.2f x %6.2f u  %6d tri  %s" % [id, caja.size.x, caja.size.y, caja.size.z, tris, str(mats_usados)])
	return {"id": id, "ruta_ue": ruta, "carpeta": carpeta, "triangulos": tris, "materiales": mats_usados, "recorte": recorte,
		"caja": [caja.position.x, caja.position.y, caja.position.z, caja.size.x, caja.size.y, caja.size.z]}
