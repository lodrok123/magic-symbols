extends SceneTree
## 26/12/2026 · PASO 1 del camino de gestos del Canouro (Godot → Blender → Godot). Saca a GLB el jefe (esqueleto con «Jaw», malla y los clips de
## presentacion/canouro_acciones.res) y `meta.json` (escala del combate, desfase y punta del morro). No carga ningún nivel.
##   tools\Godot_v4.7.2-stable_win64.exe --headless --path . --log-file <ruta absoluta>.log --script res://herramientas/exportar_gestos_canouro.gd
## Salida: output/canouro_gestos/canouro_base.glb y meta.json. Siguen herramientas/blender/canouro_gestos/lanzar.ps1 e herramientas/importar_gestos_canouro.gd.
## Los clips C34…C36 que ya estén en la biblioteca NO se exportan: se generan siempre de cero a partir de los antiguos.

const SALIDA := "res://output/canouro_gestos"
const NUEVOS := ["C34", "C35", "C36"]
const Tamano = preload("res://presentacion/canouro_tamano.gd")
## 27/12/2026 · El tamaño con el que se hicieron los gestos (1,07 × 1,7 = 1,819 u de alto). gestos.py define C34…C36 en unidades de este
## meta.json: si saliera al tamaño actual del jefe (1,9), al regenerarlos cambiarían. NO seguir al tamaño del combate.
const TAMANO_DE_LOS_GESTOS := 1.70


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	Tamano.JEFE = TAMANO_DE_LOS_GESTOS
	var actor: Node3D = load("res://presentacion/canouro_actor.gd").new()
	root.add_child(actor)
	actor.call("montar")
	await process_frame
	var pj: Node3D = actor.get("pj")
	var sk: Skeleton3D = actor.get("sk")
	var cuerpo: Mesh = load("res://presentacion/canouro_mandibula.res")

	# El reproductor del actor lleva la biblioteca entera: se cambia por una copia con solo los gestos antiguos.
	var ap: AnimationPlayer = actor.get("ap")
	ap.stop()
	ap.free()
	var lib: AnimationLibrary = load("res://presentacion/canouro_acciones.res")
	var copia := AnimationLibrary.new()
	for c in lib.get_animation_list():
		if not NUEVOS.has(String(c).substr(0, 3)):
			copia.add_animation(c, lib.get_animation(c))
	var ap2 := AnimationPlayer.new()
	sk.add_child(ap2)
	ap2.root_node = NodePath("..")
	ap2.add_animation_library("", copia)
	sk.reset_bone_poses()                                        # los nodos del GLB llevan la pose actual: tiene que ser el reposo

	var modelo: Node = sk
	while modelo.get_parent() != pj:
		modelo = modelo.get_parent()
	var escala := pj.scale.x
	var origen := (pj.global_transform.affine_inverse() * sk.global_transform).origin * escala

	# Morro: el vértice más adelantado del cuerpo, en el espacio del esqueleto (en reposo).
	var morro := Vector3(0, 0, -INF)
	for s in cuerpo.get_surface_count():
		for v: Vector3 in cuerpo.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			if v.z > morro.z:
				morro = v
	var meta := {"escala": escala, "origen": [origen.x, origen.y, origen.z], "morro": [morro.x, morro.y, morro.z], "clips": []}
	for c in copia.get_animation_list():
		meta.clips.append(String(c))
	var f := FileAccess.open(SALIDA + "/meta.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()

	_materiales_planos(modelo)
	var doc := GLTFDocument.new()
	doc.visibility_mode = GLTFDocument.VISIBILITY_MODE_EXCLUDE
	var est := GLTFState.new()
	var e := doc.append_from_scene(modelo, est)
	if e == OK:
		e = doc.write_to_filesystem(est, ProjectSettings.globalize_path(SALIDA) + "/canouro_base.glb")
	print("GESTOS: escala %.6f · %d clips · GLB %s (error %d)" % [escala, meta.clips.size(), SALIDA, e])
	quit(0 if e == OK else 1)


## El GLB no entiende los sombreadores del juego: material estándar con la primera textura de color.
func _materiales_planos(n: Node) -> void:
	for v in n.find_children("*", "MeshInstance3D", true, false):
		var mi := v as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mt: Material = mi.get_active_material(i)
			if mt is ShaderMaterial:
				var st := StandardMaterial3D.new()
				for q in (mt as ShaderMaterial).shader.get_shader_uniform_list():
					var val: Variant = (mt as ShaderMaterial).get_shader_parameter(q["name"])
					if val is Texture2D and st.albedo_texture == null and not String(q["name"]).to_lower().contains("norm"):
						st.albedo_texture = val
				mi.material_override = null
				mi.set_surface_override_material(i, st)
