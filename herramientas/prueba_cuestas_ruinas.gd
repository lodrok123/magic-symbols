extends "res://herramientas/prueba_cuestas.gd"
## 22/12/2026 (Pablo: «Crea puzzles que aprovechen eso, vamos a aprovechar el bioma ruinas y Gondemunde para añadir ese concepto»).
## El nivel de prueba PtCuestasRuinas: cada puzle `cr_*` se resuelve por sus soluciones y no por los atajos tontos. Casillas en coordenadas de la sala, como en su plantilla.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cuestas_ruinas.gd [-- nivel=GondLadera bancales calle patio tolva montacargas]
## Con `nivel=GondLadera`, las mismas salas en el subnivel de la ruta, y que lo resuelto sigue así al volver.

var nivel_ruinas: String = "PtCuestasRuinas"
var guardar: bool = false


func _escenario() -> void:
	var cuales: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nivel="):
			nivel_ruinas = a.trim_prefix("nivel=")
		else:
			cuales.append(a)
	for t in ["bancales", "calle", "patio", "tolva", "montacargas"]:
		if cuales.is_empty() or cuales.has(t):
			await call("_t_" + t)
	if nivel_ruinas == "GondLadera" and (cuales.is_empty() or cuales.has("vuelta")):
		await _t_vuelta()


func _nivel(escena: String = "") -> void:
	if not guardar:
		Flags.nuevo()
		Estado.nuevo()
	if maqueta != null and is_instance_valid(maqueta):
		var vieja: Node = maqueta
		while vieja.get_parent() != null and vieja.get_parent() != root:
			vieja = vieja.get_parent()
		vieja.free()
		maqueta = null
		await avanzar(5)
	await cargar(escena if escena != "" else "res://escenas/Prueba%s.tscn" % nivel_ruinas, true)
	z = maqueta.get_node("Puzles") as Puzle3D
	await avanzar_s(1.0)


func _sala(n: int, nombre: String) -> void:
	await _nivel()
	id = "cats%d_" % n
	var re: RegEx = RegEx.create_from_string("; zona (\\d+),(\\d+)\\.\\..*nombre=\\w+_%s " % nombre)
	var m: RegExMatch = re.search(FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % nivel_ruinas))
	o = Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int()) + Vector2i.ONE
	var malos: Array = z.avisos.filter(func(a: String) -> bool: return a.contains(id))
	_ok("%s · monta sin avisos" % nombre, malos.is_empty(), str(malos))
	var en_rampa: Array = []
	for g in maqueta.find_children("*", "Node3D", true, false):
		var n3 := g as Node3D
		if n3.get_child_count() > 0 and n3.is_in_group("rompible") and Cuestas.es_rampa(Terreno3D.celda_de(n3.global_position)):
			en_rampa.append(str(n3.name))
	_ok("%s · nada suelto en las rampas" % nombre, en_rampa.is_empty(), str(en_rampa))


## Suelta la roca un paso con ella detrás y espera a que acabe de caer o de rodar.
func _tira(r: BloqueEmpujable3D, d: Vector2i) -> bool:
	if Terreno3D.bloqueada(r.celda - d):
		return false
	colocar_jugador(r.celda - d)
	await avanzar(3)
	if not r.empujar(d, true):
		return false
	await _quieta(r)
	return true


# --- 1 los bancales ------------------------------------------------------------------------------------------------------

