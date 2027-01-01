extends "res://herramientas/base_nivel_andado.gd"
## 19/12/2026 · EL PROTOTIPO DEL BOSQUE 02 (lote bosque02_prototipo, nivel Bosque02Prototipo01), con la escena de verdad y sin ventana:
##   1 · carga, Puzle3D / Zonas3D no dan avisos, cada `; pieza` existe y hay un enemigo por cada W/A (lo de `base_nivel_andado`);
##   2 · se entra con el kit bosque02: fuego, flecha, haz, muro y rebote, 3 huecos por página; sin buscar;
##   3 · los jabalíes del bosque llevan barda de madera;
##   4 · con las piezas resueltas se llega a cada claro, al cofre de buscar y a la salida a Monte Sumicio;
##   5 · el cofre del apostadero da BUSCAR; la nota del apostadero abre el portón de leño.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bosque02_prototipo.gd
## Acaba con «FALLOS: n».

const NIVEL: String = "Bosque02Prototipo01"


func _escenario() -> void:
	# 27/12/2026: mapa retocado a mano (8280c0059, `brocal=si` en `cats5_foso`), como Bosque01Prototipo01: no se compara con el generador.
	mapa_a_mano = "retocado a mano (brocal en cats5_foso, 26/12): no se regenera"
	avisos_permitidos = ["en el camino principal que lo pidan", "en el camino principal ninguna sala que lo ENSEÑE", "la cámara tendrá que acercarse", "no se pisan a pie", "pide buscar, que aquí aún no se tiene"]      # el farol de la ventana se puede atinar sin buscar; el farol que no para cuelga de la caza, después del apostadero, pero el generador no cuenta el glifo de un ramal
	Partida.carpeta = CARPETA
	Flags.nuevo()
	Estado.nuevo()
	await _cargar_nivel(NIVEL)
	if maqueta == null or jugador == null:
		return
	_comprobar_estatico()
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("1 hay Puzle3D", pz != null)
	if pz == null:
		return
	# 2 · el kit
	_ok("2 el nivel usa el kit bosque02", Lanzador3D.progresion_de(maqueta) == "bosque02", Lanzador3D.progresion_de(maqueta))
	var todo: bool = true
	for g in ["flecha", "haz", "muro", "rebote"]:
		todo = todo and Repertoire.sigil_active(g)
	_ok("2 se entra con fuego, flecha, haz, muro y rebote", Repertoire.element_active("fuego") and todo, "%s %s" % [str(Repertoire.active_elements()), str(Repertoire.active_sigils())])
	_ok("2 sin buscar al entrar", not Repertoire.sigil_active("buscar"))
	_ok("2 tres huecos por página", Repertoire.max_sigils_per_page == 3, str(Repertoire.max_sigils_per_page))
	# 3 · los jabalíes
	var bardas: Array = []
	for n in get_nodes_in_group("enemigos") + _todos(maqueta):
		if n is Verraco3D and not bardas.has(n):
			bardas.append(n)
	var nombres: Array = bardas.map(func(v): return String(v.barda))
	_ok("3 hay dos jabalíes y los dos son de madera", nombres.size() == 2 and not nombres.has("piedra"), str(nombres))
	# 4 · el recorrido
	var inicio: Vector2i = celda_jugador()
	var abierto: Dictionary = _bfs(inicio, true)
	var buscar: Vector2i = _celda_pieza("cofre", "glifo=buscar")
	_ok("4 está el cofre de buscar y se llega a él", buscar.x >= 0 and _junto(abierto, buscar), str(buscar))
	var sin_llegar: Array = []
	for z in _m["lineas"]:
		var t: PackedStringArray = String(z).substr(1).strip_edges().split(" ", false)
		if t.size() >= 2 and t[0] == "zona" and String(z).contains("nombre="):
			var r: PackedStringArray = t[1].split("..")
			var a: PackedStringArray = r[0].split(",")
			var b: PackedStringArray = r[1].split(",")
			var hay: bool = false
			for y in range(a[1].to_int(), b[1].to_int() + 1):
				for x in range(a[0].to_int(), b[0].to_int() + 1):
					hay = hay or abierto.has(Vector2i(x, y))
			if not hay:
				sin_llegar.append(t[2] if t.size() > 2 else t[1])
	_ok("4 se llega a todos los claros", sin_llegar.is_empty(), str(sin_llegar))
	var salida: Vector2i = _celda_pieza("salida", "")
	_ok("4 y a la salida a Monte Sumicio", salida.x >= 0 and _junto(abierto, salida), str(salida))
	# 5 · buscar y la nota
	var c_bus: Node = pz.nodo(_id_pieza("cofre", "glifo=buscar"))
	if c_bus != null:
		c_bus.call("abrir")
	await _esperar_glifo("buscar")
	_ok("5 el cofre del apostadero da buscar", Repertoire.sigil_active("buscar"), str(Repertoire.active_sigils()))
	await _continuar_ceremonia()
	var porton: Node = pz.nodo(_id_pieza("puerta", "llave=global.biosbardo.nota"))
	_ok("5 está el portón de leño", porton != null)
	var antes: bool = porton != null and bool(porton.get("abierta"))
	_ok("5 sin la nota el portón está cerrado", not antes)
	# 6 · los guardias y la nota del nido (19/12, Pablo: «generar los guardias con la conversación… en un nido el papel para leerlo»)
	var g_a: Habla3D = pz.nodo(_id_pieza("pnj", "guardia_a")) as Habla3D
	var g_b: Habla3D = pz.nodo(_id_pieza("pnj", "guardia_b")) as Habla3D
	var nota: Habla3D = pz.nodo(_id_pieza("nota", "nido=si")) as Habla3D
	_ok("6 están los dos guardias del portón y la nota del nido", g_a != null and g_b != null and nota != null)
	if g_a == null or nota == null or porton == null:
		_borrar_carpeta()
		return
	var dicho: Array = []
	for i in range(3):
		dicho.append(g_a.usar())
	print("      guardia: ", dicho)
	_ok("6 el guardia pide las notas del biosbardo y dice dónde están (en tres cajas)", String(dicho[0]).contains("notas del biosbardo") and String(dicho[1]).contains("nido"), str(dicho))
	colocar_jugador(Terreno3D.celda_de(porton.global_position) + Vector2i(0, 1))
	await avanzar_s(0.3)
	_ok("6 sin la nota, E en el portón no lo abre", not bool(porton.call("intentar", true)) and not bool(porton.get("abierta")))
	nota.usar()
	nota.usar()
	_ok("6 leer la nota del nido pone la flag de la nota", Flags.i().tiene("global.biosbardo.nota") and nota.veces == 1)
	var luego: String = g_a.usar()
	_ok("6 con la nota el guardia dice otra cosa", luego.contains("existía el biosbardo"), luego)
	porton.call("intentar", true)
	await avanzar_s(1.5)
	_ok("6 con la nota, E en el portón lo abre", bool(porton.get("abierta")))
	_borrar_carpeta()


