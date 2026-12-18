extends "res://herramientas/prueba_niveles_bosque.gd"
## 12/12/2026 · LA LAXE DEL LABERINTO OBLIGA A REBOTAR (Pablo: «Sí, con Rebote»). Sobre el lugar suelto (escenas/PruebaLugarLaxeLaberinto.tscn):
##   1 · el brasero de la capilla empieza apagado, el segundo cofre oculto, y a la capilla no se llega andando;
##   2 · SIN rebote, una flecha de fuego (con cinco flechas) apuntada al brasero desde CADA casilla que se pisa no lo enciende; tampoco apuntando por la ventana al fondo;
##   3 · CON rebote, desde la casilla de delante de la ventana y apuntando al fondo de la capilla, se enciende y aparece el segundo cofre.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_laxe_rebote.gd
## Acaba con «FALLOS: n».

var suelto: bool = true
const CINCO: Array = ["flecha", "flecha", "flecha", "flecha", "flecha"]


func _escenario() -> void:
	Partida.carpeta = CARPETA
	Flags.nuevo()
	Estado.nuevo()
	suelto = not OS.get_cmdline_user_args().has("bosque")       # `-- bosque`: la laxe dentro de BosqueProto01
	await _cargar_nivel("LugarLaxeLaberinto" if suelto else "BosqueProto01")
	if maqueta == null or jugador == null:
		return
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var br: Vector2i = _casilla("br_capilla", "brasero")
	var n_br: Node = pz.nodo(_id_de("br_capilla")) if pz != null else null
	var n_premio: Node = pz.nodo(_id_de("br_capilla").replace("br_capilla", "premio")) if pz != null else null
	_ok("1 están el brasero de la capilla y el segundo cofre", n_br != null and n_premio != null and br.x >= 0, str(br))
	if n_br == null or n_premio == null:
		return
	var sx: int = 1 if _casilla("murete_a", "decorado").x > br.x else -1      # a qué lado de la capilla queda el corro (el lugar puede ir reflejado)
	var tiro: Vector2i = br + Vector2i(2 * sx, 3)        # delante de la ventana
	var fondo: Vector2i = br + Vector2i(-3 * sx, 0)      # el «brasero espejo» tras la pared del fondo
	colocar_jugador(tiro)
	await avanzar(3)
	var todo: Dictionary = _bfs(celda_jugador())
	var andando: Dictionary = {}
	for k in todo:
		if absi((k as Vector2i).x - br.x) <= 14 and absi((k as Vector2i).y - br.y) <= 12:
			andando[k] = true          # en el bosque: solo las casillas de alrededor del lugar
	_ok("1 el brasero empieza apagado y el segundo cofre oculto", not bool(n_br.get("is_lit")) and bool(n_premio.get("es_oculto")))
	_ok("1 a la capilla no se llega andando", not andando.has(br) and not andando.has(br + Vector2i(-sx, 1)) and not andando.has(br + Vector2i(0, 2)))
	_ok("1 la casilla de tiro se pisa", andando.has(tiro), str(tiro))
	_ok("1 el murete cierra el paso a pie y deja pasar los hechizos", not _pisable(tiro + Vector2i(-sx, 0)) and not _pisable(tiro + Vector2i(-sx, -1)) and not Terreno3D.celda_solida(tiro + Vector2i(-sx, 0), 0) and not Terreno3D.celda_solida(tiro + Vector2i(-sx, -1), 0))
	jugador.set("vida", 9999.0)
	# 2 · sin rebote, desde todas las casillas
	var malas: Array = []
	var frio: bool = OS.get_cmdline_user_args().has("frio")       # `-- frio`: solo el tiro con rebote, sin los tiros de antes
	for c in ([] if frio else andando.keys()):
		if not await _tiro(n_br, CINCO, c, br):
			continue
		malas.append(c)
		break
	_ok("2 sin rebote, apuntando al brasero desde las %d casillas que se pisan, no se enciende" % andando.size(), malas.is_empty(), "se enciende desde %s" % str(malas))
	if malas.is_empty() and not frio:
		for c in andando.keys():
			if absi(c.x - tiro.x) > 2 or absi(c.y - tiro.y) > 3:
				continue
			for meta in [fondo, br + Vector2i(-sx, 0), br + Vector2i(-sx, 1), br + Vector2i(0, 1), fondo + Vector2i(0, 1), fondo + Vector2i(0, -1)]:
				if malas.is_empty() and await _tiro(n_br, CINCO, c, meta):
					malas.append([c, meta])
				if malas.is_empty():
					await avanzar_s(1.5)                   # por si el fuego tarda en llegar: que el fallo se apunte al tiro que lo causa
					if bool(n_br.get("is_lit")):
						malas.append([c, meta, "con retraso"])
		_ok("2 sin rebote, por la ventana hacia el fondo de la capilla, tampoco", malas.is_empty(), str(malas))
	_ok("2 el segundo cofre sigue oculto", bool(n_premio.get("es_oculto")))
	if OS.get_cmdline_user_args().has("margen"):
		# `-- frio margen`: cuánta puntería perdona el tiro con rebote. Desde cada casilla, apuntando al fondo de la capilla y moviendo la mira en quintos de casilla arriba y abajo.
		for gl in CINCO + ["rebote"]:
			Repertoire.unlock_sigil(String(gl))
		for c in [tiro, tiro + Vector2i(0, -1), tiro + Vector2i(0, 1), tiro + Vector2i(sx, 0), tiro + Vector2i(sx, -1), tiro + Vector2i(sx, 1), tiro + Vector2i(0, 2), tiro + Vector2i(sx, 2)]:
			if not andando.has(c):
				continue
			var fila: String = ""
			for k in range(-10, 11):
				colocar_jugador(c)
				jugador.tinta.actual = jugador.tinta.maxima
				var a: Vector3 = Terreno3D.centro_de(fondo, 0.0) + Vector3(0.0, 0.0, 0.2 * float(k) * Terreno3D.casilla) - Terreno3D.centro_de(c, 0.0)
				lanzar("fuego", CINCO + ["rebote"], a)
				await avanzar_s(4.0)
				fila += "X" if bool(n_br.get("is_lit")) else "."
				if bool(n_br.get("is_lit")):
					n_br.call("apagar_llama")
					await avanzar_s(0.3)
			print("      margen desde %s: %s" % [str(c - tiro), fila])
		_borrar_carpeta()
		return
	# 3 · con rebote
	if malas.is_empty():
		var con: bool = await _tiro(n_br, CINCO + ["rebote"], tiro, fondo)
		_ok("3 con rebote desde %s hacia el fondo %s, el brasero se enciende" % [str(tiro), str(fondo)], con)
		if not con:
			for c in [tiro + Vector2i(0, -1), tiro + Vector2i(0, 1), tiro + Vector2i(sx, 0), tiro + Vector2i(sx, 1)]:
				for meta in [fondo, fondo + Vector2i(0, 1), fondo + Vector2i(0, -1)]:
					if andando.has(c) and not con and await _tiro(n_br, CINCO + ["rebote"], c, meta):
						con = true
						print("      sí se enciende con rebote desde %s hacia %s" % [str(c), str(meta)])
		await avanzar_s(2.0)
		_ok("3 al encenderse aparece el segundo cofre", not bool(n_premio.get("es_oculto")))
	_borrar_carpeta()


