extends "res://herramientas/captura_salas_montados.gd"
## 22/12/2026: fotos de las salas de cuestas de la ruta, con el encuadre a mano como en captura_puzles_fisica.gd.
##   godot --path . --script res://herramientas/captura_cuestas_bosques.gd [-- dir=<carpeta>] [nombre de la sala…]

const SALAS: Array = [
	["calzo_bosque03", "res://escenas/PruebaBosqueCabana.tscn", Rect2i(1, 47, 15, 8), Vector2i(9, 52)],
	["cornisa_bosque02", "res://escenas/PruebaBosqueProto02.tscn", Rect2i(12, 41, 13, 9), Vector2i(17, 48)],
	["vallecito_bosque01", "res://escenas/Bosque01C.tscn", Rect2i(24, 33, 14, 8), Vector2i(29, 39)],
	["tronco_bosque01", "res://escenas/Bosque01C.tscn", Rect2i(24, 58, 13, 9), Vector2i(31, 62)],
	["esquina_bosque01", "res://escenas/Bosque01C.tscn", Rect2i(28, 8, 12, 8), Vector2i(32, 12)],
	["caida_bosque02", "res://escenas/PruebaBosqueProto02.tscn", Rect2i(77, 60, 14, 9), Vector2i(84, 67)],
	["contrapeso_bosque02", "res://escenas/PruebaBosqueProto02.tscn", Rect2i(59, 32, 12, 8), Vector2i(64, 38)],
	["no_sube_bosque03", "res://escenas/PruebaBosqueCabana.tscn", Rect2i(20, 49, 13, 10), Vector2i(28, 56)],
	["hondonada_bosque03", "res://escenas/PruebaBosqueCabana.tscn", Rect2i(45, 41, 13, 9), Vector2i(51, 48)]]


func _escenario() -> void:
	DIR = "res://docs/conceptos/cuestas/ruta"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			DIR = a.trim_prefix("dir=")
	root.get_window().size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	CicloDia3D.DURACION_DIA_S = 0.0          # la hora avanza mientras carga el nivel y las fotos salían de noche
	var cuales: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.contains("="))
	for k in SALAS:
		if not cuales.is_empty() and not cuales.has(String(k[0])):
			continue
		if maqueta != null and is_instance_valid(maqueta):
			var vieja: Node = maqueta
			while vieja.get_parent() != null and vieja.get_parent() != root:
				vieja = vieja.get_parent()
			vieja.free()
			maqueta = null
			await avanzar(5)
		Flags.nuevo()
		Estado.nuevo()
		await cargar(k[1], true, 4800)
		# Que no gire la cámara quien esté usando el equipo.
		maqueta.set_process_input(false)
		maqueta.set_process_unhandled_input(false)
		if "_raton_liberado" in maqueta:
			maqueta.set("_raton_liberado", true)
			maqueta.set("_giro_cam", 0.0)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		for e in get_nodes_in_group("combate3d"):
			e.process_mode = Node.PROCESS_MODE_DISABLED
		CicloDia3D.HORA = 10.0
		colocar_jugador(k[3])
		await avanzar_s(4.0)
		_ocultar_paneles()
		await _foto_amplia(k[2], "%s/%s.jpg" % [DIR, k[0]])
		await _foto_normal("%s/%s_cerca.jpg" % [DIR, k[0]])
	_ok("salas fotografiadas", true)
