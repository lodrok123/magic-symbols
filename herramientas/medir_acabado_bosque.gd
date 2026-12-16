extends "res://herramientas/escenario_base.gd"
## Mide lo que cuesta el acabado de bosque V1–V10 (presentacion/acabado_bosque/) en el juego, no en el laboratorio:
## el nivel normal, con el jugador puesto en varios sitios, con el acabado y sin él (MS_ACABADO_BOSQUE=0).
## Tiempo de render del viewport (CPU + GPU), porque el tiempo entre fotogramas está topado. Necesita ventana.
## Lo lanza herramientas\medir_acabado_bosque.cmd (las cuatro pasadas). A mano:
##   set MS_ACABADO_BOSQUE=0 & set MS_MEDIR_NIVEL=Bosque_01 & godot --path . --script res://herramientas/medir_acabado_bosque.gd

const NIVELES := {
	"Bosque_01": ["res://escenas/PruebaBosque01.tscn", [Vector2i(11, 15), Vector2i(23, 3), Vector2i(6, 5), Vector2i(30, 25)]],
	"BosqueProto01": ["res://escenas/PruebaBosqueProto01.tscn", []],
	# Para comprobar que monta en el resto de bosques (los pilotos cambian los mismos materiales).
	"BosqueProto02": ["res://escenas/PruebaBosqueProto02.tscn", []],
	"Bosque_02": ["res://escenas/PruebaBosque02.tscn", []],
	"BosqueCabana": ["res://escenas/PruebaBosqueCabana.tscn", []],
	"BosquePiloto01": ["res://escenas/PruebaBosquePiloto01.tscn", []],
	"DemoNovedades": ["res://escenas/PruebaDemoNovedades.tscn", []],
}


func _escenario() -> void:
	root.get_window().size = Vector2i(1600, 900)
	var nombre := OS.get_environment("MS_MEDIR_NIVEL")
	if not NIVELES.has(nombre):
		nombre = "Bosque_01"
	var con := OS.get_environment("MS_ACABADO_BOSQUE") != "0"
	Flags.nuevo()
	Estado.nuevo()
	var t0 := Time.get_ticks_msec()
	await cargar(NIVELES[nombre][0], true)      # como el juego (usar_escena de serie)
	var carga := Time.get_ticks_msec() - t0
	await avanzar(20)
	var acabado: Node = maqueta.get_node_or_null("AcabadoBosque3D")
	# El velo de carga espera al acabado: cuando el jugador puede lanzar, ya tiene que estar.
	_ok("1 el acabado ya estaba al quitarse el velo", acabado == null or acabado.hecho)
	_ok("1 el acabado está %s" % ("montado" if con else "apagado"), (acabado != null and acabado.listo) == con)
	if acabado != null:
		_ok("1 el agua tiene el acabado (2 materiales)", acabado.superficies.size() == 2 or maqueta._agua_render == null,
			"%d de agua, %d de suelo y hierba" % [acabado.superficies.size(), acabado.materiales.size()])
	var sitios: Array = NIVELES[nombre][1]
	if sitios.is_empty():
		var c := celda_jugador()
		sitios = [c, c + Vector2i(8, 0), c + Vector2i(0, 8), c + Vector2i(8, 8)]
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var suma_cpu := 0.0
	var suma_gpu := 0.0
	for sitio in sitios:
		colocar_jugador(sitio)
		await avanzar(90)
		# Mediana de 200 fotogramas: la media se iba ±1,5 ms entre dos pasadas iguales.
		var cpus := PackedFloat64Array()
		var gpus := PackedFloat64Array()
		for i in 200:
			await avanzar(1)
			cpus.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
			gpus.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpus.sort()
		gpus.sort()
		var cpu := cpus[cpus.size() / 2]
		var gpu := gpus[gpus.size() / 2]
		suma_cpu += cpu
		suma_gpu += gpu
		print("MEDIDA nivel=%s acabado=%s sitio=%s cpu=%.2f gpu=%.2f llamadas=%d triangulos=%d" % [nombre, "si" if con else "no", sitio, cpu, gpu,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		if con and sitio == sitios[0]:
			root.get_viewport().get_texture().get_image().save_png("user://acabado_%s.png" % nombre)
		elif sitio == sitios[0]:
			root.get_viewport().get_texture().get_image().save_png("user://sin_acabado_%s.png" % nombre)
	print("RESUMEN nivel=%s acabado=%s cpu=%.2f gpu=%.2f carga_ms=%d montaje_acabado_ms=%d memoria_video_mb=%.0f" % [nombre, "si" if con else "no",
		suma_cpu / sitios.size(), suma_gpu / sitios.size(), carga, acabado.ms_montaje if acabado != null else 0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	print("CARPETA ", OS.get_user_data_dir())
