extends SceneTree
## LÁMINA DE LOS CUERPOS DE LOS HABITANTES (1/1/2027, Pablo: «dos cuerpos… varianza sutil… si lo ves irreconocible como varón creamos el modelo por Meshy»).
## Para decidir mirando: el cuerpo de mujer y el de varón lado a lado (frente, tres cuartos, perfil y espalda), sus cabezas de cerca, una fila de vecinas y
## otra de vecinos con semillas seguidas (`Complexion.de`), todos juntos al tamaño al que se ven en el juego, y el varón en poses de andar y correr. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_habitantes.gd [-- <carpeta de salida>]
## Deja en docs/capturas/habitantes/: cuerpos.png, cabezas.png, varianza.png, juego.png, poses.png y LAMINA_HABITANTES.png (todas juntas).

const DIR: String = "res://docs/capturas/habitantes"
const FONDO: Color = Color(0.78, 0.9, 0.6)
const VISTAS: Array = [Vector3(0, -0.05, -1), Vector3(-0.7, -0.05, -0.7), Vector3(-1, -0.05, 0), Vector3(0, -0.05, 1)]
## Semillas de las filas de varianza (seguidas: no se eligen las que quedan bien).
const SEMILLAS: Array = [1, 2, 3, 4, 5, 6, 7, 8]
## Píxeles por unidad en la tira «a tamaño de juego»: la jugadora (1,0 u) mide unos 100 px en pantalla a 1280×720.
const PX_JUEGO: float = 100.0

var _sv: SubViewport = null
var _cam: Camera3D = null
var _dir: String = DIR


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


## Foto de `tam` píxeles: cámara ortogonal mirando en `dir` al punto `foco`, con `alto_u` unidades de alto en la imagen.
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


func _habitante(cuerpo: String, semilla: int, x: float) -> Pj3D:
	var pj: Pj3D = Complexion.crear(cuerpo, semilla)
	if pj == null:
		push_error("no carga el cuerpo " + cuerpo)
		return null
	_sv.add_child(pj)
	pj.position = Vector3(x, 0, 0)
	return pj


