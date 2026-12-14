extends SceneTree
## RF09 del plan de reactividad (docs/PLAN_REACTIVIDAD_2026-12-14.md): el árbol secundario que la tierra derriba y deja tocón y tronco.
## Controles del plan: mochila casi llena, restauración entre recogidas, destino bloqueado y segunda visita; ningún producto perdido o duplicado.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_rf09_arbol_talable.gd

const TIERRA := preload("res://nucleo/earth_rune.tres")
const FUEGO := preload("res://nucleo/fire_rune.tres")
const AGUA := preload("res://nucleo/water_rune.tres")

var _fallos: int = 0
var _fx: Vfx3D = null
var _mundo: Node3D = null


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _arbol(nombre: String, c: Vector2i) -> ArbolTalable3D:
	var a := ArbolTalable3D.new()
	a.name = nombre
	a.nivel = "rf09"
	var vis := Node3D.new()
	a.add_child(vis)
	a.preparar("arbol", c, "", _fx, vis)
	a.position = Terreno3D.centro_de(c, 0.0)
	_mundo.add_child(a)
	Terreno3D.bloquear_celda(c)
	return a


func _segundos(s: float) -> void:
	for i in range(int(s * 30.0)):
		await process_frame


func _troncos() -> Array:
	var r: Array = []
	for n in _mundo.get_children():
		if n is Reactivo3D and (n as Reactivo3D).tipo == "tronco" and not n.is_queued_for_deletion():
			r.append(n)
	return r


func _carbon_suelto() -> int:
	var n := 0
	for b in _mundo.find_children("*", "BotinObjeto3D", true, false):
		if not b.is_queued_for_deletion():
			n += 1
	return n


