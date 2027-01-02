extends SceneTree
## LÁMINA de un habitante generado YA VESTIDO (2/1/2027, piloto de las mouras): quieto de frente, perfil y espalda, y un ciclo de andar de lado y en tres
## cuartos, con la luz y el material del juego. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_vestida.gd -- <personaje de Pj3D> <carpeta de salida> [<cuadros del ciclo>]
## Deja quieta.png, andar_lado_NN.png y andar_tres_NN.png.

const FONDO: Color = Color(0.996, 0.957, 0.925)
var _sv: SubViewport = null
var _cam: Camera3D = null


func _initialize() -> void:
	_correr()


func _foto(tam: Vector2i, dir: Vector3) -> Image:
	_sv.size = tam
	_cam.size = 1.3
	var d: Vector3 = dir.normalized()
	_cam.transform = Transform3D(Basis.looking_at(d, Vector3.UP), Vector3(0, 0.57, 0) - d * 12.0)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var im: Image = _sv.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	return im


func _correr() -> void:
	Estado.nuevo()
	Flags.nuevo()
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var n: int = int(a[2]) if a.size() > 2 else 12
	_sv = SubViewport.new()
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sv.msaa_3d = Viewport.MSAA_4X
	root.add_child(_sv)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = FONDO
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.84, 0.92)
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	_sv.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	_sv.add_child(sol)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_sv.add_child(_cam)
	var pj := Pj3D.new()
	pj.cargar(a[0])
	_sv.add_child(pj)
	pj.set_alto(1.15)
	pj.pose_fija("idle", 0.0)
	var hoja := Image.create(3000, 1300, false, Image.FORMAT_RGBA8)
	var k: int = 0
	for dir in [Vector3(0, -0.05, -1), Vector3(-1, -0.05, 0), Vector3(0, -0.05, 1)]:
		hoja.blit_rect(await _foto(Vector2i(1000, 1300), dir), Rect2i(0, 0, 1000, 1300), Vector2i(1000 * k, 0))
		k += 1
	hoja.save_png(a[1].path_join("quieta.png"))
	for i in n:
		print("walk ", i, " ", pj.pose_fija("walk", pj.duracion("walk") * float(i) / n))
		(await _foto(Vector2i(600, 780), Vector3(-1, -0.05, 0))).save_png(a[1].path_join("andar_lado_%02d.png" % i))
		(await _foto(Vector2i(600, 780), Vector3(-0.6, -0.15, -1))).save_png(a[1].path_join("andar_tres_%02d.png" % i))
	quit(0)
