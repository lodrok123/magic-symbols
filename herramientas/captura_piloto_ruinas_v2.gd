extends "res://herramientas/escenario_base.gd"
## Capturas del piloto de arte de las ruinas V2 (6/12/2026), la ciudadela grande. NECESITA VENTANA.
##
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/captura_piloto_ruinas_v2.gd [-- solo_base | solo_piloto] [vistas=1,3] [medir] [diag]
##
## Deja en docs/capturas/piloto_ruinas_v2_2026-12-06/ una pareja base / piloto por rincón y `capturas.json`.
const DIR := "res://docs/capturas/piloto_ruinas_v2_2026-12-06"
## [nombre, casilla, giro de cámara (°), preajuste de la cámara A]
const VISTAS: Array = [
	["01_patio_entrada", Vector2i(7, 21), 0.0, 3],
	["02_patio_lienzo", Vector2i(6, 16), 0.0, 3],
	["03_capilla_nave", Vector2i(7, 8), 0.0, 3],
	["04_capilla_altar", Vector2i(6, 5), 0.0, 3],
	["05_corredor_celdas", Vector2i(17, 9), 0.0, 3],
	["06_celda2_techo_caido", Vector2i(22, 6), 0.0, 3],
	["07_corredor_este", Vector2i(28, 9), 0.0, 3],
	["08_claustro_galeria", Vector2i(20, 13), 0.0, 3],
	["09_claustro_jardin", Vector2i(19, 17), 0.0, 3],
	["10_torre", Vector2i(31, 17), 0.0, 3],
	["11_torre_balcon", Vector2i(33, 14), 0.0, 3],
	["12_panoramica_patio_capilla", Vector2i(7, 14), 0.0, 0],
	["13_panoramica_claustro", Vector2i(20, 15), 0.0, 0],
	["14_panoramica_torre", Vector2i(31, 15), 0.0, 0],
]
var fotos: Array = []


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	LuzTitila3D.activo = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	await cargar("res://laboratorios/piloto_ruinas/PilotoRuinasV2.tscn", false, 2400)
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
	var modos: Array = ["base", "v1", "piloto"]
	if "solo_base" in args:
		modos = ["base"]
	elif "solo_piloto" in args:
		modos = ["piloto"]
	var solo: Array = []
	for a in args:
		if String(a).begins_with("vistas="):
			for x in String(a).substr(7).split(","):
				solo.append(int(x))
	for i in VISTAS.size():
		if not solo.is_empty() and not solo.has(i + 1):
			continue
		var v: Array = VISTAS[i]
		for modo in modos:
			var activo: bool = modo != "base"
			maqueta.call("poner_piloto", activo)
			if activo:
				maqueta.call("poner_paleta", modo == "piloto")
			colocar_jugador(v[1])
			maqueta.call("fijar_modo", 1, v[3])
			maqueta.set("_giro_cam", v[2])
			maqueta.set("_yaw_vista", v[2])
			maqueta.set("_camara_salto", true)
			await avanzar(70)
			var nombre := "%s_%s.png" % [v[0], modo]
			_ok(nombre, await _foto(nombre))
			fotos.append({"archivo": nombre, "modo": modo, "celda": [v[1].x, v[1].y], "giro": v[2], "preajuste": v[3]})
	if "experimento" in args:
		await _experimento()
	var coste: Array = []
	if "medir" in args:
		coste = await _medir_coste()
	var f := FileAccess.open(DIR + "/capturas.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"fotos": fotos, "coste": coste}, "\t"))


## Qué alumbra la sombra: la torre con cada fuente de luz teñida de un color puro, una foto por fuente.
func _experimento() -> void:
	var v: Array = VISTAS[9]
	maqueta.call("poner_piloto", true)
	maqueta.call("poner_paleta", true)
	colocar_jugador(v[1])
	maqueta.call("fijar_modo", 1, v[3])
	maqueta.set("_camara_salto", true)
	await avanzar(60)
	var env: Environment = maqueta.get("_env") as Environment
	var relleno: Array = []
	for nd in maqueta.find_children("*", "DirectionalLight3D", true, false):
		if not (nd as DirectionalLight3D).shadow_enabled:
			relleno.append(nd)
	print("EXP relleno=%d sky=%s mat=%s base_mat=%s src=%d" % [relleno.size(), env.sky, env.sky.sky_material if env.sky else null, (maqueta.get("_pr_base") as Dictionary).get("mat"), env.ambient_light_source])
	maqueta.set("piloto_listo", false)          # que el piloto no reescriba la luz mientras tanto
	for l in relleno:
		(l as DirectionalLight3D).light_color = Color(1, 0, 0)
	await avanzar(10)
	_ok("exp_relleno_rojo", await _foto("exp_relleno_rojo.png"))
	for l in relleno:
		(l as DirectionalLight3D).light_color = Color(1, 1, 1)
	var sm: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial if env.sky else null
	if sm != null:
		sm.sky_top_color = Color(0, 1, 0)
		sm.sky_horizon_color = Color(0, 1, 0)
		sm.ground_horizon_color = Color(0, 1, 0)
		sm.ground_bottom_color = Color(0, 1, 0)
	await avanzar(10)
	_ok("exp_cielo_verde", await _foto("exp_cielo_verde.png"))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0, 0, 1)
	await avanzar(10)
	_ok("exp_ambiente_azul", await _foto("exp_ambiente_azul.png"))
	maqueta.set("piloto_listo", true)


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
	for i in [0, 4, 8, 12]:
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
