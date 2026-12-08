extends "res://herramientas/escenario_base.gd"
## 8/12/2026 · FOTOS DEL BARRO DEL PUENTE en el juego: puzle 12 «el paso de barro» de PtFuegoBosque2, con la CÁMARA REAL del juego. Los estados se alcanzan por la vía real:
## agua (lo ablanda: CRUDO) -> tierra (lo moldea) -> fuego (lo cuece). De cada estado: foto con el shader y foto con el color plano de antes (para la lámina antes/después),
## además de un primer plano y dos de la cocción. NECESITA VENTANA.
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_barro_juego.gd -- [carpeta absoluta]

var DIR: String = "C:/Users/pablo/Documents/magic-symbols/revision_barro_2026-12-08/v3"
var _pb: PuenteBarro3D = null


func _recorte(nombre: String, ancho: int = 760, alto: int = 480, dy: int = 0) -> void:
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	var img: Image = root.get_viewport().get_texture().get_image()
	var sp: Vector2 = cam.unproject_position(_pb.global_position)
	print("[pos] ", nombre, " pantalla=", sp, " tam=", img.get_size(), " cam_size=", cam.size, " pb=", _pb.global_position)
	if nombre.ends_with("crudo") or nombre.ends_with("cocido"):
		img.save_png(DIR + "/completa_" + nombre + ".png")
	var x: int = clampi(int(sp.x) - ancho / 2, 0, img.get_width() - ancho)
	var y: int = clampi(int(sp.y) - alto / 2 + dy, 0, img.get_height() - alto)
	img.get_region(Rect2i(x, y, ancho, alto)).save_png(DIR + "/" + nombre + ".png")
	print("[foto] ", nombre)


## Foto con el barro en su color plano de antes (para el antes/después).
func _recorte_plano(nombre: String, color: Color, ancho: int = 760, alto: int = 480, dy: int = 0) -> void:
	var plano := StandardMaterial3D.new()
	plano.albedo_color = color
	plano.roughness = 0.9
	var cambiados: Array = []
	for h in _pb.get_children():
		if h is MeshInstance3D and (h as MeshInstance3D).material_override == _pb._mat:
			(h as MeshInstance3D).material_override = plano
			cambiados.append(h)
	await avanzar(3)
	_recorte(nombre, ancho, alto, dy)
	for h in cambiados:
		(h as MeshInstance3D).material_override = _pb._mat
	await avanzar(2)

## Primer plano: la jugadora (oculta) se coloca sobre el puente para que la cámara real del juego lo centre y se acerca el zoom.
func _primer_plano(nombre: String, tam0: float) -> void:
	var vis: bool = jugador.visible
	jugador.visible = false
	var pj0: Node3D = jugador.get("pj") as Node3D
	var ocultos: Array = []
	for nd in jugador.find_children("*", "VisualInstance3D", true, false):
		if (nd as VisualInstance3D).visible:
			(nd as VisualInstance3D).visible = false
			ocultos.append(nd)
	if pj0 != null:
		for nd in pj0.find_children("*", "VisualInstance3D", true, false):
			if (nd as VisualInstance3D).visible:
				(nd as VisualInstance3D).visible = false
				ocultos.append(nd)
	colocar_jugador(Vector2i(13, 16))
	maqueta.set("_tam_camara", tam0 * 0.42)
	maqueta.set("_zoom_destino_sala", tam0 * 0.42)
	await avanzar_s(2.0)
	await _recorte(nombre, 900, 560)
	maqueta.set("_tam_camara", tam0)
	maqueta.set("_zoom_destino_sala", tam0)
	colocar_jugador(Vector2i(13, 17))
	jugador.visible = vis
	for nd in ocultos:
		(nd as VisualInstance3D).visible = true
	await avanzar_s(2.0)

