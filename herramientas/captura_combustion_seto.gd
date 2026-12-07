extends SceneTree
## 7/12 (MS-320): CAPTURAS del seto seco (letra `z`) al arder y al acabar de arder. NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_combustion_seto.gd -- <carpeta> <prefijo>
## Un seto de verdad (arte/piezas/seto_seco.tscn en un Reactivo3D, con su CombustionObjeto3D) en un suelo de hierba:
##   1 sano · 2 arde 40 % · 3 arde 80 % · 4 arde 97 % · 5 apagado con agua al 60 % · 6 consumiéndose (0,25 s)
##   7 resto en el suelo (0,9 s) · 8 resto apagándose (2,2 s)
## Imprime por toma el color medio del centro, píxeles de brasa (rojo/naranja) y píxeles AMARILLOS (deben ser 0: gusto de Pablo).

class MundoFalso extends Node3D:
	const S: float = 2.3
	const ALTO: float = 2.3 * 0.45
	var _lado: int = 20
	var _helada: Dictionary = {}
	var _bloqueadas: Dictionary = {}
	var _mapa: PackedStringArray = []
	var _goblins: Array = []
	func _letra(c: Vector2i) -> String:
		return String(_mapa[c.y][c.x])

var _carpeta: String = ""
var _prefijo: String = ""
var _mundo: MundoFalso = null
var _fx: Vfx3D = null
var _cam: Camera3D = null
var _hoja: Image = null
var _n: int = 0


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	_carpeta = a[0] if a.size() > 0 else "res://docs/capturas/combustion_2026-12-07"
	_prefijo = a[1] if a.size() > 1 else "seto"
	DirAccess.make_dir_recursive_absolute(_carpeta)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(640, 480)
	DisplayServer.window_set_size(Vector2i(640, 480))
	await process_frame
	await process_frame
	print("ventana ", root.get_viewport().get_texture().get_image().get_size())
	Ocluso3D.preparar()
	_escena()
	_hoja = Image.create(640 * 4, 480 * 2, false, Image.FORMAT_RGBA8)
	await _frames(20)
	var r: Reactivo3D = _seto()
	await _frames(10)
	_cam_a(_centro(r), 2.6)
	await _foto("1_sano")
	var dur: float = float(r._num_combustible()[0])
	r.ignite(r.global_position + Vector3(-0.3, 0.2, 0.3))
	r.set_process(false)
	for k in [[0.40, "2_arde_40"], [0.80, "3_arde_80"], [0.97, "4_arde_97"]]:
		while r._t < dur * float(k[0]) - 0.001:
			r._process(minf(1.0 / 30.0, dur * float(k[0]) - r._t))
			await process_frame
		await _foto(String(k[1]))
	r._quitar_fuego()
	r.free()
	await _frames(5)
	# Apagado con agua a mitad: lo que queda es el carbón (sin calor).
	var w: Reactivo3D = _seto()
	await _frames(5)
	w.ignite(w.global_position + Vector3(-0.3, 0.2, 0.3))
	w.set_process(false)
	while w._t < dur * 0.6:
		w._process(1.0 / 30.0)
		await process_frame
	w._apagar()
	await _frames(6)
	await _foto("5_apagado_60")
	w.free()
	await _frames(5)
	# Consumido: el tween real del dueño y los restos de presentación.
	var c: Reactivo3D = _seto()
	await _frames(5)
	c.ignite(c.global_position + Vector3(-0.3, 0.2, 0.3))
	c.set_process(false)
	while c._t < dur * 0.97:
		c._process(1.0 / 30.0)
		await process_frame
	c.set_process(true)
	while is_instance_valid(c) and c.estado != Reactivo3D.EstadoObj.CONSUMIDO:
		await process_frame
	await create_timer(0.25).timeout
	await _foto("6_consumiendo")
	await create_timer(0.65).timeout
	await _foto("7_resto")
	await create_timer(1.3).timeout
	await _foto("8_resto_tarde")
	print("LAMINA error=", _hoja.save_png("%s/%s_lamina.png" % [_carpeta, _prefijo]))
	quit()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _escena() -> void:
	var filas: PackedStringArray = []
	for y in range(20):
		var f: String = ""
		for x in range(20):
			f += "#" if (x == 0 or y == 0 or x == 19 or y == 19) else "."
		filas.append(f)
	_mundo = MundoFalso.new()
	_mundo._mapa = filas
	root.add_child(_mundo)
	Lanzador3D.configurar(_mundo)
	_fx = Vfx3D.new()
	root.add_child(_fx)
	var suelo := MeshInstance3D.new()
	var plano := BoxMesh.new()
	plano.size = Vector3(14.0, 0.2, 14.0)
	suelo.mesh = plano
	suelo.position = Vector3(0.0, -0.1, 0.0)
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.42, 0.52, 0.26)
	suelo.material_override = ms
	root.add_child(suelo)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sol.shadow_enabled = true
	root.add_child(sol)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.5, 0.58)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.72, 0.8)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	_cam = Camera3D.new()
	_cam.current = true
	root.add_child(_cam)


func _cam_a(objetivo: Vector3, dist: float) -> void:
	# Ángulo parecido al del juego (cámara alta, a unos 45°).
	_cam.position = objetivo + Vector3(0.0, 1.0, 1.0).normalized() * dist
	_cam.look_at(objetivo)


func _centro(r: Reactivo3D) -> Vector3:
	var caja := AABB()
	var hay: bool = false
	for mi in r.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		var g: AABB = m.global_transform * m.mesh.get_aabb()
		caja = g if not hay else caja.merge(g)
		hay = true
	print("caja seto ", caja)
	return caja.get_center() if hay else Vector3(0.0, 0.5, 0.0)


func _seto() -> Reactivo3D:
	var r := Reactivo3D.new()
	var vis := Node3D.new()
	var ps: PackedScene = load("res://arte/piezas/seto_seco.tscn") as PackedScene
	if ps != null:
		vis.add_child(ps.instantiate())
	else:
		push_error("falta arte/piezas/seto_seco.tscn")
	r.add_child(vis)
	r.preparar("seto", Vector2i(5, 5), "", _fx, vis)
	_mundo.add_child(r)
	return r


func _foto(nombre: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	if img.get_size() != Vector2i(640, 480):
		img.resize(640, 480, Image.INTERPOLATE_BILINEAR)
	img.save_png("%s/%s_%s.png" % [_carpeta, _prefijo, nombre])
	_hoja.blit_rect(img, Rect2i(0, 0, 640, 480), Vector2i((_n % 4) * 640, (_n / 4) * 480))
	_n += 1
	var w: int = img.get_width()
	var h: int = img.get_height()
	var n: int = 0
	var s := Vector3.ZERO
	var brasa: int = 0
	var amarillo: int = 0
	var negro: int = 0
	for y in range(h / 5, h * 4 / 5, 2):
		for x in range(w / 4, w * 3 / 4, 2):
			var col: Color = img.get_pixel(x, y)
			s += Vector3(col.r, col.g, col.b)
			n += 1
			if col.r > 0.6 and col.g < 0.62 * col.r and col.b < 0.35 * col.r:
				brasa += 1
			if col.r > 0.7 and col.g > 0.75 * col.r and col.b < 0.5 * col.r:
				amarillo += 1
			if maxf(col.r, maxf(col.g, col.b)) < 0.09:
				negro += 1
	var m: Vector3 = s / float(maxi(n, 1))
	print("FOTO %s | media (%.3f %.3f %.3f) | brasa %d | amarillo %d | casi_negro %d" % [nombre, m.x, m.y, m.z, brasa, amarillo, negro])
