extends "res://herramientas/escenario_base.gd"
## 29/12/2026 · Fotos de la pila SANA (izquierda, rearme 8) y la RAJADA (derecha, rearme 0,6) una junto a otra en las ruinas de interior de
## GondPrision: en seco, recién mojadas, a los 0,3 s y a los 4 s. Con la cámara del juego (`juego`), con una a 60° desde el sur (`sesenta`)
## y de cerca (`cerca`). Las pilas se ponen solo para la foto: no toca el mapa. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_pila_rajada.gd      → output/pila_rajada/

const DIR: String = "res://output/pila_rajada"


func _escenario() -> void:
	Partida.AUTOGUARDADO = false
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaGondPrision.tscn", true)
	if maqueta == null:
		return
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	if "_raton_liberado" in maqueta:
		maqueta.set("_raton_liberado", true)
		maqueta.set("_giro_cam", 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	await avanzar_s(1.0)
	var c: Vector2i = _sitio(Terreno3D.celda_de(jugador.global_position))
	print("pilas en %s y %s" % [c + Vector2i(-1, 0), c + Vector2i(1, 0)])
	var sana: Pulsador3D = _pila(c + Vector2i(-1, 0), "sano", 8.0)
	var rajada: Pulsador3D = _pila(c + Vector2i(1, 0), "rajado", 0.6)
	colocar_jugador(c + Vector2i(0, 2))
	await avanzar_s(4.0)
	for n in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	await _fotos("1_seco", c)
	await _foto_de("raja", "1_seco", c)
	# con el caño girado hacia el surco (como la deja ConexionesPuzle3D), la raja sigue mirando a la cámara
	for giro in [["5_cano_al_sur", Vector3(0.0, 0.0, 1.0)], ["6_cano_al_oeste", Vector3(-1.0, 0.0, 0.0)]]:
		rajada.orientar_cano(giro[1])
		await _foto_de("raja", String(giro[0]), c)
	rajada.orientar_cano(Vector3(1.0, 0.0, 0.0))
	if OS.get_cmdline_user_args().has("seco"):
		quit(0)
		return
	for caso in [["2_recien", 0.08], ["3_a_los_03s", 0.3], ["4_a_los_4s", 4.0]]:
		await avanzar_s(9.0)          # las dos secas y libres
		for foto in ["juego", "sesenta", "cerca", "raja"]:
			await avanzar_s(9.0)
			sana.pulsar()
			rajada.pulsar()
			await avanzar_s(float(caso[1]))
			await _foto_de(foto, String(caso[0]), c)
	quit(0)


func _pila(c: Vector2i, vaso: String, rearme: float) -> Pulsador3D:
	var b := Pulsador3D.new()
	b.vaso = vaso
	b.preparar(c, "agua", rearme)
	maqueta.add_child(b)
	return b


## Un hueco despejado de 5 x 4 casillas, el más cercano a `desde`; devuelve el centro de su segunda fila (ahí van las pilas).
func _sitio(desde: Vector2i) -> Vector2i:
	var mejor: Vector2i = desde
	var d: float = INF
	for y in range(-18, 19):
		for x in range(-18, 19):
			var c: Vector2i = desde + Vector2i(x, y)
			var libre: bool = true
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var q: Vector2i = c + Vector2i(dx, dy)
					if not Terreno3D.en_mapa(q) or not Caminos3D.transitable(q) or Terreno3D.y_pies(q) != Terreno3D.y_pies(c):
						libre = false
			if libre and Vector2(x, y).length() < d:
				d = Vector2(x, y).length()
				mejor = c
	return mejor


func _fotos(nombre: String, c: Vector2i) -> void:
	for foto in ["juego", "sesenta", "cerca"]:
		await _foto_de(foto, nombre, c)


func _foto_de(cual: String, nombre: String, c: Vector2i) -> void:
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var extra: Camera3D = null
	if cual != "juego":
		extra = Camera3D.new()
		extra.fov = 45.0
		maqueta.add_child(extra)
		var foco: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c)) + Vector3(0.0, 0.6, 0.1)
		var el: float = deg_to_rad(60.0 if cual == "sesenta" else 34.0)
		var dist: float = 12.0 if cual == "sesenta" else 6.2
		if cual == "raja":                      # solo la rajada, a un palmo
			foco += Vector3(Terreno3D.casilla, 0.0, 0.2)
			el = deg_to_rad(36.0)
			dist = 3.2
		var atras := Vector3(0.0, sin(el), cos(el))
		extra.global_transform = Transform3D(Basis.looking_at(-atras, Vector3.UP), foco + atras * dist)
		extra.current = true
	# sin avanzar el reloj más de lo justo: la rajada solo dura 0,6 s
	await avanzar(2)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s_%s.png" % [DIR, nombre, cual]))
	if extra != null:
		extra.queue_free()
		cj.current = true
