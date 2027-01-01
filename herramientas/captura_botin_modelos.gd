extends "res://herramientas/escenario_base.gd"
## Fotos de las piezas del botín suelto (31/12, hoja `materiales_botin`) en fila sobre suelo de bosque y de cueva, con la cámara del juego y de cerca, sin interfaz. Necesita ventana:
##   godot --path . --resolution 1280x720 --fixed-fps 30 --script res://herramientas/captura_botin_modelos.gd
## Opciones tras `--`: `solo=bosque|cueva`. Salida en output/botin_modelos/: <suelo>_juego.png, <suelo>_cerca1.png, <suelo>_cerca2.png y <suelo>_giro<grados>.png. No guarda partida.

const DIR := "res://output/botin_modelos/"
const IDS: Array = ["colmillo_goblin", "pelaje_loberno", "garra_canouro", "jiron_escudo", "baba_limo", "resina", "ambar", "corteza", "carbon", "zanahoria", "baya", "esporas"]
const SUELOS: Dictionary = {"bosque": "res://escenas/PruebaBosque.tscn", "cueva": "res://escenas/PruebaCueva.tscn"}
const CASILLA: Dictionary = {"bosque": Vector2i(7, 21)}      ## un claro del Bosque sin copas delante (si no, se busca hueco)
const PASO: float = 0.62        ## u entre dos piezas de la fila


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1280, 720)
	Flags.nuevo()
	Estado.nuevo()
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.substr(5)
	for suelo in SUELOS:
		if solo != "" and suelo != solo:
			continue
		await _fotos(suelo)
		maqueta.queue_free()
		await avanzar(10)


func _fotos(suelo: String) -> void:
	await cargar(SUELOS[suelo])
	for n in get_nodes_in_group("combate3d"):
		n.quieto = true
		(n.get("pj") as Node3D).visible = false
	var c: Vector2i = CASILLA[suelo] if CASILLA.has(suelo) else _hueco(celda_jugador())
	print("SUELO %s: casilla %s" % [suelo, c])
	colocar_jugador(c)
	maqueta._jugador.position = jugador.position
	maqueta._camara_salto = true
	await avanzar(60)
	var centro: Vector3 = jugador.position + Vector3(0.0, 0.0, 1.3)
	var piezas: Array = []
	for i in IDS.size():
		var b: BotinObjeto3D = BotinObjeto3D.soltar(maqueta as Node3D, null, IDS[i], 1, jugador.position)
		b.set_process(false)
		b.position = centro + Vector3((i - (IDS.size() - 1) * 0.5) * PASO, BotinObjeto3D.ALTURA, 0.0)
		piezas.append(b)
	await avanzar(30)
	_ocultar_ui(root)
	await _foto(suelo + "_juego")
	var juego: Camera3D = root.get_camera_3d()
	var cam := Camera3D.new()
	root.add_child(cam)
	for k in 2:
		var mira: Vector3 = (piezas[k * 6 + 2].position + piezas[k * 6 + 3].position) * 0.5
		cam.fov = 40.0
		cam.global_position = mira + Vector3(0.0, 2.4, 4.6)
		cam.look_at(mira)
		cam.current = true
		await avanzar(10)
		await _foto("%s_cerca%d" % [suelo, k + 1])
	# Vueltas: las piezas giran en el suelo, así que se miran también de lado y por detrás, con la cámara del juego.
	juego.current = true
	for grados in [90, 180, 270]:
		for b in piezas:
			(b.get_node("modelo") as Node3D).rotation.y = deg_to_rad(float(grados))
		await avanzar(5)
		await _foto("%s_giro%d" % [suelo, grados])
	cam.queue_free()
	for b in piezas:
		b.queue_free()


## La casilla más cercana a `desde` con un rectángulo libre y llano de 7 × 8 (el ancho de la fila y, delante, el sitio de la cámara de cerca).
func _hueco(desde: Vector2i) -> Vector2i:
	var mejor: Vector2i = desde
	var dist: float = 1.0e9
	for y in range(-30, 31):
		for x in range(-30, 31):
			var c: Vector2i = desde + Vector2i(x, y)
			var d: float = Vector2(x, y).length()
			if d >= dist:
				continue
			var libre: bool = true
			for dy in range(-2, 6):
				for dx in range(-3, 4):
					var v: Vector2i = c + Vector2i(dx, dy)
					libre = libre and Terreno3D.letra_de(v) == "." and absf(Terreno3D.y_pies(v) - Terreno3D.y_pies(c)) < 0.05
			if libre:
				mejor = c
				dist = d
	return mejor


func _foto(nombre: String) -> void:
	_ocultar_ui(root)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(DIR + nombre + ".png")
	_ok("foto " + nombre, true)


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
