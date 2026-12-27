extends SceneTree
## HOJAS «LADO A LADO» de los clips del chamán y el druida contra las láminas de docs/conceptos/chaman_druida/. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_comparadas_chaman_druida.gd [-- clip1,clip2,...]
## Cada imagen: arriba la viñeta recortada y, del mismo tamaño, el INSTANTE CLAVE encuadrado automáticamente (la figura llena el recuadro como en el dibujo) y mirando hacia el mismo lado;
## debajo, la misma pose de frente y desde la cámara del juego (a 57°).
## Salida: docs/capturas/chaman_druida/comparadas/<clip>.png

const A := preload("res://jugador/animaciones_chaman_druida.gd")
const LAMINAS: String = "res://docs/conceptos/chaman_druida/lamina_%s.png"
const SALIDA: String = "res://docs/capturas/chaman_druida/comparadas"
const ALTO_PANEL: int = 560
## clip: [lámina, recorte (x, y, ancho, alto), giro del personaje, inclinación de la cámara, instante (-1 = el clave del clip)]
const ANCHO_VENTANA: int = 1100
const MARGEN: float = 1.08
const VISTAS: Dictionary = {
	"acechar": ["chaman", [180, 118, 240, 336], -8.0, 20.0, 0.0],          # la viñeta lo dibuja erguido
	"trazar_bajo": ["chaman", [532, 118, 480, 336], -16.0, 20.0, -1.0],
	"clavar_dos_manos": ["chaman", [1110, 118, 330, 336], -18.0, 18.0, -1.0],
	"ritual_roto": ["chaman", [541, 529, 380, 324], -10.0, 20.0, -1.0],
	"huir": ["chaman", [1100, 529, 340, 324], 74.0, 10.0, -1.0],
	"asomar": ["druida", [10, 108, 400, 312], 8.0, 8.0, -1.0],
	"lanzar_alto": ["druida", [415, 108, 300, 312], 82.0, 6.0, -1.0],
	"disparar": ["druida", [30, 465, 400, 332], 84.0, 6.0, -1.0],
	"correr_agachado": ["druida", [560, 465, 330, 332], 92.0, 8.0, 0.1333],     # el fotograma de zancada más abierta
	"retirada": ["druida", [960, 465, 290, 332], -40.0, 14.0, -1.0],
}

var _cam: Camera3D = null
var _pilar: MeshInstance3D = null


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	var cuales: Array = Array(a[0].split(",")) if a.size() > 0 else VISTAS.keys()
	var dir: String = ProjectSettings.globalize_path(SALIDA)
	DirAccess.make_dir_recursive_absolute(dir)
	var gi := FileAccess.open(dir.get_base_dir().path_join(".gdignore"), FileAccess.WRITE)
	if gi != null:
		gi.close()
	Estado.nuevo()
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.22, 0.28)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.86, 0.95)
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	raiz.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-45, 25, 0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	raiz.add_child(sol)
	var suelo := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(30, 30)
	suelo.mesh = pl
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.3, 0.32, 0.36)
	sm.roughness = 1.0
	suelo.material_override = sm
	raiz.add_child(suelo)
	_pilar = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.2, 1.2, 0.16)
	_pilar.mesh = bm
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.45, 0.45, 0.5)
	_pilar.material_override = mp
	raiz.add_child(_pilar)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	raiz.add_child(_cam)
	_cam.current = true
	root.size = Vector2i(ANCHO_VENTANA, ALTO_PANEL)
	var pj := Pj3D.new()
	raiz.add_child(pj)
	pj.cargar("goblin_chaman")
	pj.set_alto(0.95)          # unidades del modelo = unidades de la escena
	for i in 20:
		await process_frame
	pj.agarrar_baston(true, 0.0)
	for clip in cuales:
		var v: Array = VISTAS[clip]
		if pj._arbol != null:
			pj._arbol.active = false
		pj._ap.active = true
		pj._ap.play(clip)
		pj._ap.seek(A.instante_de(clip) if float(v[4]) < 0.0 else float(v[4]), true)
		pj._ap.pause()
		pj.poner_agarre_baston(A.agarre_de(clip), true)
		pj.rotation_degrees.y = float(v[2])
		_pilar.visible = clip == "asomar"
		_pilar.position = Vector3(0.31, 0.6, -0.02)
		for i in 8:
			await process_frame
		var r: Array = v[1]
		var ancho_d: int = int(round(float(r[2]) * ALTO_PANEL / float(r[3])))
		var cerca: Image = await _foto(pj, float(v[3]), ancho_d)
		var juego: Image = await _foto(pj, 57.0, ALTO_PANEL)
		pj.rotation_degrees.y = 0.0
		_pilar.visible = false
		for i in 3:
			await process_frame
		var frente: Image = await _foto(pj, 8.0, ALTO_PANEL)
		var lam := Image.load_from_file(ProjectSettings.globalize_path(LAMINAS % v[0]))
		var dib: Image = lam.get_region(Rect2i(r[0], r[1], r[2], r[3]))
		dib.convert(Image.FORMAT_RGB8)
		dib.resize(ancho_d, ALTO_PANEL, Image.INTERPOLATE_LANCZOS)
		# `trazar_bajo` lleva además un perfil puro (desde su costado derecho): sin él no se juzga el cuerpo.
		var perfil: Image = null
		if clip == "trazar_bajo":
			pj.rotation_degrees.y = 90.0
			for i in 3:
				await process_frame
			perfil = await _foto(pj, 3.0, ALTO_PANEL)
			pj.rotation_degrees.y = 0.0
		var ancho: int = maxi(ancho_d * 2, ALTO_PANEL * (3 if perfil != null else 2))
		var hoja := Image.create_empty(ancho, ALTO_PANEL * 2, false, Image.FORMAT_RGB8)
		hoja.blit_rect(dib, Rect2i(0, 0, ancho_d, ALTO_PANEL), Vector2i.ZERO)
		hoja.blit_rect(cerca, Rect2i(0, 0, ancho_d, ALTO_PANEL), Vector2i(ancho_d, 0))
		hoja.blit_rect(frente, Rect2i(0, 0, ALTO_PANEL, ALTO_PANEL), Vector2i(0, ALTO_PANEL))
		hoja.blit_rect(juego, Rect2i(0, 0, ALTO_PANEL, ALTO_PANEL), Vector2i(ALTO_PANEL, ALTO_PANEL))
		if perfil != null:
			hoja.blit_rect(perfil, Rect2i(0, 0, ALTO_PANEL, ALTO_PANEL), Vector2i(ALTO_PANEL * 2, ALTO_PANEL))
		hoja.save_png(dir.path_join(clip + ".png"))
		print("COMPARADA ", clip)
	quit()