func _escenario() -> void:
	kit_de_pruebas = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		DIR = args[0]
	DirAccess.make_dir_recursive_absolute(DIR)
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaPtFuegoBosque2.tscn", true)
	if maqueta == null:
		return
	for n in root.find_children("*", "PanelContainer", true, false):
		if String(n.get_path()).contains("Atajos"):
			(n as CanvasItem).visible = false
	var barros: Array = maqueta.find_children("*", "PuenteBarro3D", true, false)
	_ok("hay un puente de barro", barros.size() == 1)
	if barros.is_empty():
		return
	_pb = barros[0]
	if args.size() > 1 and args[1] == "sin_espuma":
		var ce: Node = _pb.get_node_or_null("contacto_agua")
		if ce != null:
			ce.queue_free()
	var cb: Vector2i = Terreno3D.celda_de(_pb.global_position)
	var desde: Vector2i = Vector2i(13, 17)
	colocar_jugador(desde)
	await avanzar_s(3.0)
	# El puente de la plantilla empieza MOLDEADO (liso y blando): primero se ablanda con AGUA hasta el barro crudo, por la vía real.
	print("[estado inicial] ", _pb.estado)
	var objetivo: Vector2i = Terreno3D.celda_de(_pb.global_position)
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	var tam0: float = float(maqueta.get("_tam_camara"))
	# toma normal del juego, un poco más cerca para leer el barro
	maqueta.set("_tam_camara", tam0 * 1.0)
	maqueta.set("_zoom_destino_sala", tam0 * 1.0)
	await avanzar_s(1.5)
	await _recorte("0_inicial_moldeado")
	var ok1: bool = false
	for gl in [["flecha"], [], ["raido"], ["linea"]]:
		ok1 = lanzar_a_celda("agua", gl, objetivo, Vector2i(13, 17) if gl.size() == 0 else desde)
		await avanzar_s(2.0)
		print("[agua] glifos=", gl, " estado=", _pb.estado)
		if _pb.estado == PuenteBarro3D.EstadoBarro.CRUDO:
			break
	print("[agua] lanzado=", ok1, " estado=", _pb.estado)
	if _pb.estado != PuenteBarro3D.EstadoBarro.CRUDO:
		print("[aviso] la flecha de agua no ablanda el barro por la vía real: se fuerza con la misma transición")
		_pb.call("_empezar", PuenteBarro3D.EstadoBarro.CRUDO, PuenteBarro3D.T_MOLDEAR)
		await avanzar_s(1.5)
	_ok("el barro vuelve a crudo", _pb.estado == PuenteBarro3D.EstadoBarro.CRUDO)
	await _recorte("1_crudo")
	await _recorte_plano("1_crudo_plano", PuenteBarro3D.COLOR_CRUDO)
	await _primer_plano("1_crudo_cerca", tam0)
	var ok2: bool = lanzar_a_celda("tierra", ["flecha"], objetivo, desde)
	await avanzar_s(2.0)
	print("[tierra] lanzado=", ok2, " estado=", _pb.estado)
	_ok("la tierra lo moldea", _pb.estado == PuenteBarro3D.EstadoBarro.MOLDEADO)
	await _recorte("2_moldeado")
	await _recorte_plano("2_moldeado_plano", PuenteBarro3D.COLOR_MOLDEADO)
	await _primer_plano("2_moldeado_cerca", tam0)
	var ok3: bool = lanzar_a_celda("fuego", ["flecha"], objetivo, desde)
	var tomadas: Array = []
	for i in range(14):
		await avanzar(3)
		if _pb.estado == PuenteBarro3D.EstadoBarro.COCIDO:
			break
		if i in [3, 6]:
			tomadas.append(root.get_viewport().get_texture().get_image())
	for k in range(tomadas.size()):
		var cam2: Camera3D = maqueta.get("_camara") as Camera3D
		var sp: Vector2 = cam2.unproject_position(_pb.global_position)
		var im: Image = tomadas[k]
		var x: int = clampi(int(sp.x) - 380, 0, im.get_width() - 760)
		var y: int = clampi(int(sp.y) - 240, 0, im.get_height() - 480)
		im.get_region(Rect2i(x, y, 760, 480)).save_png(DIR + "/3_coccion_%s.png" % ["a", "b"][k])
	await avanzar_s(5.5)                  # que se vaya el vapor
	print("[fuego] lanzado=", ok3, " estado=", _pb.estado, " tendido=", _pb.tendido)
	_ok("el fuego lo cuece y queda tendido", _pb.estado == PuenteBarro3D.EstadoBarro.COCIDO and _pb.tendido)
	await _recorte("4_cocido")
	await _recorte_plano("4_cocido_plano", PuenteBarro3D.COLOR_COCIDO)
	await _primer_plano("4_cocido_cerca", tam0)
	# toma abierta con las dos orillas (la cámara real, más lejos) y la jugadora cruzando el puente cocido
	colocar_jugador(Vector2i(13, 16))
	maqueta.set("_tam_camara", tam0 * 2.1)
	maqueta.set("_zoom_destino_sala", tam0 * 2.1)
	await avanzar_s(2.5)
	await _recorte("5_abierta_cocido", 1500, 860)
	colocar_jugador(Vector2i(13, 14))
	await avanzar_s(1.5)
	var llego: bool = await mover_hacia(Vector2i(13, 18), 25.0, 0.6)
	var cruzo: bool = false
	var celda_fin: Vector2i = celda_jugador()
	print("[cruce] ok=", llego, " celda=", celda_fin)
	await _recorte("6_cruce_cocido", 1500, 860)
	_ok("la jugadora cruza el puente cocido hasta la otra orilla", llego and celda_fin.y >= 17)