func _t_bancales() -> void:
	print("--- 1. LOS BANCALES")
	await _sala(1, "bancales")
	var ro: BloqueEmpujable3D = _roca("ro")
	var rj: Node = z.nodo(id + "rj")
	colocar_jugador(_p(12, 3))
	_ok("1.0 se sube andando hasta el bancal de arriba", await mover_hacia(_p(8, 3), 9.0, 0.3) and await mover_hacia(_p(8, 1), 9.0, 0.3) and await mover_hacia(_p(3, 1), 12.0, 0.3) and _y() > 1.9, "%s y %.2f" % [str(_l(celda_jugador())), _y()])
	var e1: bool = await _tira(ro, S)
	var c1: Vector2i = _l(ro.celda)
	_ok("1.1 empujada por el borde cae al segundo bancal", e1 and c1 == Vector2i(2, 3), str(c1))
	# desde arriba no se la puede volver a empujar: está un nivel por debajo
	colocar_jugador(_p(2, 2))
	await avanzar(3)
	_tecla(KEY_S, true)
	await avanzar_s(3.0)
	_tecla(KEY_S, false)
	_ok("1.2 nada: desde el bancal de arriba no se empuja la que ya ha caído", _l(ro.celda) == Vector2i(2, 3), "roca %s, ella %s" % [str(_l(ro.celda)), str(_l(celda_jugador()))])
	await _sala(1, "bancales")
	ro = _roca("ro")
	rj = z.nodo(id + "rj")
	await _tira(ro, S)
	var e2: bool = await _arrastra(ro, E, 3)
	var e3: bool = await _tira(ro, S)
	var c3: Vector2i = _l(ro.celda)
	var e4: bool = await _arrastra(ro, O, 2)
	await avanzar_s(1.5)
	_ok("1.3 solución A: dos escalones, y por el pie a la losa", e2 and e3 and e4 and c3 == Vector2i(5, 4) and bool(rj.get("abierta")), "%s -> %s" % [str(c3), str(_l(ro.celda))])
	_ok("1.4 se llega andando al cofre", await _llega(_p(13, 5), _p(13, 2)) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))
	await _sala(1, "bancales")
	ro = _roca("ro")
	rj = z.nodo(id + "rj")
	await _tira(ro, S)
	await _arrastra(ro, E, 6)
	var r1: Vector2i = _l(ro.celda)
	await _tira(ro, E)
	await avanzar_s(3.0)
	var r2: Vector2i = _l(ro.celda)
	var s1: bool = await _arrastra(ro, S, 1)
	var s2: bool = await _arrastra(ro, O, _l(ro.celda).x - 3, 30.0)
	await avanzar_s(1.5)
	_ok("1.5 solución B: por la rampa, y se arrima por el pie", s1 and s2 and bool(rj.get("abierta")), "%s -> %s -> %s" % [str(r1), str(r2), str(_l(ro.celda))])


# --- 2 la calle ----------------------------------------------------------------------------------------------------------

func _t_calle() -> void:
	print("--- 2. LA CALLE DE LOS TONELES")
	await _sala(2, "calle")
	var b: Barril3D = _b(id + "ba")
	var mu: Node = z.nodo(id + "mu")
	colocar_jugador(_p(7, 4))
	_ok("2.00 se sube andando a la terraza", await mover_hacia(_p(5, 3), 6.0, 0.3) and await mover_hacia(_p(3, 3), 6.0, 0.3) and await mover_hacia(_p(1, 4), 6.0, 0.3) and _y() > 0.95, "%s y %.2f" % [str(_l(celda_jugador())), _y()])
	await _golpe(b, E)
	await _hasta_parar(b, 14.0)
	await avanzar_s(1.0)
	_ok("2.0 nada: suelto se va al hoyo", not bool(mu.get("roto_ya")) and (b._sin_celda or b.celda.x >= _p(11, 3).x or Terreno3D.celda_de(b.global_position) == _p(2, 3)), "%s, y %.2f, sin celda %s" % [str(_l(Terreno3D.celda_de(b.global_position))), b.global_position.y, b._sin_celda])
	await _sala(2, "calle")
	b = _b(id + "ba")
	mu = z.nodo(id + "mu")
	var ro: BloqueEmpujable3D = _roca("ro")
	var a1: bool = await _arrastra(ro, E, 2)
	var a2: bool = await _arrastra(ro, N, 3)
	await _golpe(b, E)
	await _hasta_parar(b, 14.0)
	var cb: Vector2i = _l(b.celda)
	_ok("2.1 la piedra en la calle para el barril delante del muro", a1 and a2 and cb == Vector2i(8, 3), "roca %s barril %s" % [str(_l(ro.celda)), str(cb)])
	lanzar_a_celda("fuego", ["flecha"], b.celda, _p(8, 6))
	await _hasta_explotar(b)
	_ok("2.2 solución A: se enciende allí", bool(mu.get("roto_ya")))
	_ok("2.3 se llega andando al cofre", await _llega(_p(8, 5), _p(8, 2)) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))
	var vale: Array = []
	for espera in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0, 1.2, 1.4, 1.6, 1.9, 2.2]:
		await _sala(2, "calle")
		b = _b(id + "ba")
		mu = z.nodo(id + "mu")
		colocar_jugador(_p(1, 3))
		await avanzar(3)
		lanzar_a_celda("fuego", [], b.celda, _p(1, 3))
		await _hasta_encender(b)
		await avanzar_s(float(espera))
		await _golpe(b, E, false)
		await _hasta_explotar(b, 8.0)
		print("   golpe a los %.1f s: explota en %s, muro %s" % [espera, str(_l(Terreno3D.celda_de(b.global_position))), mu.get("roto_ya")])
		if bool(mu.get("roto_ya")):
			vale.append(espera)
	_ok("2.4 solución B: encendido de un toque, hay un rato en que la mecha se acaba ante el muro (y golpear enseguida no vale)", vale.size() >= 2 and vale.size() <= 7, str(vale))
	await _sala(2, "calle")
	b = _b(id + "ba")
	mu = z.nodo(id + "mu")
	_muro(_p(9, 3), _p(9, 4))
	await avanzar_s(1.5)
	var hay: bool = _hay_tierra(9, 3)
	await _golpe(b, E)
	await _hasta_parar(b, 14.0)
	cb = _l(b.celda)
	lanzar_a_celda("fuego", ["flecha"], b.celda, _p(7, 5))
	await _hasta_explotar(b, 4.0)
	_ok("2.5 solución C: un muro de tierra hace de tope", hay and bool(mu.get("roto_ya")), "tierra %s, barril %s" % [hay, str(cb)])