## Lo que ocupa la figura: huesos, la coronilla y los dos extremos del bastón (la punta y el orbe).
func _puntos(pj: Pj3D) -> Array:
	var sk: Skeleton3D = pj.find_children("*", "Skeleton3D", true, false)[0]
	var p: Array = []
	for i in sk.get_bone_count():
		p.append(sk.global_transform * sk.get_bone_global_pose(i).origin)
	for n in ["Head", "HeadTop_End"]:
		var h: int = sk.find_bone(n)
		if h < 0:
			h = sk.find_bone("mixamorig_" + n)
		if h >= 0:
			var c: Vector3 = sk.global_transform * sk.get_bone_global_pose(h).origin
			for d in [Vector3(0.17, 0, 0), Vector3(-0.17, 0, 0), Vector3(0, 0.02, 0), Vector3(0, 0, 0.12), Vector3(0, 0, -0.12)]:
				p.append(c + d)
	var mano: int = sk.find_bone("RightHand")
	if mano < 0:
		mano = sk.find_bone("mixamorig_RightHand")
	var t: Transform3D = sk.global_transform * sk.get_bone_global_pose(mano)
	var punta: Vector3 = t * Vector3(Equipo3D.BASTON_CHAMAN_POS.x, Equipo3D.BASTON_CHAMAN_POS.y, -pj._agarre_baston)
	var dir: Vector3 = (t.basis * Vector3(0, 0, 1)).normalized()
	p.append(punta)
	p.append(punta + dir * 0.9 * pj.global_basis.get_scale().x)
	return p


func _foto(pj: Pj3D, pitch: float, ancho: int) -> Image:
	var d := Vector3(0.0, -sin(deg_to_rad(pitch)), -cos(deg_to_rad(pitch)))
	var base := Basis.looking_at(d, Vector3.UP)
	var mn := Vector2(1e9, 1e9)
	var mx := Vector2(-1e9, -1e9)
	for q in _puntos(pj):
		var v := Vector2(base.x.dot(q), base.y.dot(q))
		mn = mn.min(v)
		mx = mx.max(v)
	var c: Vector2 = (mn + mx) * 0.5
	_cam.size = maxf(mx.y - mn.y, (mx.x - mn.x) * float(ALTO_PANEL) / float(ancho)) * MARGEN
	_cam.transform = Transform3D(base, base.x * c.x + base.y * c.y - d * 20.0)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var im: Image = root.get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	if im.get_height() != ALTO_PANEL:
		im.resize(int(round(float(im.get_width()) * ALTO_PANEL / im.get_height())), ALTO_PANEL, Image.INTERPOLATE_LANCZOS)
	return im.get_region(Rect2i((im.get_width() - ancho) / 2, 0, ancho, ALTO_PANEL))
