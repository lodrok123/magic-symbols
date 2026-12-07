extends "res://herramientas/escenario_base.gd"
## Capturas y contratos del piloto de arte de la cueva V3 (7/12/2026). NECESITA VENTANA.
##
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/captura_piloto_cueva_v3.gd [-- solo_base | solo_piloto] [vistas=1,3]
##
## Deja en docs/capturas/piloto_cueva_v3_2026-12-07/ una pareja base / piloto V3 por rincón (la base es la cueva de prueba sobre el mapa de la V3; la V2 está en su carpeta) y `capturas.json`.
const DIR := "res://docs/capturas/piloto_cueva_v3_2026-12-07"
## [nombre, casilla, giro de cámara (°), preajuste de la cámara A]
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
	await cargar("res://laboratorios/piloto_cueva/PilotoCuevaV3.tscn", false, 2400)
	if maqueta == null:
		return
	var t0 := Time.get_ticks_msec()
	while not bool(maqueta.get("v3_listo")) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	_ok("el piloto está listo", bool(maqueta.get("v3_listo")))
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(200)
	var args := OS.get_cmdline_user_args()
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


## Coste real de render (tiempo de GPU y de CPU del viewport, no el tiempo entre fotogramas, que está topado) en cuatro vistas, base y piloto.
func _medir_coste() -> Array:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var res: Array = []
	for i in [1, 2, 4, 8]:
		var v: Array = VISTAS[i]
		for activo in [false, true]:
			maqueta.call("poner_piloto", activo)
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
			var r := {"vista": v[0], "piloto": activo, "gpu_ms": snappedf(gpu[60], 0.01), "cpu_ms": snappedf(cpu[60], 0.01)}
			res.append(r)
			print("COSTE ", JSON.stringify(r))
	return res


func _foto(nombre: String) -> bool:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	return img != null and img.save_png(ProjectSettings.globalize_path(DIR + "/" + nombre)) == OK
