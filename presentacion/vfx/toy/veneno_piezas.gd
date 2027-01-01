extends RefCounted

## MALLAS Y COLORES DEL VENENO DEL DRUIDA Y LA SETA (27/12/2026). Las mallas salen de `herramientas/blender/vfx_veneno/` (GLB en `mallas/veneno/`).
## LA PALETA VIVE AQUÍ Y SOLO AQUÍ: los shaders `veneno_*` la reciben con `material()`. Luz lima ácido, medio verde oliva, sombra CIRUELA (la del sombrero). Sin blanco ni negro puros.
## Se usa con `const Veneno = preload("res://presentacion/vfx/toy/veneno_piezas.gd")`: al precargar el guion se precargan las mallas (sin tirones al primer uso).

const LUZ: Color = Color(0.71, 0.91, 0.12)
const MEDIO: Color = Color(0.37, 0.51, 0.07)
const SOMBRA: Color = Color(0.25, 0.10, 0.28)
const HONDO: Color = Color(0.14, 0.06, 0.17)
const CLARO: Color = Color(0.89, 0.98, 0.42)

const DIR: String = "res://presentacion/vfx/toy/mallas/veneno/"
const GLB: Dictionary = {
	"bola_gas": preload("res://presentacion/vfx/toy/mallas/veneno/bola_gas.glb"),
	"llamas_bola": preload("res://presentacion/vfx/toy/mallas/veneno/llamas_bola.glb"),
	"chorro": preload("res://presentacion/vfx/toy/mallas/veneno/chorro.glb"),
	"seta_pie": preload("res://presentacion/vfx/toy/mallas/veneno/seta_pie.glb"),
	"seta_pie_marchito": preload("res://presentacion/vfx/toy/mallas/veneno/seta_pie_marchito.glb"),
	"seta_sombrero": preload("res://presentacion/vfx/toy/mallas/veneno/seta_sombrero.glb"),
	"seta_sombrero_quemado": preload("res://presentacion/vfx/toy/mallas/veneno/seta_sombrero_quemado.glb"),
	"seta_sombrero_marchito": preload("res://presentacion/vfx/toy/mallas/veneno/seta_sombrero_marchito.glb"),
	"seta_mota": preload("res://presentacion/vfx/toy/mallas/veneno/seta_mota.glb"),
	"corona_1": preload("res://presentacion/vfx/toy/mallas/veneno/corona_1.glb"),
	"corona_2": preload("res://presentacion/vfx/toy/mallas/veneno/corona_2.glb"),
	"corona_3": preload("res://presentacion/vfx/toy/mallas/veneno/corona_3.glb"),
	"corona_4": preload("res://presentacion/vfx/toy/mallas/veneno/corona_4.glb"),
	
	"gota_b": preload("res://presentacion/vfx/toy/mallas/veneno/gota_b.glb"),
	"charco": preload("res://presentacion/vfx/toy/mallas/veneno/charco.glb"),
	"espina": preload("res://presentacion/vfx/toy/mallas/veneno/espina.glb"),
	"jirones_dardo": preload("res://presentacion/vfx/toy/mallas/veneno/jirones_dardo.glb"),
	"llama_orbe": preload("res://presentacion/vfx/toy/mallas/veneno/llama_orbe.glb"),
	"mancha_nube": preload("res://presentacion/vfx/toy/mallas/veneno/mancha_nube.glb"),
	"anillos_aviso": preload("res://presentacion/vfx/toy/mallas/veneno/anillos_aviso.glb"),
}
const SH: Dictionary = {
	"chorro": preload("res://presentacion/vfx/toy/veneno_chorro.gdshader"),
	"bola": preload("res://presentacion/vfx/toy/veneno_bola.gdshader"),
	"humo_hoja": preload("res://presentacion/vfx/toy/veneno_humo_hoja.gdshader"),
	"liquido": preload("res://presentacion/vfx/toy/veneno_liquido.gdshader"),
	"pintado": preload("res://presentacion/vfx/toy/veneno_pintado.gdshader"),
	"suelo": preload("res://presentacion/vfx/toy/veneno_suelo.gdshader"),
}

