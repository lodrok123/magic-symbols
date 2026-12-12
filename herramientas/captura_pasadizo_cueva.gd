extends "res://herramientas/captura_cueva_gen.gd"
## CAPTURAS de las piezas de Meshy del pasadizo en los niveles de cueva (12/12/2026). NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_pasadizo_cueva.gd -- <carpeta> <escena.tscn> <nombre>=<x>,<y> [<nombre>=<x>,<y> …]
## Pone a la jugadora en cada casilla (o la de suelo más cercana) y guarda <carpeta>/<nombre>.png con la cámara del juego.


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var dir: String = a[0]
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_window().size = TAM_VENTANA
	LuzTitila3D.activo = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar(String(a[1]), false)
	if maqueta == null:
		print("FALLO: no carga ", a[1])
		return
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	var reglas: Node = maqueta.get_node_or_null("Reglas")
	if reglas != null:
		var t0: int = Time.get_ticks_msec()
		while (reglas.get("lab") == null or not bool(reglas.get("lab").get("listo"))) and Time.get_ticks_msec() - t0 < 120000:
			await process_frame
	await avanzar(90)
	_ocultar_ui(root)
	if maqueta.has_method("_siguiente_modo"):
		maqueta.call("_siguiente_modo")
		maqueta.call("_siguiente_modo")
		await avanzar(20)
	for k in range(2, a.size()):
		var nombre: String = String(a[k]).get_slice("=", 0)
		var xy: PackedStringArray = String(a[k]).get_slice("=", 1).split(",")
		colocar_jugador(_suelo_cerca(Vector2i(int(xy[0]), int(xy[1]))))
		await avanzar(90)
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(dir.path_join(nombre + ".png"))
		print("captura ", nombre)
	print("Capturas en ", dir)
