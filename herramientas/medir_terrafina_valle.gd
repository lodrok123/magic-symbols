extends SceneTree
## Tiempo de carga y rendimiento del valle de Giamonios en ventana 1280×720, con reloj real.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 medir_terrafina_valle -Ventana
## Sin tope de sincronía vertical. En cada punto, con la cámara A mirando a varios lados, y en cada mirador: fotogramas por segundo de
## media, el p95 del tiempo por fotograma, llamadas de dibujo y triángulos. No guarda nada en la partida de Pablo.
## Con `--solo=carga` acaba tras medir la carga.
## Con `--sin=sombras` o `--sin=lejos` (titán y horizonte) se mide qué cuestan.

const ESCENA := "res://escenas/PrototipoTerraFinaValle.tscn"
## [nombre, punto (maqueta), giros de la cámara en grados (0 = norte)]
const PUNTOS: Array = [
	["entrada sur", Vector2(4.0, 17.75), [0, 90, 180, 270]],
	["plaza alta", Vector2(4.0, 6.0), [0, 90, 180, 270]],
	["templo", Vector2(4.0, -5.0), [0]],
	["puente norte", Vector2(-8.0, 1.0), [0, 90]],
	["puente sur", Vector2(-8.0, 16.0), [0, 90]],
	["cantera", Vector2(-18.0, -4.0), [0, 270]],
	["terraza poniente", Vector2(-20.5, -15.5), [0, 180]],
	["terraza levante", Vector2(21.0, -15.5), [0, 180]],
	["corredor poniente", Vector2(-33.5, 0.0), [0, 90]],
	["corredor levante", Vector2(33.5, -3.0), [0, 270]],
	["puerta de la ciudad", Vector2(19.0, 15.0), [0, 180]],
]

var _suma := 0.0
var _tomas := 0
var _peor_p95 := 0.0
var _peor_fps := 1.0e9


func _initialize() -> void:
	call_deferred("_medir")


func _medir() -> void:
	var sin := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sin="):
			sin = a.substr(6)
	Engine.set_meta("lab_sin_raton", true)
	Partida.carpeta = "user://medir_terrafina_valle/"
	Flags.nuevo()
	Flags.i().poner("terrafina.valle.presentacion")
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var t0 := Time.get_ticks_msec()
	var paquete := load(ESCENA) as PackedScene
	print("CARGA: guiones y escena %d ms" % (Time.get_ticks_msec() - t0))
	var partes: Array[Resource] = []       # se quedan en memoria: el nivel las encuentra ya leídas y lo que falta es montarlas
	for parte: String in ["aldea", "naturaleza", "titan", "horizonte"]:
		var tp := Time.get_ticks_msec()
		partes.append(load("res://arte/terra_fina_pueblo/valle_%s.scn" % parte))
		print("CARGA: leer valle_%s %d ms" % [parte, Time.get_ticks_msec() - tp])
	var escena: Node = paquete.instantiate()
	if sin == "lejos":
		escena.set("con_lejos", false)
	root.add_child(escena)
	var t1 := Time.get_ticks_msec()
	await process_frame
	await RenderingServer.frame_post_draw
	var t2 := Time.get_ticks_msec()
	print("CARGA: %d ms hasta montar el nivel, %d ms hasta el primer fotograma" % [t1 - t0, t2 - t0])
	if OS.get_cmdline_user_args().has("--solo=carga"):
		print("FALLOS: 0")
		quit(0)
		return
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await create_timer(8.0).timeout
	if sin == "sombras":
		(escena.get("_sol") as DirectionalLight3D).shadow_enabled = false
	var jugadora := escena.call("jugadora") as Node3D
	for punto: Array in PUNTOS:
		var p: Vector2 = punto[1]
		for giro: int in punto[2]:
			_poner(escena, jugadora, p)
			escena.set("_giro_cam", float(giro))
			escena.set("_yaw_vista", float(giro))
			escena.set("_camara_salto", true)
			await create_timer(0.8).timeout
			await _toma("%s, giro %d" % [punto[0], giro])
	escena.set("_giro_cam", 0.0)
	escena.set("_yaw_vista", 0.0)
	var mir: Node = escena.get("miradores")
	for i: int in mir.MIRADORES.size():
		_poner(escena, jugadora, mir.MIRADORES[i][1])
		await create_timer(0.5).timeout
		mir.mirar(i)
		await create_timer(1.0).timeout
		await _toma("mirador %s" % mir.MIRADORES[i][0])
		mir.volver()
		await create_timer(1.0).timeout
	print("FPS MEDIA: %.0f · peor toma %.0f · peor p95 %.1f ms (%d tomas)" % [_suma / _tomas, _peor_fps, _peor_p95, _tomas])
	print("MEMORIA de vídeo: %.0f MB" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
	print("OK    medido")
	print("FALLOS: 0")
	quit(0)


func _poner(escena: Node, jugadora: Node3D, p: Vector2) -> void:
	var q: Vector3 = escena.call("suelo_maqueta", p.x, p.y)
	var pj := jugadora.get("pj") as Node3D
	if pj != null:
		pj.position = q
	jugadora.position = q


func _toma(nombre: String) -> void:
	var tiempos := PackedFloat64Array()
	var gpu := 0.0
	var inicio := Time.get_ticks_usec()
	var antes := inicio
	while antes - inicio < 2000000:
		await process_frame
		var ahora := Time.get_ticks_usec()
		tiempos.append(float(ahora - antes) / 1000.0)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		antes = ahora
	var fps := float(tiempos.size()) * 1000000.0 / float(antes - inicio)
	gpu /= float(tiempos.size())
	tiempos.sort()
	var p95 := tiempos[int(float(tiempos.size() - 1) * 0.95)]
	_suma += fps
	_tomas += 1
	_peor_p95 = maxf(_peor_p95, p95)
	_peor_fps = minf(_peor_fps, fps)
	print("FPS %s: %.0f · p95 %.1f ms · GPU %.2f ms · llamadas %d · triángulos %d" % [nombre, fps, p95, gpu,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
