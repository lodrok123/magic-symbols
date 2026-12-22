extends "res://herramientas/captura_salas_montados.gd"
## 22/12/2026: fotos del juego del calzo (Bosque 03) y la cornisa (Bosque 02), con el encuadre a mano como en captura_puzles_fisica.gd.
##   godot --path . --script res://herramientas/captura_cuestas_bosques.gd [-- dir=<carpeta>]

const SALAS: Array = [
	["calzo_bosque03", "res://escenas/PruebaBosqueCabana.tscn", Rect2i(1, 47, 15, 8), Vector2i(9, 52)],
	["cornisa_bosque02", "res://escenas/PruebaBosqueProto02.tscn", Rect2i(12, 41, 13, 9), Vector2i(17, 48)]]


func _escenario() -> void:
	DIR = "res://docs/conceptos/cuestas/ruta"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			DIR = a.trim_prefix("dir=")
	root.get_window().size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for k in SALAS:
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
		colocar_jugador(k[3])
		await avanzar_s(4.0)
		_ocultar_paneles()
		await _foto_amplia(k[2], "%s/%s.jpg" % [DIR, k[0]])
		await _foto_normal("%s/%s_cerca.jpg" % [DIR, k[0]])
	_ok("dos salas fotografiadas", true)
