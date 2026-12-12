extends "res://herramientas/escenario_base.gd"
## Mide el coste de dibujar el lugar de la cabaña (tiempo de render del viewport, CPU + GPU: el tiempo entre fotogramas está topado).
## Para comparar juegos de árboles: variable de entorno CABANA_ARBOLES = 0 | 1 | 2. Necesita ventana.
##   godot --path . --script res://herramientas/cabana_kit/medir_cabana.gd


func _escenario() -> void:
	root.get_window().size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaCabanaGuardabosques.tscn", false)
	await avanzar(40)
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for sitio in [Vector2i(13, 14), Vector2i(12, 20), Vector2i(6, 11), Vector2i(19, 12)]:
		colocar_jugador(sitio)
		await avanzar(90)
		var cpu := 0.0
		var gpu := 0.0
		var n := 120
		for i in n:
			await avanzar(1)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		print("MEDIDA árboles=%s sitio %s: cpu %.2f ms · gpu %.2f ms · llamadas %d · triángulos %d" % [OS.get_environment("CABANA_ARBOLES"), sitio, cpu / n, gpu / n,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