func _todos(n: Node) -> Array:
	var r: Array = [n]
	for h in n.get_children():
		r.append_array(_todos(h))
	return r


func _junto(b: Dictionary, c: Vector2i) -> bool:
	for d in [Vector2i.ZERO, Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		if b.has(c + d):
			return true
	return false


func _linea_pieza(tipo: String, con: String) -> PackedStringArray:
	for l in _m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] == tipo and (con == "" or String(l).contains(con)):
			return t
	return PackedStringArray()


func _celda_pieza(tipo: String, con: String) -> Vector2i:
	var t: PackedStringArray = _linea_pieza(tipo, con)
	return Vector2i(t[3].to_int(), t[4].to_int()) if t.size() >= 5 else Vector2i(-1, -1)


func _id_pieza(tipo: String, con: String) -> String:
	var t: PackedStringArray = _linea_pieza(tipo, con)
	return t[1] if t.size() >= 5 else ""


func _esperar_glifo(g: String) -> void:
	for i in range(30):
		if Repertoire.sigil_active(g):
			return
		await avanzar_s(0.5)


func _continuar_ceremonia() -> void:
	for i in range(30):
		var c: Node = get_first_node_in_group("ceremonia_cofre_activa")
		if c == null:
			return
		c.call("continuar")
		await avanzar_s(0.5)
