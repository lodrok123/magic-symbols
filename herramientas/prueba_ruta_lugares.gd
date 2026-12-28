extends "res://herramientas/prueba_niveles_bosque.gd"
## 12/12/2026 · LA RUTA OBLIGADA POR LOS LUGARES ÚNICOS, JUGADA (paso 3a de la integración de salas únicas). Usa el andar y el viajar de `prueba_niveles_bosque.gd`.
##   A · Bosque 01 (BosqueProto01), la boca de los túneles: se aparece dos casillas delante del arco; pisando bajo el arco empieza el viaje de vuelta a la cueva.
##   B · Bosque 02 (BosqueProto02), el apostadero y el portón: con el portón cerrado no se llega a la salida; una flecha de fuego enciende el farol, aparece la
##       nota, cogerla pone `global.biosbardo.nota`, el portón se abre, y cruzándolo andando se viaja a Monte Sumicio.
##   C · Del apostadero se llega andando (sobre el plano del juego) hasta delante del portón.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ruta_lugares.gd
## Acaba con «FALLOS: n».


func _escenario() -> void:
	Partida.carpeta = CARPETA
	kit_de_pruebas = false                  # el kit de verdad de cada escena (proto_bosques: fuego y agua + flecha)
	Flags.nuevo()
	Estado.nuevo()
	# Cada parte en su proceso (`-- B` = el portón): tras un viaje queda viva la escena anterior y falsea lo siguiente.
	if OS.get_cmdline_user_args().has("S"):
		await _parte_salidas()
	elif OS.get_cmdline_user_args().has("B"):
		await _parte_b()
	else:
		await _parte_a()
	_borrar_carpeta()


func _parte_a() -> void:
	await _cargar_nivel("BosqueProto01")
	if maqueta == null or jugador == null:
		return
	var arco: Vector2i = _casilla("_arco", "decorado")
	_ok("A la boca de los túneles está en el Bosque 01", arco.x >= 0, str(arco))
	_ok("A se aparece dos casillas delante del arco", celda_jugador() == arco + Vector2i(0, 2), "estoy en %s" % str(celda_jugador()))
	_ok("A la salida de vuelta está bajo el arco", _casilla("a_salida_1", "salida") == arco)
	await _cruzar_salida("a_salida_1")
	_ok("A bajo el arco se vuelve a la cueva", _nivel_de(current_scene) == "Cueva_Terrafina", "estoy en «%s»" % _nivel_de(current_scene))


## `-- S BosqueProto01`: PROGRESIÓN (paso 3b). Desde la llegada y SIN resolver nada (ni puzles ni desvíos), ¿a qué salidas del nivel se llega andando? Y, de los
## lugares únicos, ¿a cuáles se llega hasta su entrada? Lo que no se alcanza así depende de un puzle: se lista para saber qué es obligatorio.
func _parte_salidas() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var nivel: String = a[a.find("S") + 1] if a.find("S") + 1 < a.size() else "BosqueProto01"
	await _cargar_nivel(nivel)
	if maqueta == null or jugador == null:
		return
	await avanzar_s(1.0)
	var b: Dictionary = _bfs(celda_jugador())
	var abierto: Dictionary = _bfs(celda_jugador(), true)
	print("      %s: desde %s se pisan %d casillas sin resolver nada (%d contando lo que abre un puzle)" % [nivel, str(celda_jugador()), b.size(), abierto.size()])
	var directas: int = 0
	for l in _m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] == "salida":
			var c := Vector2i(t[3].to_int(), t[4].to_int())
			var llega: bool = b.has(c)
			var con_puzle: bool = abierto.has(c)
			for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
				llega = llega or b.has(c + d)
				con_puzle = con_puzle or abierto.has(c + d)
			if llega:
				directas += 1
			var destino: String = ""
			for k in t:
				if k.begins_with("a="):
					destino = k
			print("      salida %s %s %s: %s" % [t[1], str(c), destino, "se llega sin resolver nada" if llega else ("solo resolviendo algo" if con_puzle else "NO SE LLEGA")])
			_ok("S %s: la salida %s se alcanza (directa o resolviendo un puzle)" % [nivel, t[1]], llega or con_puzle)
		elif t.size() >= 2 and t[0] == "zona" and String(l).contains("nombre=pz_lugar_"):
			var r: PackedStringArray = t[1].split("..")
			var p0: PackedStringArray = r[0].split(",")
			var p1: PackedStringArray = r[1].split(",")
			var dentro: bool = false
			for y in range(p0[1].to_int(), p1[1].to_int() + 1):
				for x in range(p0[0].to_int(), p1[0].to_int() + 1):
					dentro = dentro or b.has(Vector2i(x, y))
			var nombre: String = ""
			for k in t:
				if k.begins_with("nombre="):
					nombre = k.trim_prefix("nombre=pz_")
			_ok("S %s: se llega andando a %s" % [nivel, nombre], dentro)