## Las hojas de humo (máscaras renderizadas como volumen) y el ruido fino que las deshace.
const HOJAS: Array = [preload("res://presentacion/vfx/toy/mallas/veneno/humo_hoja_a.png"), preload("res://presentacion/vfx/toy/mallas/veneno/humo_hoja_b.png"),
	preload("res://presentacion/vfx/toy/mallas/veneno/humo_hoja_c.png"), preload("res://presentacion/vfx/toy/mallas/veneno/humo_hoja_rastrera.png")]
const GRANO: Texture2D = preload("res://assets/vfx/lelu_noise/T_CloudNoise_Tiled.png")
const RASTRERA: int = 3
## ENCUADRE de las hojas (igual que en `humo_sim.py`); lo leen también las demás hojas-cartel (polvo de pasos).
const ORTO_HOJA: float = 2.35     ## u que abarca un fotograma
const SUBE_HOJA: float = 0.52     ## del punto de apoyo al centro del fotograma (la cámara de la hoja mira 0,60 sobre el suelo, a 30°)

static var _cartel: QuadMesh = null

static var _mallas: Dictionary = {}


## MultiMesh de `n` carteles de humo. Cada instancia se coloca con su punto de apoyo en el suelo de la masa; la escala es el radio aproximado de la bocanada.
static func humo(nombre: String, n: int, extra: Dictionary = {}) -> MultiMeshInstance3D:
	if _cartel == null:
		_cartel = QuadMesh.new()
		_cartel.size = Vector2(ORTO_HOJA, ORTO_HOJA)
		_cartel.center_offset = Vector3(0.0, SUBE_HOJA, 0.0)
	var mat: ShaderMaterial = material("humo_hoja", extra)
	for i in 4:
		mat.set_shader_parameter(["hoja_a", "hoja_b", "hoja_c", "hoja_r"][i], HOJAS[i])
	mat.set_shader_parameter("grano", GRANO)
	return multi(nombre, _cartel, n, mat)


## Las bocanadas `lista` ({p, tam, alfa, f, tinte, var, semilla}) de detrás adelante; las instancias que sobran, escondidas.
static func pinta_humo(mi: MultiMeshInstance3D, lista: Array) -> void:
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["p"] as Vector3).z < (b["p"] as Vector3).z)
	var mm: MultiMesh = mi.multimesh
	for i in mm.instance_count:
		if i >= lista.size() or float(lista[i]["alfa"]) <= 0.005:
			esconder(mm, i)
			mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
			continue
		var s: Dictionary = lista[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(float(s["tam"]), 0.001)), s["p"]))
		mm.set_instance_custom_data(i, Color(float(s["alfa"]), float(s["f"]), float(s.get("tinte", 0.0)), float(int(s["var"])) + clampf(float(s.get("semilla", 0.5)), 0.0, 0.99)))


## La malla `objeto` (o la primera) del GLB `nombre`.
static func malla(nombre: String, objeto: String = "") -> Mesh:
	if not _mallas.has(nombre):
		var d: Dictionary = {}
		var e: Node = (GLB[nombre] as PackedScene).instantiate()
		var lista: Array = e.find_children("*", "MeshInstance3D", true, false)
		if e is MeshInstance3D:
			lista.append(e)
		for n in lista:
			var mi: MeshInstance3D = n
			d[String(mi.name)] = mi.mesh
			if not d.has(""):
				d[""] = mi.mesh
		e.free()
		_mallas[nombre] = d
	return (_mallas[nombre] as Dictionary).get(objeto, (_mallas[nombre] as Dictionary)[""])


## Material de uno de los shaders de veneno, con la paleta puesta.
static func material(cual: String, extra: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH[cual]
	m.set_shader_parameter("luz", LUZ)
	m.set_shader_parameter("medio", MEDIO)
	m.set_shader_parameter("sombra", SOMBRA)
	m.set_shader_parameter("hondo", HONDO)
	m.set_shader_parameter("claro", CLARO)
	for k in extra:
		m.set_shader_parameter(k, extra[k])
	return m


static func pieza(nombre: String, mat: Material, objeto: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla(nombre, objeto)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## MultiMesh de una malla modelada. Sin color por instancia (el color de vértice son datos): lo de cada instancia va en `custom`
## (x = opacidad, y = erosión 0..1, z = tinte ciruela 0..1, w = fase).
static func multi(nombre: String, malla_: Mesh, n: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malla_
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.name = nombre
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(0, 1, 0, 0))
	return mi


static func esconder(mm: MultiMesh, i: int) -> void:
	mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
