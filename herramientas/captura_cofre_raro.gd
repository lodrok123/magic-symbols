extends SceneTree
## Capturas del cofre raro (27/12; docs/conceptos/cofre_raro). CON ventana:
##   godot --fixed-fps 60 --path . --script res://herramientas/captura_cofre_raro.gd
## Salida en output/cofre_raro/juego/:
##   lamina_01..06.png y lamina_hoja.png   las seis viñetas con una cámara parecida a la de la lámina
##   juego_01..06.png y juego_hoja.png     las mismas con la cámara del juego (recorte sin ampliar)
##   comparada.png                         cada viñeta de la lámina (izquierda) junto a la nuestra (derecha)
##   fila_tamanos.png y fila_recorte.png   común · raro 0,85 · 0,95 · 1,05 · épico junto a la jugadora, cámara del juego

const SALIDA: String = "res://output/cofre_raro/juego/"
const ANCHO_BASE: float = 0.95                ## ancho con el que sale la pieza generada
## Cuándo se toma cada viñeta, desde `abrir()` (sin jugadora delante: no hay espera por el gesto): un número es segundos; {"tapa": g} = cuando la tapa lleva g grados abierta
## (así no depende de la curva del clip). Lámina: 02 pestillo ya saltado (su clip dura 0,25 s) con la gema encendida, 03 rendija (~8°), 04 a unos 28°, 05 abierta del todo, 06 apagado.
const MOMENTOS: Array = [0.0, 0.245, {"tapa": 5.0}, {"tapa": 42.0}, 0.86, 1.9]
const FPS: float = 60.0
const LAMINA: String = "res://docs/conceptos/cofre_raro/lamina_apertura.webp"
## En la lámina (1536×1024): centro x de cada viñeta y altura y de la base de sus patines.
const LAMINA_X: Array = [272, 772, 1270, 281, 772, 1271]
const LAMINA_BASE: Array = [390, 390, 390, 925, 925, 925]
const CELDA: Vector2i = Vector2i(512, 505)
const CELDA_BASE: int = 485                   ## y de la base del cofre dentro de la celda

var _cam: Camera3D
var _env: Environment


func _initialize() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(SALIDA)
	Ocluso3D.preparar()
	var mundo := Node3D.new()
	root.add_child(mundo)
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.78, 0.82, 0.84)
	_env.ambient_light_energy = 0.6
	we.environment = _env
	mundo.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, -30, 0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	mundo.add_child(sol)
	var suelo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	suelo.mesh = pm
	var ms := StandardMaterial3D.new()
	suelo.material_override = ms
	mundo.add_child(suelo)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	mundo.add_child(_cam)
	_cam.current = true

	# 1) Las seis viñetas, con las dos cámaras.
	for vista: String in ["lamina", "juego"]:
		var cofre := _pieza(mundo, "cofre_raro", Vector3.ZERO)
		var ctrl := Cofre3D.en(cofre)
		if vista == "lamina":
			root.size = Vector2i(768, 640)
			_env.background_color = Color(0.98, 0.94, 0.89)
			sol.light_energy = 0.8
			_env.ambient_light_energy = 0.5
			ms.albedo_color = Color(0.93, 0.89, 0.83)
			_cam.size = 1.57              # el cofre cerrado mide ~430 px de ancho, como en la lámina
			_mirar(Vector3(0.0, 0.34, 0.0), 30.0, 29.0)
		else:
			_env.background_color = Color(0.10, 0.14, 0.12)
			sol.light_energy = 1.1
			_env.ambient_light_energy = 0.6
			ms.albedo_color = Color(0.27, 0.36, 0.22)
			_camara_del_juego(Vector3(0.0, 0.0, 0.0))
		await _fotogramas(20)
		var tapa := cofre.find_child("cofre_tapa", true, false) as Node3D
		var cerrada: Quaternion = tapa.quaternion
		var hojas: Array[Image] = []
		var pasados: int = 0
		for i in MOMENTOS.size():
			if i == 1:
				ctrl.abrir()
			if MOMENTOS[i] is Dictionary:
				while rad_to_deg(tapa.quaternion.angle_to(cerrada)) < float(MOMENTOS[i]["tapa"]) and pasados < 300:
					await process_frame
					pasados += 1
				print("viñeta %d: tapa a %.0f°, %.2f s" % [i + 1, rad_to_deg(tapa.quaternion.angle_to(cerrada)), pasados / FPS])
			else:
				var objetivo: int = int(round(float(MOMENTOS[i]) * FPS))
				while pasados < objetivo:
					await process_frame
					pasados += 1
			var img: Image = await _foto()
			if vista == "juego":
				img = _recorte(img, _cam.unproject_position(Vector3(0.0, 0.35, 0.0)), Vector2i(300, 260))
			img.save_png(SALIDA + "%s_%02d.png" % [vista, i + 1])
			hojas.append(img)
		_hoja(hojas, 3).save_png(SALIDA + vista + "_hoja.png")
		if vista == "lamina":
			_comparada(hojas)
		cofre.free()

	# 2) La fila de tamaños junto a la jugadora, con la cámara del juego.
	root.size = Vector2i(1920, 1080)
	_env.background_color = Color(0.10, 0.14, 0.12)
	ms.albedo_color = Color(0.27, 0.36, 0.22)
	var filas: Array = [["cofre", 1.0, "común"], ["cofre_raro", 0.85 / ANCHO_BASE, "raro 0,85"], ["cofre_raro", 1.0, "raro 0,95"],
			["cofre_raro", 1.05 / ANCHO_BASE, "raro 1,05"], ["cofre_epico", 1.0, "épico"]]
	var x: float = -3.3
	for f in filas:
		var c := _pieza(mundo, String(f[0]), Vector3(x, 0.0, 0.0))
		c.scale = Vector3.ONE * float(f[1])
		var rotulo := Label3D.new()
		rotulo.text = String(f[2])
		rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rotulo.pixel_size = 0.0028
		rotulo.outline_size = 10
		rotulo.position = Vector3(x, 0.02, 0.75)
		rotulo.no_depth_test = true
		mundo.add_child(rotulo)
		x += 1.3
	var pj := Pj3D.new()
	mundo.add_child(pj)
	pj.cargar("jugadora_intermedia")
	pj.set_alto(1.0)
	pj.position = Vector3(x - 0.15, 0.0, 0.0)
	pj.mirar(Vector3.BACK, 1.0)
	pj.jugar("idle")
	_camara_del_juego(Vector3(0.0, 0.0, 0.0))
	await _fotogramas(30)
	var fila: Image = await _foto()
	fila.save_png(SALIDA + "fila_tamanos.png")
	_recorte(fila, _cam.unproject_position(Vector3(-0.1, 0.4, 0.2)), Vector2i(1450, 340)).save_png(SALIDA + "fila_recorte.png")
	print("CAPTURAS en ", ProjectSettings.globalize_path(SALIDA))
	quit()


