extends SceneTree
## CAPTURAS CON VENTANA del modo CASTEO CON LIBRO del lab de VFX (9/12). Sin clics:
##   godot --path . --script res://herramientas/captura_lab_cast_libro.gd -- docs/capturas/lab_cast_libro_2026-12-09 [video|juego] [lado]
## Por variante (frente, arriba, suelo): una tira de fotogramas cada PASO s, del apuntar al final, y una hoja con las tres tiras.
## «video» (por defecto) = ritmo del vídeo (más lento, se ven las fases); «juego» = ritmo del juego. «lado» = cámara de lado en vez de tres cuartos.

const TAM: Vector2i = Vector2i(1280, 720)
const MINI: Vector2i = Vector2i(320, 180)
var _dir: String = "docs/capturas/lab_cast_libro_2026-12-09"
var _lab: Node3D = null
var _tiras: Array = []          ## [[Image…], …] una por variante


func _initialize() -> void:
	_correr()


func _seg(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _correr() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() > 0:
		_dir = a[0]
	var video: bool = not (a.size() > 1 and a[1] == "juego")
	var lado: bool = a.size() > 2 and a[2] == "lado"
	if not _dir.is_absolute_path():
		_dir = ProjectSettings.globalize_path("res://" + _dir)
	DirAccess.make_dir_recursive_absolute(_dir)
	root.get_window().size = TAM
	root.get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_lab = (load("res://laboratorios/LabVfxComparativa3D.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_lab)
	await _seg(0.8)
	const Modo = preload("res://laboratorios/lab_cast_libro.gd")
	var m: Node = Modo.poner(_lab)
	await _seg(0.5)
	_lab.set("_panel_visible", false)
	m.set("ritmo_video", video)
	var paso: float = 0.28 if video else 0.09
	for v in range(3):
		m.set("variante_i", v)
		var nombre: String = String(m.call("variante"))
		_lab.set("_orb_dist", 1.5 if v < 2 else 2.2)
		var d: Vector3 = _lab.get("_dir")
		_lab.set("_orb_yaw", atan2(d.x, d.z) + (1.45 if lado or v == 2 else 0.75))   # el suelo, de lado: de frente solo se ve la capucha al agacharse
		_lab.set("_orb_pitch", 0.22 if v < 2 else 0.32)
		_lab.set("_orb_pan", Vector3(0, -0.4, 0))
		await _seg(0.4)
		var tira: Array = []
		m.call("empezar_apuntar")
		m.set("_auto_soltar", 0.3)
		var t: float = 0.0
		while (String(m.get("fase")) != "quieto" or t < 0.3) and t < 12.0:
			await _seg(paso)
			t += paso
			tira.append(_foto("%s_%02d" % [nombre, tira.size()], "%s %.2f s" % [nombre, t]))
		_tiras.append(tira)
		await _seg(1.0)
	_guardar_hoja()
	print("CAPTURAS en " + _dir)
	quit()


func _foto(archivo: String, _rotulo: String) -> Image:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(archivo + ".png"))
	var mini: Image = img.duplicate()
	mini.resize(MINI.x, MINI.y, Image.INTERPOLATE_BILINEAR)
	return mini


## Una hoja: cada variante en una fila (hasta 16 fotogramas por fila).
func _guardar_hoja() -> void:
	var cols: int = 0
	for tira in _tiras:
		cols = maxi(cols, mini((tira as Array).size(), 16))
	if cols == 0:
		return
	var hoja: Image = Image.create(MINI.x * cols, MINI.y * _tiras.size(), false, Image.FORMAT_RGBA8)
	hoja.fill(Color(0.1, 0.1, 0.1))
	for f in range(_tiras.size()):
		var tira: Array = _tiras[f]
		# si hay más de 16, se reparten a lo largo de la tira
		for c in range(mini(tira.size(), cols)):
			var i: int = int(round(float(c) * float(tira.size() - 1) / float(maxi(cols - 1, 1)))) if tira.size() > cols else c
			var im: Image = tira[i]
			im.convert(Image.FORMAT_RGBA8)
			hoja.blit_rect(im, Rect2i(Vector2i.ZERO, MINI), Vector2i(c * MINI.x, f * MINI.y))
	hoja.save_png(_dir.path_join("hoja.png"))
