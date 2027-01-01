extends SceneTree
## LÁMINA DE REPARTO DE LOS VECINOS (1/1/2027, Pablo: «un sistema que nos permita crear varios personajes juntando las piezas»). Para ver qué da cada
## receta de `nucleo/datos/vecinos.json` con las piezas que ya existen: una fila por oficio con las semillas 1 a 8 (seguidas: no se eligen las que quedan
## bien), una fila con los vecinos con nombre, y todos juntos al tamaño del juego. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_vecinos.gd [-- <carpeta de salida>]
## Deja en docs/capturas/vecinos/: reparto.png, juego.png y fichas.txt (qué lleva cada uno, en el orden de la lámina).

const DIR: String = "res://docs/capturas/vecinos"
const FONDO: Color = Color(0.78, 0.9, 0.6)
const SEMILLAS: Array = [1, 2, 3, 4, 5, 6, 7, 8]
const PX_JUEGO: float = 100.0

var _sv: SubViewport = null
var _cam: Camera3D = null


func _initialize() -> void:
	_correr()


func _montar() -> void:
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
	sol.light_energy = 1.1
	_sv.add_child(sol)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_sv.add_child(_cam)


func _foto(tam: Vector2i, dir: Vector3, foco: Vector3, alto_u: float) -> Image:
	_sv.size = tam
	_cam.size = alto_u
	var d: Vector3 = dir.normalized()
	_cam.transform = Transform3D(Basis.looking_at(d, Vector3.UP), foco - d * 12.0)
	for _i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var im: Image = _sv.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	return im


func _correr() -> void:
	Estado.nuevo()
	Flags.nuevo()
	var dir: String = DIR
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		dir = a[0]
	if not dir.is_absolute_path() and not dir.begins_with("res://"):
		dir = "res://" + dir
	dir = ProjectSettings.globalize_path(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_montar()
	var fallos: Array = Vecinos.errores()
	if not fallos.is_empty():
		push_error("vecinos.json: %s" % str(fallos))

	# Las filas: una por oficio y, al final, los vecinos con nombre.
	var filas: Array = []
	for o in Vecinos.oficios():
		var fichas: Array = []
		for s in SEMILLAS:
			fichas.append(Vecinos.ficha(String(o), int(s)))
		filas.append(fichas)
	var con_nombre: Array = []
	for v in Vecinos.vecinos():
		con_nombre.append(Vecinos.ficha_de(String(v)))
	if not con_nombre.is_empty():
		filas.append(con_nombre)

	const AN: int = 190
	const AL: int = 300
	var reparto := Image.create(AN * SEMILLAS.size(), AL * filas.size(), false, Image.FORMAT_RGBA8)
	reparto.fill(FONDO)
	var lineas: PackedStringArray = []
	var todos: Array = []
	for f in filas.size():
		lineas.append("FILA %d" % (f + 1))
		for c in (filas[f] as Array).size():
			var ficha: Dictionary = filas[f][c]
			var pj: Pj3D = Vecinos.montar(ficha)
			if pj == null:
				lineas.append("  %d  (no se pudo montar)" % (c + 1))
				continue
			_sv.add_child(pj)
			pj.position = Vector3(c * 30.0, 0, f * 30.0)
			var im: Image = await _foto(Vector2i(AN, AL), Vector3(-0.35, -0.05, -1), pj.position + Vector3(0, 0.56, 0), 1.2)
			reparto.blit_rect(im, Rect2i(0, 0, AN, AL), Vector2i(AN * c, AL * f))
			lineas.append("  %d  %s" % [c + 1, Vecinos.texto(ficha)])
			todos.append(pj)
	reparto.save_png(dir.path_join("reparto.png"))
	print("foto ", dir.path_join("reparto.png"))

	# A tamaño de juego: todos juntos, cámara picada. Arriba tal cual; abajo ampliado ×3 sin suavizar.
	var por_fila: int = 12
	var x0: float = 2000.0
	for n in todos.size():
		var col: int = n % por_fila
		var fil: int = n / por_fila
		(todos[n] as Pj3D).position = Vector3(x0 + (col - (por_fila - 1) * 0.5) * 0.62 + (0.31 if fil % 2 == 1 else 0.0), 0, fil * 0.95)
		(todos[n] as Pj3D).rotation.y = 0.35 * (((n * 7) % 5) - 2)
	var n_filas: int = (todos.size() + por_fila - 1) / por_fila
	var an_j: int = 800
	var al_j: int = int(PX_JUEGO * (n_filas * 0.62 + 1.0))
	var dir_j := Vector3(0, -sin(deg_to_rad(50.0)), -cos(deg_to_rad(50.0)))
	var im_j: Image = await _foto(Vector2i(an_j, al_j), dir_j, Vector3(x0, 0.45, (n_filas - 1) * 0.95 * 0.5), al_j / PX_JUEGO)
	var juego := Image.create(an_j * 3, al_j * 4, false, Image.FORMAT_RGBA8)
	juego.fill(FONDO)
	juego.blit_rect(im_j, Rect2i(0, 0, an_j, al_j), Vector2i(an_j, 0))
	var grande: Image = im_j.duplicate()
	grande.resize(an_j * 3, al_j * 3, Image.INTERPOLATE_NEAREST)
	juego.blit_rect(grande, Rect2i(0, 0, an_j * 3, al_j * 3), Vector2i(0, al_j))
	juego.save_png(dir.path_join("juego.png"))
	print("foto ", dir.path_join("juego.png"))

	var txt: FileAccess = FileAccess.open(dir.path_join("fichas.txt"), FileAccess.WRITE)
	if txt != null:
		txt.store_string("\n".join(lineas) + "\n")
		txt.close()
	quit(0)
