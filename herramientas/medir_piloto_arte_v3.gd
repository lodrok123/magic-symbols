extends "res://herramientas/escenario_base.gd"
## Medición del piloto de arte V3, SIN --fixed-fps ni VSync. Informativa: Pablo pidió «belleza primero»; esto dice cuánto cuesta.
##
##   godot --path . --resolution 1920x1080 -s res://herramientas/medir_piloto_arte_v3.gd
const SALIDA := "res://output/piloto_arte_v3_2026-12-05/rendimiento.json"

func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	Engine.max_fps = 0
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA.get_base_dir()))
	await cargar("res://laboratorios/piloto_v3/PilotoArteV3.tscn", false)
	if maqueta == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	await avanzar(240)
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
