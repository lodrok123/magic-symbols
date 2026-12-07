extends "res://herramientas/escenario_base.gd"
## Capturas y contratos del piloto de arte de las ruinas V1 (6/12/2026). NECESITA VENTANA.
##
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/captura_piloto_ruinas_v1.gd [-- solo_base | solo_piloto] [vistas=1,3] [medir] [diag]
##
## Deja en docs/capturas/piloto_ruinas_v1_2026-12-06/ una pareja base / piloto por rincón y `capturas.json`.
const DIR := "res://docs/capturas/piloto_ruinas_v1_2026-12-06"
## [nombre, casilla, giro de cámara (°), preajuste de la cámara A]
const VISTAS: Array = [
	["01_entrada", Vector2i(2, 6), 0.0, 3],
	["02_corredor_celda1", Vector2i(5, 6), 0.0, 3],
	["03_celda1_dentro", Vector2i(4, 3), 0.0, 3],
	["04_reja", Vector2i(10, 6), 0.0, 3],
	["05_celda2_dentro", Vector2i(11, 3), 0.0, 3],
	["06_fondo", Vector2i(16, 6), 0.0, 3],
	["07_corredor_al_este", Vector2i(4, 6), -70.0, 3],
	["08_corredor_al_oeste", Vector2i(15, 6), 70.0, 3],
	["09_panoramica_oeste", Vector2i(6, 6), 0.0, 0],
	["10_panoramica_este", Vector2i(13, 6), 0.0, 0],
]
var fotos: Array = []


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	LuzTitila3D.activo = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	await cargar("res://laboratorios/piloto_ruinas/PilotoRuinasV1.tscn", false, 2400)
	if maqueta == null:
		return
	var t0 := Time.get_ticks_msec()
	while not bool(maqueta.get("piloto_listo")) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	_ok("el piloto está listo", bool(maqueta.get("piloto_listo")))
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(200)
	var args := OS.get_cmdline_user_args()
	if "diag" in args:
		_diag()
	var modos: Array = [false, true]
	if "solo_base" in args:
		modos = [false]
	elif "solo_piloto" in args:
		modos = [true]
	var solo: Array = []
	for a in args:
		if String(a).begins_with("vistas="):
			for x in String(a).substr(7).split(","):
				solo.append(int(x))
	for i in VISTAS.size():
		if not solo.is_empty() and not solo.has(i + 1):
			continue
		var v: Array = VISTAS[i]
		for activo in modos:
			maqueta.call("poner_piloto", activo)
			colocar_jugador(v[1])
			maqueta.call("fijar_modo", 1, v[3])
			maqueta.set("_giro_cam", v[2])
			maqueta.set("_yaw_vista", v[2])
			maqueta.set("_camara_salto", true)
			await avanzar(70)
			var nombre := "%s_%s.png" % [v[0], "piloto" if activo else "base"]
			_ok(nombre, await _foto(nombre))
			fotos.append({"archivo": nombre, "piloto": activo, "celda": [v[1].x, v[1].y], "giro": v[2], "preajuste": v[3]})
	var coste: Array = []
	if "medir" in args:
		coste = await _medir_coste()
	var f := FileAccess.open(DIR + "/capturas.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"fotos": fotos, "coste": coste}, "\t"))


## Qué hay en la escena: hijos directos, materiales de shader y luces. Para escribir el piloto sin adivinar.
func _diag() -> void:
	var lineas: PackedStringArray = []
	for h in maqueta.get_children():
		lineas.append("HIJO %s (%s) hijos=%d" % [h.name, h.get_class(), h.get_child_count()])
	var mats: Dictionary = {}
	for nd in maqueta.find_children("*", "GeometryInstance3D", true, false):
		var lista: Array = []
		var gi := nd as GeometryInstance3D
		if gi.material_override != null:
			lista.append(gi.material_override)
		var malla: Mesh = null
		if nd is MeshInstance3D:
			malla = (nd as MeshInstance3D).mesh
			if malla != null:
				for s in malla.get_surface_count():
					lista.append((nd as MeshInstance3D).get_active_material(s))
		elif nd is MultiMeshInstance3D and (nd as MultiMeshInstance3D).multimesh != null:
			malla = (nd as MultiMeshInstance3D).multimesh.mesh
			if malla != null:
				for s in malla.get_surface_count():
					lista.append(malla.surface_get_material(s))
		for m in lista:
			if m == null:
				continue
			var clave: String = ""
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
				clave = "SH " + (m as ShaderMaterial).shader.resource_path
			else:
				clave = m.get_class()
			if not mats.has(clave):
				mats[clave] = [0, {}, String(nd.get_path())]
			mats[clave][0] += 1
			mats[clave][1][m.get_instance_id()] = true
	for k in mats:
		lineas.append("MAT %s usos=%d distintos=%d ej=%s" % [k, mats[k][0], mats[k][1].size(), mats[k][2]])
	for l in maqueta.find_children("*", "Light3D", true, false):
		var luz := l as Light3D
		lineas.append("LUZ %s %s e=%.2f c=%s sombra=%s pos=%s" % [luz.name, luz.get_class(), luz.light_energy, luz.light_color, luz.shadow_enabled, luz.global_position])
	for nd in maqueta.find_children("*", "FogVolume", true, false):
		lineas.append("NIEBLA %s" % nd.get_path())
	var env: Environment = maqueta.get("_env") as Environment
	if env != null:
		lineas.append("ENV glow=%s tonemap=%d exp=%.2f fog=%s volfog=%s ssao=%s bg=%s ajustes=%s" % [env.glow_enabled, env.tonemap_mode, env.tonemap_exposure, env.fog_enabled, env.volumetric_fog_enabled, env.ssao_enabled, env.background_color, env.adjustment_enabled])
	var f := FileAccess.open(DIR + "/diag.txt", FileAccess.WRITE)
	f.store_string("\n".join(lineas))


## Coste real de render (tiempo de GPU y de CPU del viewport, no el tiempo entre fotogramas, que está topado), base y piloto.
func _medir_coste() -> Array:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var res: Array = []
	for i in [1, 3, 5, 8]:
		var v: Array = VISTAS[i]
		for activo in [false, true]:
			maqueta.call("poner_piloto", activo)
			colocar_jugador(v[1])
			maqueta.call("fijar_modo", 1, v[3])
			maqueta.set("_giro_cam", v[2])
			maqueta.set("_yaw_vista", v[2])
			maqueta.set("_camara_salto", true)
			await avanzar(90)
			var gpu: Array[float] = []
			var cpu: Array[float] = []
			for _k in 120:
				await process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
			gpu.sort()
			cpu.sort()
			var r := {"vista": v[0], "piloto": activo, "gpu_ms": snappedf(gpu[60], 0.01), "cpu_ms": snappedf(cpu[60], 0.01)}
			res.append(r)
			print("COSTE ", JSON.stringify(r))
	return res


func _foto(nombre: String) -> bool:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	return img != null and img.save_png(ProjectSettings.globalize_path(DIR + "/" + nombre)) == OK