## Un tiro de fuego con esos glifos desde `desde` hacia `meta`. Devuelve true si el brasero queda encendido.
func _tiro(n_br: Node, glifos: Array, desde: Vector2i, meta: Vector2i) -> bool:
	if desde == meta:
		return false
	jugador.tinta.actual = jugador.tinta.maxima
	for gl in glifos:
		Repertoire.unlock_sigil(String(gl))          # el kit del lugar no trae el rebote (lo da su cofre): como el comprobador de plantillas, se da lo que pide el paso
	var salio: bool = lanzar_a_celda("fuego", glifos, meta, desde)
	if glifos.has("rebote"):
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element("fuego")
		for gl in glifos:
			lanzador.place_sigil(String(gl))
		print("      página compuesta: %d glifos de %d · aviso «%s»" % [lanzador.sigils_used(), glifos.size(), str(lanzador.feedback_text)])
		print("      tiro con rebote desde %s hacia %s: salió %s" % [str(desde), str(meta), str(salio)])
	if glifos.has("rebote") and OS.get_cmdline_user_args().has("frio"):
		# Rastro del proyectil (diagnóstico): casilla a casilla, con los rebotes gastados.
		var visto: String = ""
		for _i in range(180):
			await process_frame
			for n in _vivos(root):
				var pos: Vector3 = (n as Node3D).global_position if n is Node3D else Vector3(n.get("p"))
				var s: String = "%s y=%.1f reb=%s" % [str(Lanzador3D.celda_de(pos)), pos.y, str(n.get("rebotes_usados"))]
				if s != visto:
					visto = s
					print("        ", s)
		return bool(n_br.get("is_lit"))
	await avanzar_s(6.0 if glifos.has("rebote") else 1.6)
	return bool(n_br.get("is_lit"))


func _vivos(n: Node) -> Array:
	var r: Array = []
	if n is HechizoVivo:
		r.append(n)
	for h in n.get_children():
		r.append_array(_vivos(h))
	return r


## El lugar suelto es un mapa a mano (sin `; generador`): se lee tal cual del .txt.
func _mapa_de(nombre: String) -> Dictionary:
	if not suelto:
		return super._mapa_de(nombre)
	var filas: PackedStringArray = PackedStringArray()
	var lineas: Array = []
	for l in FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre)).split("\n"):
		if String(l).begins_with(";"):
			lineas.append(String(l))
		elif String(l).strip_edges() != "":
			filas.append(String(l))
	return {"filas": filas, "lineas": lineas, "ancho": filas[0].length(), "alto": filas.size(), "objetos": []}


func _casilla(id: String, tipo: String) -> Vector2i:
	for l in _m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[1].ends_with(id) and t[2] == tipo:
			return Vector2i(t[3].to_int(), t[4].to_int())
	return Vector2i(-1, -1)


## El id completo de la pieza cuyo id acaba en `fin` (en el bosque el generador le pone un prefijo).
func _id_de(fin: String) -> String:
	for l in _m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[1].ends_with(fin):
			return t[1]
	return fin
