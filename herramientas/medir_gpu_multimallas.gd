extends "res://herramientas/medir_gpu_desglose.gd"
## 26/12/2026 · QUÉ MULTIMALLAS GASTAN LA GPU. CON VENTANA; alrededor de un minuto contando la carga:
##   godot --path . --resolution 1600x900 -s res://herramientas/medir_gpu_multimallas.gd -- [escena=res://escenas/Bosque01C.tscn] [n=16]
## Agrupa las MultiMeshInstance3D visibles por shader, cuenta nodos, copias y triángulos, y mide las que más triángulos tienen alternando con y sin (A/B/A/B).

func _abab(ns: Array) -> Vector2:
	var con: Array = []
	var sin_: Array = []
	for k in 6:
		var quitar: bool = k % 2 == 1
		for x in ns:
			x.visible = not quitar
		for _i in 6:
			await process_frame
		for _i in _n:
			await process_frame
			(sin_ if quitar else con).append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
	for x in ns:
		x.visible = true
	return Vector2(_med(con), _med(sin_))


func _material(g: GeometryInstance3D) -> Material:
	if g.material_override != null:
		return g.material_override
	var m: Mesh = (g as MultiMeshInstance3D).multimesh.mesh
	return m.surface_get_material(0) if m != null and m.get_surface_count() > 0 else null


func _escenario() -> void:
	var escena: String = "res://escenas/Bosque01C.tscn"
	_n = 16
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.trim_prefix("escena=")
		elif a.begins_with("n="):
			_n = int(a.trim_prefix("n="))
	Engine.set_meta("lab_sin_raton", true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await cargar(escena)
	if maqueta == null:
		return
	Engine.max_fps = 0
	_vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	await avanzar(60)
	var cam: Camera3D = root.get_camera_3d()
	var planos: Array = cam.get_frustum()
	var grupos: Dictionary = {}
	var tri_malla: Dictionary = {}
	for g in _visibles("MultiMeshInstance3D"):
		var mmi: MultiMeshInstance3D = g
		var mm: MultiMesh = mmi.multimesh
		if mm == null or mm.mesh == null:
			continue
		if not tri_malla.has(mm.mesh):
			var t: int = 0
			for s in mm.mesh.get_surface_count():
				if mm.mesh is ArrayMesh:
					var il: int = (mm.mesh as ArrayMesh).surface_get_array_index_len(s)
					t += (il if il > 0 else (mm.mesh as ArrayMesh).surface_get_array_len(s)) / 3
				else:
					t += 2
			tri_malla[mm.mesh] = t
		var copias: int = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		var caja: AABB = mmi.global_transform * mmi.get_aabb()
		var dentro: bool = true
		for pl in planos:
			if (pl as Plane).is_point_over(caja.get_support(-(pl as Plane).normal)):
				dentro = false
				break
		var k: String = _shader_de(g)
		if not grupos.has(k):
			grupos[k] = {"ns": [], "copias": 0, "tri": 0, "vista": 0, "tri_vista": 0}
		var d: Dictionary = grupos[k]
		d["ns"].append(g)
		d["copias"] += copias
		d["tri"] += copias * int(tri_malla[mm.mesh])
		if dentro:
			d["vista"] += 1
			d["tri_vista"] += copias * int(tri_malla[mm.mesh])
	var ks: Array = grupos.keys()
	ks.sort_custom(func(a, b): return grupos[a]["tri_vista"] > grupos[b]["tri_vista"])
	print("@@ESCENA %s  shaders de multimalla: %d" % [escena, ks.size()])
	for k in ks.slice(0, 11):
		var d: Dictionary = grupos[k]
		var r: Vector2 = await _abab(d["ns"])
		var ej: MultiMeshInstance3D = d["ns"][0]
		for x in d["ns"]:                                   # un ejemplo que sí se vea
			if x.multimesh.instance_count > ej.multimesh.instance_count:
				ej = x
		var mat: Material = _material(ej)
		var extra: String = ""
		if mat is ShaderMaterial:
			var cod: String = (mat as ShaderMaterial).shader.code
			var i: int = cod.find("render_mode")
			extra = cod.substr(i, 90).get_slice(";", 0).replace("\n", " ") + (" DISCARD" if cod.contains("discard") else "") + (" ALPHA" if cod.contains("ALPHA =") else "") \
				+ (" A2C" if cod.contains("ALPHA_ANTIALIASING") else "") + " texturas=%d" % cod.count("texture(")
		print("@@ %6.2f ms (%5.2f -> %5.2f) nodos %4d (en vista %3d) copias %6d tri %8d (vista %7d) | %s | %s | %s | sombra=%d fin=%.0f" % [r.x - r.y, r.x, r.y, d["ns"].size(), d["vista"], d["copias"], d["tri"],
			d["tri_vista"], k, extra, str(ej.get_path()).trim_prefix("/root/").left(110), ej.cast_shadow, ej.visibility_range_end])
	print("@@FIN")
