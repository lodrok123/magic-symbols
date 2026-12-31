extends "res://herramientas/escenario_base.gd"
## 31/12/2026 · FOTOS Y COSTE DEL BOSQUE 01 de la ruta (Bosque01C, horneado) con la cámara del juego: cuatro sitios del bosque, la práctica del Rebote (sin resolver y resuelta),
## el camposanto con el jabalí y las dos salas de los épicos. De cada sitio dice la hierba sembrada y lo que tarda la gráfica en dibujar.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_bosque01_vestido -Ventana -ALaVez 1 -Extra "dir=C:/ruta/de/salida"
## `dir=` es obligatorio. Con `resuelta` además marca la práctica como resuelta y repite su foto. Con nombres de sitio, solo esos.

const SITIOS: Array = [
	["claro_lesmas", Vector2i(24, 72)], ["refugio", Vector2i(31, 53)], ["sendero", Vector2i(18, 45)], ["corro_chaman", Vector2i(20, 12)],
	["camposanto", Vector2i(21, 84)], ["practica", Vector2i(7, 15)], ["dos_rebotes", Vector2i(9, 7)], ["esquina", Vector2i(32, 12)],
]

var _dir: String = ""


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			_dir = a.trim_prefix("dir=")
	_ok("0 hay carpeta de salida (dir=)", _dir != "")
	if _dir == "":
		return
	DirAccess.make_dir_recursive_absolute(_dir)
	Partida.carpeta = "user://captura_bosque01/"
	Flags.nuevo()
	Estado.nuevo()
	root.get_window().size = Vector2i(1600, 900)
	CicloDia3D.DURACION_DIA_S = 0.0
	await cargar("res://escenas/Bosque01C.tscn", true, 4800)
	if maqueta == null or jugador == null:
		return
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	if "_raton_liberado" in maqueta:
		maqueta.set("_raton_liberado", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for e in get_nodes_in_group("combate3d"):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for e in get_nodes_in_group("verraco"):
		(e as Node).set_physics_process(false)
	await avanzar_s(3.0)
	var cuales: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.contains("=") and a != "resuelta")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for s in SITIOS:
		if not cuales.is_empty() and not cuales.has(String(s[0])):
			continue
		await _foto(String(s[0]), s[1])
	if cuales.is_empty() or cuales.has("jabali"):
		# El jabalí, suelto: se le ve acechar y embestir desde donde se le encuentra.
		var jab: Node3D = (maqueta.get_node("Puzles") as Puzle3D).nodo("fr_jabali") as Node3D
		if jab != null:
			jugador.set("vida", 100000.0)
			print("      jabalí antes de soltar en ", jab.global_position, " visible ", jab.is_visible_in_tree(), " mallas ", jab.find_children("*", "MeshInstance3D", true, false).size())
			jab.set_physics_process(true)
			await _foto("jabali_lejos", Vector2i(23, 89))          # a más de siete casillas: acecha quieto
			jab.set_physics_process(false)                             # ya ha acechado un rato: se le para para retratarlo quieto
			await _foto("jabali_quieto", Vector2i(19, 85))
			jab.set_physics_process(true)
			colocar_jugador(Vector2i(21, 84))
			maqueta.set("_camara_salto", true)
			await avanzar_s(1.0)
			await _foto("jabali_acecha", Vector2i(21, 84))
			print("      jabalí en ", jab.global_position, " fase ", jab.get("fase"), " visible ", jab.is_visible_in_tree())
	if OS.get_cmdline_user_args().has("resuelta"):
		var pz: Puzle3D = maqueta.get_node("Puzles") as Puzle3D
		Repertoire.max_glifos = 0
		for g in ["flecha", "rebote"]:
			Repertoire.unlock_sigil(g)
		Repertoire.max_sigils_per_page = 3
		colocar_jugador(Vector2i(7, 14))
		lanzar("fuego", ["flecha", "rebote"], Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(-56.0)) * 8.0)
		await avanzar_s(5.0)
		_ok("la práctica queda resuelta", bool(pz.nodo("cats11_br").get("is_lit")) and bool(pz.nodo("cats11_puerta").get("abierta")))
		await _foto("practica_resuelta", Vector2i(7, 15))
		# Las dos salas de los épicos, con su cofre ya a la vista.
		Flags.i().poner("bosque01prototipo01.cats12.hecho")
		Flags.i().poner("bosque01prototipo01.cats22.hecho")
		await avanzar_s(3.0)
		await _foto("epico_dos_rebotes", Vector2i(9, 7))
		await _foto("epico_esquina", Vector2i(32, 15))
	print("      riqueza del suelo: ", maqueta.get("riqueza_cuentas"))
	var h: Variant = maqueta.get("_hierba")
	if h != null:
		print("      hierba (bloques creados): ", h.call("estadisticas") if h.has_method("estadisticas") else h.get("_stats").size())


func _foto(nombre: String, c: Vector2i) -> void:
	CicloDia3D.HORA = 10.0
	colocar_jugador(c)
	maqueta.set("_camara_salto", true)
	await avanzar_s(2.0)
	var gpu: float = 0.0
	var n: int = 40
	for i in n:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	var rotulo: Node = root.get_node_or_null("RotuloZona")
	if rotulo != null:
		rotulo.set("visible", false)          # el rótulo de la sala tapa media foto
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_dir, nombre], 0.93)
	print("      %s %s · gpu %.2f ms · llamadas de dibujo %d · primitivas %d" % [nombre, c, gpu / n,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
