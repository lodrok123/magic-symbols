extends RefCounted
## MALLAS DE NATURALEZA DEL CHAMÁN (27/12/2026), modeladas con `herramientas/blender/vfx_naturaleza/hacer.py`. Se precargan con el script (sin tirón al primer uso).
## `malla(nombre)` devuelve la malla; `instancia(nombre, material)` un MeshInstance3D sin sombra; `multi(nombre, n, material)` un MultiMesh con datos por instancia
## (INSTANCE_CUSTOM = crece · marchito · erosión · quema).

const ESCENAS: Dictionary = {
	"hoja_a": preload("res://presentacion/vfx/toy/mallas/naturaleza/hoja_a.glb"),
	"hoja_b": preload("res://presentacion/vfx/toy/mallas/naturaleza/hoja_b.glb"),
	"hoja_c": preload("res://presentacion/vfx/toy/mallas/naturaleza/hoja_c.glb"),
	"helecho": preload("res://presentacion/vfx/toy/mallas/naturaleza/helecho.glb"),
	"brote": preload("res://presentacion/vfx/toy/mallas/naturaleza/brote.glb"),
	"zarcillo_a": preload("res://presentacion/vfx/toy/mallas/naturaleza/zarcillo_a.glb"),
	"zarcillo_b": preload("res://presentacion/vfx/toy/mallas/naturaleza/zarcillo_b.glb"),
	"zarcillo_rastrero": preload("res://presentacion/vfx/toy/mallas/naturaleza/zarcillo_rastrero.glb"),
	"brote_curvo": preload("res://presentacion/vfx/toy/mallas/naturaleza/brote_curvo.glb"),
	"flor": preload("res://presentacion/vfx/toy/mallas/naturaleza/flor.glb"),
	"cruz": preload("res://presentacion/vfx/toy/mallas/naturaleza/cruz.glb"),
	"jiron_a": preload("res://presentacion/vfx/toy/mallas/naturaleza/jiron_a.glb"),
	"jiron_b": preload("res://presentacion/vfx/toy/mallas/naturaleza/jiron_b.glb"),
	"jiron_c": preload("res://presentacion/vfx/toy/mallas/naturaleza/jiron_c.glb"),
}

static var _mallas: Dictionary = {}


static func malla(nombre: String) -> Mesh:
	if not _mallas.has(nombre):
		var raiz: Node = (ESCENAS[nombre] as PackedScene).instantiate()
		var encontrados: Array = raiz.find_children("*", "MeshInstance3D", true, false)
		if raiz is MeshInstance3D:
			encontrados.append(raiz)
		_mallas[nombre] = (encontrados[0] as MeshInstance3D).mesh
		raiz.free()
	return _mallas[nombre]


static func instancia(nombre: String, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla(nombre)
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2.0
	return mi


static func multi(nombre: String, n: int, material: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malla(nombre)
	mm.instance_count = n
	for i in n:
		ocultar(mm, i)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	return mi


static func ocultar(mm: MultiMesh, i: int) -> void:
	mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -1000, 0)))
