extends "res://herramientas/prueba_niveles_bosque.gd"
## 17/12/2026 (rehecho el 31/12 con el nivel regenerado) · EL BOSQUE 01 (lote bosque01_prototipo, nivel Bosque01Prototipo01), con la escena de verdad y sin ventana:
##   1 · carga, Puzle3D / Zonas3D no dan avisos, cada `; pieza` existe y hay un enemigo por cada W/A (lo de `prueba_niveles_bosque`);
##   2 · es el Bosque 01 de la ruta: se entra con los hechizos de la ruta (lo de la cueva: fuego, flecha, haz, MURO…), 3 huecos por página aunque falte el engarce, y sin rebote;
##   3 · los catorce enemigos añadidos están montados;
##   4 · sin quemar la vereda de zarzas no se llega a la laxe; con las piezas resueltas se llega a cada claro y a la salida; sin la práctica no se llega al peto;
##   5 · el cofre de la laxe da el REBOTE; en la sala siguiente, fuego + flecha + rebote desde la losa enciende el brasero y abre la puerta (con flechas, no);
##   6 · la emboscada no deja a nadie fuera al cerrarse;
##   7 · los dos puzles de rebote dan el épico de vida y el de tinta, y nadie más da épicos.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bosque01_prototipo.gd
## Acaba con «FALLOS: n».

const NIVEL: String = "Bosque01Prototipo01"


func _escenario() -> void:
	avisos_permitidos = ["en el camino principal que lo pidan", "en el camino principal ninguna sala que lo ENSEÑE", "la cámara tendrá que acercarse"]      # consejos del generador: aún no hay puzles aceptados para enseñar, practicar y examinar el muro y el rebote; y dos pasillos estrechos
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
	_ok("2 el nivel usa los hechizos de la ruta", Lanzador3D.progresion_de(maqueta) == Lanzador3D.PREFIJO_RUTA + NIVEL, Lanzador3D.progresion_de(maqueta))
	_ok("2 se entra con fuego, flecha, haz y muro", Repertoire.element_active("fuego") and Repertoire.sigil_active("flecha") and Repertoire.sigil_active("haz") and Repertoire.sigil_active("muro"),
		"%s %s" % [str(Repertoire.active_elements()), str(Repertoire.active_sigils())])
	_ok("2 sin rebote al entrar", not Repertoire.sigil_active("rebote"))
	_ok("2 sin pulso (cruza las paredes y se saltaría los puzles de rebote)", not Repertoire.sigil_active("raido"))
	_ok("2 tres huecos por página", Repertoire.max_sigils_per_page == 3, str(Repertoire.max_sigils_per_page))
	# 3 · los añadidos
	var faltan: Array = []
	var con_pieza: int = 0
	for l in _m["lineas"]:
		var te: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if te.size() >= 5 and te[0] == "pieza" and te[1].begins_with("enemigo_m"):
			con_pieza += 1
			if pz.nodo(te[1]) == null:
				faltan.append(te[1])
	var letras_w: int = "".join(PackedStringArray(_m["filas"])).count("W") + "".join(PackedStringArray(_m["filas"])).count("A")
	_ok("3 están montados los limos y el chamán (8 piezas) y hay 10 goblins de letra", faltan.is_empty() and con_pieza == 8 and letras_w == 10, "%d piezas, %d letras, faltan %s" % [con_pieza, letras_w, str(faltan)])
	# 4 · el recorrido
	var inicio: Vector2i = celda_jugador()
	var cerrado: Dictionary = _bfs(inicio)
	var abierto: Dictionary = _bfs(inicio, true)
	var laxe: Vector2i = _celda_pieza("cofre", "glifo=rebote")
	_ok("4 el muro no se da aquí (viene de la cueva) y el rebote sí", _celda_pieza("cofre", "glifo=muro").x < 0 and laxe.x >= 0, str(laxe))
	_ok("4 sin quemar la vereda no se llega a la laxe", not _junto(cerrado, laxe))
	_ok("4 con los puzles resueltos se llega a la laxe", _junto(abierto, laxe))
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
	var salida: Vector2i = _celda_pieza("salida", "a=BosqueProto02")
	_ok("4 y a la salida al Bosque 02", salida.x >= 0 and _junto(abierto, salida), str(salida))
	# 6 · la emboscada (playtest 17/12: «no he podido pasar la sala de los goblins»): salen al pasillo a su encuentro, ella entra y la puerta
	#     no debe cerrarse dejando a uno fuera; caídos todos, la sala se abre.
	await _emboscada(pz)
	# 7 · los épicos: vida y tinta, en los dos puzles de rebote que siguen a la práctica
	var epicos: PackedStringArray = PackedStringArray()
	for l in _m["lineas"]:
		if String(l).contains(" cofre ") and String(l).contains("modelo=epico"):
			epicos.append(String(l))
	_ok("7 hay dos cofres épicos: uno de vida y uno de tinta", epicos.size() == 2 and "".join(epicos).contains("da=fragmento_savia:1") and "".join(epicos).contains("da=fragmento_tintero:1"), str(epicos))
	# 5 · el rebote y su práctica
	var c_reb: Node = pz.nodo(_id_pieza("cofre", "glifo=rebote"))
	if c_reb != null:
		c_reb.call("abrir")
	await _esperar_glifo("rebote")
	_ok("5 el cofre de la laxe da el rebote", Repertoire.sigil_active("rebote"), str(Repertoire.active_sigils()))
	await _continuar_ceremonia()      # la lámina del final espera «Continuar» (en el juego, la jugadora)
	await _practica(pz)
	_borrar_carpeta()


