extends "res://herramientas/captura_salas_montados.gd"
const SALAS: Array = [
	["campana","res://escenas/Bosque01C.tscn",Rect2i(21,66,12,10),Vector2i(27,70)],
	["laxe","res://escenas/Bosque01C.tscn",Rect2i(6,21,13,11),Vector2i(10,26)],
	["farol","res://escenas/PruebaBosqueProto02.tscn",Rect2i(1,21,12,10),Vector2i(5,25)],
	["esclusa","res://escenas/PruebaBosqueProto02.tscn",Rect2i(63,59,13,11),Vector2i(68,64)],
	["noria","res://escenas/PruebaBosqueProto02.tscn",Rect2i(20,30,11,10),Vector2i(22,35)],
	["umbral","res://escenas/PruebaBosqueProto02.tscn",Rect2i(76,0,13,10),Vector2i(82,7)],
	["tahona","res://escenas/PuestoLeonardo.tscn",Rect2i(67,31,11,10),Vector2i(72,36)],
	["secadero","res://escenas/PuestoLeonardo.tscn",Rect2i(15,9,13,11),Vector2i(21,16)],
]
func _escenario() -> void:
	DIR = "res://docs/conceptos/fraga/juego"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			DIR = a.trim_prefix("dir=")
	root.get_window().size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	CicloDia3D.DURACION_DIA_S = 0.0          # la hora avanza mientras carga el nivel y las fotos salían de noche
	var cuales: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.contains("="))
	var escena_actual := ""
	for k in SALAS:
		if not cuales.is_empty() and not cuales.has(String(k[0])):
			continue
		if escena_actual != k[1]:
			escena_actual = k[1]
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
		await avanzar_s(1.0)
		_ocultar_paneles()
		if k[0] == "noria":
			var anterior := root.get_camera_3d()
			var cenital := Camera3D.new()
			maqueta.add_child(cenital)
			var foco := Terreno3D.centro_de(Vector2i(25,34),Terreno3D.y_pies(Vector2i(25,34)))
			cenital.global_position = foco + Vector3(3,19,6)
			cenital.look_at(foco)
			cenital.fov = 52.0
			cenital.current = true
			await avanzar(5)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(DIR+"/noria.jpg",.94)
			anterior.current = true
			cenital.queue_free()
			await avanzar(5)
		else:
			await _foto_amplia(k[2], "%s/%s.jpg" % [DIR, k[0]])
		await _foto_normal("%s/%s_cerca.jpg" % [DIR, k[0]])
	_ok("salas fotografiadas", true)