func _parte_b() -> void:
	await _cargar_nivel("BosqueProto02")
	if maqueta == null or jugador == null:
		return
	# La escena recién cargada (tras un viaje, `current_scene` puede seguir siendo la del nivel anterior).
	var pz: Puzle3D = null
	for n in root.get_children():
		if str(n.get("nivel")) == "BosqueProto02" and n.get_node_or_null("Puzles") != null:
			maqueta = n
			pz = n.get_node("Puzles") as Puzle3D
	_ok("B la escena del Bosque 02 está montada", pz != null)
	var farol: Vector2i = _casilla("_farol", "brasero")
	var nota: Vector2i = _casilla("_nota", "cofre")
	var porton: Vector2i = _casilla("_porton", "puerta")
	var salida: Vector2i = _casilla("a_salida_2", "salida")
	_ok("B el apostadero y el portón están en el Bosque 02", farol.x >= 0 and nota.x >= 0 and porton.x >= 0, "%s %s %s" % [str(farol), str(nota), str(porton)])
	if pz == null or farol.x < 0 or porton.x < 0:
		return
	var n_porton: Node = pz.nodo(_id("_porton", "puerta"))
	var n_nota: Node = pz.nodo(_id("_nota", "cofre"))
	_ok("B el portón empieza cerrado", n_porton != null and not bool(n_porton.get("abierta")))
	_ok("B la nota no está a la vista antes de encender el farol", n_nota != null and bool(n_nota.get("es_oculto")))
	var antes: Dictionary = _bfs(celda_jugador())
	_ok("B con el portón cerrado no se llega a la salida", not antes.has(salida))
	_ok("C desde la entrada se llega andando al apostadero", antes.has(farol + Vector2i(2, 0)))
	_ok("C y hasta delante del portón", antes.has(porton + Vector2i(0, 1)))
	# El farol: flecha de fuego desde dos casillas al este.
	jugador.set("vida", 9999.0)
	jugador.tinta.actual = jugador.tinta.maxima
	var salio: bool = lanzar_a_celda("fuego", ["flecha"], farol, farol + Vector2i(1, 0))      # pegada al farol: vale con la flecha y con el toque de fuego solo
	_ok("B sale el fuego", salio)
	await avanzar_s(3.0)
	var n_farol: Node = pz.nodo(_id("_farol", "brasero"))
	_ok("B el fuego enciende el farol", n_farol != null and bool(n_farol.get("is_lit")))
	if n_farol != null and not bool(n_farol.get("is_lit")):
		for d in [Vector2i(0, 2), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
			jugador.tinta.actual = jugador.tinta.maxima
			lanzar_a_celda("fuego", ["flecha"], farol, farol + d)
			await avanzar_s(3.0)
			print("      desde %s: encendido %s" % [str(d), str(n_farol.get("is_lit"))])
			if bool(n_farol.get("is_lit")):
				break
	# El portón es una puerta con llave: sin la nota, llegar hasta él no lo abre (y avisa).
	colocar_jugador(porton + Vector2i(0, 2))
	await _empujar_hacia(porton, 4.0)             # 26/12: con 2 s se quedaba a 2,4 u, sin llegar a tocarlo (se toca a 1,9): el portón estaba bien
	# 26/12: no se mira la casilla: desde el 17/12 se choca con el modelo, y la hoja está en el centro de la suya. Lo que cuenta es que no la cruza.
	_ok("B sin la nota, tocar el portón no lo abre", not bool(n_porton.get("abierta")) and int(n_porton.get("intentos_sin_llave")) > 0 and jugador.global_position.z > (n_porton as Node3D).global_position.z + 0.3, "intentos %s" % str(n_porton.get("intentos_sin_llave")))
	_ok("B la nota aparece al encender el farol", not bool(n_nota.get("es_oculto")))
	_ok("B la nota se coge", bool(n_nota.call("abrir")))
	await avanzar_s(3.0)
	_ok("B cogerla pone global.biosbardo.nota", Flags.i().tiene("global.biosbardo.nota"))
	colocar_jugador(porton + Vector2i(0, 2))
	await _empujar_hacia(porton, 4.0)
	await avanzar_s(1.5)
	_ok("B con la nota, al llegar al portón se abre", bool(n_porton.get("abierta")))
	colocar_jugador(porton + Vector2i(0, 2))
	await avanzar_s(0.5)
	_ok("B con el portón abierto se llega a la salida", _bfs(celda_jugador()).has(salida))
	await _cruzar_salida("a_salida_2")
	_ok("B cruzando el portón se viaja a Monte Sumicio", _nivel_de(current_scene) == "MonteSumicio", "estoy en «%s»" % _nivel_de(current_scene))


## La casilla (o el id) de la primera pieza del mapa actual de ese tipo cuyo id acaba en `sufijo`.
func _casilla(sufijo: String, tipo: String) -> Vector2i:
	for l in _m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[1].ends_with(sufijo) and t[2] == tipo:
			return Vector2i(t[3].to_int(), t[4].to_int())
	return Vector2i(-1, -1)


func _id(sufijo: String, tipo: String) -> String:
	for l in _m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[1].ends_with(sufijo) and t[2] == tipo:
			return t[1]
	return ""


## Empuja a la jugadora con las teclas hacia la casilla c durante s segundos (de verdad: choca con lo que haya).
func _empujar_hacia(c: Vector2i, s: float) -> void:
	if _w.length() < 0.1:
		_w = await _empuje(KEY_W)
		_d = await _empuje(KEY_D)
	var meta3: Vector3 = Terreno3D.centro_de(c, 0.0)
	var t0: float = reloj.t
	while reloj.t - t0 < s:
		var a: Vector2 = Vector2(meta3.x - jugador.position.x, meta3.z - jugador.position.z)
		_tecla(KEY_W, a.dot(_w) > 0.2 * a.length())
		_tecla(KEY_S, a.dot(_w) < -0.2 * a.length())
		_tecla(KEY_D, a.dot(_d) > 0.2 * a.length())
		_tecla(KEY_A, a.dot(_d) < -0.2 * a.length())
		await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
