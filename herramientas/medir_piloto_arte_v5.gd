extends "res://herramientas/escenario_base.gd"
## Medición del piloto de arte V5, SIN --fixed-fps ni VSync. Informativa: Pablo pidió «belleza primero»; esto dice cuánto cuesta.
##
##   godot --path . --resolution 1920x1080 -s res://herramientas/medir_piloto_arte_v4.gd
const SALIDA := "res://output/piloto_arte_v5_2026-12-05/rendimiento.json"

func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	Engine.max_fps = 0
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA.get_base_dir()))
	await cargar("res://laboratorios/piloto_v5/PilotoArteV5.tscn", false)
	if maqueta == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	await avanzar(240)
	if "combate" in OS.get_cmdline_user_args():
		await _medir_combate()
		return
	var resultados: Array = []
	for v in [["entrada", 0], ["bifurcación", 1], ["puente", 2], ["escalera", 3], ["santuario", 4], ["casa de castro", 5], ["claro del brasero", 6]]:
		for activo in [false, true]:
			maqueta.call("poner_piloto", activo)
			maqueta.call("fijar_modo", 1, 3)
			maqueta.call("visitar", v[1])
			await avanzar(150)
			var tiempos: Array[float] = []
			var llamadas: Array[float] = []
			var primitivas: Array[float] = []
			var anterior := Time.get_ticks_usec()
			for i in 180:
				await process_frame
				var ahora := Time.get_ticks_usec()
				tiempos.append(float(ahora - anterior) / 1000.0)
				anterior = ahora
				llamadas.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				primitivas.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			tiempos.sort()
			llamadas.sort()
			primitivas.sort()
			var r := {"vista": v[0], "piloto": activo, "mediana_ms": snappedf(tiempos[90], 0.01), "p95_ms": snappedf(tiempos[170], 0.01),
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
		llamadas.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if i == 380:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.save_png("res://docs/capturas/piloto_arte_v5_2026-12-05/control_combate.png")
			anterior = Time.get_ticks_usec() # la lectura de la captura no entra en el tiempo del fotograma siguiente
			await avanzar(10)
			anterior = Time.get_ticks_usec()
	tiempos.sort()
	llamadas.sort()
	var r := {"fotogramas": tiempos.size(), "mediana_ms": snappedf(tiempos[360], 0.01), "p95_ms": snappedf(tiempos[684], 0.01),
		"llamadas_mediana": llamadas[360], "lanzamientos": disparos, "enemigos_activos": get_nodes_in_group("combate3d").size()}
	var f := FileAccess.open("res://output/piloto_arte_v5_2026-12-05/combate.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"gpu": RenderingServer.get_video_adapter_name(), "resolucion": [1920, 1080], "fixed_fps": false, "vsync": false, "resultado": r}, "\t"))
	print("COMBATE ", JSON.stringify(r))
	_ok("lanzamientos con enemigos activos", disparos == 6 and get_nodes_in_group("combate3d").size() > 0)


