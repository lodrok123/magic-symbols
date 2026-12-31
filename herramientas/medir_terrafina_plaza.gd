extends SceneTree
## Tiempo de carga y rendimiento de la Mourindade (plaza alta, escaleras y terraza baja) en ventana 1280×720, con reloj real.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 medir_terrafina_plaza -Ventana
## Sin tope de sincronía vertical. En cada punto, con la cámara A mirando a varios lados: fotogramas por segundo de media, el p95
## del tiempo por fotograma, llamadas de dibujo y triángulos. No guarda nada en la partida de Pablo.

const ESCENA := "res://escenas/PrototipoTerraFinaPlaza.tscn"
## [nombre, punto (maqueta), giros de la cámara en grados (0 = norte)]
const PUNTOS: Array = [
	["alta casa de Mid", Vector2(-11.45, -9.4), [0, 180]],
	["alta oeste", Vector2(-12.0, -3.4), [0, 90, 180, 270]],
	["alta puente", Vector2(0.0, -5.0), [0, 180]],
	["alta este", Vector2(12.0, -3.4), [0, 90, 180, 270]],
	["escalera oeste", Vector2(-5.46, 2.2), [0, 180]],
	["escalera este", Vector2(5.46, 2.2), [0, 180]],
	["baja hogar", Vector2(-12.0, 13.5), [0, 90, 180, 270]],
	["baja puente", Vector2(0.0, 10.0), [0, 90, 180, 270]],
	["baja mercado", Vector2(12.0, 12.0), [0, 90, 180, 270]],
	["baja extremo oeste", Vector2(-18.5, 17.0), [0, 90, 180, 270]],
	["baja extremo este", Vector2(18.5, 17.0), [0, 90, 180, 270]],
]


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
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await create_timer(8.0).timeout
	var jugadora := escena.get("_jugador") as Node3D
	var suma := 0.0
	var n_tomas := 0
	var peor_p95 := 0.0
	var peor_fps := 1.0e9
	for punto: Array in PUNTOS:
		var p: Vector2 = punto[1]
		for giro: int in punto[2]:
			var q: Vector3 = escena.call("punto_maqueta", p.x, p.y)
			q.y += Terreno3D.relieve_terreno_en(q)
			var pj := jugadora.get("pj") as Node3D
			if pj != null:
				pj.position = q
			jugadora.position = q
			escena.set("_giro_cam", float(giro))
			escena.set("_yaw_vista", float(giro))
			escena.set("_camara_salto", true)
			await create_timer(0.8).timeout
			var tiempos := PackedFloat64Array()
			var gpu := 0.0
			var inicio := Time.get_ticks_usec()
			var antes := inicio
			while antes - inicio < 2500000:
				await process_frame
				var ahora := Time.get_ticks_usec()
				tiempos.append(float(ahora - antes) / 1000.0)
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
				antes = ahora
			var fps := float(tiempos.size()) * 1000000.0 / float(antes - inicio)
			gpu /= float(tiempos.size())
			tiempos.sort()
			var p95 := tiempos[int(float(tiempos.size() - 1) * 0.95)]
			suma += fps
			n_tomas += 1
			peor_p95 = maxf(peor_p95, p95)
			peor_fps = minf(peor_fps, fps)
			print("FPS %s, giro %d: %.0f · p95 %.1f ms · GPU %.2f ms · llamadas %d · triángulos %d" % [punto[0], giro, fps, p95, gpu,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	print("FPS MEDIA: %.0f · peor toma %.0f · peor p95 %.1f ms (%d tomas)" % [suma / n_tomas, peor_fps, peor_p95, n_tomas])
	print("MEMORIA de vídeo: %.0f MB" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
	print("OK    medido")
	print("FALLOS: 0")
	quit(0)
