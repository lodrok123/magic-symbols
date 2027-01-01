extends "res://herramientas/captura_salas_montados.gd"
## 31/12/2026 (MS-1116) · FOTOS de «El peso tras la ventana» dentro de BosqueProto02, con la cámara del juego. NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_peso_ventana_bosque02.gd -- dir=C:/carpeta/de/las/fotos

const RECTA: Rect2i = Rect2i(44, 21, 13, 10)


func _escenario() -> void:
	kit_de_pruebas = true
	var dir: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			dir = a.trim_prefix("dir=")
	_ok("se indica dónde guardar las fotos", dir != "")
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var carpeta: String = "user://captura_peso_ventana_b2/"
	Partida.carpeta = carpeta
	Partida.ruta_flags_v1 = carpeta + "flags.json"
	Partida.ruta_misiones_v1 = carpeta + "misiones.json"
	Flags.nuevo()
	Estado.nuevo()
	for g in ["haz", "muro", "rebote", "buscar"]:
		Flags.i().poner("global.glifo." + g)          # lo que se trae al llegar aquí
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaBosqueProto02.tscn", true)
	if maqueta == null:
		return
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	if "_raton_liberado" in maqueta:
		maqueta.set("_raton_liberado", true)
		maqueta.set("_giro_cam", 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()
	await avanzar_s(4.0)
	await _parada(Vector2i(44, 29), dir + "/1_camino_llegando.jpg")
	await _parada(Vector2i(48, 31), dir + "/1b_camino_sur.jpg")
	await _parada(Vector2i(49, 30), dir + "/2_entrada_claro.jpg")
	await _parada(Vector2i(51, 28), dir + "/3_dentro_claro.jpg")
	await _parada(Vector2i(54, 27), dir + "/4_delante_ventana.jpg")
	await _foto_amplia(RECTA, dir + "/5_claro_amplio.jpg")
	colocar_jugador(Vector2i(54, 27))
	await avanzar_s(1.0)
	_ocultar_paneles()
	lanzar_a_celda("fuego", ["flecha", "rebote"], Vector2i(57, 23), Vector2i(54, 27))
	var pz: Node = maqueta.get_node("Puzles")
	var cp: Node = pz.call("nodo", "cat6_cp")
	var t0: float = reloj.t
	while float(cp.get("bajada")) < 0.4 and reloj.t - t0 < 8.0:
		await process_frame
	await _foto_normal(dir + "/6_peso_cayendo.jpg")
	await avanzar_s(5.0)
	_ok("la reja se abre", bool((pz.call("nodo", "cat6_rj") as Node).get("abierta")))
	await _foto_normal(dir + "/7_abierta_desde_ventana.jpg")
	await _parada(Vector2i(49, 27), dir + "/8_reja_abierta.jpg")
	await _foto_amplia(RECTA, dir + "/9_claro_amplio_abierto.jpg")


func _parada(c: Vector2i, ruta: String) -> void:
	colocar_jugador(c)
	await avanzar_s(4.0)
	_ocultar_paneles()
	await _foto_normal(ruta)
