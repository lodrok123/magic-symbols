extends "res://herramientas/escenario_base.gd"
## AVISOS DE ATAQUE, ESTILO «TINTA» (6/12; AvisoAtaque3D.ESTILO_TINTA). NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_avisos_tinta.gd -- [carpeta]
## Pone junto a la jugadora un círculo parable, un círculo «solo rodar» y un rectángulo «solo rodar», y los fotografía
## escribiéndose (30 % del plazo), a punto de cerrarse y ya en la ventana de esquiva. Repite con el estilo anterior («antes»).
## Guarda también cada foto en gris (para comprobar que las dos familias se distinguen sin color).

const ZOOM_CAMARA: float = 9.0
const CELDA: Vector2i = Vector2i(4, 6)
const PLAZO: float = 2.0

var _dir: String = "res://docs/capturas/avisos_tinta"


func _foto(nombre: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(nombre + ".png"))
	img.convert(Image.FORMAT_L8)
	img.save_png(_dir.path_join(nombre + "_gris.png"))
	print("foto " + nombre)


func _tanda(etiqueta: String) -> void:
	var p: Vector3 = (jugador as Node3D).position
	var mundo: Node = jugador.get_parent()
	var a: AvisoAtaque3D = AvisoAtaque3D.circulo(mundo, p + Vector3(-2.6, 0, 0.4), 1.1, PLAZO, null)
	var b: AvisoAtaque3D = AvisoAtaque3D.circulo(mundo, p + Vector3(2.6, 0, 0.4), 1.1, PLAZO, jugador)
	b.marcar_imparable()
	var c: AvisoAtaque3D = AvisoAtaque3D.rectangulo(mundo, p + Vector3(-1.2, 0, 1.6), Vector3(1, 0, 0), 3.2, 0.6, PLAZO, null)
	c.marcar_imparable()
	var d: AvisoAtaque3D = AvisoAtaque3D.rectangulo(mundo, p + Vector3(-1.2, 0, -1.6), Vector3(1, 0, 0), 3.2, 0.6, PLAZO, null)
	await avanzar_s(PLAZO * 0.3)
	_foto("%s_1_escribiendo" % etiqueta)
	await avanzar_s(PLAZO * 0.35)
	_foto("%s_2_casi" % etiqueta)
	await avanzar_s(PLAZO * 0.22)
	_foto("%s_3_ventana" % etiqueta)
	for x in [a, b, c, d]:
		if is_instance_valid(x):
			x.cancelar()
	await avanzar_s(0.6)


func _escenario() -> void:
	var arg := OS.get_cmdline_user_args()
	if arg.size() > 0 and arg[0] != "":
		_dir = arg[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	var gi: FileAccess = FileAccess.open(_dir.path_join(".gdignore"), FileAccess.WRITE)
	if gi != null:
		gi.close()
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE)
	if maqueta == null or jugador == null:
		return
	await avanzar(30)
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	maqueta.set("_tam_camara", ZOOM_CAMARA)
	if cam != null:
		cam.size = ZOOM_CAMARA
	colocar_jugador(CELDA)
	await avanzar_s(2.0)
	AvisoAtaque3D.ESTILO_TINTA = true
	await _tanda("tinta")
	AvisoAtaque3D.ESTILO_TINTA = false
	await _tanda("antes")
	AvisoAtaque3D.ESTILO_TINTA = true
	_ok("capturas hechas", true)