func _guardar(im: Image, nombre: String) -> void:
	im.save_png(_dir.path_join(nombre))
	print("foto ", _dir.path_join(nombre))


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		_dir = a[0]
	if not _dir.is_absolute_path() and not _dir.begins_with("res://"):
		_dir = "res://" + _dir
	_dir = ProjectSettings.globalize_path(_dir)
	DirAccess.make_dir_recursive_absolute(_dir)
	_montar()
	var t0: int = Time.get_ticks_msec()
	var mujer: Pj3D = _habitante("mujer", -1, 0.0)
	var t1: int = Time.get_ticks_msec()
	var varon: Pj3D = _habitante("varon", -1, 50.0)
	var t2: int = Time.get_ticks_msec()
	if mujer == null or varon == null:
		quit(1)
		return
	print("carga: mujer %d ms, varón %d ms (el varón incluye dar forma a su malla y a su conjunto, una vez por sesión)" % [t1 - t0, t2 - t1])

	# 1 · cuerpos: mujer arriba, varón abajo, cuatro vistas
	const AN: int = 360
	const AL: int = 560
	var cuerpos := Image.create(AN * 4, AL * 2, false, Image.FORMAT_RGBA8)
	var fila: int = 0
	for quien in [mujer, varon]:
		for i in VISTAS.size():
			var im: Image = await _foto(Vector2i(AN, AL), VISTAS[i], quien.position + Vector3(0, 0.54, 0), 1.18)
			cuerpos.blit_rect(im, Rect2i(0, 0, AN, AL), Vector2i(AN * i, AL * fila))
		fila += 1
	_guardar(cuerpos, "cuerpos.png")

	# 2 · cabezas: varón (frente, tres cuartos, perfil) y mujer de frente
	var cabezas := Image.create(AN * 4, AN, false, Image.FORMAT_RGBA8)
	var k: int = 0
	for par in [[varon, 0], [varon, 1], [varon, 2], [mujer, 0]]:
		var quien: Pj3D = par[0]
		var alto: float = quien.alto_modelo() * quien.scale.y
		var im: Image = await _foto(Vector2i(AN, AN), VISTAS[int(par[1])], quien.position + Vector3(0, alto * 0.835, 0), 0.40)
		cabezas.blit_rect(im, Rect2i(0, 0, AN, AN), Vector2i(AN * k, 0))
		k += 1
	_guardar(cabezas, "cabezas.png")
	mujer.position.x = -100.0
	varon.position.x = -150.0

	# 3 · varianza: ocho vecinas y ocho vecinos con semillas seguidas, de frente; la línea fina marca el alto del cuerpo de partida
	var paso: float = 0.62
	var ancho_u: float = paso * SEMILLAS.size()
	const AL_V: int = 380
	var an_v: int = int(round(AL_V * ancho_u / 1.22))
	var varianza := Image.create(an_v, AL_V * 2, false, Image.FORMAT_RGBA8)
	var vecinos: Array = []
	fila = 0
	for cuerpo in ["mujer", "varon"]:
		var grupo: Array = []
		for i in SEMILLAS.size():
			var pj: Pj3D = _habitante(cuerpo, int(SEMILLAS[i]), 200.0 * (fila + 1) + (i - (SEMILLAS.size() - 1) * 0.5) * paso)
			if pj != null:
				grupo.append(pj)
		var im: Image = await _foto(Vector2i(an_v, AL_V), VISTAS[0], Vector3(200.0 * (fila + 1), 0.56, 0), 1.22)
		var y_base: int = int(round(AL_V * (0.5 - (float(Complexion.CUERPOS[cuerpo]["alto"]) - 0.56) / 1.22)))
		for x in an_v:
			if x % 6 < 3:
				im.set_pixel(x, clampi(y_base, 0, AL_V - 1), Color(0.25, 0.35, 0.2))
		varianza.blit_rect(im, Rect2i(0, 0, an_v, AL_V), Vector2i(0, AL_V * fila))
		vecinos.append(grupo)
		fila += 1
	_guardar(varianza, "varianza.png")

	# 4 · a tamaño de juego: los dieciséis juntos, cámara picada, a PX_JUEGO píxeles por unidad; arriba tal cual, abajo ampliado ×3 sin suavizar
	var x0: float = 400.0
	var n: int = 0
	for grupo in vecinos:
		for pj in grupo:
			var col: int = n % 8
			var fil: int = n / 8
			(pj as Pj3D).position = Vector3(x0 + (col - 3.5) * 0.75 + (0.37 if fil == 1 else 0.0), 0, fil * 1.1 - 0.4)
			(pj as Pj3D).rotation.y = 0.35 * (((n * 7) % 5) - 2)
			n += 1
	const AN_J: int = 720
	const AL_J: int = 300
	var dir_j := Vector3(0, -sin(deg_to_rad(50.0)), -cos(deg_to_rad(50.0)))
	var im_j: Image = await _foto(Vector2i(AN_J, AL_J), dir_j, Vector3(x0, 0.45, 0.1), AL_J / PX_JUEGO)
	var juego := Image.create(AN_J * 3, AL_J * 4, false, Image.FORMAT_RGBA8)
	juego.fill(FONDO)
	juego.blit_rect(im_j, Rect2i(0, 0, AN_J, AL_J), Vector2i(AN_J, 0))
	var grande: Image = im_j.duplicate()
	grande.resize(AN_J * 3, AL_J * 3, Image.INTERPOLATE_NEAREST)
	juego.blit_rect(grande, Rect2i(0, 0, AN_J * 3, AL_J * 3), Vector2i(0, AL_J))
	_guardar(juego, "juego.png")

	# 5 · poses: el varón andando, corriendo, hablando y quieto, de frente y de lado. Arriba el de partida con lo puesto; abajo el más ancho de hombros que
	#     puede salir, con túnica y capelina: si la forma o las proporciones rompieran algo (brazos contra el tronco, piel que asoma), se ve aquí.
	var poses_rol: Array = [["walk", 0.0], ["walk", 0.25], ["walk", 0.5], ["run", 0.15], ["run", 0.4], ["run", 0.65], ["talk", 0.3], ["idle", 0.5]]
	const AN_P: int = 230
	const AL_P: int = 330
	var poses := Image.create(AN_P * poses_rol.size(), AL_P * 4, false, Image.FORMAT_RGBA8)
	fila = 0
	for caso in [[[], 1.0], [["tunica_campana_int", "capelina_campana_int"], 1.0 + float(Complexion.VARIANZA["hombros"])]]:
		var c: Dictionary = Complexion.base("varon")
		c["hombros"] = float(c["hombros"]) * float(caso[1])
		for vista in [VISTAS[0], VISTAS[2]]:
			for i in poses_rol.size():
				var pj := Pj3D.new()
				_sv.add_child(pj)
				pj.position = Vector3(600.0, 0, 0)
				if not pj.cargar("habitante_varon"):
					continue
				for prenda in caso[0]:
					pj.poner_ropa(String(prenda))
				Complexion.aplicar(pj, c)
				var clip: String = pj.clip_de(String(poses_rol[i][0]))
				var dur: float = 1.0
				for ap in pj.find_children("*", "AnimationPlayer", true, false):
					if (ap as AnimationPlayer).has_animation(clip):
						dur = (ap as AnimationPlayer).get_animation(clip).length
				pj.pose_fija(String(poses_rol[i][0]), dur * float(poses_rol[i][1]))
				var im: Image = await _foto(Vector2i(AN_P, AL_P), vista, pj.position + Vector3(0, 0.55, 0), 1.25)
				poses.blit_rect(im, Rect2i(0, 0, AN_P, AL_P), Vector2i(AN_P * i, AL_P * fila))
				pj.queue_free()
				await process_frame
			fila += 1
	_guardar(poses, "poses.png")

	# 6 · la lámina: todo en una imagen
	var ancho: int = maxi(maxi(cuerpos.get_width(), poses.get_width()), maxi(varianza.get_width(), juego.get_width()))
	var lamina := Image.create(ancho, cuerpos.get_height() + cabezas.get_height() + varianza.get_height() + juego.get_height() + poses.get_height(), false, Image.FORMAT_RGBA8)
	lamina.fill(FONDO)
	var y: int = 0
	for im in [cuerpos, cabezas, varianza, juego, poses]:
		lamina.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i((ancho - im.get_width()) / 2, y))
		y += im.get_height()
	_guardar(lamina, "LAMINA_HABITANTES.png")
	quit(0)
