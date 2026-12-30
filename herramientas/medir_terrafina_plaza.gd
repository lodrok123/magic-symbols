extends SceneTree
## Tiempo de carga y fotogramas por segundo de la plaza de la Mourindade en ventana 1280×720, con reloj real.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 medir_terrafina_plaza -Ventana
## Se mide con la escena entera y sin el fondo, sin tope de sincronía vertical. No guarda nada en la partida de Pablo.

const ESCENA := "res://escenas/PrototipoTerraFinaPlaza.tscn"
const PUNTOS: Array[Vector2] = [Vector2(-11.45, -9.7), Vector2(-12.0, -3.4), Vector2(0.0, -5.0), Vector2(12.0, -3.4)]


func _initialize() -> void:
	call_deferred("_medir")


func _medir() -> void:
	Engine.set_meta("lab_sin_raton", true)
	Partida.carpeta = "user://medir_terrafina_plaza/"
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var t0 := Time.get_ticks_msec()
	var paquete := load(ESCENA) as PackedScene
	var escena: Node = paquete.instantiate()
	root.add_child(escena)
	var t1 := Time.get_ticks_msec()
	await process_frame
	await RenderingServer.frame_post_draw
	var t2 := Time.get_ticks_msec()
	print("CARGA: %d ms hasta montar el nivel, %d ms hasta el primer fotograma" % [t1 - t0, t2 - t0])
	await create_timer(8.0).timeout
	await _pasada(escena, "con fondo")
	(escena.find_child("MourindadeFondo", true, false) as Node3D).visible = false
	await _pasada(escena, "sin fondo")
	(escena.find_child("MourindadeFondo", true, false) as Node3D).visible = true
	var sitio := escena
	for viaje: Array in [["TerraFinaCasaMid:inicio", "plaza → casa"], ["TerraFinaPlaza:casa_mid", "casa → plaza"],
			["TerraFinaCasaMid:inicio", "plaza → casa, otra vez"]]:
		await create_timer(4.0).timeout       # que dé tiempo a la precarga del destino, como andando
		var antes := Time.get_ticks_msec()
		Niveles.ir_a(sitio, viaje[0])
		while Niveles.en_curso:
			await process_frame
		print("CAMBIO %s: %d ms" % [viaje[1], Time.get_ticks_msec() - antes])
		for hijo in root.get_children():
			if not hijo.is_queued_for_deletion() and "nivel" in hijo:
				sitio = hijo
	# En la casa, con la cama de Meshy y sin ella, en la misma pasada: la diferencia entre ejecuciones es mayor que la de la cama.
	var cama := sitio.find_child("CamaMoura", true, false) as Node3D
	for con_cama: bool in [true, false, true]:
		if cama != null:
			cama.visible = con_cama
		await create_timer(3.0).timeout
		var n := Engine.get_frames_drawn()
		var us := Time.get_ticks_usec()
		await create_timer(4.0).timeout
		print("FPS en la casa %s: %.0f · llamadas de dibujo %d · triángulos dibujados %d" % ["con cama" if con_cama else "sin cama",
			float(Engine.get_frames_drawn() - n) * 1000000.0 / float(Time.get_ticks_usec() - us),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	print("OK    medido")
	print("FALLOS: 0")
	quit(0)


func _pasada(escena: Node, nombre: String) -> void:
	var jugadora := escena.get("_jugador") as Node3D
	var suma := 0.0
	for p in PUNTOS:
		var punto: Vector3 = escena.call("punto_maqueta", p.x, p.y)
		var pj := jugadora.get("pj") as Node3D
		if pj != null:
			pj.position = punto
		jugadora.position = punto
		escena.set("_camara_salto", true)
		await create_timer(1.0).timeout
		var n := Engine.get_frames_drawn()
		var us := Time.get_ticks_usec()
		await create_timer(3.0).timeout
		var fps := float(Engine.get_frames_drawn() - n) * 1000000.0 / float(Time.get_ticks_usec() - us)
		suma += fps
		print("FPS %s en %s: %.0f · llamadas de dibujo %d · triángulos %d" % [nombre, p, fps,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	print("FPS MEDIA %s: %.0f" % [nombre, suma / PUNTOS.size()])
