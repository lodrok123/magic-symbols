extends "res://herramientas/escenario_base.gd"
## Medición del piloto de arte V7, SIN --fixed-fps ni VSync. Informativa: Pablo pidió «belleza primero»; esto dice cuánto cuesta.
##
##   godot --path . --resolution 1920x1080 -s res://herramientas/medir_piloto_arte_v7.gd
const SALIDA := "res://output/piloto_arte_v7_2026-12-05/rendimiento.json"
var _vp: RID

func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	Engine.max_fps = 0
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA.get_base_dir()))
	await cargar("res://laboratorios/piloto_v7/PilotoArteV7.tscn", false)
	if maqueta == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	await avanzar(240)
	# 7/12/2026: el tiempo entre fotogramas está topado (~145 fps en la máquina de Pablo) y no vale como coste. Lo que cuenta es el tiempo
	# de render que mide el propio viewport, de GPU y de CPU (como medir_piloto_cueva_v3.gd). El de entre fotogramas se guarda solo como referencia.
	_vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	if "combate" in OS.get_cmdline_user_args():
		await _medir_combate()
		return
	var resultados: Array = []
	for v in [["entrada", 0], ["sendero", 1], ["puente", 2], ["escalera", 3], ["santuario", 4], ["castro", 5], ["brasero", 6]]:
		for activo in [false, true]:
			maqueta.call("poner_piloto", activo)
			maqueta.call("fijar_modo", 1, 3)
			maqueta.call("visitar", v[1])
			await avanzar(150)
			var tiempos: Array[float] = []
			var gpu: Array[float] = []
			var cpu: Array[float] = []
			var llamadas: Array[float] = []
			var primitivas: Array[float] = []
			var anterior := Time.get_ticks_usec()
			for i in 180:
				await process_frame
				var ahora := Time.get_ticks_usec()
				tiempos.append(float(ahora - anterior) / 1000.0)
				anterior = ahora
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_vp))
				llamadas.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				primitivas.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			for a in [tiempos, gpu, cpu, llamadas, primitivas]:
				a.sort()
			var r := {"vista": v[0], "piloto": activo, "gpu_mediana_ms": snappedf(gpu[90], 0.01), "gpu_p95_ms": snappedf(gpu[170], 0.01),
				"cpu_render_mediana_ms": snappedf(cpu[90], 0.01), "entre_fotogramas_mediana_ms_topado": snappedf(tiempos[90], 0.01),
				"llamadas_mediana": llamadas[90], "primitivas_mediana": primitivas[90], "fotogramas": 180}
			resultados.append(r)
			print("MEDICION ", JSON.stringify(r))
	var f := FileAccess.open(SALIDA, FileAccess.WRITE)
	f.store_string(JSON.stringify({"gpu": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(),
		"resolucion": [1920, 1080], "vsync": false, "fixed_fps": false, "resultados": resultados}, "\t"))
	_ok("medición guardada", f != null)


func _medir_combate() -> void:
	maqueta.call("poner_piloto", true)
	maqueta.call("fijar_modo", 1, 3)
	colocar_jugador(Vector2i(16, 8))
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_INHERIT
	await avanzar(120)
	var tiempos: Array[float] = []
	var gpu: Array[float] = []
	var llamadas: Array[float] = []
	var disparos := 0
	var anterior := Time.get_ticks_usec()
	for i in 720:
		if i % 120 == 0:
			if lanzar("fuego", ["flecha"], Vector3(1, 0, -0.5)):
				disparos += 1
		await process_frame
		var ahora := Time.get_ticks_usec()
		tiempos.append(float(ahora - anterior) / 1000.0)
		anterior = ahora
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
		llamadas.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if i == 380:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.save_png("res://docs/capturas/piloto_arte_v7_2026-12-05/control_combate.png")
			anterior = Time.get_ticks_usec() # la lectura de la captura no entra en el tiempo del fotograma siguiente
			await avanzar(10)
			anterior = Time.get_ticks_usec()
	tiempos.sort()
	gpu.sort()
	llamadas.sort()
	var r := {"fotogramas": tiempos.size(), "gpu_mediana_ms": snappedf(gpu[360], 0.01), "gpu_p95_ms": snappedf(gpu[684], 0.01),
		"entre_fotogramas_mediana_ms_topado": snappedf(tiempos[360], 0.01), "entre_fotogramas_p95_ms_topado": snappedf(tiempos[684], 0.01),
		"llamadas_mediana": llamadas[360], "lanzamientos": disparos, "enemigos_activos": get_nodes_in_group("combate3d").size()}
	var f := FileAccess.open("res://output/piloto_arte_v7_2026-12-05/combate.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"gpu": RenderingServer.get_video_adapter_name(), "resolucion": [1920, 1080], "fixed_fps": false, "vsync": false, "resultado": r}, "\t"))
	print("COMBATE ", JSON.stringify(r))
	_ok("lanzamientos con enemigos activos", disparos == 6 and get_nodes_in_group("combate3d").size() > 0)



