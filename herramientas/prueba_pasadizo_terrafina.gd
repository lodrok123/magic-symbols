extends "res://herramientas/escenario_base.gd"
## Prueba de los puzles del concepto «PasadizoTerraFina» (6/12/2026): que cada sala obligatoria se resuelve con lo que enseña y no sin ello.
##   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://herramientas/prueba_pasadizo_terrafina.gd
## Lanza los hechizos con las ayudas de escenario_base (sin gravedad, sin dibujar el gesto): prueba las reglas del puzle, no la mano de la jugadora.
var puzles: Node


func _abierta(id: String) -> bool:
	return bool(puzles.call("_cumple", id, "abierta"))


func _vida() -> float:
	return float(jugador.get("vida"))


## Lo que nace donde se apunta (la barrera): en el punto del suelo, dentro del anillo de 3 casillas (como herramientas/catalogo_jugar.gd).
func _en_punto(elemento: String, glifos: Array, objetivo: Vector2i, desde: Vector2i) -> bool:
	colocar_jugador(desde)
	await avanzar_s(0.3)
	var yo: Vector3 = jugador.position
	var meta: Vector3 = Terreno3D.centro_de(objetivo, 0.0)
	var hacia := Vector3(meta.x - yo.x, 0.0, meta.z - yo.z)
	var tope: float = Lanzador3D.ALCANCE_ORIGEN * Terreno3D.casilla
	var origen: Vector3 = yo + (hacia if hacia.length() <= tope else hacia.normalized() * tope)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	return lanzador.lanzar_pagina_ya(0, origen, hacia.normalized())


## Vida que pierde la jugadora quieta `s` segundos en la casilla `c`.
func _pierde_en(c: Vector2i, s: float) -> float:
	colocar_jugador(c)
	jugador.set("vida", 100.0)
	await avanzar_s(s)
	return 100.0 - _vida()


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	await cargar("res://escenas/PruebaPasadizoTerraFina.tscn", false, 2400)
	if maqueta == null:
		return
	await avanzar(120)
	puzles = maqueta.get_node("Puzles")
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED

	# --- 2 · braseros: fuego + flecha ---
	_ok("braseros: la reja nace cerrada", not _abierta("reja_braseros"))
	lanzar_a_celda("fuego", ["flecha"], Vector2i(13, 70), Vector2i(15, 70))
	await avanzar_s(2.5)
	_ok("braseros: con uno solo sigue cerrada", not _abierta("reja_braseros"))
	lanzar_a_celda("fuego", ["flecha"], Vector2i(21, 70), Vector2i(19, 70))
	await avanzar_s(2.5)
	_ok("braseros: con los dos se abre la reja", _abierta("reja_braseros"))

	# --- 4 · dos sellos: uno a uno no vale, el haz sí ---
	_ok("sellos: la reja nace cerrada", not _abierta("reja_sellos"))
	for x in [19, 20]:
		lanzar_a_celda("fuego", ["flecha"], Vector2i(x, 56), Vector2i(x, 58))
		await avanzar_s(1.6)
	_ok("sellos: flecha a flecha (1,6 s entre tiros) NO se abre", not _abierta("reja_sellos"))
	lanzar_a_celda("fuego", ["flecha"], Vector2i(20, 56), Vector2i(18, 56))
	await avanzar_s(2.5)
	_ok("sellos: una flecha a lo largo de la fila NO la abre", not _abierta("reja_sellos"))
	Repertoire.unlock_sigil("linea")
	lanzar_a_celda("fuego", ["linea_x"], Vector2i(20, 56), Vector2i(18, 56))
	await avanzar_s(2.5)
	_ok("sellos: el haz (fuego + una línea horizontal) desde (18,56) abre la reja", _abierta("reja_sellos"))

	# --- 7 · saeteras: sin barrera hiere, con barrera de fuego no ---
	Repertoire.unlock_sigil("barrera")
	_ok("la barrera se puede desbloquear con este kit", Repertoire.sigil_active("barrera"))
	var sin_a: float = await _pierde_en(Vector2i(17, 31), 4.0)
	_ok("saetera 1: sin barrera, en el pasillo se pierde vida (%.0f)" % sin_a, sin_a > 0.0)
	await _en_punto("fuego", ["barrera"], Vector2i(17, 29), Vector2i(17, 32))
	await avanzar_s(0.8)
	var con_a: float = await _pierde_en(Vector2i(17, 30), 3.5)
	_ok("saetera 1: con la barrera de fuego en (17,29), lanzada desde (17,32), en (17,30) no se pierde vida en 3,5 s (%.0f)" % con_a, con_a <= 0.0)
	await avanzar_s(6.0)
	var sin_b: float = await _pierde_en(Vector2i(21, 28), 4.0)
	_ok("saetera 2: sin barrera, en el pasillo se pierde vida (%.0f)" % sin_b, sin_b > 0.0)
	await _en_punto("fuego", ["barrera"], Vector2i(21, 26), Vector2i(21, 29))
	await avanzar_s(0.8)
	var con_b: float = await _pierde_en(Vector2i(21, 27), 3.0)
	_ok("saetera 2: con la barrera de fuego en (21,26), lanzada desde (21,29), en (21,27) no se pierde vida en 3 s (%.0f)" % con_b, con_b <= 0.0)
	var lado: float = await _pierde_en(Vector2i(19, 30), 3.0)
	_ok("saeteras: la salida lateral (19,30) está a salvo (%.0f)" % lado, lado <= 0.0)

	# --- rejas que dependen de cofre o de enemigos ---
	_ok("santuario: la reja nace cerrada (la abre el cofre de la barrera)", not _abierta("reja_santuario"))
	_ok("galería: la reja nace cerrada (la abren los tres limos caídos)", not _abierta("reja_galeria"))

	# --- 5 · galería: los limos se pueden matar SOLO con fuego (Pablo, 6/12: «no es ganable porque no tengo dos elementos») ---
	var limos: Array = []
	for e in get_nodes_in_group("combate3d"):
		if e is Limo3D:
			e.process_mode = Node.PROCESS_MODE_INHERIT
			limos.append(e)
	_ok("galería: hay tres limos y son de tierra", limos.size() == 3 and limos.all(func(l): return String(l.elemento) == "tierra"))
	var tiros: int = 0
	while tiros < 40 and not _abierta("reja_galeria"):
		var vivo: Limo3D = null
		for e in get_nodes_in_group("combate3d"):
			if e is Limo3D and is_instance_valid(e) and not e.muerto:
				vivo = e
				break
		if vivo == null:
			await avanzar_s(1.0)
			tiros += 1
			continue
		var cl: Vector2i = Terreno3D.celda_de(vivo.position)
		jugador.set("vida", 100.0)
		lanzar_a_celda("fuego", ["flecha"], cl, cl + Vector2i(0, 1))
		tiros += 1
		await avanzar_s(1.6)
	_ok("galería: solo con flechas de fuego caen los limos y se abre la reja (%d tiros)" % tiros, _abierta("reja_galeria"))
