extends "res://herramientas/escenario_base.gd"
## CAPTURAS DEL RECORRIDO NUEVO DE LA CUEVA DE TERRA FINA (11/12/2026, nivel CuevaTerrafinaRecorrido01) con la cámara del juego: la entrada, una sala de obra,
## un ramal de roca, la sala del rostro, la vena recta y la arena del jefe. Sin rótulos ni titileo. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_cueva_recorrido.gd -- <carpeta>
## Salen <carpeta>/<sitio>.png. La lámina la monta herramientas/lamina_cueva_recorrido.py.
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const NIVEL: String = "CuevaTerrafinaRecorrido01"
## [archivo, nodo de la receta, desplazamiento en casillas desde el centro de la sala]
const SITIOS: Array = [["1_entrada", "boca", Vector2i(0, 1)], ["2_obra_vagoneta", "p1", Vector2i(0, 0)], ["3_obra_galeria", "galeria", Vector2i(0, 0)],
	["4_ramal_roca_vagoneta", "r1", Vector2i(0, 0)], ["5_ramal_cristales", "r5", Vector2i(0, 0)], ["6_sala_del_rostro", "cara", Vector2i(0, 0)],
	["7_vena_recta", "haz", Vector2i(0, 0)], ["8_obra_fila_braseros", "fila", Vector2i(0, 0)], ["9_arena_del_jefe", "jefe", Vector2i(0, 2)]]
const TAM_VENTANA: Vector2i = Vector2i(1280, 720)


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var dir: String = a[0] if a.size() > 0 else ProjectSettings.globalize_path("res://docs/capturas/cueva_recorrido")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_window().size = TAM_VENTANA
	LuzTitila3D.activo = false
	Flags.nuevo()
	Estado.nuevo()
	var m: Dictionary = Exportador.generar_desde_texto(FileAccess.get_file_as_string(Exportador.ruta_mapa(NIVEL)))
	await cargar(Exportador.ruta_escena(NIVEL), false)
	if maqueta == null:
		quit(1)
		return
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	var reglas: Node = maqueta.get_node_or_null("Reglas")
	if reglas != null:
		var t0: int = Time.get_ticks_msec()
		while (reglas.get("lab") == null or not bool(reglas.get("lab").get("listo"))) and Time.get_ticks_msec() - t0 < 90000:
			await process_frame
	await avanzar(90)
	var t1: int = Time.get_ticks_msec()
	while not bool(maqueta.get("v4_listo")) and Time.get_ticks_msec() - t1 < 90000:
		await process_frame
	_ocultar_ui(root)
	if maqueta.has_method("_siguiente_modo"):
		maqueta.call("_siguiente_modo")
		maqueta.call("_siguiente_modo")
		await avanzar(20)
	var rects: Dictionary = {}
	for s in m["salas"]:
		if s.has("nodo"):
			rects[String(s["nodo"])] = s["rect"]
	for s in SITIOS:
		if not rects.has(String(s[1])):
			continue
		var r: Rect2i = rects[String(s[1])]
		var c: Vector2i = r.position + r.size / 2 + (s[2] as Vector2i)
		colocar_jugador(c)
		await avanzar(70)
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(dir.path_join("%s.png" % String(s[0])))
		print("CAPTURA %s en %s" % [String(s[0]), str(c)])
	print("Capturas en ", dir)
	quit(_fallos)


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
