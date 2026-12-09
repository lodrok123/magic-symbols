extends "res://herramientas/escenario_base.gd"
## Capturas de la sala de muestra de la identidad de la cueva (7/12/2026). NECESITA VENTANA.
##
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/captura_muestra_identidad_cueva.gd -- [medir] [vistas=1,3]
##
## Deja en docs/capturas/identidad_cueva_2026-12-07/ `<vista>_muestra.png` y `<vista>_sin.png` (la misma vista sin la capa) y `capturas.json`.
const DIR := "res://docs/capturas/identidad_cueva_2026-12-07"
## [nombre, casilla de la jugadora, giro de cámara (°), preajuste de la cámara A]
const VISTAS: Array = [
	["01_sala", Vector2i(65, 17), 0.0, 3],
	["02_entrada_oeste", Vector2i(62, 16), 0.0, 3],
	["03_rostro_cerca", Vector2i(65, 16), 0.0, 3],
	["04_giro_izq", Vector2i(65, 17), -35.0, 3],
	["05_giro_der", Vector2i(65, 17), 35.0, 3],
	["06_arco_enterrado", Vector2i(67, 16), 25.0, 3],
	["07_panoramica", Vector2i(65, 17), 0.0, 0],
	["08_lateral_a", Vector2i(64, 16), -50.0, 3],
	["09_lateral_b", Vector2i(66, 16), 50.0, 3],
]
var fotos: Array = []


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	LuzTitila3D.activo = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	var args := OS.get_cmdline_user_args()
	var solo: Array = []
	for a in args:
		if String(a).begins_with("vistas="):
			for x in String(a).substr(7).split(","):
				solo.append(int(x))
	await cargar("res://laboratorios/identidad_cueva/MuestraIdentidadCueva.tscn", false, 2400)
	if maqueta == null:
		return
	var t0 := Time.get_ticks_msec()
	while maqueta.get("_m") == null and Time.get_ticks_msec() - t0 < 200000:
		await process_frame
	_ok("la muestra está montada", maqueta.get("_m") != null)
	print("CUENTA ", maqueta.get("_cuenta"))
	for a in args:      # cerca=x,z: lista lo que se dibuja a menos de 0,8 u de ese punto del suelo (diagnóstico)
		if String(a).begins_with("cerca="):
			var xz := String(a).substr(6).split(",")
			var q := Vector2(float(xz[0]), float(xz[1]))
			for gi in root.find_children("*", "GeometryInstance3D", true, false):
				var g := gi as GeometryInstance3D
				if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
					var mm := (g as MultiMeshInstance3D).multimesh
					for k in mm.instance_count:
						var o := g.global_transform * mm.get_instance_transform(k).origin
						if Vector2(o.x, o.z).distance_to(q) < 0.3 and not (g.material_override is ShaderMaterial):
							print("CERCA mm ", g.get_path(), " #", k, "/", mm.instance_count, " ", o, " malla=", mm.mesh, " ", mm.mesh.get_aabb() if mm.mesh else null, " mat=", g.material_override, " ", (g.material_override as ShaderMaterial).shader.resource_path if g.material_override is ShaderMaterial else "", " t=", mm.get_instance_transform(k).basis.get_scale())
				elif Vector2(g.global_position.x, g.global_position.z).distance_to(q) < 1.6:
					var mats: Array = []
					if g.material_override != null:
						mats.append(g.material_override)
					elif g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
						for s in (g as MeshInstance3D).mesh.get_surface_count():
							var sm: Material = (g as MeshInstance3D).get_surface_override_material(s)
							mats.append(sm if sm != null else (g as MeshInstance3D).mesh.surface_get_material(s))
					var info: Array = []
					for m in mats:
						var tx = null
						if m is ShaderMaterial:
							tx = (m as ShaderMaterial).get_shader_parameter("tex_albedo")
						elif m is StandardMaterial3D:
							tx = (m as StandardMaterial3D).albedo_texture
						info.append("%s tex=%s tinte=%s col=%s" % [m.get_class() if m else "null", (tx as Texture2D).resource_path.get_file() if tx is Texture2D else "-", m.has_meta("tinte_piedra") if m else false,
							(m as ShaderMaterial).get_shader_parameter("color") if m is ShaderMaterial else ((m as StandardMaterial3D).albedo_color if m is StandardMaterial3D else "")])
					print("CERCA ", g.get_class(), " ", g.get_path(), " ", g.global_position, " visible=", g.is_visible_in_tree(), " ", info)
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(200)
	for i in VISTAS.size():
		if not solo.is_empty() and not solo.has(i + 1):
			continue
		var v: Array = VISTAS[i]
		for con in [true, false]:
			maqueta.call("poner_muestra", con)
			colocar_jugador(v[1])
			maqueta.call("fijar_modo", 1, v[3])
			maqueta.set("_giro_cam", v[2])
			maqueta.set("_camara_salto", true)
			await avanzar(70)
			var nombre := "%s_%s.png" % [v[0], "muestra" if con else "sin"]
			_ok(nombre, await _foto(nombre))
			fotos.append({"archivo": nombre, "muestra": con, "celda": [v[1].x, v[1].y], "giro": v[2], "preajuste": v[3]})
	maqueta.call("poner_muestra", true)
	var coste: Array = []
	if "medir" in args:
		var vp := root.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp, true)
		for con in [true, false]:
			maqueta.call("poner_muestra", con)
			colocar_jugador(VISTAS[0][1])
			maqueta.call("fijar_modo", 1, 3)
			maqueta.set("_giro_cam", 0.0)
			maqueta.set("_camara_salto", true)
			await avanzar(90)
			var gpu: Array[float] = []
			for _k in 120:
				await process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			gpu.sort()
			var r := {"muestra": con, "gpu_ms": snappedf(gpu[60], 0.01)}
			coste.append(r)
			print("COSTE ", JSON.stringify(r))
	var f := FileAccess.open(DIR + "/capturas.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"fotos": fotos, "coste": coste}, "\t"))


func _foto(nombre: String) -> bool:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	return img != null and img.save_png(ProjectSettings.globalize_path(DIR + "/" + nombre)) == OK
