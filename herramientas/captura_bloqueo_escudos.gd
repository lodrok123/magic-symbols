extends SceneTree
## Hojas de los cuatro clips de bloqueo con escudo (Escudo3D, «BLOQUEO POR MATERIAL») sobre el goblin con su escudo DE VERDAD (Combate3D.equipar + Escudo3D.equipar). Una PNG por clip
## en docs/capturas/escudos/: fila de arriba en tres cuartos, fila de abajo de frente, seis instantes. CON VENTANA:
##   tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_bloqueo_escudos.gd --log-file <ruta>

const SALIDA: String = "res://docs/capturas/escudos/"
const CELDA := Vector2i(320, 380)
const HOJAS: Array = [
	["madera_golpe", "madera", true, [0.0, 0.12, 0.25, 0.45, 0.7, 1.0]],
	["madera_aguanta", "madera", false, [0.0, 0.17, 0.33, 0.5, 0.67, 0.83]],
	["metal_golpe", "metal", true, [0.0, 0.05, 0.2, 0.45, 0.7, 1.0]],
	["metal_aguanta", "metal", false, [0.0, 0.17, 0.33, 0.5, 0.67, 0.83]],
]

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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	for h in HOJAS:
		await _hoja(String(h[0]), String(h[1]), bool(h[2]), h[3])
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


func _hoja(nombre: String, material: String, golpe: bool, fracciones: Array) -> void:
	var g: Combate3D = _goblin(material)
	for _i in 10:
		await process_frame
	var e: Escudo3D = g.escudo
	e.set_physics_process(false)
	var clip: String = String((Escudo3D.ANIM_GOLPE if golpe else Escudo3D.ANIM_AGUANTA)[material])
	var ap: AnimationPlayer = g.pj._ap
	var arbol: ArbolAnimPj = g.pj.arbol()
	if arbol != null:
		arbol.active = false
	ap.active = true
	var largo: float = ap.get_animation(clip).length
	# las barras de vida y los rótulos no son parte de la foto
	for n in g.get_children():
		if n is Node3D and n != e:
			(n as Node3D).visible = false
	var hoja := Image.create(CELDA.x * fracciones.size(), CELDA.y * 2, false, Image.FORMAT_RGBA8)
	var centro: Vector3 = g.pj.position + Vector3(0.0, 0.45, 0.0)
	for col in range(fracciones.size()):
		var t: float = largo * float(fracciones[col])
		ap.play(clip)
		ap.seek(minf(t, largo - 0.001), true)
		ap.pause()
		for fila in range(2):
			var ang: float = deg_to_rad(45.0 if fila == 0 else 0.0)        # 0 = de frente (el goblin mira a +Z); 45° hacia su lado izquierdo, el del escudo
			var desde := Vector3(sin(ang), 0.32, cos(ang)).normalized() * 4.0
			_cam.look_at_from_position(centro + desde, centro)
			for _i in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = _vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			hoja.blit_rect(img, Rect2i(Vector2i.ZERO, CELDA), Vector2i(col * CELDA.x, fila * CELDA.y))
	var ruta: String = SALIDA + nombre + ".png"
	hoja.save_png(ProjectSettings.globalize_path(ruta))
	print("hoja %s (%s, %.2f s)" % [ruta, clip, largo])
	g.pj.queue_free()
	g.queue_free()
	for _i in 4:
		await process_frame
