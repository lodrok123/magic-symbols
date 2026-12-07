extends "res://herramientas/escenario_base.gd"
## Capturas del piloto de arte de la cueva V4 (7/12/2026). NECESITA VENTANA.
##
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/captura_piloto_cueva_v4.gd [-- solo_v3 | solo_v4] [vistas=1,3] [medir]
##
## Deja en docs/capturas/piloto_cueva_v4_2026-12-07/ una pareja V3 / V4 por rincón (las dos con el piloto encendido; Ctrl+F2 en el juego) y `capturas.json`.
const DIR := "res://docs/capturas/piloto_cueva_v4_2026-12-07"
## [nombre, casilla, giro de cámara (°), preajuste de la cámara A] (las de la V3, mismas casillas)
const VISTAS: Array = [
	["01_boca", Vector2i(24, 34), 0.0, 3],
	["02_galeria_antorcha", Vector2i(18, 15), 0.0, 3],
	["03_charca_cristales", Vector2i(28, 21), 0.0, 3],
	["04_charca_orilla", Vector2i(27, 22), 60.0, 3],
	["05_mina", Vector2i(35, 29), 0.0, 3],
	["06_santuario", Vector2i(36, 7), 0.0, 3],
	["07_setas_oeste", Vector2i(8, 15), 20.0, 3],
	["08_cristales_este", Vector2i(67, 8), -20.0, 3],
	["09_panoramica_charca", Vector2i(28, 22), 0.0, 0],
	["10_panoramica_galeria", Vector2i(21, 15), 0.0, 0],
	["11_galeria_afloramiento", Vector2i(30, 18), 0.0, 3],
	["12_este_afloramiento", Vector2i(51, 23), 0.0, 3],
	["13_galeria_afloramiento_oeste", Vector2i(26, 15), 0.0, 3],
]
var fotos: Array = []


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	LuzTitila3D.activo = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	await cargar("res://laboratorios/piloto_cueva/PilotoCuevaV4.tscn", false, 2400)
	if maqueta == null:
		return
	var t0 := Time.get_ticks_msec()
	while not bool(maqueta.get("v4_listo")) and Time.get_ticks_msec() - t0 < 150000:
		await process_frame
	_ok("el piloto está listo", bool(maqueta.get("v4_listo")))
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(200)
	var args := OS.get_cmdline_user_args()
	var modos: Array = [false, true]
	if "solo_v3" in args:
		modos = [false]
	elif "solo_v4" in args:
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
			_poner(activo)
			colocar_jugador(v[1])
			maqueta.call("fijar_modo", 1, v[3])
			maqueta.set("_giro_cam", v[2])
			maqueta.set("_camara_salto", true)
			await avanzar(70)
			var nombre := "%s_%s.png" % [v[0], "v4" if activo else "v3"]
			_ok(nombre, await _foto(nombre))
			fotos.append({"archivo": nombre, "v4": activo, "celda": [v[1].x, v[1].y], "giro": v[2], "preajuste": v[3]})
	var coste: Array = []
	if "medir" in args:
		coste = await _medir_coste()
	var f := FileAccess.open(DIR + "/capturas.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"fotos": fotos, "coste": coste}, "\t"))


func _poner(v4: bool) -> void:
	maqueta.call("poner_piloto", true)
	maqueta.call("poner_v4", v4)


## Coste de render (GPU y CPU del viewport) en cuatro vistas, V3 y V4 en la misma pasada.
func _medir_coste() -> Array:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var res: Array = []
	for i in [1, 2, 4, 8]:
		var v: Array = VISTAS[i]
		for activo in [false, true]:
			_poner(activo)
			colocar_jugador(v[1])
			maqueta.call("fijar_modo", 1, v[3])
			maqueta.set("_giro_cam", v[2])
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
			var r := {"vista": v[0], "v4": activo, "gpu_ms": snappedf(gpu[60], 0.01), "cpu_ms": snappedf(cpu[60], 0.01)}
			res.append(r)
			print("COSTE ", JSON.stringify(r))
	return res


func _foto(nombre: String) -> bool:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	return img != null and img.save_png(ProjectSettings.globalize_path(DIR + "/" + nombre)) == OK