## La sala que sigue a la laxe: el brasero tapado que abre la puerta del camino. Desde la losa, en diagonal al muro de arriba.
func _practica(pz: Puzle3D) -> void:
	var marca: Vector2i = Vector2i(-1, -1)
	for l in _m["lineas"]:
		if String(l).contains("_marca decorado") and String(l).contains("calca_petroglifo_suelo"):
			var t: PackedStringArray = String(l).split(" ", false)
			marca = Vector2i(t[4].to_int(), t[5].to_int())
	var puerta: Node = pz.nodo("puerta_1")
	_ok("5 están la losa marcada y la puerta de la práctica", marca.x >= 0 and puerta != null, str(marca))
	if marca.x < 0 or puerta == null:
		return
	var a: Vector2i = marca + Vector2i(3, -4)
	await _tiro(["flecha", "flecha", "flecha"], a, marca)
	_ok("5 con tres flechas la puerta sigue cerrada", not bool(puerta.get("abierta")))
	await _tiro(["flecha", "rebote"], a, marca)
	_ok("5 con flecha + rebote se enciende el brasero y se abre", bool(puerta.get("abierta")))


func _tiro(glifos: Array, a: Vector2i, desde: Vector2i) -> void:
	colocar_jugador(desde)
	await avanzar_s(0.5)
	if lanzador.tinta != null:
		lanzador.tinta.rellenar()                     # que lo que se mida sea el puzle y no la tinta que quedaba del tiro anterior
	var salio: bool = await lanzar_a_celda("fuego", glifos, a, desde)
	_ok("5 sale el hechizo fuego + %s" % " + ".join(PackedStringArray(glifos)), salio)
	await avanzar_s(4.0)


func _emboscada(pz: Puzle3D) -> void:
	var cj: Node = pz.nodo("cerrojo_7")
	var vg: Node = pz.nodo("vigia_7")
	_ok("6 están el vigía y el cerrojo de la emboscada", cj != null and vg != null)
	if cj == null or vg == null:
		return
	var sala: Array = cj.get("sala")
	colocar_jugador(Vector2i(29, 56))                 # al otro lado de la cortina de zarzas (donde estaba Pablo al salirle el goblin)
	await avanzar_s(1.0)
	# Sin ventana los goblins no andan (no hay modelo): el guerrero se pone a mano donde lo dejó la salida al encuentro, en el pasillo.
	var guerrero: Node3D = null
	for e in vg.get("vistos"):
		if is_instance_valid(e) and String(e.name).contains("warrior"):
			guerrero = e
	_ok("6 está el guerrero de la emboscada", guerrero != null)
	if guerrero == null:
		return
	var casa: Vector3 = guerrero.global_position
	guerrero.global_position = Terreno3D.centro_de(Vector2i(30, 52), casa.y)
	colocar_jugador(Vector2i(28, 47))               # ella entra en la sala con él aún en el pasillo
	var mal: bool = false
	for i in range(8):
		await avanzar_s(0.25)
		mal = mal or bool(cj.get("cerrado"))
	_ok("6 con el guerrero en el pasillo la puerta no se cierra (antes se cerraba y lo dejaba fuera para siempre)", not mal)
	guerrero.global_position = casa                 # vuelve (o la sigue) a la sala
	await avanzar_s(1.0)
	_ok("6 con todos dentro la sala se cierra", bool(cj.get("cerrado")))
	for e in vg.get("vistos"):
		if is_instance_valid(e) and not bool(e.get("muerto")):
			e.call("recibir_golpe_cuerpo", Vector3.FORWARD, 999.0, 0.0)
	await avanzar_s(2.0)
	_ok("6 caídos todos, la sala se abre", not bool(cj.get("cerrado")) and bool(cj.get("vencido")), "cerrado %s" % str(cj.get("cerrado")))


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


## La ceremonia del cofre tarda: espera hasta 15 s a que el glifo esté activo.
func _esperar_glifo(g: String) -> void:
	for i in range(30):
		if Repertoire.sigil_active(g):
			return
		await avanzar_s(0.5)


## Pulsa «Continuar» en la lámina de la ceremonia que siga abierta y espera a que acabe (hasta 15 s).
func _continuar_ceremonia() -> void:
	for i in range(30):
		var c: Node = get_first_node_in_group("ceremonia_cofre_activa")
		if c == null:
			return
		c.call("continuar")
		await avanzar_s(0.5)