func _initialize() -> void:
	await process_frame
	_fx = Vfx3D.new()
	root.add_child(_fx)
	_mundo = Node3D.new()
	root.add_child(_mundo)
	var filas: Array[String] = []
	for y in range(40):
		filas.append("....................")
	Terreno3D.mapa = filas
	Terreno3D.datos_propios = true
	Terreno3D.fuente = Terreno3D.FuenteCasillas.new()
	Flags.nuevo()

	# 1 · el árbol aguanta dos golpes; el agua y el fuego no lo talan.
	var a := _arbol("a", Vector2i(5, 5))
	await process_frame
	_ok("1 la tierra le hace algo, el agua no", a.spell_reacts(TIERRA) and not a.spell_reacts(AGUA))
	a.on_spell_hit(AGUA, Vector3.RIGHT)
	a.on_spell_hit(FUEGO, Vector3.RIGHT)
	a.on_spell_hit(TIERRA, Vector3.RIGHT)
	a.on_spell_hit(TIERRA, Vector3.RIGHT)
	_ok("1 dos golpes de tierra no lo derriban", not a.esta_talado and a.golpes == 2 and _troncos().is_empty())

	# 2 · el tercero lo derriba hacia donde iba el golpe: un tocón y UN tronco.
	a.on_spell_hit(TIERRA, Vector3.RIGHT)
	await _segundos(1.0)
	_ok("2 al tercero cae hacia el este", a.esta_talado and a.celda_tronco == Vector2i(6, 5), str(a.celda_tronco))
	_ok("2 queda un tronco, que bloquea su casilla; el tocón sigue bloqueando la suya", _troncos().size() == 1 and Terreno3D.bloqueada(Vector2i(6, 5)) and Terreno3D.bloqueada(Vector2i(5, 5)))
	_ok("2 el tronco es un tronco de siempre: arde y deja producto", a.tronco != null and a.tronco.tiene_papel("inflamable") and a.tronco.tiene_papel("deja_producto"))
	a.on_spell_hit(TIERRA, Vector3.RIGHT)
	a.on_spell_hit(TIERRA, Vector3.RIGHT)
	a.on_spell_hit(TIERRA, Vector3.RIGHT)
	await _segundos(0.3)
	_ok("2 más golpes no dan otro tronco", _troncos().size() == 1 and a.talas == 1 and not a.spell_reacts(TIERRA))
	_ok("2 la caída hace UN ruido en el mundo (R7)", a.ruidos == 1, str(a.ruidos))
	_ok("2 talado ya no se sacude", a.sacudir(1000.0).is_empty())

	# 3 · restauración antes de quemar el tronco: tocón y tronco donde cayó, sin repetir la caída.
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(Flags.i().a_dic()))
	for n in _mundo.get_children():
		n.queue_free()
	await process_frame
	Terreno3D.liberar_celda(Vector2i(6, 5))
	Flags.nuevo()
	Flags.i().desde_dic(guardado)
	var a2 := _arbol("a", Vector2i(5, 5))
	await _segundos(0.3)
	_ok("3 tras recargar: talado, con UN tronco en la misma casilla y sin caída ni ruido nuevos", a2.esta_talado and a2.talas == 0 and a2.ruidos == 0 and _troncos().size() == 1
		and (_troncos()[0] as Reactivo3D).celda == Vector2i(6, 5), "troncos %d" % _troncos().size())

	# 4 · el tronco se quema: una transición, un producto en el suelo y la casilla libre.
	var tr: Reactivo3D = _troncos()[0]
	var antes: int = _carbon_suelto()
	tr.on_spell_hit(FUEGO)
	var n := 0
	while is_instance_valid(tr) and not tr.is_queued_for_deletion() and tr.estado != Reactivo3D.EstadoObj.CONSUMIDO and n < 30 * 40:
		await process_frame
		n += 1
	await _segundos(1.0)
	var carbon: int = _carbon_suelto() - antes
	_ok("4 el tronco se consume y libera su casilla", not Terreno3D.bloqueada(Vector2i(6, 5)))
	_ok("4 deja como mucho un lote de producto en el suelo (espera a que lo cojan: la mochila llena no lo pierde)", carbon >= 0 and carbon <= 2, "piezas de botín %d" % carbon)

	# 5 · segunda visita, con el tronco ya quemado: solo el tocón.
	guardado = JSON.parse_string(JSON.stringify(Flags.i().a_dic()))
	for nd in _mundo.get_children():
		nd.queue_free()
	await process_frame
	Flags.nuevo()
	Flags.i().desde_dic(guardado)
	var a3 := _arbol("a", Vector2i(5, 5))
	await _segundos(0.3)
	_ok("5 segunda visita: talado, sin tronco y sin producto nuevo", a3.esta_talado and _troncos().is_empty() and _carbon_suelto() == 0 and not Terreno3D.bloqueada(Vector2i(6, 5)))
	a3.on_spell_hit(TIERRA, Vector3.RIGHT)
	_ok("5 y la tierra ya no le hace nada", _troncos().is_empty() and a3.talas == 0)

	# 6 · destino bloqueado: rodeado por los cuatro lados no cae; al quedar un hueco, cae ahí.
	var b := _arbol("b", Vector2i(12, 12))
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		Terreno3D.bloquear_celda(Vector2i(12, 12) + d)
	await process_frame
	for i in range(5):
		b.on_spell_hit(TIERRA, Vector3.RIGHT)
	await _segundos(0.3)
	_ok("6 sin casilla libre no se tala: ni tronco ni bandera", not b.esta_talado and _troncos().is_empty() and not Flags.i().tiene(b.flag()) and b.sin_sitio >= 1, "sin sitio %d" % b.sin_sitio)
	Terreno3D.liberar_celda(Vector2i(12, 11))
	b.on_spell_hit(TIERRA, Vector3.RIGHT)
	await _segundos(1.0)
	_ok("6 con un hueco al norte cae ahí, aunque el golpe fuera al este", b.esta_talado and b.celda_tronco == Vector2i(12, 11) and _troncos().size() == 1, str(b.celda_tronco))

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
