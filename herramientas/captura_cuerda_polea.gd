extends "res://herramientas/escenario_base.gd"
## CAPTURA de la cuerda con poleas (7/12/2026; `objetos/cuerda_polea_3d.gd`) en la sala «Pila y placa» de PruebaPtActivadorAgua, de cerca y con
## la cámara del juego: en reposo (floja), pisando la placa (se tensa desde la placa), tensa con el cerrojo abierto y soltándose. NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_cuerda_polea.gd [-- res://docs/capturas/<carpeta> [<bioma>]]

const NIVEL: String = "res://escenas/PruebaPtActivadorAgua.tscn"
var DIR: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "res://docs/capturas/cuerda_polea_ruinas_2026-12-07"
const ZOOM: float = 0.42
const MINI: Vector2i = Vector2i(800, 450)

var _z: Puzle3D = null
var _fotos: Array = []
var _centro: Vector3 = Vector3.INF


func _escenario() -> void:
	kit_de_pruebas = true
	if OS.get_cmdline_user_args().size() > 1:
		estilo_forzado = OS.get_cmdline_user_args()[1]
	root.get_window().size = Vector2i(1600, 900)
	await cargar(NIVEL, true)
	if maqueta == null:
		return
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	if _z == null:
		_ok("el nivel trae Puzle3D", false)
		return
	lanzador.tinta = null
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.95, 0.85)
	luz.light_energy = 1.2
	luz.omni_range = 10.0
	luz.light_specular = 0.0
	maqueta.add_child(luz)
	set_meta("luz", luz)
	var con: Object = null
	for c in maqueta.find_children("*", "Node3D", true, false):
		if c is ConexionesPuzle3D.Conexion and String(c.fuente_id) == "cats4_placa":
			con = c
	_ok("la sala 4 tiene la conexión de la placa", con != null)
	if con == null:
		return
	_ok("la conexión de la placa es una cuerda con poleas", con.get("_cuerda") != null)
	var placa: Node = _z.nodo("cats4_placa")
	var rj: Puzle3D.Pieza = _z.pieza("cats4_rj")
	var origen: Vector2i = rj.celda - Vector2i(1, 0)
	colocar_jugador(origen + Vector2i(-2, 3))
	jugador.rotation.y = PI
	await avanzar_s(4.0)
	for n in root.find_children("*", "PanelContainer", true, false):
		if String(n.get_path()).contains("Atajos"):
			(n as CanvasItem).visible = false
	var pts: Array = con.puntos
	var suma := Vector3.ZERO
	for p in pts:
		suma += p
	_centro = suma / float(pts.size()) + Vector3(0.0, 0.0, 0.3)
	await _foto("reposo: la cuerda floja culebrea en el surco")
	placa.set("activo", true)
	placa.set_process(false)
	await avanzar_s(0.45)
	await _foto("pisando la placa: se tensa desde la placa")
	await avanzar_s(2.0)
	_ok("la cuerda tira y el cerrojo se abre", bool(con.cerrojo_abierto))
	await _foto("tensa: corre hacia la placa, las poleas giran, el cerrojo abierto")
	placa.set("activo", false)
	await avanzar_s(0.45)
	await _foto("al soltar: vuelve la holgura desde la placa")
	await avanzar_s(2.5)
	await _foto("suelta del todo")
	_hoja()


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
		(get_meta("luz") as OmniLight3D).global_position = _centro + Vector3(0.0, 4.0, 1.5)
		# La cámara mira al centro de la cuerda con la misma orientación y distancia que la del juego (en bosque y cueva la
		# cámara del juego no va centrada en la jugadora y el desplazamiento sacaba la cuerda del encuadre).
		var dist: float = cj.global_position.distance_to(jugador.global_position)
		amplia.global_position = _centro + cj.global_basis.z * dist
		_despejar(amplia.global_position)
	amplia.current = true
	await avanzar(4)
	var img: Image = root.get_viewport().get_texture().get_image()
	amplia.queue_free()
	cj.current = true
	var n: int = _fotos.size() + 1
	img.save_png(ProjectSettings.globalize_path("%s/%02d.png" % [DIR, n]))
	_fotos.append([img, rotulo])
	print("foto %02d: %s" % [n, rotulo])


## Oculta lo que tapa la cuerda desde la cámara (copas de árbol, rocas altas): mallas que no son del puzle, que cortan
## la línea cámara-cuerda y que suben más de 0.8 por encima de la cuerda. Solo para la foto.
func _despejar(desde: Vector3) -> void:
	for g in maqueta.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if not gi.visible or _z.is_ancestor_of(gi):
			continue
		var del_puzle := false
		var a: Node = gi.get_parent()
		while a != null and a != maqueta:
			if a is ConexionesPuzle3D.Conexion or a is ConexionesPuzle3D:
				del_puzle = true
				break
			a = a.get_parent()
		if del_puzle:
			continue
		var caja: AABB = gi.global_transform * gi.get_aabb()
		if caja.end.y < _centro.y + 0.8:
			continue
		if caja.grow(0.3).intersects_segment(desde, _centro):
			gi.visible = false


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
