extends SceneTree
## CAPTURAS CON VENTANA del modo CAST POINTS del lab de VFX (7/12). Sin clics:
##   godot --path . --script res://herramientas/captura_lab_cast_points.gd -- docs/capturas/lab_cast_points_2026-12-07
## Por familia: apuntando (carga en la mano) y en el instante en que nace (marca amarilla), con la cámara libre cerca y de lado; y una hoja con todas.

const TAM: Vector2i = Vector2i(1280, 720)
var _dir: String = "docs/capturas/lab_cast_points_2026-12-07"
var _lab: Node3D = null
var _hoja: Array = []


func _initialize() -> void:
	_correr()


func _seg(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _correr() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() > 0:
		_dir = a[0]
	if not _dir.is_absolute_path():
		_dir = ProjectSettings.globalize_path("res://" + _dir)
	DirAccess.make_dir_recursive_absolute(_dir)
	root.get_window().size = TAM
	root.get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_lab = (load("res://laboratorios/LabVfxComparativa3D.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_lab)
	await _seg(0.8)
	const Modo = preload("res://laboratorios/lab_cast_points_vfx.gd")
	var m: Node = Modo.poner(_lab)
	await _seg(0.5)
	for i in CastPoints.FAMILIAS.size():
		var fam: String = String(CastPoints.FAMILIAS[i])
		m.call("elegir", i)
		_lab.set("_orb_dist", 2.6 if ["bola", "onda", "haz"].has(fam) else 4.2)
		m.call("empezar_apuntar")
		await _seg(1.3)
		_foto("%d_%s_apuntando" % [i + 1, fam])
		m.call("soltar_apuntar")
		var t: float = 0.0
		while String(m.get("estado")) == "gesto" and t < 4.0:
			await process_frame
			t += 1.0 / 60.0
		await process_frame
		_foto("%d_%s_nace" % [i + 1, fam])
		await _seg(0.35)
		_foto("%d_%s_despues" % [i + 1, fam])
		await _seg(1.2)
	# el foco en el cast point, muy cerca (lo que se hace con F y la rueda)
	m.call("elegir", 0)
	m.set("foco_en_punto", true)
	_lab.set("_orb_dist", 1.3)
	m.call("empezar_apuntar")
	await _seg(1.3)
	_foto("8_foco_en_el_cast_point")
	m.call("soltar_apuntar")
	await _seg(1.0)
	_guardar_hoja()
	print("CAPTURAS en " + _dir)
	quit()


func _foto(nombre: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(nombre + ".png"))
	var c: Image = img.duplicate()
	c.convert(Image.FORMAT_RGBA8)                         # blit_rect solo copia entre imágenes del mismo formato
	c.resize(426, 240)
	_hoja.append(c)
	print("foto " + nombre)


func _guardar_hoja() -> void:
	var cols: int = 3
	var filas: int = int(ceil(float(_hoja.size()) / cols))
	var h: Image = Image.create(426 * cols, 240 * filas, false, Image.FORMAT_RGBA8)
	h.fill(Color(0.1, 0.1, 0.1))
	for k in _hoja.size():
		h.blit_rect(_hoja[k], Rect2i(0, 0, 426, 240), Vector2i((k % cols) * 426, (k / cols) * 240))
	h.save_png(_dir.path_join("hoja.png"))