func _pieza(mundo: Node3D, id: String, pos: Vector3) -> Node3D:
	var p := (load("res://arte/piezas/%s.tscn" % id) as PackedScene).instantiate() as Node3D
	mundo.add_child(p)
	p.position = pos
	Ocluso3D.convertir_nodo(p)          # el material común del juego
	return p


## `giro`: grados hacia la derecha del frente (+Z). `elevacion`: grados sobre el horizonte.
func _mirar(foco: Vector3, giro: float, elevacion: float) -> void:
	var e: float = deg_to_rad(elevacion)
	var dir: Vector3 = (-Vector3(0.0, sin(e), cos(e))).rotated(Vector3.UP, deg_to_rad(giro))
	_cam.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), foco - dir * 40.0)


## La de la maqueta (MaquetaCamara._colocar_camara): ortogonal, zoom e inclinación de serie.
func _camara_del_juego(foco: Vector3) -> void:
	root.size = Vector2i(1920, 1080)
	_cam.size = 6.0
	_mirar(foco, 0.0, 90.0 - 45.0)


func _fotogramas(n: int) -> void:
	for i in n:
		await process_frame


func _foto() -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _recorte(img: Image, centro: Vector2, tam: Vector2i) -> Image:
	var escala: Vector2 = Vector2(img.get_size()) / root.get_visible_rect().size
	var p := Vector2i((centro * escala) - Vector2(tam) * 0.5)
	p = p.clamp(Vector2i.ZERO, img.get_size() - tam)
	return img.get_region(Rect2i(p, tam))


## Cada viñeta de la lámina junto a la nuestra, con las bases de los patines a la misma altura. Tres filas de dos parejas.
func _comparada(fotos: Array[Image]) -> void:
	var lamina := Image.load_from_file(ProjectSettings.globalize_path(LAMINA))
	lamina.convert(Image.FORMAT_RGBA8)
	# Dónde caen en nuestra foto el centro del cofre y la base de los patines (las cuatro esquinas de abajo del cofre cerrado).
	var escala: Vector2 = Vector2(fotos[0].get_size()) / root.get_visible_rect().size     # unproject_position va en unidades de lienzo, no en píxeles
	var x0: float = INF
	var x1: float = -INF
	var base: float = -INF
	for x: float in [-0.46, 0.46]:
		for z: float in [-0.19, 0.19]:
			var q: Vector2 = _cam.unproject_position(Vector3(x, 0.0, z)) * escala
			x0 = minf(x0, q.x)
			x1 = maxf(x1, q.x)
			base = maxf(base, q.y)
	var h := Image.create(CELDA.x * 4, CELDA.y * 3, false, Image.FORMAT_RGBA8)
	h.fill(Color(0.98, 0.94, 0.89))
	for i in fotos.size():
		var en := Vector2i((i % 2) * CELDA.x * 2, (i / 2) * CELDA.y)
		var suya := Rect2i(int(LAMINA_X[i]) - CELDA.x / 2, int(LAMINA_BASE[i]) - CELDA_BASE, CELDA.x, CELDA.y)
		var dentro: Rect2i = suya.intersection(Rect2i(Vector2i.ZERO, lamina.get_size()))
		h.blit_rect(lamina, dentro, en + dentro.position - suya.position)
		var nuestra := Rect2i(int((x0 + x1) * 0.5) - CELDA.x / 2, int(base) - CELDA_BASE, CELDA.x, CELDA.y)
		var dn: Rect2i = nuestra.intersection(Rect2i(Vector2i.ZERO, fotos[i].get_size()))
		h.blit_rect(fotos[i], dn, en + Vector2i(CELDA.x, 0) + dn.position - nuestra.position)
		h.fill_rect(Rect2i(en.x, en.y, 3, CELDA.y), Color(0.25, 0.25, 0.3))
		h.fill_rect(Rect2i(en.x, en.y, CELDA.x * 2, 3), Color(0.25, 0.25, 0.3))
	h.save_png(SALIDA + "comparada.png")


func _hoja(fotos: Array[Image], columnas: int) -> Image:
	var t: Vector2i = fotos[0].get_size()
	var h := Image.create(t.x * columnas, t.y * int(ceil(fotos.size() / float(columnas))), false, Image.FORMAT_RGBA8)
	for i in fotos.size():
		h.blit_rect(fotos[i], Rect2i(Vector2i.ZERO, t), Vector2i((i % columnas) * t.x, (i / columnas) * t.y))
	return h