# --- 3 el patio ----------------------------------------------------------------------------------------------------------

func _gente() -> Dictionary:
	var res: Dictionary = {}
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and Rect2i(o, Vector2i(13, 10)).has_point(Terreno3D.celda_de((n as Combate3D).global_position)):
			res[_l(Terreno3D.celda_de((n as Combate3D).global_position))] = n
	return res


func _t_patio() -> void:
	print("--- 3. EL PATIO HUNDIDO")
	await _sala(3, "patio")
	var g: Dictionary = _gente()
	colocar_jugador(_p(3, 9))
	_ok("3.00 se sube andando a la muralla", await mover_hacia(_p(3, 5), 9.0, 0.3) and await mover_hacia(_p(7, 5), 9.0, 0.3) and _y() > 0.95, "%s y %.2f" % [str(_l(celda_jugador())), _y()])
	_ok("3.0 hay tres goblins en el patio", g.size() == 3, str(g.keys()))
	for caso in [["rg", Vector2i(3, 3), "la roca grande"], ["rp", Vector2i(6, 3), "la pequeña"]]:
		var e: Combate3D = null
		var d0: float = INF
		for k in g:
			var gc: Combate3D = g[k]
			if is_instance_valid(gc) and not gc.muerto and Vector2(k - caso[1]).length() < d0:
				d0 = Vector2(k - caso[1]).length()
				e = gc
		for x in g.values():
			(x as Combate3D).stun_timer = 60.0
		e.position = Terreno3D.centro_de(_p(caso[1].x, caso[1].y))
		await avanzar(2)
		var v0: float = e.health
		var r: BloqueEmpujable3D = _roca(caso[0])
		var ok: bool = await _tira(r, N)
		_ok("3.1 %s cae encima y le duele" % caso[2], ok and e.health < v0 - 5.0, "vida %.0f -> %.0f, roca %s" % [v0, e.health, str(_l(r.celda))])
	# el barril encendido explota abajo
	var b: Barril3D = _b(id + "ba")
	colocar_jugador(_p(8, 5))
	await avanzar(3)
	lanzar_a_celda("fuego", [], b.celda, _p(8, 5))
	await _hasta_encender(b)
	var otro: Combate3D = null
	for x in g.values():
		if is_instance_valid(x) and not (x as Combate3D).muerto:
			otro = x
		if is_instance_valid(x) and (x as Combate3D).escudo == null and not (x as Combate3D).muerto:
			otro = x                          # al del escudo de cara, la explosión no le hace nada (regla de siempre)
			break
	otro.position = Terreno3D.centro_de(_p(8, 2))
	otro.stun_timer = 60.0
	await avanzar(2)
	var v1: float = otro.health
	await _golpe(b, N, false)
	await _hasta_explotar(b, 6.0)
	_ok("3.2 el barril encendido cae y explota entre ellos", b.explotado and (not is_instance_valid(otro) or otro.health < v1 - 10.0), "en %s, vida %.0f -> %s" % [str(_l(Terreno3D.celda_de(b.global_position))), v1, str(otro.health) if is_instance_valid(otro) else "muerto"])
	# despiertos: ¿se mueven los del escudo o esperan? y ¿llegan a ella por el paso?
	await _sala(3, "patio")
	g = _gente()
	jugador.set("vida", 9999.0)
	colocar_jugador(_p(10, 6))
	await avanzar_s(6.0)
	var cerca: int = 0
	for x in g.values():
		if (x as Combate3D).position.distance_to(jugador.position) < 5.0:
			cerca += 1
	print("   en el paso a los 6 s: %d cerca de ella" % cerca)
	_ok("3.3 al patio se entra andando por el paso", await _llega(_p(10, 7), _p(10, 3)), str(_l(celda_jugador())))
	for x in _gente().values():
		(x as Combate3D).receive_damage(9999.0)
	await avanzar_s(2.0)
	_ok("3.4 al caer el último sale el cofre", z.nodo(id + "cofre") != null and await _llega(_p(10, 4), _p(10, 2)) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))


