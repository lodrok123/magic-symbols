extends "res://herramientas/escenario_base.gd"
## CAPTURA del embudo + flotador y de los surcos con cerrojo (7/12/2026) en PruebaPtActivadorAgua. NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_activador_agua.gd
## Por sala: reposo, el agua (o el fuego) corriendo por el surco, la condición a medias (un cerrojo abierto, la reja cerrada) y resuelta.
## Los golpes son hechizos de verdad (flecha de fuego / de agua desde la entrada de la sala). Luz extra que sigue al puzle, solo para la foto.
## Salida: docs/capturas/activador_agua_2026-12-07/ (una PNG por foto y la hoja `hoja.jpg`).

const NIVEL: String = "res://escenas/PruebaPtActivadorAgua.tscn"
## Otra carpeta de salida: `-- res://docs/capturas/<carpeta>` (7/12: la de las piezas de Meshy es activador_agua_meshy_2026-12-07).
var DIR: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "res://docs/capturas/activador_agua_2026-12-07"
const ZOOM: float = 0.8
const MINI: Vector2i = Vector2i(800, 450)

var _z: Puzle3D = null
var _fotos: Array = []
var _centro: Vector3 = Vector3.INF


func _escenario() -> void:
	kit_de_pruebas = true
	# 7/12: segundo argumento = bioma (`-- res://docs/capturas/<carpeta> bosque`): el mismo nivel con las piezas de ese bioma
	if OS.get_cmdline_user_args().size() > 1:
		estilo_forzado = OS.get_cmdline_user_args()[1]
	root.get_window().size = Vector2i(1600, 900)
	await cargar(NIVEL, true)
	if maqueta == null:
		return
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("el nivel trae Puzle3D sin avisos", _z != null and _z.avisos.is_empty(), str(_z.avisos) if _z != null else "")
	if _z == null:
		return
	lanzador.tinta = null
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.95, 0.85)
	luz.light_energy = 1.4
	luz.omni_range = 14.0
	luz.light_specular = 0.0
	maqueta.add_child(luz)
	set_meta("luz", luz)
	await _sala(1, "Brasero y pila", [["agua", "pila", "agua: corre por el surco", 0.35],["agua_espera", "", "agua: el flotador arriba, su cerrojo abierto, la reja cerrada"], ["fuego", "br", "y fuego: los dos cerrojos abiertos, la reja se abre"]])
	await _sala(2, "Todo con agua", [["agua", "brasa", "apagar el brasero: corre agua hasta su cerrojo"]])
	await _sala(4, "Pila y placa", [["agua", "pila", "agua: la columna se llena (la placa sin pisar)"], ["espera3", "", "3 s después: el flotador baja mientras gotea"]])
	_hoja()


func _sala(n: int, titulo: String, pasos: Array) -> void:
	var rj: Puzle3D.Pieza = _z.pieza("cats%d_rj" % n)
	if rj == null:
		_ok("sala %d: tiene reja" % n, false)
		return
	var origen: Vector2i = rj.celda - Vector2i(1, 0)
	var desde: Vector2i = origen + Vector2i(1, 2)
	colocar_jugador(desde + Vector2i(0, 1))
	jugador.rotation.y = PI
	await avanzar_s(4.0)                   # que se vaya el rótulo de la sala
	_ocultar_atajos()
	_centro = Terreno3D.centro_de(origen + Vector2i(1, 1)) + Vector3(0.0, 0.0, -1.2)
	await _foto("%d · %s: reposo" % [n, titulo])
	for p in pasos:
		var que: String = p[0]
		if que == "agua" or que == "fuego":
			var pieza: Puzle3D.Pieza = _z.pieza("cats%d_%s" % [n, String(p[1])])
			var salio: bool = lanzar_a_celda(que, ["flecha"], pieza.celda, desde)
			_ok("sala %d: sale la flecha de %s" % [n, que], salio)
			await avanzar_s(float(p[3]) if p.size() > 3 else 1.6)
		elif que == "agua_espera":
			await avanzar_s(0.8)
		elif que == "espera3":
			await avanzar_s(3.0)
		await _foto("%d · %s" % [n, String(p[2])])
	var abierta: bool = bool(_z.call("_cumple", "cats%d_rj" % n, "abierta"))
	print("sala %d: reja abierta al final = %s" % [n, abierta])


## El panel de Alt + número tapa media sala en la foto.
func _ocultar_atajos() -> void:
	for n in root.find_children("*", "PanelContainer", true, false):
		if String(n.get_path()).contains("Atajos"):
			(n as CanvasItem).visible = false


func _foto(rotulo: String) -> void:
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var amplia := Camera3D.new()
	amplia.projection = cj.projection
	amplia.size = cj.size * ZOOM
	amplia.fov = cj.fov * ZOOM
	amplia.near = cj.near
	amplia.far = cj.far
	maqueta.add_child(amplia)
	amplia.global_transform = cj.global_transform
	if _centro.is_finite():
		(get_meta("luz") as OmniLight3D).global_position = _centro + Vector3(0.0, 5.0, 1.5)
		amplia.global_position += Vector3(_centro.x - jugador.global_position.x, 0.0, _centro.z - jugador.global_position.z)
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
