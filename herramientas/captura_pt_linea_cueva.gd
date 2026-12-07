extends "res://herramientas/escenario_base.gd"
## CAPTURA de los dos puzles de línea del MAPA CONCEPTUAL DEMO (7/12/2026) en su nivel de playtest `PtLineaCueva`: «La fila que se apaga»
## (`haz_fila_braseros`) y «Las raíces que rebrotan» (`muro_fuego_raices`). Por cada puzle: antes, durante y después de lanzar la solución DE VERDAD
## (fuego + ᛁ horizontal ×3 a lo largo de las antorchas; fuego + ᛁ vertical ×3 pegada a las raíces), con la cámara del juego algo más abierta y una luz
## que sigue a la jugadora (solo para la foto: la cueva es oscura a propósito). Afirma lo que se ve: las cuatro antorchas encendidas a la vez y el tótem
## completo; las tres raíces consumidas.
##   godot --path . --script res://herramientas/captura_pt_linea_cueva.gd
## Salida: docs/capturas/linea_cueva_2026-12-07/ (una PNG por foto y la hoja `hoja.jpg`).

const NIVEL: String = "res://escenas/PruebaPtLineaCueva.tscn"
const DIR: String = "res://docs/capturas/linea_cueva_2026-12-07"
const ZOOM: float = 1.25
const MINI: Vector2i = Vector2i(800, 450)

var _z: Puzle3D = null
var _fotos: Array = []          ## [Image, rótulo]
var _centro: Vector3 = Vector3.INF   ## lo que se encuadra (el centro del puzle)


func _escenario() -> void:
	kit_de_pruebas = true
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
	luz.light_energy = 1.6
	luz.omni_range = 30.0
	luz.light_specular = 0.0
	maqueta.add_child(luz)
	set_meta("luz", luz)
	await _fila()
	await _raices()
	_hoja()


## Las piezas de un tipo cuyo `p` tiene esa clave.
func _piezas(tipo: String, clave: String) -> Array:
	var r: Array = []
	for pz in _z.piezas():
		if pz.tipo == tipo and pz.p.has(clave):
			r.append(pz)
	return r


func _pisa(c: Vector2i) -> bool:
	return Terreno3D.pisable(c, 0, false, 0, false)


func _fila() -> void:
	var br: Array = _piezas("brasero", "dura")
	_ok("fila: hay 4 antorchas con `dura`", br.size() == 4, str(br.size()))
	if br.size() != 4:
		return
	br.sort_custom(func(a, b) -> bool: return a.celda.x < b.celda.x if a.celda.y == b.celda.y else a.celda.y < b.celda.y)
	var a: Vector2i = br[0].celda
	var b: Vector2i = br[3].celda
	var paso: Vector2i = Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var desde: Vector2i = a - paso * 2
	var blanco: Vector2i = b + paso
	if not _pisa(desde):
		desde = b + paso * 2
		blanco = a - paso
	await _poner(desde, Vector2i((Vector2(a + b) * 0.5).round()))
	_centro = ((br[1].nodo as Node3D).global_position + (br[2].nodo as Node3D).global_position) * 0.5 + Vector3(-2.5, 0.0, -3.0)
	await _foto("1 · La fila que se apaga: antes (antorchas apagadas)")
	var salio: bool = lanzar_a_celda("fuego", ["linea_x", "linea_x", "linea_x"], blanco, desde)
	_ok("fila: sale el haz de fuego (3 rayas) desde %s" % str(desde), salio)
	await avanzar_s(0.35)
	await _foto("1 · durante: un haz a lo largo de la pared")
	await avanzar_s(1.0)
	var todas: bool = br.all(func(p) -> bool: return bool((p.nodo as Reactivo3D).is_lit))
	_ok("fila: las cuatro antorchas arden a la vez", todas)
	var ct: Node = _z.nodo(_contador_id())
	_ok("fila: el tótem cuenta las cuatro (todos)", ct != null and bool(ct.get("completo")))
	await _foto("1 · después: las cuatro arden y el tótem se completa")
	await avanzar_s(3.0)
	_ok("fila: a los 3 s se han apagado solas", br.all(func(p) -> bool: return not bool((p.nodo as Reactivo3D).is_lit)))


func _contador_id() -> String:
	for pz in _z.piezas():
		if pz.tipo == "contador":
			return pz.id
	return ""


func _raices() -> void:
	var rs: Array = _piezas("seto", "rebrota")
	_ok("raíces: hay 3 raíces con `rebrota`", rs.size() == 3, str(rs.size()))
	if rs.size() != 3:
		return
	rs.sort_custom(func(a, b) -> bool: return a.celda.x < b.celda.x)
	var centro: Vector2i = rs[1].celda
	var desde: Vector2i = centro + Vector2i(0, 1)
	if not _pisa(desde):
		desde = centro - Vector2i(0, 1)
	await _poner(desde, centro)
	_centro = (rs[1].nodo as Node3D).global_position + Vector3(0.0, 0.0, 1.0)
	await _foto("2 · Las raíces que rebrotan: antes (cierran la salida)")
	# Primero, lo que pasa con una flecha suelta: la raíz arde sola y rebrota.
	lanzar_a_celda("fuego", ["flecha"], rs[0].celda, desde)
	await avanzar_s(1.2)
	await _foto("2 · con una flecha: arde una sola…")
	await avanzar_s(3.4)
	_ok("raíces: con una flecha la raíz REBROTA (sigue en pie y sana)", is_instance_valid(rs[0].nodo) and not bool((rs[0].nodo as Reactivo3D).is_lit))
	await _foto("2 · …y rebrota (no pasa la llama a las otras)")
	var salio: bool = lanzar_a_celda("fuego", ["linea_z", "linea_z", "linea_z"], centro, desde)
	_ok("raíces: sale el muro de fuego (3 rayas) desde %s" % str(desde), salio)
	await avanzar_s(0.6)
	await _foto("2 · muro de fuego: prenden las tres a la vez")
	await avanzar_s(4.5)
	_ok("raíces: con el muro caen las tres", rs.all(func(p) -> bool: return _z._cumple(p.id, "consumido")))
	await avanzar_s(6.0)
	await _foto("2 · después: la salida queda libre")
	var llega: bool = await mover_hacia(centro + Vector2i(0, -1), 8.0)
	_ok("raíces: la jugadora cruza andando la boca que cerraban", llega, "acaba en %s" % str(celda_jugador()))


## La jugadora en `c`, mirando hacia `mira`; la cámara del juego algo más abierta.
func _poner(c: Vector2i, mira: Vector2i) -> void:
	colocar_jugador(c)
	var d := Vector3(float(mira.x - c.x), 0.0, float(mira.y - c.y))
	if d.length() > 0.01 and jugador.has_method("set_rotation"):
		jugador.rotation.y = atan2(d.x, d.z)
	await avanzar(70)
	(get_meta("luz") as OmniLight3D).global_position = jugador.global_position + Vector3(0.0, 6.0, 2.0)


func _foto(rotulo: String) -> void:
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var amplia := Camera3D.new()
	amplia.projection = cj.projection
	amplia.size = cj.size * ZOOM
	amplia.fov = cj.fov
	amplia.near = cj.near
	amplia.far = cj.far
	maqueta.add_child(amplia)
	amplia.global_transform = cj.global_transform
	if _centro.is_finite():
		(get_meta("luz") as OmniLight3D).global_position = _centro + Vector3(0.0, 6.0, 1.0)
		# la misma cámara del juego, corrida para que el puzle (no la jugadora) quede en el centro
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
	for i in range(_fotos.size()):
		print("  %02d %s" % [i + 1, _fotos[i][1]])
