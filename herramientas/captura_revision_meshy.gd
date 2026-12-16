extends "res://herramientas/escenario_base.gd"
## 7/12/2026 · CAPTURAS y comprobación de los niveles de REVISIÓN de las piezas de Meshy (PtRevisionAgua, PtRevisionPeso;
## `herramientas/generar_revision_meshy.gd`). Por cada sala (prefijo cats<N>_): foto en reposo, al activar sus activadores (pila, brasero,
## placa, botón), a media carrera y con todo abierto. Comprueba que cada cerrojo se abre y cuenta las T y los puentes. NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_revision_meshy.gd -- <agua|peso> res://docs/capturas/<carpeta> [<bioma>]

const MINI: Vector2i = Vector2i(800, 450)

var _z: Puzle3D = null
var _fotos: Array = []
var _centro: Vector3 = Vector3.INF
var _zoom: float = 0.6
var _caja := AABB()
var DIR: String = "res://docs/capturas/revision_meshy"


func _escenario() -> void:
	kit_de_pruebas = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var cual: String = args[0] if args.size() > 0 else "agua"
	if args.size() > 1:
		DIR = args[1]
	if args.size() > 2:
		estilo_forzado = args[2]
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaPtRevision%s.tscn" % cual.capitalize(), true)
	if maqueta == null:
		return
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	var raiz: ConexionesPuzle3D = null
	for n in maqueta.find_children("*", "Node3D", true, false):
		if n is ConexionesPuzle3D:
			raiz = n
	_ok("el nivel tiene conexiones", raiz != null and _z != null)
	if raiz == null or _z == null:
		return
	print("T: %d · puentes: %d · cruces sin puente: %d" % [raiz.piezas_t, raiz.puentes, raiz.cruces_sin_puente])
	if cual == "agua":                # 7/12: el de peso ya no lleva cuerdas por el suelo (pesos colgando: prueba_pesos_colgantes.gd)
		_ok("hay al menos una T", raiz.piezas_t >= 1, str(raiz.piezas_t))
		# 16/12 · el fuego ya no lleva surco (regla de Pablo): en «El agua pasa por encima del fuego» no hay cruce ni puente
		_ok("sin puente (el fuego no lleva surco)", raiz.puentes == 0, str(raiz.puentes))
	_ok("ningún cruce sin puente", raiz.cruces_sin_puente == 0, str(raiz.cruces_sin_puente))
	lanzador.tinta = null
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.95, 0.85)
	luz.light_energy = 1.2
	luz.omni_range = 14.0
	luz.light_specular = 0.0
	maqueta.add_child(luz)
	set_meta("luz", luz)
	for n in root.find_children("*", "PanelContainer", true, false):
		if String(n.get_path()).contains("Atajos"):
			(n as CanvasItem).visible = false
	# salas: por prefijo cats<N>_
	var salas: Dictionary = {}
	for c in raiz.conexiones:
		var pre: String = String(c.fuente_id).get_slice("_", 0)
		var lista: Array = salas.get(pre, [])
		lista.append(c)
		salas[pre] = lista
	var claves: Array = salas.keys()
	claves.sort()
	for pre in claves:
		await _sala(String(pre), salas[pre])
	_hoja()


func _sala(pre: String, cons: Array) -> void:
	var caja := AABB()
	var primera: bool = true
	var suelo_y: float = INF
	for c in cons:
		for p in c.puntos:
			suelo_y = minf(suelo_y, (p as Vector3).y)
	for c in cons:
		for p in c.puntos:
			if (p as Vector3).y > suelo_y + 0.6:
				continue  # la subida vertical de la columna no cuenta para encuadrar
			if primera:
				caja = AABB(p, Vector3.ZERO)
				primera = false
			else:
				caja = caja.expand(p)
	_centro = caja.get_center()
	_caja = caja
	_zoom = clampf(maxf(caja.size.x, caja.size.z) / 16.0 + 0.15, 0.35, 0.95)
	colocar_jugador(Terreno3D.celda_de(_centro) + Vector2i(0, 3))
	await avanzar_s(2.0)
	await _foto("%s · en reposo" % pre)
	for c in cons:
		_activar(c)
	# el cerrojo cuenta como abierto si se abre en algún momento: en «La reja que se seca» vuelve a cerrarse con el rearme
	var abiertos: Dictionary = {}
	for paso in range(42):
		if paso == 7:
			await _foto("%s · al activar: corre desde el activador" % pre)
		await avanzar_s(0.1)
		for c in cons:
			if bool(c.cerrojo_abierto):
				abiertos[c] = true
	await _foto("%s · todo abierto" % pre)
	for c in cons:
		_ok("%s: el cerrojo de %s se abre" % [pre, String(c.fuente_id)], abiertos.has(c))


