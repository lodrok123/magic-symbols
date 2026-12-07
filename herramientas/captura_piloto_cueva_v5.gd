extends "res://herramientas/escenario_base.gd"
## Capturas del piloto de arte de la cueva V5 (7/12/2026). NECESITA VENTANA.
##
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/captura_piloto_cueva_v5.gd -- escena=v5 [vistas=1,3] [medir]
##   godot … -- escena=v4      (las mismas vistas en la escena de la V4, para comparar: hay que pasar antes la V5, que guarda dónde van los hitos)
##
## Deja en docs/capturas/piloto_cueva_v5_2026-12-07/ `<vista>_v4.png` / `<vista>_v5.png`, `capturas_<escena>.json` y `hitos.json`.
const DIR := "res://docs/capturas/piloto_cueva_v5_2026-12-07"
## [nombre, casilla, giro de cámara (°), preajuste de la cámara A] (las de la V4; la del santuario, fuera del cofre)
const VISTAS: Array = [
	["01_boca", Vector2i(24, 34), 0.0, 3],
	["02_galeria_antorcha", Vector2i(18, 15), 0.0, 3],
	["03_charca_cristales", Vector2i(28, 21), 0.0, 3],
	["04_charca_orilla", Vector2i(27, 22), 60.0, 3],
	["05_mina", Vector2i(35, 29), 0.0, 3],
	["06_santuario", Vector2i(40, 9), 0.0, 3],
	["07_setas_oeste", Vector2i(8, 15), 20.0, 3],
	["08_cristales_este", Vector2i(67, 8), -20.0, 3],
	["09_panoramica_charca", Vector2i(28, 22), 0.0, 0],
	["10_panoramica_galeria", Vector2i(21, 15), 0.0, 0],
	["11_galeria_afloramiento", Vector2i(30, 18), 0.0, 3],
	["12_este_afloramiento", Vector2i(51, 23), 0.0, 3],
	["13_galeria_afloramiento_oeste", Vector2i(26, 15), 0.0, 3],
	["14_panoramica_mina", Vector2i(35, 29), 0.0, 0],
]
var fotos: Array = []


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	LuzTitila3D.activo = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	var args := OS.get_cmdline_user_args()
	var esc := "v5"
	var solo: Array = []
	for a in args:
		if String(a).begins_with("escena="):
			esc = String(a).substr(7)
		if String(a).begins_with("vistas="):
			for x in String(a).substr(7).split(","):
				solo.append(int(x))
	await cargar("res://laboratorios/piloto_cueva/PilotoCueva%s.tscn" % esc.to_upper(), false, 2400)
	if maqueta == null:
		return
	var t0 := Time.get_ticks_msec()
	while not bool(maqueta.get("v4_listo")) and Time.get_ticks_msec() - t0 < 200000:
		await process_frame
	_ok("el piloto está listo", bool(maqueta.get("v4_listo")))
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(200)
	# Vistas de los hitos: la jugadora delante de cada uno (la V5 los guarda; la V4 los lee).
	var vistas: Array = VISTAS.duplicate(true)
	var ruta_hitos := DIR + "/hitos.json"
	var hitos: Array = []
	if esc == "v5":
		for h in maqueta.get("v5_hitos"):
			var c: Vector2i = h["celda"]
			var o: Vector2i = h["objetivo"]
			hitos.append({"sala": h["sala"], "tipo": h["tipo"], "celda": [c.x, c.y], "objetivo": [o.x, o.y]})
		var fh := FileAccess.open(ruta_hitos, FileAccess.WRITE)
		fh.store_string(JSON.stringify(hitos, "\t"))
		fh.close()
	elif FileAccess.file_exists(ruta_hitos):
		hitos = JSON.parse_string(FileAccess.get_file_as_string(ruta_hitos))
	var k := 15
	for h in hitos:
		var cel: Array = h["objetivo"]
		vistas.append(["%02d_hito_%s" % [k, h["sala"]], Vector2i(int(cel[0]), int(cel[1])), 0.0, 3])
		k += 1
	for i in vistas.size():
		if not solo.is_empty() and not solo.has(i + 1):
			continue
		var v: Array = vistas[i]
		maqueta.call("poner_piloto", true)
		maqueta.call("poner_v4", true)
		colocar_jugador(v[1])
		maqueta.call("fijar_modo", 1, v[3])
		maqueta.set("_giro_cam", v[2])
		maqueta.set("_camara_salto", true)
		await avanzar(70)
		var nombre := "%s_%s.png" % [v[0], esc]
		_ok(nombre, await _foto(nombre))
		fotos.append({"archivo": nombre, "escena": esc, "celda": [v[1].x, v[1].y], "giro": v[2], "preajuste": v[3]})
	var coste: Array = []
	if "medir" in args:
		coste = await _medir_coste(vistas, esc)
	var f := FileAccess.open(DIR + "/capturas_%s.json" % esc, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"fotos": fotos, "coste": coste}, "\t"))


## Coste de render (GPU y CPU del viewport) en cuatro vistas.
func _medir_coste(vistas: Array, esc: String) -> Array:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var res: Array = []
	for i in [1, 2, 4, 8]:
		var v: Array = vistas[i]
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
		var r := {"vista": v[0], "escena": esc, "gpu_ms": snappedf(gpu[60], 0.01), "cpu_ms": snappedf(cpu[60], 0.01)}
		res.append(r)
		print("COSTE ", JSON.stringify(r))
	return res


func _foto(nombre: String) -> bool:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	return img != null and img.save_png(ProjectSettings.globalize_path(DIR + "/" + nombre)) == OK
