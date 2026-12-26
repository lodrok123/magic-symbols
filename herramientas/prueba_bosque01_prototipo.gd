extends "res://herramientas/prueba_niveles_bosque.gd"
## 17/12/2026 · EL PROTOTIPO DEL BOSQUE 01 (lote bosque01_prototipo, nivel Bosque01Prototipo01), con la escena de verdad y sin ventana:
##   1 · carga, Puzle3D / Zonas3D no dan avisos, cada `; pieza` existe y hay un enemigo por cada W/A (lo de `prueba_niveles_bosque`);
##   2 · se entra con el kit del 17/12: fuego, flecha y haz, 3 huecos por página; sin muro ni rebote;
##   3 · los limos de agua y tierra y el chamán añadidos están montados;
##   4 · sin quemar la vereda de zarzas no se llega a la piedra del muro; con las piezas resueltas se llega a cada claro y a la salida;
##   5 · el cofre de la piedra da el MURO y el de la laxe el REBOTE.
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
	_ok("2 el nivel usa el kit de la ruta (26/12)", Lanzador3D.progresion_de(maqueta) == Lanzador3D.PREFIJO_RUTA + NIVEL, Lanzador3D.progresion_de(maqueta))
	_ok("2 se entra con fuego, flecha y haz", Repertoire.element_active("fuego") and Repertoire.sigil_active("flecha") and Repertoire.sigil_active("haz"),
		"%s %s" % [str(Repertoire.active_elements()), str(Repertoire.active_sigils())])
	_ok("2 sin muro ni rebote al entrar", not Repertoire.sigil_active("muro") and not Repertoire.sigil_active("rebote"))
	_ok("2 dos huecos por página, y tres con el engarce de la cueva", Repertoire.max_sigils_per_page == 2 and Mejoras.hueco_del_siguiente_engarce() == 3, str(Repertoire.max_sigils_per_page))
	# 3 · los añadidos
	var tipos: Dictionary = {}
	for k in range(1, 6):
		var n: Node = pz.nodo("enemigo_m%d" % k)
		if n != null:
			tipos[k] = n.get_class() + ":" + String(n.name)
	_ok("3 los cinco enemigos añadidos (3 limos del claro, chamán y limo del corro) están montados", tipos.size() == 5, str(tipos))
	# 4 · el recorrido
	var inicio: Vector2i = celda_jugador()
	var cerrado: Dictionary = _bfs(inicio)
	var abierto: Dictionary = _bfs(inicio, true)
	var piedra: Vector2i = _celda_pieza("cofre", "glifo=muro")
	var laxe: Vector2i = _celda_pieza("cofre", "glifo=rebote")
	_ok("4 están los cofres del muro y del rebote", piedra.x >= 0 and laxe.x >= 0, "%s %s" % [str(piedra), str(laxe)])
	_ok("4 sin quemar la vereda no se llega a la piedra del muro", not _junto(cerrado, piedra))
	_ok("4 con los puzles resueltos se llega a la piedra y a la laxe", _junto(abierto, piedra) and _junto(abierto, laxe))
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
	_ok("4 y a la salida al Bosque 02", salida.x >= 0 and _junto(abierto, salida), str(salida))
	# 6 · la emboscada (playtest 17/12: «no he podido pasar la sala de los goblins»): salen al pasillo a su encuentro, ella entra y la puerta
	#     no debe cerrarse dejando a uno fuera; caídos todos, la sala se abre.
	await _emboscada(pz)
	# 5 · los glifos
	var c_muro: Node = pz.nodo(_id_pieza("cofre", "glifo=muro"))
	var c_reb: Node = pz.nodo(_id_pieza("cofre", "glifo=rebote"))
	if c_muro != null:
		c_muro.call("abrir")
	await _esperar_glifo("muro")
	_ok("5 el cofre de la piedra da el muro", Repertoire.sigil_active("muro"), str(Repertoire.active_sigils()))
	await _continuar_ceremonia()      # la lámina del final espera «Continuar» (en el juego, la jugadora); con ella abierta el segundo cofre no se abre
	var abre_reb: Variant = c_reb.call("abrir") if c_reb != null else null
	print("      cofre de la laxe: ", c_reb.name if c_reb != null else "(no está)", " abrir → ", abre_reb, " cerrado ", c_reb.get("es_cerrado") if c_reb != null else "", " oculto ", c_reb.get("es_oculto") if c_reb != null else "")
	await _esperar_glifo("rebote")
	_ok("5 el cofre de la laxe da el rebote", Repertoire.sigil_active("rebote"), str(Repertoire.active_sigils()))
	_borrar_carpeta()


func _emboscada(pz: Puzle3D) -> void:
	var cj: Node = pz.nodo("cerrojo_7")
	var vg: Node = pz.nodo("vigia_7")
	_ok("6 están el vigía y el cerrojo de la emboscada", cj != null and vg != null)
	if cj == null or vg == null:
		return
	var sala: Array = cj.get("sala")
	colocar_jugador(Vector2i(18, 50))                 # donde estaba Pablo al salirle (pasillo al sur de la puerta 18,44)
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
	guerrero.global_position = Terreno3D.centro_de(Vector2i(18, 47), casa.y)
	colocar_jugador(Vector2i(18, 41))               # ella entra en la sala con él aún en el pasillo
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
