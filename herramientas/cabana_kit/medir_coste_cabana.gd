extends "res://herramientas/escenario_base.gd"
## Desglose del coste de render de la cabaña pintada (17/12/2026).
## Apaga una cosa cada vez y la compara con una base medida justo antes (la escena deriva si no).
## Mide el tiempo de GPU del viewport, no el de pared (topado). Sin --headless:
##   Godot_console --path E:\magic-symbols --fixed-fps 30 --script res://herramientas/cabana_kit/medir_coste_cabana.gd
## Otra escena: variable de entorno ESCENA_COSTE=res://...tscn. Salida: output/coste_cabana/coste.json

const DIR := "res://output/coste_cabana/"
var rid: RID
var filas := []

func _medir(n := 30) -> Dictionary:
	await avanzar(5)
	var gpu := PackedFloat64Array()
	for i in n:
		await process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	gpu.sort()
	var vis := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
	var som := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
	var dc := RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
	var pr := RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
	return {"gpu": gpu[n / 2], "dc": RenderingServer.viewport_get_render_info(rid, vis, dc), "dc_sombra": RenderingServer.viewport_get_render_info(rid, som, dc),
		"tri": RenderingServer.viewport_get_render_info(rid, vis, pr), "tri_sombra": RenderingServer.viewport_get_render_info(rid, som, pr)}

func _prueba(nombre: String, quitar: Callable, poner: Callable) -> void:
	var a := await _medir()
	quitar.call()
	var b := await _medir()
	poner.call()
	var f := {"nombre": nombre, "base": a["gpu"], "sin": b["gpu"], "ahorro": a["gpu"] - b["gpu"],
		"tri_menos": a["tri"] - b["tri"], "tri_sombra_menos": a["tri_sombra"] - b["tri_sombra"], "dc_menos": a["dc"] - b["dc"], "dc_sombra_menos": a["dc_sombra"] - b["dc_sombra"]}
	filas.append(f)
	print("SIN %-48s base %6.2f sin %6.2f ahorra %6.2f ms | tri -%d tri_sombra -%d dc -%d dc_sombra -%d" % [nombre, f["base"], f["sin"], f["ahorro"], f["tri_menos"], f["tri_sombra_menos"], f["dc_menos"], f["dc_sombra_menos"]])

func _geo(raiz: Node) -> Array:
	var r := raiz.find_children("*", "GeometryInstance3D", true, false)
	if raiz is GeometryInstance3D:
		r.append(raiz)
	return r

func _sombras(lista: Array, guardado: Dictionary, quitar: bool) -> void:
	for g in lista:
		if quitar:
			guardado[g] = g.cast_shadow
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif guardado.has(g):
			g.cast_shadow = guardado[g]

func _tri_malla(m: Mesh) -> int:
	if m == null:
		return 0
	var t := 0
	for s in m.get_surface_count():
		var a = m.surface_get_arrays(s)
		t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
	return t

func _stats(raiz: Node) -> String:
	var tri := 0
	var tri_som := 0
	var n := 0
	for g in _geo(raiz):
		var t := 0
		if g is MeshInstance3D:
			t = _tri_malla(g.mesh)
		elif g is MultiMeshInstance3D and g.multimesh:
			t = _tri_malla(g.multimesh.mesh) * g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else _tri_malla(g.multimesh.mesh) * g.multimesh.instance_count
		n += 1
		tri += t
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			tri_som += t
	return "geometrías %d tri %d (con sombra %d)" % [n, tri, tri_som]

func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	var escena := OS.get_environment("ESCENA_COSTE")
	await cargar(escena if escena != "" else "res://laboratorios/CabanaPintada.tscn", false)
	await avanzar(60)
	rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	colocar_jugador(Vector2i(13, 16))
	maqueta._camara_salto = true
	await avanzar(60)
	Engine.time_scale = 0.
	var b := await _medir(60)
	print("BASE gpu %.2f dc %d dc_sombra %d tri %d tri_sombra %d" % [b["gpu"], b["dc"], b["dc_sombra"], b["tri"], b["tri_sombra"]])
	_ok("captura", root.get_texture().get_image().save_jpg(DIR + "base.jpg", .9) == OK)

	# Soles y luces con sombra
	for l in root.find_children("*", "Light3D", true, false):
		if l.shadow_enabled and l.is_visible_in_tree():
			print("LUZ ", maqueta.get_path_to(l), " ", l.get_class(), " energía ", l.light_energy, " cull_mask ", l.light_cull_mask, " caster_mask ", l.get("shadow_caster_mask"),
				" modo ", l.get("directional_shadow_mode"), " dist ", l.get("directional_shadow_max_distance"))
			await _prueba("sombra de " + str(l.name), func(): l.shadow_enabled = false, func(): l.shadow_enabled = true)

	# Entorno y viewport
	var env: Environment = maqueta._env
	for p in ["ssao_enabled", "ssil_enabled", "ssr_enabled", "sdfgi_enabled", "glow_enabled", "volumetric_fog_enabled"]:
		if env.get(p):
			await _prueba("entorno." + p, func(): env.set(p, false), func(): env.set(p, true))
	var m0 := root.msaa_3d
	if m0 != Viewport.MSAA_DISABLED:
		await _prueba("MSAA", func(): root.msaa_3d = Viewport.MSAA_DISABLED, func(): root.msaa_3d = m0)

	# Grupos del nivel: ocultar entero y, aparte, solo quitarle la sombra
	for h in maqueta.get_children():
		if not (h is Node3D) or not h.visible or _geo(h).is_empty():
			continue
		print("GRUPO ", h.name, " ", _stats(h))
		await _prueba("grupo " + str(h.name), func(): h.visible = false, func(): h.visible = true)
		var lista := _geo(h).filter(func(g): return g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		if lista.size():
			var guardado := {}
			await _prueba("sombra del grupo " + str(h.name), func(): _sombras(lista, guardado, true), func(): _sombras(lista, guardado, false))

	filas.sort_custom(func(x, y): return x["ahorro"] > y["ahorro"])
	print("---- RESUMEN base %.2f ms de GPU (más ahorro primero)" % b["gpu"])
	for f in filas.slice(0, 20):
		print("  %6.2f ms  %s" % [f["ahorro"], f["nombre"]])
	FileAccess.open(DIR + "coste.json", FileAccess.WRITE).store_string(JSON.stringify({"base": b, "filas": filas}, "\t"))
	Engine.time_scale = 1.
