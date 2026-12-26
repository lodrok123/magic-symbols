extends "res://herramientas/captura_cuestas_bosques.gd"
## 24/12/2026: el Bosque 03 en uno (PuestoLeonardo ampliado al este). Cinco fotos con la cámara del juego y DE NOCHE, como se juega (la hora la para `puesto_leonardo.gd`). Con ventana:
##   godot --path . --script res://herramientas/captura_bosque03_union.gd [-- dir=<carpeta> solo=3_no_sube,4_hondonada]

const ESCENA: String = "res://escenas/PuestoLeonardo.tscn"
const SITIOS: Array = [                      # [archivo, casilla de la jugadora]
	["1_llegada", Vector2i(71, 35)],
	["2_calzo", Vector2i(59, 32)],
	["3_no_sube", Vector2i(46, 31)],
	["3b_placa", Vector2i(49, 30)],
	["4_hondonada", Vector2i(30, 33)],
	["5_tronco", Vector2i(18, 34)]]
const ARRIMADA_U: float = 1.0                 # al tronco hay que llegar hasta tocarlo: la cámara del juego apenas ve al sur de la jugadora


func _escenario() -> void:
	DIR = "user://capturas_bosque03_union"
	var solo: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=").split(",")
		if a.begins_with("dir="):
			DIR = a.trim_prefix("dir=")
	root.get_window().size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ESCENA, true, 4800)
	# Que no gire la cámara quien esté usando el equipo.
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	if "_raton_liberado" in maqueta:
		maqueta.set("_raton_liberado", true)
		maqueta.set("_giro_cam", 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await avanzar_s(3.0)
	for k in SITIOS:
		if not solo.is_empty() and not solo.has(k[0]):
			continue
		colocar_jugador(k[1])
		if k[0] == "5_tronco":
			jugador.global_position.z += ARRIMADA_U
			(jugador.get("pj") as Node3D).global_position = jugador.global_position
		maqueta.set("_camara_salto", true)
		await avanzar_s(6.0)
		_ocultar_paneles()
		await _foto_normal("%s/%s.jpg" % [DIR, k[0]])
	_ok("fotografiado de noche", CicloDia3D.es_noche())
