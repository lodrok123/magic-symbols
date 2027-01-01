extends SceneTree
## 27/12/2026 · Hojas del escudo AGARRADO al brazo (`AgarreEscudo3D`) sobre el goblin de verdad: una PNG por situación en docs/capturas/agarre/. Filas: de frente, por su
## izquierda, por su derecha y desde arriba como la cámara del juego. Con `-- antes` sale lo de AGARRE_NUEVO = false (sufijo _antes). CON VENTANA:
##   tools\Godot_v4.7.2-stable_win64.exe --path . --fixed-fps 30 --script res://herramientas/captura_agarre_escudo.gd --log-file <ruta>

const SALIDA: String = "res://docs/capturas/agarre/"
const CELDA := Vector2i(320, 380)
const HOJAS: Array = [
	["metal_reposo", "metal", ["idle"]], ["metal_mover", "metal", ["walk", "walk02", "run"]], ["metal_ataque", "metal", ["attack"]],
	["metal_bloqueo", "metal", ["=EscudoMetalGolpe", "=EscudoMetalAguanta"]], ["metal_quema", "metal", ["=esc_quema", "mano_quemada"]],
	["metal_recoge", "metal", ["=esc_recoge"]], ["metal_golpe", "metal", ["hit"]],
	["cerca", "metal", ["idle", "walk", "attack", "hit", "=EscudoMetalAguanta", "run"]],
	["madera", "madera", ["idle", "walk", "attack", "hit", "=EscudoMaderaAguanta", "=EscudoMaderaGolpe"]],
]
const VISTAS: Array = [[0.0, 0.25], [80.0, 0.2], [-80.0, 0.2], [20.0, 1.3]]
var _sufijo: String = ""

var _vp: SubViewport
var _cam: Camera3D
var _mundo: Mundo3D


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	var filas: PackedStringArray = []
	for _y in range(4):
		filas.append("....")
	Terreno3D.cargar_datos(filas, {})
	Terreno3D.activar_fuente_casillas()
	_vp = SubViewport.new()
	_vp.size = CELDA
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.52, 0.58, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	sol.light_energy = 1.0
	sol.shadow_enabled = true
	_vp.add_child(sol)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(12.0, 12.0)
	suelo.mesh = plano
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.38, 0.42, 0.34)
	suelo.material_override = mat
	_vp.add_child(suelo)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 1.25
	_vp.add_child(_cam)
	_cam.current = true
	_mundo = Mundo3D.new()
	_vp.add_child(_mundo)
	DirAccess.make_dir_recursive_absolute(SALIDA)
	if OS.get_cmdline_user_args().has("antes"):
		Escudo3D.AGARRE_NUEVO = false
		_sufijo = "_antes"
	var solo: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a != "antes":
			solo.append(a)
	for h in HOJAS:
		if solo.is_empty() or solo.has(String(h[0])):
			if String(h[0]) == "metal_recoge":
				await _hoja_recoge()
			else:
				await _hoja2(String(h[0]), String(h[1]), h[2])
	if solo.is_empty() or solo.has("interior"):
		await _interior()
	quit()


func _goblin(material: String) -> Combate3D:
	var modelo := Pj3D.new()
	_mundo.add_child(modelo)
	modelo.cargar("goblin_espadachin" if material == "metal" else "goblin_warrior_chibi")
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	modelo.set_alto(0.85)
	var p := Vector3(2.0, 0.0, 2.0)
	modelo.position = p
	var g: Combate3D = Combate3D.equipar(modelo, _mundo, null, null)
	g.altura = 0.85
	g.quieto = true
	g.position = p
	g.mirada = Vector3(0, 0, 1)
	Escudo3D.equipar(g, true, material)
	modelo.mirar(Vector3(0, 0, 1), 1.0)
	g.set_physics_process(false)
	g.set_process(false)
	return g


## La tapadera sola, vista por detrás (panel 03 de la lámina), por delante y de canto.
func _interior() -> void:
	var hoja := Image.create(CELDA.x * 3, CELDA.y, false, Image.FORMAT_RGBA8)
	var p: PiezaFuego3D = PiezaFuego3D.crear(Escudo3D.ID_TAPADERA)
	p.position = Vector3(2.0, 0.6, 2.0)
	_mundo.add_child(p)
	_cam.size = 0.72
	for col in range(3):
		var ang: float = deg_to_rad([180.0, 0.0, 115.0][col])
		_cam.look_at_from_position(p.position + Vector3(sin(ang), 0.25, cos(ang)).normalized() * 4.0, p.position)
		for _i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = _vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		hoja.blit_rect(img, Rect2i(Vector2i.ZERO, CELDA), Vector2i(col * CELDA.x, 0))
	hoja.save_png(SALIDA + "tapadera_interior.png")
	p.queue_free()
	_cam.size = 1.25


