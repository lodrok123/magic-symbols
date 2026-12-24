extends "res://herramientas/prueba_cuestas.gd"
## 22/12/2026 (Pablo: «Sí, los dos»): los dos sitios de la ruta con cuestas, EN SU NIVEL.
##   calzo ..... Bosque 03 (PuestoLeonardo, cat3): un seto sujeta una roca en una cuesta; se quema (sin flecha), la roca baja a la placa y la reja se queda abierta
##   cornisa ... Bosque 02 (BosqueProto02, cat8): dos goblins en alto y uno abajo; se les tira por el borde con F, con el barril o con la roca
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cuestas_bosques.gd [-- calzo cornisa]

const CALZO := "res://escenas/PuestoLeonardo.tscn"          ## 24/12: el calzo está en el puesto (+53,-21 casillas sobre BosqueCabana)
const CORNISA := "res://escenas/PruebaBosqueProto02.tscn"
var escena: String = CALZO
var guardar: bool = false          ## true = no se borran las flags al recargar (la partida sigue)


func _escenario() -> void:
	var cuales: PackedStringArray = OS.get_cmdline_user_args()
	for t in ["calzo", "cornisa"]:
		if cuales.is_empty() or cuales.has(t):
			await call("_b_" + t)


func _nivel(_escena: String = "") -> void:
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
	await cargar(escena, true)
	z = maqueta.get_node("Puzles") as Puzle3D
	await avanzar_s(1.0)
	var malos: Array = z.avisos.filter(func(a: String) -> bool: return a.contains(id))
	_ok("%s monta sin avisos" % id, malos.is_empty(), str(malos))


# --- Bosque 03: el calzo -------------------------------------------------------------------------------------------------

func _b_calzo() -> void:
	print("--- 1. EL CALZO (Bosque 03)")
	escena = CALZO
	id = "cat3_"
	await _nivel()
	var ro: BloqueEmpujable3D = _roca("roca")
	var rj: Node = z.nodo(id + "reja")
	await avanzar_s(4.0)
	_ok("1.0 el seto sujeta la roca en mitad de la cuesta y la reja está cerrada", ro.celda == Vector2i(58, 30) and not bool(rj.get("abierta")), str(ro.celda))
	_ok("1.1 se llega andando desde la senda", await _llega(Vector2i(63, 33), Vector2i(63, 30)), str(celda_jugador()))
	await _llega(Vector2i(66, 30), Vector2i(67, 30))
	_ok("1.2 pegada a la reja, con E, no se abre el cofre", not await _abre(id + "cofre"))
	# sin flecha: el toque, el haz y el muro queman el seto
	for caso in [["toque", [], Vector2i(59, 31)], ["haz", ["linea_x"], Vector2i(62, 30)], ["muro", ["linea_z"], Vector2i(60, 30)]]:
		if caso[0] != "toque":
			await _nivel()
			ro = _roca("roca")
			rj = z.nodo(id + "reja")
		await lanzar_a_celda("fuego", caso[1], Vector2i(59, 30), caso[2])
		await avanzar_s(1.2)
		colocar_jugador(Vector2i(63, 32))
		await avanzar_s(8.0)
		_ok("1.3 con %s de fuego se quema el seto, la roca baja a la placa y la reja se abre" % caso[0], ro.celda == Vector2i(60, 30) and bool(rj.get("abierta")), str(ro.celda))
	var paso: bool = await _llega(Vector2i(63, 31), Vector2i(67, 30))
	await mover_hacia(Vector2i(67, 29), 6.0, 0.08)
	var ab: bool = await _abre(id + "cofre", 6.0)
	_ok("1.4 y se llega andando al cofre", paso and ab, "paso %s, cofre %s, en %s, a %.2f u" % [paso, ab, str(celda_jugador()), _distancia(z.nodo(id + "cofre"))])
	guardar = true
	await _nivel()
	guardar = false
	_ok("1.5 al volver al nivel, la reja sigue abierta", bool(z.nodo(id + "reja").get("abierta")))
	# sin fuego: sacarla de lado
	await _nivel()
	ro = _roca("roca")
	colocar_jugador(Vector2i(58, 29))
	await avanzar(3)
	var e: bool = ro.empujar(S, true)
	await avanzar_s(5.0)
	_ok("1.6 empujada de lado en la cuesta, se va abajo sola", e and ro.celda == Vector2i(60, 31), str(ro.celda))
	var s: bool = await _arrastra(ro, N, 1)
	await avanzar_s(1.0)
	_ok("1.7 y de ahí, empujando, a la placa", s and bool(z.nodo(id + "reja").get("abierta")), str(ro.celda))


# --- Bosque 02: la cornisa -----------------------------------------------------------------------------------------------

func _gente() -> Array:
	var res: Array = []
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and is_instance_valid(n) and not (n as Combate3D).muerto and Rect2i(13, 42, 12, 7).has_point(Terreno3D.celda_de((n as Combate3D).global_position)):
			res.append(n)
	return res


