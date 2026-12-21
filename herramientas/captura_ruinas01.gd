extends SceneTree
## 20/12/2026 · Fotos de Ruinas 01 (Gondemunde dentro del juego) con la cámara del juego siguiendo a la jugadora. Una por punto del recorrido.
##   godot --path . --script res://herramientas/captura_ruinas01.gd -- <carpeta de salida>

const PUNTOS: Array = [
	["1_llegada", Vector2i(9, 27)],
	["2_porton", Vector2i(9, 23)],
	["3_barrio", Vector2i(9, 17)],
	["4_carcel", Vector2i(9, 9)],
	["5_patio", Vector2i(9, 5)],
]


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var args := OS.get_cmdline_user_args()
	var carpeta: String = args[0] if args.size() > 0 else "user://capturas_ruinas01"
	DirAccess.make_dir_recursive_absolute(carpeta)
	var escena: Node = (load("res://escenas/PruebaRuinas01.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	current_scene = escena
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and not Niveles._lista(self, escena):
		await process_frame
	for _i in 60:
		await process_frame
	_ocultar_ui(root)
	var j: Node3D = Niveles._jugador(self) as Node3D
	for p in PUNTOS:
		var c: Vector2i = p[1]
		var pos: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		j.position = pos
		var pj: Node3D = j.get("pj") as Node3D
		if pj != null:
			pj.position = pos
		for _i in 90:
			await process_frame
		var ruta: String = carpeta.path_join(String(p[0]) + ".png")
		root.get_viewport().get_texture().get_image().save_png(ruta)
		print("foto ", ruta)
	quit()


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