# --- 4 la tolva ----------------------------------------------------------------------------------------------------------

func _t_tolva() -> void:
	print("--- 4. LA TOLVA")
	await _sala(4, "tolva")
	var b: Barril3D = _b(id + "ba")
	var mu: Node = z.nodo(id + "mu")
	var rj: Node = z.nodo(id + "rj")
	await avanzar_s(4.0)
	_ok("4.0 la reja sujeta el barril en la cuesta", _l(b.celda) == Vector2i(4, 3) and not bool(rj.get("abierta")), str(_l(b.celda)))
	var veces: int = 0
	while veces < 4 and not bool(rj.get("abierta")):
		veces += 1
		lanzar_a_celda("agua", ["flecha"], _p(7, 1), _p(7, 3))
		await avanzar_s(3.0)
	colocar_jugador(_p(8, 6))
	await avanzar_s(0.5)
	await _hasta_parar(b, 14.0)
	_ok("4.1 con el cubo lleno se alza la reja y el barril baja solo hasta el muro", _l(b.celda) == Vector2i(8, 3), "%d de agua, barril %s, reja %s" % [veces, str(_l(b.celda)), rj.get("abierta")])
	lanzar_a_celda("fuego", ["flecha"], b.celda, _p(6, 5))
	await _hasta_explotar(b)
	_ok("4.2 solución A: se enciende y el muro cae", bool(mu.get("roto_ya")))
	_ok("4.3 se llega andando al cofre", await _llega(_p(6, 3), _p(9, 3)) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))
	await _sala(4, "tolva")
	mu = z.nodo(id + "mu")
	var n: int = 0
	while n < 5 and not bool(mu.get("roto_ya")):
		n += 1
		lanzar_a_celda("fuego", ["flecha"], _p(9, 3), _p(6, 3))
		await avanzar_s(1.5)
		lanzar_a_celda("agua", ["flecha"], _p(9, 3), _p(6, 3))
		await avanzar_s(2.0)
	_ok("4.4 solución B: calor y agua sobre el muro", bool(mu.get("roto_ya")) and n <= 2, "%d veces" % n)
	await _sala(4, "tolva")
	b = _b(id + "ba")
	mu = z.nodo(id + "mu")
	lanzar_a_celda("fuego", ["flecha"], b.celda, _p(7, 3))
	await _hasta_explotar(b, 5.0)
	_ok("4.5 nada: encendido detrás de la reja no llega al muro", not bool(mu.get("roto_ya")), "explotado %s" % b.explotado)


# --- 5 el montacargas ----------------------------------------------------------------------------------------------------

func _alto_plataforma() -> float:
	return Terreno3D.y_pies(_p(7, 3)) - Terreno3D.alto_suelo


func _arriba() -> bool:
	return celda_jugador() == _p(7, 3) and _y() > 1.8


