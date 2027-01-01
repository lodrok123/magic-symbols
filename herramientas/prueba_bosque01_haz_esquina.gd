extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · LAS ANTORCHAS DE LA ESQUINA, sala opcional del Bosque 01 (Pablo: «no la quites, ponla como una sala opcional en bosque añadiendo esa filosofía»).
##   0 · está con sus piezas, se entra andando desde «El paso al segundo bosque» y la antorcha de los dos rebotes sigue en su sitio;
##   29/12/2026: rehecha para el haz de 2 casillas (Pablo: «Monta las dos»): dos antorchas en un nicho, en vez de tres en escalera.
##   1 · fuego + haz + rebote enciende las dos desde la ventana y desde la casilla de detrás, también haz + pulso y flecha + pulso, y aparece el cofre; el haz recto, o una flecha con rebote, no;
##   2 · la nota se lee con E y dice que el rebote es del glifo, no de la flecha.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bosque01_haz_esquina.gd [-- letras] [-- tronco | esquina]        Acaba con «FALLOS: n».
## Carga el nivel HORNEADO, que es el que se juega (hasta el 29/12 cargaba las letras y no vio que al horneado le faltaban las antorchas). `-- letras`: el plano del .txt.
##   3 · «Las cuatro antorchas del tronco»: un haz a cada lado desde el hueco abre el cofre; uno solo, no.

const VENTANA: Vector2i = Vector2i(32, 12)
const SOLUCIONES: Array = [[VENTANA, Vector2i(37, 14)], [VENTANA, Vector2i(37, 10)], [Vector2i(31, 12), Vector2i(38, 14)]]
const ENTRADA: Vector2i = Vector2i(30, 10)

var _pz: Node = null


func _escenario() -> void:
	await cargar("res://escenas/Bosque01C.tscn", not OS.get_cmdline_user_args().has("letras"))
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
	for id in ["cats22_ba", "cats22_bb", "cats22_nota", "cats22_cofre", "cats12_br", "cats12_cofre"]:
		_ok("0 está %s" % id, _pz.call("nodo", id) != null)
	_ok("0 se llega andando desde el paso al segundo bosque", _camino(Vector2i(31, 7), Vector2i(31, 12)))
	if preload("res://presentacion/paredes_stylescape.gd").disponible():
		_ok("0 y no se cruza a pie a donde están las antorchas", not _camino(Vector2i(31, 12), Vector2i(35, 12)))
	else:
		_aviso("0 sin el pack Stylescape no hay muretes y no se comprueba que cierren el paso a las antorchas")
	_ok("0 la entrada es el único acceso", _vecinas_libres() == [Vector2i(30, 9), Vector2i(30, 11)], str(_vecinas_libres()))
	Repertoire.max_glifos = 0
	for g in ["linea_x", "flecha", "rebote", "raido"]:
		Repertoire.unlock_sigil(g)
	Repertoire.max_sigils_per_page = 3
	if OS.get_cmdline_user_args().has("tronco"):      ## solo esa mitad, para lanzar las dos a la vez
		await _tronco()
		return
	_ok("1 el cofre empieza oculto", bool(_pz.call("nodo", "cats22_cofre").get("es_oculto")))
	await _tiro("1 haz recto", ["linea_x", "linea_x"], [VENTANA, Vector2i(35, 12)], false)
	await _tiro("1 flecha con rebote", ["flecha", "rebote"], SOLUCIONES[0], false)
	for s in SOLUCIONES:
		await _tiro("1 haz + rebote", ["linea_x", "rebote"], s, true)
	await _tiro("1 haz + pulso", ["linea_x", "raido"], [VENTANA, Vector2i(34, 12)], true)
	await _tiro("1 flecha + pulso", ["flecha", "raido"], [Vector2i(30, 12), Vector2i(34, 12)], true)
	_ok("1 aparece el cofre", bool(_pz.call("nodo", "cats22_cofre").get("es_cerrado")))
	var nota: Habla3D = _pz.call("nodo", "cats22_nota") as Habla3D
	colocar_jugador(Vector2i(31, 13))
	await avanzar_s(0.3)
	_ok("2 la nota dice que lo sabe el glifo", nota != null and nota.dice.contains("glifo") and nota.dice.contains("haz"), nota.dice if nota != null else "")
	if not OS.get_cmdline_user_args().has("esquina"):
		await _tronco()


## Las cuatro antorchas: (33,62) y (32,62) a un lado del hueco (31,62), (30,62) y (29,62) al otro. La recarga del haz es de 2 s.
func _tronco() -> void:
	var luces: Node = _pz.call("nodo", "cats3_luces")
	var cofre: Node = _pz.call("nodo", "cats3_cofre")
	_ok("3 están las cuatro antorchas, el tótem y el cofre", luces != null and cofre != null and range(1, 5).all(func(i: int) -> bool: return _pz.call("nodo", "cats3_bt%d" % i) != null))
	if luces == null or cofre == null:
		return
	var hueco := Vector2i(31, 62)
	lanzador.tinta.actual = lanzador.tinta.maxima
	lanzar_a_celda("fuego", ["linea_x"], Vector2i(33, 62), hueco)
	await avanzar_s(4.0)
	_ok("3 un solo haz no abre el cofre", not bool(luces.get("completo")) and bool(cofre.get("es_oculto")), "tótem completo %s" % str(luces.get("completo")))
	lanzar_a_celda("fuego", ["linea_x"], Vector2i(33, 62), hueco)
	await avanzar_s(2.2)
	lanzar_a_celda("fuego", ["linea_x"], Vector2i(29, 62), hueco)
	await avanzar_s(1.0)
	_ok("3 un haz a cada lado, con la recarga de por medio, saca el cofre", bool(cofre.get("es_cerrado")))


func _tiro(nombre: String, receta: Array, s: Array, debe: bool) -> void:
	for id in ["cats22_ba", "cats22_bb"]:
		_pz.call("nodo", id).call("apagar_llama")
	await avanzar_s(0.3)
	lanzador.tinta.actual = lanzador.tinta.maxima
	var salio: bool = lanzar_a_celda("fuego", receta, s[1], s[0])
	var t0: float = reloj.t
	var todas: bool = false
	while reloj.t - t0 < 3.0 and not todas:
		await process_frame
		todas = bool(_pz.call("nodo", "cats22_luces").get("completo"))
	_ok("%s desde %s hacia %s %s las dos" % [nombre, s[0], s[1], "enciende" if debe else "no enciende"], salio and todas == debe, "%.1f s" % (reloj.t - t0))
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
