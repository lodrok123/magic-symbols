extends "res://herramientas/escenario_base.gd"
## Qué mallas pesan dentro del vestido del piloto (VestidoV4) de la cabaña, y si el coste de GPU deriva con el tiempo.
## Sin --headless, con --fixed-fps 30.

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
	var escena := OS.get_environment("ESCENA_COSTE")
	await cargar(escena if escena != "" else "res://laboratorios/CabanaPintada.tscn", false)
	await avanzar(60)
	var v4: Node = maqueta.get("_v4")
	print("VESTIDO ", v4.name, " hijos ", v4.get_child_count(), " árboles del lugar ", maqueta.get("_arboles_puestos"), " modo árboles ", maqueta.get("arboles_lugar"))
	var grupos := {}
	for g in v4.find_children("*", "GeometryInstance3D", true, false):
		var malla: Mesh = null
		var n := 1
		if g is MeshInstance3D:
			malla = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh:
			malla = g.multimesh.mesh
			n = g.multimesh.instance_count if g.multimesh.visible_instance_count < 0 else g.multimesh.visible_instance_count
		if malla == null:
			continue
		var clave := malla.resource_path if malla.resource_path != "" else (malla.resource_name if malla.resource_name != "" else str(g.name))
		var t := _tri(malla)
		var e = grupos.get(clave, {"tri_malla": t, "copias": 0, "sombra": 0, "ejemplo": str(v4.get_path_to(g)), "clase": g.get_class()})
		e["copias"] += n
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			e["sombra"] += n
		grupos[clave] = e
	var lista := []
	for k in grupos:
		var e = grupos[k]
		e["clave"] = k
		e["total"] = e["tri_malla"] * e["copias"]
		lista.append(e)
	lista.sort_custom(func(a, b): return a["total"] > b["total"])
	var suma := 0
	for e in lista:
		suma += e["total"]
	print("TOTAL vestido %d tri en %d mallas distintas" % [suma, lista.size()])
	for e in lista.slice(0, 25):
		print("MALLA %9d tri = %7d x %4d (sombra %4d) %s  [%s %s]" % [e["total"], e["tri_malla"], e["copias"], e["sombra"], e["clave"], e["clase"], e["ejemplo"]])
	# Deriva: misma vista, sin tocar nada, 60 s
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	colocar_jugador(Vector2i(13, 16))
	maqueta._camara_salto = true
	for s in 12:
		var gpu := PackedFloat64Array()
		for i in 150:
			await process_frame
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		gpu.sort()
		print("DERIVA t=%3ds gpu mediana %6.2f p90 %6.2f nodos %d" % [(s + 1) * 5, gpu[75], gpu[135], root.get_tree().get_node_count()])