## Tierra + raya: el muro nace en la casilla apuntada, de través a la mirada (como en `prueba_ruinas01_recorrido`).
func _muro(objetivo: Vector2i, desde: Vector2i) -> bool:
	colocar_jugador(desde)
	var hacia: Vector3 = (Terreno3D.centro_de(objetivo, 0.0) - Terreno3D.centro_de(desde, 0.0)).normalized()
	jugador.call("mirar_hacia", hacia)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.place_sigil("linea_z")
	lanzador.cooldown_left[0] = 0.0
	return lanzador.lanzar_pagina_ya(0, Terreno3D.centro_de(objetivo, Terreno3D.y_pies(objetivo)), hacia)


## Corre por esas casillas con las teclas, sin calibrar antes.
func _corre(metas: Array, max_s: float = 9.0) -> void:
	_tecla(KEY_SHIFT, true)
	var t1: float = reloj.t
	for meta: Vector2i in metas:
		while reloj.t - t1 < max_s:
			var a: Vector3 = Terreno3D.centro_de(meta) - jugador.position
			a.y = 0.0
			if a.length() < 0.4 or (meta != metas.back() and celda_jugador() == meta and a.length() < 0.9):
				break
			_tecla(KEY_W, a.z < -0.15)
			_tecla(KEY_S, a.z > 0.15)
			_tecla(KEY_D, a.x > 0.15)
			_tecla(KEY_A, a.x < -0.15)
			await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		_tecla(k, false)
	await avanzar(2)


func _hay_tierra(x: int, y: int) -> bool:
	return bool(get_first_node_in_group("spellcaster").call("hay_tierra_en", _p(x, y)))