func _pon(e: Combate3D, c: Vector2i, dz: float = 0.0) -> void:
	e.position = Terreno3D.centro_de(c, Cuestas.y_centro(c)) + Vector3(0.0, 0.0, dz)
	e.stun_timer = 30.0


func _b_cornisa() -> void:
	print("--- 2. LA CORNISA (Bosque 02)")
	escena = CORNISA
	id = "cat8_"
	await _nivel()
	var alto: float = Terreno3D.alto_suelo + 0.5
	var g: Array = _gente()
	var arriba: Array = g.filter(func(e: Combate3D) -> bool: return e.position.y > alto)
	var abajo: Array = g.filter(func(e: Combate3D) -> bool: return e.position.y <= alto)
	_ok("2.0 dos goblins en alto y uno abajo", arriba.size() == 2 and abajo.size() == 1, str(g.map(func(e: Combate3D) -> Vector2i: return Terreno3D.celda_de(e.position))))
	if arriba.size() < 2 or abajo.is_empty():
		return
	jugador.set("vida", 9999.0)
	for e: Combate3D in g:
		e.stun_timer = 60.0
	_ok("2.1 el cofre no está hasta limpiar la cornisa", bool(z.nodo(id + "cofre").get("es_oculto")))
	# F de verdad, desde el fondo de la cornisa
	var a: Combate3D = arriba[0]
	_pon(a, Vector2i(19, 45))
	colocar_jugador(Vector2i(19, 44))
	await avanzar(3)
	var v0: float = a.health
	var golpes: int = 0
	while golpes < 4 and a.position.y > alto and not a.muerto:
		golpes += 1
		GolpeCuerpo.impactar(jugador, Vector3(0, 0, 1))
		await avanzar_s(1.2)
	_ok("2.2 a golpes F cae por el borde y le duele", a.caidas_nivel == 1 and a.position.y < alto and a.health < v0, "%d golpes, vida %.0f -> %.0f, en %s" % [golpes, v0, a.health, str(Terreno3D.celda_de(a.position))])
	# la roca del borde encima del de abajo
	var b: Combate3D = abajo[0]
	_pon(b, Vector2i(20, 46))
	_pon(arriba[1], Vector2i(22, 43))
	_pon(a, Vector2i(24, 47))
	await avanzar(2)
	v0 = b.health
	var rg: BloqueEmpujable3D = _roca("roca")
	colocar_jugador(Vector2i(20, 44))
	await avanzar(3)
	var emp: bool = rg.empujar(S, true)
	await _quieta(rg)
	_ok("2.3 la roca del borde aplasta al de abajo", emp and b.health < v0 - 5.0, "vida %.0f -> %.0f, roca %s" % [v0, b.health, str(rg.celda)])
	# el barril contra el de arriba, de un golpe F
	var c: Combate3D = arriba[1]
	_pon(c, Vector2i(19, 44))
	await avanzar(2)
	v0 = c.health
	var ba: Barril3D = _b(id + "barril")
	var ok: bool = await _golpe(ba, E)
	await _hasta_parar(ba)
	_ok("2.4 el barril, de un golpe, rueda hasta el de arriba y le da", ok and c.health < v0, "vida %.0f -> %.0f, barril %s, goblin %s" % [v0, c.health, str(ba.celda), str(Terreno3D.celda_de(c.position))])
	# limpiar y cobrar
	for e: Combate3D in _gente():
		e.stun_timer = 0.0
		e.receive_damage(9999.0)
	await avanzar_s(3.0)
	_ok("2.5 con los tres vencidos sale el cofre", not bool(z.nodo(id + "cofre").get("es_oculto")))
	_ok("2.6 y se llega andando por la rampa", await _llega(Vector2i(14, 48), Vector2i(15, 48)) and await mover_hacia(Vector2i(15, 45), 9.0, 0.3) and await mover_hacia(Vector2i(18, 45), 9.0, 0.3) and await mover_hacia(Vector2i(18, 44), 9.0, 0.1) and await _abre(id + "cofre", 6.0), str(celda_jugador()))
	_ok("2.7 el claro se cruza sin subir: del noroeste al vado", await _llega(Vector2i(13, 42), Vector2i(13, 47)) and await mover_hacia(Vector2i(16, 48), 9.0, 0.4) and await mover_hacia(Vector2i(16, 51), 12.0, 0.4), str(celda_jugador()))
	_ok("2.8 y del este al vado", await _llega(Vector2i(24, 47), Vector2i(17, 48)), str(celda_jugador()))
	# el de abajo sube por la rampa
	await _nivel()
	jugador.set("vida", 9999.0)
	b = null
	for e: Combate3D in _gente():
		if e.position.y <= alto:
			b = e
		else:
			e.stun_timer = 99.0
	colocar_jugador(Vector2i(18, 44))
	b.objetivo = jugador
	var t0: float = reloj.t
	while reloj.t - t0 < 60.0 and b.position.y < Terreno3D.alto_suelo + 0.9:
		await process_frame
	_ok("2.9 el de abajo sube a por ella por la rampa", b.position.y >= Terreno3D.alto_suelo + 0.9, "en %.1f s, en %s" % [reloj.t - t0, str(Terreno3D.celda_de(b.position))])