## 27/12: recogerla DE VERDAD (la tapadera en el suelo a su lado, el gesto avanzando y la malla subiendo del suelo a la mano). La última columna, ya con ella en la guardia.
func _hoja_recoge() -> void:
	var g: Combate3D = _goblin("metal")
	for _i in 10:
		await process_frame
	var e: Escudo3D = g.escudo
	e.set_physics_process(false)
	var ap: AnimationPlayer = g.pj._ap
	var arbol: ArbolAnimPj = g.pj.arbol()
	if arbol != null:
		arbol.active = false
	ap.active = true
	for n in g.get_children():
		if n is Node3D and n != e:
			(n as Node3D).visible = false
	e.estado = "suelto"
	e._crear_suelo()
	var t: TapaderaSuelo3D = e.quieto_en_suelo()
	# Delante y un poco a su izquierda, que es donde se agacha al llegar.
	var sitio: Vector3 = g.pj.position + Vector3(0.12, 0.0, Escudo3D.RECOGER_LLEGA - 0.02)
	t._hasta = Vector3(sitio.x, t._hasta.y - t._suelo_y + g.pj.position.y, sitio.z)      # aquí el suelo es el plano de la foto, no el del terreno
	t._suelo_y = g.pj.position.y
	if t.pieza.viva != null:
		t.pieza.viva.poner_suelo(t._suelo_y)
	t._final.origin = t._hasta
	t._t = 10.0
	t.set_physics_process(false)
	t.global_transform = t._final
	t.pieza.poner_calor(0.0)
	var hoja := Image.create(CELDA.x * 6, CELDA.y * VISTAS.size(), false, Image.FORMAT_RGBA8)
	var centro: Vector3 = g.pj.position + Vector3(0.0, 0.42, 0.12)
	var largo: float = ap.get_animation(Escudo3D.CLIP_RECOGE).length
	var pasos: Array = [0.15, 0.45, 0.66, 0.78, 0.92, 1.0]
	for col in range(6):
		var h: float = pasos[col]
		if col < 5:
			e._recoge_t = maxf(Escudo3D.T_RECOGER * (1.0 - h), 0.001)
			ap.play(Escudo3D.CLIP_RECOGE)
			ap.seek(minf(largo * h, largo - 0.001), true)
			ap.pause()
		else:
			e._recuperar()
			ap.play(g.pj.clip_de("idle"))
			ap.seek(0.1, true)
			ap.pause()
		for _i in 14:
			await process_frame
		if col < 5 and h > Escudo3D.RECOGER_SUBE_DESDE:
			e._colocar()
			t.subir((h - Escudo3D.RECOGER_SUBE_DESDE) / (1.0 - Escudo3D.RECOGER_SUBE_DESDE), e.global_transform)
		for fila in range(VISTAS.size()):
			var ang: float = deg_to_rad(float(VISTAS[fila][0]))
			var desde := Vector3(sin(ang), float(VISTAS[fila][1]), cos(ang)).normalized() * 4.0
			_cam.look_at_from_position(centro + desde, centro)
			for _i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = _vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			hoja.blit_rect(img, Rect2i(Vector2i.ZERO, CELDA), Vector2i(col * CELDA.x, fila * CELDA.y))
	hoja.save_png(SALIDA + "metal_recoge.png")
	print("hoja metal_recoge")
	g.pj.queue_free()
	g.queue_free()
	for _i in 4:
		await process_frame


func _hoja2(nombre: String, material: String, roles: Array) -> void:
	var g: Combate3D = _goblin(material)
	for _i in 10:
		await process_frame
	var e: Escudo3D = g.escudo
	e.set_physics_process(false)
	var ap: AnimationPlayer = g.pj._ap
	var arbol: ArbolAnimPj = g.pj.arbol()
	if arbol != null:
		arbol.active = false
	ap.active = true
	for n in g.get_children():
		if n is Node3D and n != e:
			(n as Node3D).visible = false
	var por: int = maxi(6 / roles.size(), 1)
	var hoja := Image.create(CELDA.x * 6, CELDA.y * VISTAS.size(), false, Image.FORMAT_RGBA8)
	var centro: Vector3 = g.pj.position + Vector3(0.0, 0.42 if nombre == "cerca" else 0.45, 0.0)
	_cam.size = 0.62 if nombre == "cerca" else 1.25
	for col in range(6):
		var rol: String = String(roles[mini(col / por, roles.size() - 1)])
		var clip: String = rol.substr(1) if rol.begins_with("=") else g.pj.clip_de(rol)
		var largo: float = ap.get_animation(clip).length
		var t: float = largo * (float(col % por) + 0.5) / float(por)
		ap.play(clip)
		ap.seek(minf(t, largo - 0.001), true)
		ap.pause()
		for _i in 8:                       # que la postura acabe de entrar
			await process_frame
		for fila in range(VISTAS.size()):
			var ang: float = deg_to_rad(float(VISTAS[fila][0]))
			var desde := Vector3(sin(ang), float(VISTAS[fila][1]), cos(ang)).normalized() * 4.0
			_cam.look_at_from_position(centro + desde, centro)
			for _i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = _vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			hoja.blit_rect(img, Rect2i(Vector2i.ZERO, CELDA), Vector2i(col * CELDA.x, fila * CELDA.y))
	hoja.save_png(SALIDA + nombre + _sufijo + ".png")
	print("hoja ", nombre)
	g.pj.queue_free()
	g.queue_free()
	for _i in 4:
		await process_frame