extends SceneTree
## 20/12/2026 · Fotos de Ruinas 01 (Gondemunde dentro del juego) con la cámara del juego siguiendo a la jugadora. Una por punto del recorrido.
##   godot --path . --script res://herramientas/captura_ruinas01.gd -- <carpeta de salida>

const PUNTOS: Array = [
	["1_llegada", Vector2i(9, 27)],
	["2_porton", Vector2i(9, 23)],
	["3_barrio", Vector2i(9, 17)],
	["4_carcel", Vector2i(9, 9)],
	["5_patio", Vector2i(9, 5)],
	["6_forja", Vector2i(4, 18)],        # 22/12: las casas de los lados
	["7_carbonera", Vector2i(4, 21)],
	["8_aljibero", Vector2i(14, 18)],
	["9_barca", Vector2i(14, 21)],
	["10_rincon", Vector2i(13, 14)],     # el murete del nordeste
	["11_ladera", Vector2i(15, 22)],     # 23/12: el hueco del murete que sube a La ladera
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
	var solo: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray()      # «6_forja,planta»
	for p in PUNTOS:
		if not solo.is_empty() and not solo.has(p[0]):
			continue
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
	if solo.has("planta"):      # el barrio desde arriba, para mirar los pasos y los rellanos de las casas de los lados
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 24.0
		cam.far = 200.0
		escena.add_child(cam)
		var o: Vector3 = Terreno3D.centro_de(Vector2i(9, 18), 0.0)
		cam.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), o + Vector3(0, 60, 3))
		cam.make_current()
		for _i in 30:
			cam.make_current()
			await process_frame
		root.get_viewport().get_texture().get_image().save_png(carpeta.path_join("planta.png"))
	quit()


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
