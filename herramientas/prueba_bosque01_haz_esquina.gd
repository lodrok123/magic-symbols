extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · LAS TRES ANTORCHAS DE LA ESQUINA, sala opcional del Bosque 01 (Pablo: «no la quites, ponla como una sala opcional en bosque añadiendo esa filosofía»).
##   0 · está con sus piezas, se entra andando desde «El paso al segundo bosque» y la antorcha de los dos rebotes sigue en su sitio;
##   1 · fuego + haz + rebote enciende las tres desde cuatro casillas y aparece el cofre; sin rebote, o con una flecha con rebote, no;
##   2 · la nota se lee con E y dice que el rebote es del glifo, no de la flecha.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bosque01_haz_esquina.gd        Acaba con «FALLOS: n».

const SOLUCIONES: Array = [[Vector2i(31, 12), Vector2i(35, 9)], [Vector2i(32, 12), Vector2i(34, 10)], [Vector2i(32, 11), Vector2i(37, 7)], [Vector2i(31, 13), Vector2i(34, 10)]]
const ENTRADA: Vector2i = Vector2i(30, 10)

var _pz: Node = null


func _escenario() -> void:
	await cargar("res://escenas/Bosque01C.tscn")
	if maqueta == null or jugador == null:
		return
	for e in get_nodes_in_group("combate3d"):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for pz in maqueta.find_children("*", "Puzle3D", true, false):
		if pz.call("nodo", "cats22_luces") != null:
			_pz = pz
	_ok("0 está la sala", _pz != null)
	if _pz == null:
		return
	for id in ["cats22_ba", "cats22_bb", "cats22_bc", "cats22_nota", "cats22_cofre", "cats12_br", "cats12_cofre"]:
		_ok("0 está %s" % id, _pz.call("nodo", id) != null)
	_ok("0 se llega andando desde el paso al segundo bosque", _camino(Vector2i(31, 7), Vector2i(31, 12)))
	if preload("res://presentacion/paredes_stylescape.gd").disponible():
		_ok("0 y no se cruza a pie a donde están las antorchas", not _camino(Vector2i(31, 12), Vector2i(35, 13)))
	else:
		_aviso("0 sin el pack Stylescape no hay muretes y no se comprueba que cierren el paso a las antorchas")
	_ok("0 la entrada es el único acceso", _vecinas_libres() == [Vector2i(30, 9), Vector2i(30, 11)], str(_vecinas_libres()))
	Repertoire.max_glifos = 0
	for g in ["linea_x", "flecha", "rebote"]:
		Repertoire.unlock_sigil(g)
	Repertoire.max_sigils_per_page = 3
	await _tiro("1 haz sin rebote", ["linea_x", "linea_x"], SOLUCIONES[0], false)
	await _tiro("1 flecha con rebote", ["flecha", "rebote"], SOLUCIONES[0], false)
	for s in SOLUCIONES:
		await _tiro("1 haz + rebote", ["linea_x", "rebote"], s, true)
	_ok("1 aparece el cofre", bool((_pz.call("nodo", "cats22_cofre") as Node3D).is_visible_in_tree()))
	var nota: Habla3D = _pz.call("nodo", "cats22_nota") as Habla3D
	colocar_jugador(Vector2i(31, 13))
	await avanzar_s(0.3)
	_ok("2 la nota dice que lo sabe el glifo", nota != null and nota.dice.contains("glifo") and nota.dice.contains("haz"), nota.dice if nota != null else "")


func _tiro(nombre: String, receta: Array, s: Array, debe: bool) -> void:
	for id in ["cats22_ba", "cats22_bb", "cats22_bc"]:
		_pz.call("nodo", id).call("apagar_llama")
	await avanzar_s(0.3)
	lanzador.tinta.actual = lanzador.tinta.maxima
	var salio: bool = lanzar_a_celda("fuego", receta, s[1], s[0])
	var t0: float = reloj.t
	var todas: bool = false
	while reloj.t - t0 < 3.0 and not todas:
		await process_frame
		todas = bool(_pz.call("nodo", "cats22_luces").get("completo"))
	_ok("%s desde %s hacia %s %s las tres" % [nombre, s[0], s[1], "enciende" if debe else "no enciende"], salio and todas == debe, "%.1f s" % (reloj.t - t0))
	await avanzar_s(1.2)


func _libre(c: Vector2i) -> bool:
	return not Terreno3D.bloqueada(c)


func _camino(a: Vector2i, b: Vector2i) -> bool:
	var vistas: Dictionary = {a: true}
	var cola: Array = [a]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		if c == b:
			return true
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			if not vistas.has(c + d) and _libre(c + d) and vistas.size() < 4000:
				vistas[c + d] = true
				cola.append(c + d)
	return false


func _vecinas_libres() -> Array:
	var r: Array = []
	for d in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		if _libre(ENTRADA + d):
			r.append(ENTRADA + d)
	return r
