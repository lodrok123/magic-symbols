extends SceneTree
## Fotos del LIMO de tinta viva (prototipo visual, E1). NECESITA VENTANA:
##   Godot --path . --resolution 1280x720 --script res://herramientas/captura_limo.gd -- [carpeta] [modo]
## carpeta por defecto: res://docs/capturas/limo_tinta_viva. modo: «ronda» (las fotos de comparar: fila, cerca, tres cuartos y la hoja) o «todo»
## (además congelado, salto, crecer, dividir, fundido… de las pasadas anteriores).

var _dir: String = "res://docs/capturas/limo_tinta_viva"
var _todo: bool = false
var _e: Node3D = null
var _env: Environment = null
var _fondo_oscuro: Color = Color(0.03, 0.05, 0.09)


func _initialize() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "":
		_dir = a[0]
	if a.size() > 1 and a[1] == "todo":
		_todo = true
	DirAccess.make_dir_recursive_absolute(_dir)
	_e = (load("res://escenas/PruebaLimo.tscn") as PackedScene).instantiate()
	root.add_child(_e)
	for c in _e.get_children():
		if c is WorldEnvironment:
			_env = (c as WorldEnvironment).environment
	await _esperar(1.2)
	var l: Array = _e.limos
	await _foto("fila_juego")
	# Primeros planos frontales (cámara del juego cerrada sobre cada limo, 60° de inclinación = la del juego).
	var cercas: Array = [["neutro", 0], ["fuego", 1], ["agua", 2], ["tierra", 8], ["hielo", 9], ["rayo", 10], ["viento", 11]]
	for par in cercas:
		_e.enfocar(l[par[1]].global_position + Vector3(0, 0.3, 0), 1.7, 60.0)
		await _esperar(0.45)
		await _foto("cerca_" + par[0])
	# Tres cuartos (la lámina): neutro, fuego, agua y tierra.
	for quien in [["neutro", 0], ["fuego", 1], ["agua", 2], ["tierra", 8]]:
		await _tres_cuartos(l[quien[1]], 1.6)
		await _foto("tres_cuartos_" + quien[0])
	# Grande de fuego (el de la fila).
	_e.enfocar(_e.grande.global_position + Vector3(0, 0.45, 0), 2.6, 60.0)
	await _esperar(0.4)
	await _foto("grande_fuego")
	await _hoja(l)
	if _todo:
		await _resto(l)
	print("fotos hechas")
	quit(0)


func _tres_cuartos(limo: Node3D, tam: float) -> void:
	var dir: Vector3 = Vector3(0.45, -0.38, -0.8).normalized()
	var foco: Vector3 = limo.global_position + Vector3(0, 0.3, 0)
	_e.camara.size = tam
	_e.camara.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), foco - dir * 40.0)
	await _esperar(0.45)


## Hoja 3×3 que imita la lámina de concepto: fondo claro, un limo por casilla en tres cuartos y su nombre debajo.
func _hoja(l: Array) -> void:
	var ocultos: Array = []
	for c in _e.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh:
			(c as MeshInstance3D).visible = false
			ocultos.append(c)
	if _env != null:
		_env.background_color = Color(0.99, 0.965, 0.93)
	var casillas: Array = [["Neutro", 0], ["Fuego", 1], ["Agua", 2], ["Tierra", 8], ["Viento", 11], ["Hielo", 9], ["Rayo", 10], ["Grande (fuego)", 6], ["Congelado", 4]]
	var imgs: Array = []
	for cs in casillas:
		for lm in l:
			(lm as Node3D).visible = (lm == l[cs[1]])
		await _tres_cuartos(l[cs[1]], 3.1 if cs[1] == 6 else 1.9)      # el grande, más lejos para que se vea entero
		await process_frame
		var im: Image = root.get_viewport().get_texture().get_image()
		var w: int = im.get_width()
		var h: int = im.get_height()
		imgs.append(im.get_region(Rect2i(w / 2 - 230, h / 2 - 215, 460, 400)))
	for lm in l:
		(lm as Node3D).visible = true
	# hoja en un SubViewport propio de 1380×1320 (460×440 por casilla)
	var sv := SubViewport.new()
	sv.size = Vector2i(1380, 1320)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var fondo := ColorRect.new()
	fondo.color = Color(0.99, 0.965, 0.93)
	fondo.size = Vector2(1380, 1320)
	sv.add_child(fondo)
	for i in casillas.size():
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = Vector2((i % 3) * 460, (i / 3) * 440)
		sv.add_child(tr)
		var lb := Label.new()
		lb.text = String(casillas[i][0])
		lb.add_theme_color_override("font_color", Color(0.2, 0.12, 0.08))
		lb.add_theme_font_size_override("font_size", 26)
		lb.position = Vector2((i % 3) * 460 + 170, (i / 3) * 440 + 398)
		sv.add_child(lb)
	await _esperar(0.4)
	sv.get_texture().get_image().save_png(_dir.path_join("hoja_comparar.png"))
	print("foto hoja_comparar")
	sv.queue_free()
	if _env != null:
		_env.background_color = _fondo_oscuro
	for c in ocultos:
		(c as MeshInstance3D).visible = true


func _resto(l: Array) -> void:
	_e.enfocar(l[4].global_position + Vector3(0, 0.3, 0), 1.5, 82.0)
	await _esperar(0.3)
	await _foto("congelado")
	var p: LimoVisual3D = _e.principal
	p.cargar("agua")
	_e.enfocar(p.global_position + Vector3(1.1, 0.7, 0), 3.2, 60.0)
	await _esperar(0.6)
	p.saltar(Vector3.RIGHT)
	await _esperar(0.18 + 0.5 * 0.4)
	await _foto("salto")
	await _esperar(1.2)
	p.position = Vector3(0, 0, 1.6)
	p.cargar("fuego")
	_e.enfocar(p.global_position + Vector3(0, 0.5, 0), 3.4, 60.0)
	await _esperar(0.7)
	p.cargar("fuego")
	await _esperar(0.3)
	await _foto("crecer")
	await _esperar(1.5)
	p.dividir()
	await _esperar(0.32 + 0.07)
	_e.enfocar(p.global_position + Vector3(0, 0.3, 0), 4.2, 60.0)
	await process_frame
	await _foto("dividir")
	var sj := LimoVisual3D.new()
	_e.add_child(sj)
	sj.position = Vector3(-1.5, 0.0, 3.2)
	await _esperar(0.4)
	_e.enfocar(sj.global_position + Vector3(1.1, 0.7, 0), 3.0, 60.0)
	sj.saltar(Vector3.RIGHT)
	await _esperar(0.18 + 0.5 * 0.5)
	await _foto("salto_aire")
	await _esperar(0.5 * 0.5 + 0.03)
	await _foto("salto_aterriza")
	await _esperar(1.5)
	var fu := LimoVisual3D.new()
	_e.add_child(fu)
	fu.position = Vector3(0.0, 0.0, 3.0)
	await _esperar(0.3)
	fu.cargar("fuego")
	await _esperar(0.15)
	_e.enfocar(fu.global_position + Vector3(0, 0.3, 0), 1.5, 60.0)
	await process_frame
	await _foto("fundido_neutro_fuego")


func _esperar(s: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		await process_frame


func _foto(nombre: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("foto " + nombre)