func _activar(c: Object) -> void:
	var nodo: Node = _z.nodo(String(c.fuente_id))
	if nodo == null:
		return
	if nodo is Pulsador3D and String(nodo.get("modo")) == "agua":
		nodo.call("pulsar")
	elif nodo is Pulsador3D:
		nodo.set("activo", true)
		nodo.set_process(false)
	elif nodo.has_method("encender_llama") and String(c.cond) == "encendido":
		nodo.call("encender_llama")
	elif nodo.has_method("apagar_llama"):
		nodo.call("apagar_llama")


func _foto(rotulo: String) -> void:
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var amplia := Camera3D.new()
	amplia.projection = cj.projection
	amplia.size = cj.size * _zoom
	amplia.fov = cj.fov * _zoom
	amplia.near = cj.near
	amplia.far = cj.far
	maqueta.add_child(amplia)
	# el rayo central de la cámara del juego corta el plano del suelo de la sala en P: se traslada la cámara para que P sea el centro
	amplia.global_transform = cj.global_transform
	var adelante: Vector3 = -cj.global_basis.z
	# el tamaño del encuadre sale de la caja de la sala (más un margen de casilla y media), no del zoom de la cámara del juego
	var ancho: float = _caja.size.x + Terreno3D.casilla * 3.0
	var fondo: float = _caja.size.z + Terreno3D.casilla * 3.0
	if cj.projection == Camera3D.PROJECTION_ORTHOGONAL:
		amplia.size = maxf(fondo, ancho * 9.0 / 16.0)
		amplia.global_position = _centro - adelante * 40.0
	else:
		amplia.fov = cj.fov
		var tv: float = tan(deg_to_rad(cj.fov) * 0.5)
		var d: float = maxf(fondo * 0.5 / tv, ancho * 0.5 / (tv * 16.0 / 9.0))
		amplia.global_position = _centro - adelante * d
	print("  encuadre: centro ", _centro.snapped(Vector3.ONE * 0.1), " celda ", Terreno3D.celda_de(_centro), " zoom ", snappedf(_zoom, 0.01))
	(get_meta("luz") as OmniLight3D).global_position = _centro + Vector3(0.0, 5.0, 2.0)
	amplia.current = true
	await avanzar(4)
	var img: Image = root.get_viewport().get_texture().get_image()
	amplia.queue_free()
	cj.current = true
	var n: int = _fotos.size() + 1
	img.save_png(ProjectSettings.globalize_path("%s/%02d.png" % [DIR, n]))
	_fotos.append([img, rotulo])
	print("foto %02d: %s" % [n, rotulo])


func _hoja() -> void:
	if _fotos.is_empty():
		return
	var cols: int = 3
	var filas: int = int(ceil(_fotos.size() / float(cols)))
	var hoja := Image.create(MINI.x * cols, MINI.y * filas, false, Image.FORMAT_RGB8)
	hoja.fill(Color(0.06, 0.06, 0.07))
	for i in range(_fotos.size()):
		var m: Image = (_fotos[i][0] as Image).duplicate()
		m.convert(Image.FORMAT_RGB8)
		m.resize(MINI.x, MINI.y, Image.INTERPOLATE_LANCZOS)
		hoja.blit_rect(m, Rect2i(Vector2i.ZERO, MINI), Vector2i((i % cols) * MINI.x, (i / cols) * MINI.y))
	var ruta: String = ProjectSettings.globalize_path(DIR + "/hoja.jpg")
	hoja.save_jpg(ruta, 0.85)
	print("hoja: ", ruta)
