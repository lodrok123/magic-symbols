extends "res://herramientas/escenario_base.gd"
## Censo de mallas de un nivel (17/12/2026): qué pesa, dónde cuelga y si es MultiMesh o malla suelta; y GPU en la vista de salida.
##   set ESCENA_MEDIDA=res://escenas/PruebaBosqueGen01.tscn
## Sin --headless (los MultiMesh no guardan datos sin ventana), con --fixed-fps 30.

func _tri(m: Mesh) -> int:
	if m == null:
		return 0
	var t := 0
	for s in m.get_surface_count():
		var a = m.surface_get_arrays(s)
		t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
	return t

func _escenario() -> void:
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(OS.get_environment("ESCENA_MEDIDA"), true)
	await avanzar(90)
	var grupos := {}
	for g in maqueta.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var malla: Mesh = null
		var n := 1
		if g is MeshInstance3D:
			malla = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh:
			malla = g.multimesh.mesh
			n = g.multimesh.instance_count if g.multimesh.visible_instance_count < 0 else g.multimesh.visible_instance_count
		if malla == null:
			continue
		var nom := malla.resource_name if malla.resource_name != "" else malla.resource_path.get_file()
		var arriba := str(maqueta.get_path_to(g)).split("/")[0]
		var clave := "%s | %s | %s" % [nom, g.get_class(), arriba]
		var e = grupos.get(clave, {"tri": _tri(malla), "copias": 0, "nodos": 0, "sombra": 0, "lod": g.lod_bias})
		e["copias"] += n
		e["nodos"] += 1
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			e["sombra"] += n
		grupos[clave] = e
	var lista := []
	for k in grupos:
		grupos[k]["clave"] = k
		grupos[k]["total"] = grupos[k]["tri"] * grupos[k]["copias"]
		lista.append(grupos[k])
	lista.sort_custom(func(a, b): return a["total"] > b["total"])
	for e in lista.slice(0, 30):
		print("MALLA %9d tri = %6d x %4d (nodos %4d, sombra %4d)  %s" % [e["total"], e["tri"], e["copias"], e["nodos"], e["sombra"], e["clave"]])
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	await avanzar(30)
	var gpu := PackedFloat64Array()
	for i in 120:
		await process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	gpu.sort()
	var pr := RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
	print("GPU %s %.2f ms tri %d tri_sombra %d" % [OS.get_environment("ESCENA_MEDIDA").get_file(), gpu[60],
		RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, pr),
		RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, pr)])
