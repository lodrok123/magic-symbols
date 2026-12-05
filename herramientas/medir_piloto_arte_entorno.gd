extends "res://herramientas/escenario_base.gd"
## Medición comparativa, sin --fixed-fps. Ventana y resolución iguales para ambos acabados.
## Informativa: no es un presupuesto de rendimiento para todos los equipos o niveles.
const SALIDA := "res://output/piloto_arte_entorno_2026-12-05/rendimiento.json"

func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	Engine.max_fps = 0
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await cargar("res://laboratorios/PilotoArteEntornoV1.tscn", false)
	if maqueta == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	var resultados: Array = []
	for v in [["claro", 0], ["escalera", 2], ["bosque", 3]]:
		for activo in [false, true]:
			maqueta.call("poner_piloto", activo)
			maqueta.call("fijar_modo", 1, 3)
			maqueta.call("visitar", v[1])
			await avanzar(120)
			var tiempos: Array[float] = []
			var llamadas: Array[float] = []
			var primitivas: Array[float] = []
			var anterior := Time.get_ticks_usec()
			for i in 120:
				await process_frame
				var ahora := Time.get_ticks_usec()
				tiempos.append(float(ahora - anterior) / 1000.0)
				anterior = ahora
				llamadas.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				primitivas.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			tiempos.sort()
			llamadas.sort()
			primitivas.sort()
			var r := {"vista": v[0], "piloto": activo, "mediana_ms": snappedf(tiempos[60], 0.01), "p95_ms": snappedf(tiempos[113], 0.01), "llamadas_mediana": llamadas[60], "primitivas_mediana": primitivas[60], "fotogramas": 120}
			resultados.append(r)
			print("MEDICION ", JSON.stringify(r))
	var f := FileAccess.open(SALIDA, FileAccess.WRITE)
	f.store_string(JSON.stringify({"gpu": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(), "resolucion": [1600, 900], "vsync": false, "fixed_fps": false, "resultados": resultados}, "\t"))
	_ok("medición guardada", f != null)