func _t_montacargas() -> void:
	print("--- 5. EL MONTACARGAS")
	await _sala(5, "montacargas")
	_ok("5.0 abajo, a ras del suelo", absf(_alto_plataforma()) < 0.3, "%.2f" % _alto_plataforma())
	var rp: BloqueEmpujable3D = _roca("rp")
	var a1: bool = await _arrastra(rp, O, 3)
	var a2: bool = await _arrastra(rp, N, 3)
	await avanzar_s(2.0)
	_ok("5.1 la pequeña sola en el plato no basta", a1 and a2 and _alto_plataforma() < 0.3, "roca %s, %.2f" % [str(_l(rp.celda)), _alto_plataforma()])
	_ok("5.2 y se sube a la plataforma andando", await _llega(_p(7, 5), _p(7, 3)), str(_l(celda_jugador())))
	lanzar("tierra", [], Vector3(-1.0, 0.0, 0.0))
	var alto: float = 0.0
	for i in 36:
		await avanzar_s(0.5)
		if alto < 0.3 and _y() >= 0.3:
			print("   empieza a subir a los %.1f s" % (0.5 * float(i + 1)))
		if _y() > 1.9:
			alto = _y()
			break
		alto = maxf(alto, _y())
	_ok("5.3 solución A: y una piedra de tierra encima la sube", alto > 1.8, "sube hasta %.2f; ahora %s y %.2f" % [alto, str(_l(celda_jugador())), _y()])
	if alto > 1.8:
		# en la Ladera es épico y su ceremonia tarda unos 8 s en dejarlo abierto (medido el 30/12): con 6 s salía como fallo
		_ok("5.4 llega al cofre", await mover_hacia(_p(9, 3), 6.0, 0.15) and await _abre(id + "cofre", 12.0), "%s y %.2f" % [str(_l(celda_jugador())), _y()])
	# nada: la grande sin más sube la plataforma vacía
	await _sala(5, "montacargas")
	var rg: BloqueEmpujable3D = _roca("rg")
	await _tira(rg, E)
	await avanzar_s(5.0)
	_ok("5.5 nada: la grande sola sube la plataforma vacía", _l(rg.celda) == Vector2i(6, 3) and _alto_plataforma() > 1.8, "%s %.2f" % [str(_l(rg.celda)), _alto_plataforma()])
	# 31/12 (MS-1135): no vuelve mientras ella sigue en la sala (el cofre está a 3 casillas del plato); al alejarse, sí, y la sala queda como al principio
	colocar_jugador(_p(9, 5))
	await avanzar_s(6.0)
	_ok("5.51 con ella cerca, la grande no vuelve", _l(rg.celda) == Vector2i(6, 3) and _alto_plataforma() > 1.8, "%s %.2f" % [str(_l(rg.celda)), _alto_plataforma()])
	colocar_jugador(_p(4, 19))
	await avanzar_s(10.0)
	_ok("5.52 al alejarse, la grande vuelve arriba y la plataforma baja", _l(rg.celda) == Vector2i(3, 3) and _alto_plataforma() < 0.3, "%s %.2f" % [str(_l(rg.celda)), _alto_plataforma()])
	# ¿empujar y correr?
	await _sala(5, "montacargas")
	rg = _roca("rg")
	colocar_jugador(_p(2, 3))
	await avanzar(3)
	_tecla(KEY_D, true)
	var t0: float = reloj.t
	while rg.celda == _p(3, 3) and reloj.t - t0 < 6.0:
		await process_frame
	_tecla(KEY_SHIFT, true)
	var t1: float = reloj.t
	for meta in [_p(3, 4), _p(7, 4), _p(7, 3)]:
		while reloj.t - t1 < 9.0:
			var a: Vector3 = Terreno3D.centro_de(meta) - jugador.position
			a.y = 0.0
			if a.length() < 0.35 or (meta == _p(3, 4) and celda_jugador().y >= meta.y) or (meta == _p(7, 4) and celda_jugador() == meta):
				break
			_tecla(KEY_W, a.z < -0.15)
			_tecla(KEY_S, a.z > 0.15)
			_tecla(KEY_D, a.x > 0.15)
			_tecla(KEY_A, a.x < -0.15)
			await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		_tecla(k, false)
	var tc: float = reloj.t - t1
	await avanzar_s(5.0)
	_ok("5.6 nada: empujarla y correr no llega a tiempo", not _arriba(), "corre en %.1f s; roca %s, ella %s y %.2f" % [tc, str(_l(rg.celda)), str(_l(celda_jugador())), _y()])
	# B: el muro de tierra sujeta la grande. Lo pone desde el borde de la cuesta (alcance de colocar: 3 casillas) y todo lo demás va corriendo de verdad.
	await _sala(5, "montacargas")
	rg = _roca("rg")
	_muro(_p(6, 3), _p(4, 2))
	t0 = reloj.t
	await avanzar_s(0.5)
	print("   muro en el plato ", _hay_tierra(6, 3), ", plataforma %.2f" % _alto_plataforma())
	await _corre([_p(2, 2), _p(2, 3)])
	print("   detrás de la roca a los %.1f s: %s" % [reloj.t - t0, str(_l(celda_jugador()))])
	_tecla(KEY_D, true)
	while rg.celda.x < _p(4, 3).x and reloj.t - t0 < 30.0:
		await process_frame
	_tecla(KEY_D, false)
	print("   la roca entra en la cuesta a los %.1f s; muro %s" % [reloj.t - t0, _hay_tierra(6, 3)])
	await _corre([_p(3, 4), _p(6, 4), _p(7, 4), _p(7, 3)])
	var c1: Vector2i = _l(rg.celda)
	var montada: bool = celda_jugador() == _p(7, 3)
	print("   subida a los %.1f s: %s y %.2f; roca %s; muro %s" % [reloj.t - t0, str(_l(celda_jugador())), _y(), str(c1), _hay_tierra(6, 3)])
	while _hay_tierra(6, 3) and reloj.t - t0 < 40.0:
		await process_frame
	print("   el muro se va a los %.1f s" % (reloj.t - t0))
	for i in 70:
		await avanzar_s(0.5)
		if _arriba():
			break
	_ok("5.7 solución B: el muro de tierra la sujeta hasta que se deshace", montada and _arriba(), "roca %s, ella %s y %.2f, a los %.1f s" % [str(_l(rg.celda)), str(_l(celda_jugador())), _y(), reloj.t - t0])


# --- al volver (GondLadera) ----------------------------------------------------------------------------------------------

func _t_vuelta() -> void:
	print("--- 6. AL VOLVER A LA LADERA")
	await _nivel()
	for n in ["inicio", "desde_gondemunde", "a_gondemunde", "sale_arriba"]:
		_ok("6.0 está %s" % n, z.nodo(n) != null)
	for n in ["cats1_rj", "cats4_rj"]:
		z.nodo(n).call("abrir")
	await avanzar_s(2.0)
	guardar = true
	await _nivel()
	guardar = false
	for n in ["cats1_rj", "cats4_rj"]:
		_ok("6.1 %s sigue abierta" % n, bool(z.nodo(n).get("abierta")))
