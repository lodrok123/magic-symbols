extends "res://herramientas/escenario_base.gd"
## 21/12/2026 · CHOQUES (docs/PROPUESTA_FISICA_2026-12-21.md, tanda 1; `nucleo/choques_3d.gd`). En la Sala del Empuje, zona abierta (9..15, 4..7), con goblins sin IA:
##   0 las cuentas: el barrido, el reparto por masa y la fuerza que pide cada roca.
##   1 un goblin lanzado contra otro: chocan, no se atraviesan, los dos pierden vida y el segundo sale empujado. Con el interruptor apagado, lo de antes.
##   2 dos goblins que salen juntos del mismo empujón no chocan entre ellos; contra un cuerpo pesado, el ligero rebota y el pesado apenas se mueve; con otro detrás, cadena.
##   3 la previsión del empuje para donde para el de verdad.
##   4 un goblin lanzado mueve la roca pequeña; la mediana solo con mucha fuerza; el bloque de piedra nunca.
##   5 la explosión aparta la roca hacia fuera del barril; la de la diagonal y el bloque de piedra se quedan.
##   6 lo lanzado con G choca con el muro y cae delante; sin muro llega; por encima de una roca vuela.
##   7 la roca empujada andando al agua se hunde y vuelve a su casilla.
##   8 (22/12) el barril golpeado rueda hasta chocar, encendido explota al llegar, rompe jarrones, le pasa el golpe a otro barril y vuelve si se pierde.
##   9 (22/12) el jabalí: su embestida aparta goblins y manda rodando un barril, y la explosión le rompe la barda o le hiere.
##   10 (22/12) el peso común: barril, goblin y jabalí pesan en la placa; la jugadora, no.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_choques.gd

const Choques = preload("res://nucleo/choques_3d.gd")
const Rodar = preload("res://objetos/rodar_3d.gd")
const Peso = preload("res://nucleo/peso_3d.gd")
const ESTE := Vector2i(1, 0)


func _bloque(c: Vector2i, material: String, tam: String = "") -> BloqueEmpujable3D:
	var b := BloqueEmpujable3D.new()
	b.preparar(c, material, maqueta, tam)
	maqueta.add_child(b)
	return b


func _fuera(n: Node3D, celdas: Array = []) -> void:
	if n != null and is_instance_valid(n):
		n.queue_free()
	await avanzar(3)
	for c in celdas:
		Terreno3D.liberar_celda(c)


func _goblin(c: Vector2i, masa: float = 1.0) -> Combate3D:
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var modelo := Pj3D.new()
	maqueta.add_child(modelo)
	modelo.cargar("goblin_warrior_chibi")
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	modelo.set_alto(0.85)
	modelo.position = p
	var g: Combate3D = Combate3D.equipar(modelo, maqueta as Node3D, jugador as Jugador3D, lanzador)
	g.altura = 0.85
	g.quieto = true
	g.position = p
	g.casa = p
	g.masa = masa
	g.vida_max = 100.0
	g.health = 100.0
	return g


## Empuja a `a` hacia el este y deja pasar 1,5 s: la distancia mínima entre los dos centros mientras tanto.
func _lanzar_goblin(a: Combate3D, z: Combate3D, fuerza: float) -> float:
	a.push(Vector3.RIGHT, fuerza, true)
	var menor: float = 99.0
	var t0: float = reloj.t
	while reloj.t - t0 < 1.5:
		await process_frame
		if z != null:
			menor = minf(menor, a.global_position.distance_to(z.global_position))
	return menor


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	_cuentas()
	await cargar("res://escenas/PruebaSalaEmpuje.tscn", true)
	if lanzador == null:
		return
	(jugador as Jugador3D).vida = 100000.0
	colocar_jugador(Vector2i(2, 6))
	_ok("0.4 los nueve interruptores vienen encendidos", Choques.RODAR and Choques.JABALI and Choques.PESO_COMUN and Choques.ROMPE and Choques.GENTE and Choques.ROCAS and Choques.EXPLOSION and Choques.LANZABLES and Choques.ROCA_AGUA)
	await _gente()
	await _rocas()
	await _explosion()
	await _lanzables()
	await _agua()
	await _rodar()
	await _jabali()
	await _peso()


func _cuentas() -> void:
	_ok("0.1 el barrido ve un cuerpo entre el principio y el final del paso", is_equal_approx(Choques.toque(Vector3.ZERO, Vector3(4, 0, 0), Vector3(2, 0, 0), 0.5), 0.375))
	_ok("0.1 …y no uno a un lado ni uno del que se aleja", Choques.toque(Vector3.ZERO, Vector3(4, 0, 0), Vector3(2, 0, 1), 0.5) == INF and Choques.toque(Vector3.ZERO, Vector3(4, 0, 0), Vector3(-0.3, 0, 0), 0.5) == INF)
	var r: Dictionary = Choques.reparto(10.0, 1.0, 1.0)
	_ok("0.2 a masas iguales el que llega conserva menos de lo que da", is_equal_approx(float(r["pierde"]), 6.5) and is_equal_approx(float(r["gana"]), 6.5))
	var p: Dictionary = Choques.reparto(10.0, 1.0, 3.3)
	_ok("0.2 y la cantidad de movimiento se conserva con masas distintas", is_equal_approx(float(p["pierde"]) * 1.0, float(p["gana"]) * 3.3) and float(p["gana"]) < 3.1, str(p))
	_ok("0.3 la roca pequeña pide menos fuerza que la mediana y el bloque de piedra no cede", Choques.mueve_roca(6.0, 1.0, 1) and not Choques.mueve_roca(6.0, 1.0, 2) and Choques.mueve_roca(20.0, 1.0, 2) and not Choques.mueve_roca(99.0, 1.0, 3))


func _gente() -> void:
	print("--- 1-3. enemigo contra enemigo")
	# 1 · antes y ahora
	for ahora in [false, true]:
		Choques.GENTE = ahora
		var a: Combate3D = _goblin(Vector2i(10, 5))
		var z: Combate3D = _goblin(Vector2i(11, 5))
		await avanzar(5)
		var xz: float = z.global_position.x
		var radios: float = a._radio_cuerpo() + z._radio_cuerpo()
		var menor: float = await _lanzar_goblin(a, z, 4500.0)
		var info: String = "mínima %.2f u (radios %.2f) · z se mueve %.2f u · vidas %.1f y %.1f" % [menor, radios, z.global_position.x - xz, a.health, z.health]
		if not ahora:
			_ok("1.0 apagado: lo atraviesa y el otro ni se entera (lo de antes)", menor < radios * 0.5 and z.global_position.x - xz < 0.05 and is_equal_approx(z.health, 100.0), info)
		else:
			_ok("1.1 chocan sin atravesarse", menor >= radios - 0.06, info)
			_ok("1.2 el segundo sale empujado hacia delante y va por delante del primero", z.global_position.x - xz > 0.5 and z.global_position.x > a.global_position.x, info)
			_ok("1.3 los dos pierden vida", a.health < 100.0 and z.health < 100.0, info)
			_ok("1.4 y no más de lo que tocaría por un choque (o un choque y la pared)", a.health >= 100.0 - Choques.DANO_MAX * 2.0 - 15.0 and z.health >= 100.0 - Choques.DANO_MAX - 15.0, info)
		await _fuera(a)
		await _fuera(z)
	# 2 · juntos en el mismo empujón
	var j1: Combate3D = _goblin(Vector2i(9, 5))
	var j2: Combate3D = _goblin(Vector2i(10, 5))
	await avanzar(5)
	j1.push(Vector3.RIGHT, 2200.0, true)
	j2.push(Vector3.RIGHT, 2200.0, true)
	await avanzar_s(1.5)
	_ok("2.1 los que salen juntos no chocan entre ellos", j1.choques_cuerpo == 0 and j2.choques_cuerpo == 0 and is_equal_approx(j1.health, 100.0) and is_equal_approx(j2.health, 100.0))
	await _fuera(j1)
	await _fuera(j2)
	# 2.2 · contra un cuerpo que pesa 3,3
	var li: Combate3D = _goblin(Vector2i(10, 5))
	var pe: Combate3D = _goblin(Vector2i(11, 5), 3.3)
	await avanzar(5)
	var xp: float = pe.global_position.x
	await _lanzar_goblin(li, pe, 4500.0)
	var mov_p: float = pe.global_position.x - xp
	_ok("2.2 el pesado se mueve poco y el ligero no pasa", mov_p > 0.05 and mov_p < 1.6 and li.global_position.x < pe.global_position.x, "el pesado %.2f u" % mov_p)
	await _fuera(li)
	await _fuera(pe)
	# 2.3 · uno al que no mueve nadie es una pared
	var lg: Combate3D = _goblin(Vector2i(10, 5))
	var pl: Combate3D = _goblin(Vector2i(11, 5))
	pl.empujable_golpe = false
	await avanzar(5)
	xp = pl.global_position.x
	await _lanzar_goblin(lg, pl, 4500.0)
	_ok("2.3 contra uno plantado choca como contra una pared", lg.choques_pared >= 1 and lg.health < 100.0 and absf(pl.global_position.x - xp) < 0.01 and is_equal_approx(pl.health, 100.0), "vida %.1f" % lg.health)
	await _fuera(lg)
	await _fuera(pl)
	# 2.4 · cadena de tres
	var c1: Combate3D = _goblin(Vector2i(10, 5))
	var c2: Combate3D = _goblin(Vector2i(11, 5))
	var c3: Combate3D = _goblin(Vector2i(12, 5))
	await avanzar(5)
	var x3: float = c3.global_position.x
	await _lanzar_goblin(c1, null, 5000.0)
	_ok("2.4 bolos: el tercero también se mueve y siguen en orden", c3.global_position.x - x3 > 0.3 and c1.global_position.x < c2.global_position.x and c2.global_position.x < c3.global_position.x, "%.2f u" % (c3.global_position.x - x3))
	for g in [c1, c2, c3]:
		await _fuera(g)
	# 3 · la previsión
	var p1: Combate3D = _goblin(Vector2i(10, 5))
	var p2: Combate3D = _goblin(Vector2i(11, 5))
	await avanzar(5)
	var prev: Dictionary = p1.prever_empuje([Vector3.RIGHT * p1.v0_de_empuje(2200.0, true)], 1.0 / 30.0)
	await _lanzar_goblin(p1, p2, 2200.0)
	var dif: float = p1.global_position.distance_to(prev["destino"])
	_ok("3.1 la previsión sabe que choca y acierta dónde para", prev.get("choca_con") == p2 and dif < 0.3, "a %.2f u de lo previsto" % dif)
	await _fuera(p1)
	await _fuera(p2)


func _rocas() -> void:
	print("--- 4. contra las rocas")
	for f in [["roca", "pequena", 4500.0, true], ["roca", "mediana", 2200.0, false], ["roca", "mediana", 9000.0, true], ["piedra", "", 9000.0, false]]:
		var a: Combate3D = _goblin(Vector2i(10, 5))
		var b: BloqueEmpujable3D = _bloque(Vector2i(12, 5), f[0], f[1])
		await avanzar(5)
		await _lanzar_goblin(a, null, f[2])
		await avanzar_s(0.5)
		_ok("4 %s %s con fuerza %.0f: %s" % [f[0], f[1], f[2], "sale una casilla" if f[3] else "se queda"], b.celda == (Vector2i(13, 5) if f[3] else Vector2i(12, 5)) and not b.moviendo, "acaba en %s · vida %.1f" % [str(b.celda), a.health])
		await _fuera(a)
		await _fuera(b, [b.celda])


func _barril(c: Vector2i) -> Barril3D:
	var br := Barril3D.new()
	br.preparar(c)
	maqueta.add_child(br)
	br.global_position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	return br


func _explosion() -> void:
	print("--- 5. la explosión")
	for ahora in [false, true]:
		Choques.EXPLOSION = ahora
		var br: Barril3D = _barril(Vector2i(12, 5))
		var este: BloqueEmpujable3D = _bloque(Vector2i(13, 5), "roca", "mediana")
		var sur: BloqueEmpujable3D = _bloque(Vector2i(12, 6), "roca", "pequena")
		var diag: BloqueEmpujable3D = _bloque(Vector2i(11, 6), "roca", "pequena")
		var norte: BloqueEmpujable3D = _bloque(Vector2i(11, 5), "piedra")
		await avanzar(5)
		br.encender()
		await avanzar_s(3.2)
		var donde: String = "este %s · sur %s · diagonal %s · piedra %s" % [str(este.celda), str(sur.celda), str(diag.celda), str(norte.celda)]
		if ahora:
			_ok("5.1 aparta la mediana y la pequeña hacia fuera", br.explotado and este.celda == Vector2i(14, 5) and sur.celda == Vector2i(12, 7) and br.rocas_apartadas == 2, donde)
			_ok("5.2 la diagonal y el bloque de piedra se quedan", diag.celda == Vector2i(11, 6) and norte.celda == Vector2i(11, 5), donde)
		else:
			_ok("5.0 apagado: ninguna se mueve (lo de antes)", br.explotado and este.celda == Vector2i(13, 5) and sur.celda == Vector2i(12, 6), donde)
		for b in [este, sur, diag, norte]:
			await _fuera(b, [b.celda])
		await _fuera(br, [Vector2i(12, 5)])


## Lanza una bomba de resina de `desde` a `hasta` y devuelve dónde cae y cuántos fotogramas pasó dentro de `muro`.
func _tirar(desde: Vector2i, hasta: Vector2i, muro: Vector2i) -> Dictionary:
	var lz := Lanzable3D.new()
	lz.objeto = "bomba_resina"
	lz.lanz = lanzador
	lz.jugador = jugador
	lz.desde = Terreno3D.centro_de(desde, Terreno3D.y_pies(desde)) + Vector3(0.0, 1.1, 0.0)
	lz.hasta = Terreno3D.centro_de(hasta, Terreno3D.y_pies(hasta))
	lz.mirar_muros()
	maqueta.add_child(lz)
	var r: Dictionary = {"celda": Vector2i(-1, -1), "dentro": 0}
	lz.aterrizo.connect(func(_x: Dictionary) -> void: r["celda"] = Terreno3D.celda_de(lz.position))
	var t0: float = reloj.t
	while r["celda"] == Vector2i(-1, -1) and reloj.t - t0 < 4.0:
		await process_frame
		if is_instance_valid(lz) and Terreno3D.celda_de(lz.position) == muro:
			r["dentro"] = int(r["dentro"]) + 1
	return r


func _lanzables() -> void:
	print("--- 6. lo lanzado con G")
	var muro := Vector2i(16, 5)
	Choques.LANZABLES = false
	var antes: Dictionary = await _tirar(Vector2i(13, 5), Vector2i(17, 5), muro)
	_ok("6.0 apagado: cruza el muro (lo de antes)", antes["celda"] == Vector2i(17, 5) and int(antes["dentro"]) > 1, str(antes))
	Choques.LANZABLES = true
	var ahora: Dictionary = await _tirar(Vector2i(13, 5), Vector2i(17, 5), muro)
	_ok("6.1 choca con el muro y cae en la casilla de delante", ahora["celda"] == Vector2i(15, 5) and int(ahora["dentro"]) <= 1, str(ahora))
	var libre: Dictionary = await _tirar(Vector2i(10, 5), Vector2i(14, 5), muro)
	_ok("6.2 sin nada en medio llega donde se apunta", libre["celda"] == Vector2i(14, 5), str(libre))
	var b: BloqueEmpujable3D = _bloque(Vector2i(12, 5), "roca", "mediana")
	await avanzar(5)
	var sobre: Dictionary = await _tirar(Vector2i(10, 5), Vector2i(14, 5), muro)
	_ok("6.3 por encima de una roca vuela", sobre["celda"] == Vector2i(14, 5), str(sobre))
	await _fuera(b, [b.celda])
	var puerta: Dictionary = await _tirar(Vector2i(6, 6), Vector2i(10, 6), Vector2i(8, 6))
	_ok("6.4 una puerta cerrada también lo para", puerta["celda"] == Vector2i(7, 6), str(puerta))


func _agua() -> void:
	print("--- 7. la roca al agua")
	var orilla := Vector2i(26, 3)
	for ahora in [false, true]:
		Choques.ROCA_AGUA = ahora
		var r: BloqueEmpujable3D = _bloque(orilla, "roca", "mediana")
		await avanzar(3)
		var cedio: bool = r.empujar(ESTE, true)
		if ahora:
			_ok("7.1 empujada andando al agua, se hunde", cedio and r.hundimientos == 1 and r.hundido_en_lava)
			await avanzar_s(BloqueEmpujable3D.T_HUNDIDO + 0.5)
			_ok("7.2 y vuelve a su casilla, empujable otra vez", r.celda == orilla and not r.hundido_en_lava and r.is_in_group("empujable"))
			var h: BloqueEmpujable3D = _bloque(Vector2i(26, 2), "hielo")
			await avanzar(3)
			_ok("7.3 el bloque de hielo no se hunde", not h.empujar(ESTE, true) and h.hundimientos == 0)
			await _fuera(h, [h.celda])
		else:
			_ok("7.0 apagado: no cede (lo de antes)", not cedio and r.hundimientos == 0)
		await _fuera(r, [r.celda])


func _quieto_rodando(br: Barril3D) -> void:
	var t0: float = reloj.t
	while is_instance_valid(br) and Rodar.de(br) != null and Rodar.de(br).rodando and reloj.t - t0 < 8.0:
		await process_frame


func _rodar() -> void:
	print("--- 8. el barril rueda")
	Choques.RODAR = false
	var br: Barril3D = _barril(Vector2i(10, 5))
	await avanzar(3)
	_ok("8.0 apagado: el golpe no lo mueve (lo de antes)", not Rodar.golpear(br, ESTE) and br.celda == Vector2i(10, 5))
	Choques.RODAR = true
	colocar_jugador(Vector2i(9, 5))
	await avanzar(3)
	var res: Dictionary = GolpeCuerpo.impactar(jugador, Vector3.RIGHT)
	await _quieto_rodando(br)
	_ok("8.1 con F rueda hasta el muro, ocupa su casilla y suelta la de antes", int(res["barriles"]) == 1 and br.celda == Vector2i(15, 5) and Rodar.de(br).paro == "muro" and Terreno3D.bloqueada(Vector2i(15, 5)) and not Terreno3D.bloqueada(Vector2i(10, 5)) and not br.explotado, "%s · %s" % [str(br.celda), Rodar.de(br).paro])
	_ok("8.2 pegado al muro no se mueve, y encendido tampoco explota por eso", not Rodar.golpear(br, ESTE) and not br.explotado)
	colocar_jugador(Vector2i(2, 6))
	await avanzar_s(Rodar.T_ABANDONADO + 3.0)
	_ok("8.3 lejos de la jugadora vuelve a su sitio del mapa", br.celda == Vector2i(10, 5) and Terreno3D.bloqueada(Vector2i(10, 5)) and not Terreno3D.bloqueada(Vector2i(15, 5)), str(br.celda))
	# contra un goblin, sin encender
	var g: Combate3D = _goblin(Vector2i(13, 5))
	await avanzar(3)
	Rodar.golpear(br, ESTE)
	await _quieto_rodando(br)
	await avanzar_s(1.0)
	_ok("8.4 contra un goblin: lo empuja, le hace daño y se para", Rodar.de(br).paro == "enemigo" and g.health < 100.0 and g.health > 60.0 and g.global_position.x > Terreno3D.centro_de(Vector2i(13, 5)).x + 0.3 and not br.explotado, "vida %.1f · barril en %s" % [g.health, str(br.celda)])
	await _fuera(g)
	await _fuera(br, [br.celda])
	# encendido
	br = _barril(Vector2i(10, 5))
	g = _goblin(Vector2i(13, 5))
	await avanzar(3)
	br.encender(9.0)
	Rodar.golpear(br, ESTE)
	await _quieto_rodando(br)
	await avanzar(3)
	_ok("8.5 encendido explota al llegar al goblin, no antes ni donde estaba", br.explotado and br.golpeados.has(g) and g.health <= 70.0 and br.global_position.x > Terreno3D.centro_de(Vector2i(11, 5)).x, "x %.1f · vida %.1f" % [br.global_position.x, g.health])
	var libres: bool = true
	for x in range(10, 16):
		libres = libres and not Terreno3D.bloqueada(Vector2i(x, 5))
	_ok("8.6 no deja casillas bloqueadas", libres)
	await avanzar_s(Rodar.T_VUELVE_EXPLOTADO + 1.5)
	_ok("8.7 el que explota fuera de su sitio vuelve entero a él", not br.explotado and br.celda == Vector2i(10, 5) and br._cuerpo.visible and Terreno3D.bloqueada(Vector2i(10, 5)))
	await _fuera(g)
	# otro barril
	var b2: Barril3D = _barril(Vector2i(12, 5))
	await avanzar(3)
	Rodar.golpear(br, ESTE)
	await _quieto_rodando(br)
	await _quieto_rodando(b2)
	_ok("8.8 le pasa el golpe a otro barril", br.celda == Vector2i(11, 5) and b2.celda == Vector2i(15, 5), "%s y %s" % [str(br.celda), str(b2.celda)])
	await _fuera(br, [br.celda])
	await _fuera(b2, [b2.celda])
	# un jarrón en medio, por un goblin lanzado
	br = _barril(Vector2i(11, 6))
	var ja := Rompible3D.new()
	ja.preparar(Vector2i(13, 6), "jarron", "", 0, false, "", maqueta)
	maqueta.add_child(ja)
	g = _goblin(Vector2i(10, 6))
	await avanzar(3)
	g.push(Vector3.RIGHT, 4500.0, true)
	await avanzar_s(0.5)
	await _quieto_rodando(br)
	_ok("8.9 un goblin lanzado contra el barril lo pone a rodar, y rompe el jarrón del camino", ja.roto_ya and br.celda == Vector2i(15, 6), "%s · jarrón roto %s" % [str(br.celda), str(ja.roto_ya)])
	await _fuera(g)
	await _fuera(br, [br.celda])
	# las mechas, a cinco casillas del muro (puzle «La pólvora que rueda», docs/conceptos/fisica_ruta)
	for caso in [["la larga del toque (3,2 s) llega al muro", Barril3D.T_MECHA_TOQUE, true], ["la normal (1,2 s) se acaba a mitad de camino", Barril3D.T_MECHA, false]]:
		br = _barril(Vector2i(10, 5))
		await avanzar(3)
		br.encender(float(caso[1]))
		Rodar.golpear(br, ESTE)
		var n_f: int = 0
		while not br.explotado and n_f < 300:
			n_f += 1
			await process_frame
		var x_f: float = (br.global_position.x - Terreno3D.centro_de(Vector2i(10, 5)).x) / Terreno3D.casilla
		_ok("8.11 " + String(caso[0]), (x_f >= 4.0) if bool(caso[2]) else (x_f > 1.0 and x_f < 3.5), "%.1f casillas" % x_f)
		await _fuera(br, [Vector2i(10, 5), br.celda])
	# al agua
	br = _barril(Vector2i(25, 3))
	await avanzar(3)
	Rodar.golpear(br, ESTE)
	await _quieto_rodando(br)
	_ok("8.10 en el agua se pierde", Rodar.de(br).paro == "agua" and not br.visible)
	await avanzar_s(Rodar.T_VUELVE + 1.5)
	_ok("8.10 …y vuelve a su sitio", br.visible and br.celda == Vector2i(25, 3) and br.is_in_group(Barril3D.GRUPO_BARRILES))
	await _fuera(br, [br.celda])


func _verraco(c: Vector2i) -> Verraco3D:
	var v := Verraco3D.new()
	v.preparar(c, "e", 100.0, maqueta, "madera")
	maqueta.add_child(v)
	return v


func _jabali() -> void:
	print("--- 9. el jabalí")
	var v: Verraco3D = _verraco(Vector2i(9, 5))
	var g: Combate3D = _goblin(Vector2i(11, 5))
	var br: Barril3D = _barril(Vector2i(13, 5))
	await avanzar(5)
	v.dir = Vector3.RIGHT
	v._queda_u = 30.0
	v._apartados.clear()
	v._cambiar(Verraco3D.Fase.EMBISTE)
	await avanzar_s(1.5)
	await _quieto_rodando(br)
	_ok("9.1 la embestida aparta al goblin y sigue", v.enemigos_apartados == 1 and g.health < 100.0, "vida %.1f" % g.health)
	_ok("9.2 se estrella contra el barril: pierde una placa y el barril sale rodando", v.choques == 1 and v.placas_rotas == 1 and br.celda == Vector2i(15, 5), "%s" % str(br.celda))
	await _fuera(g)
	await _fuera(br, [br.celda])
	v.set_physics_process(false)
	v.global_position = Terreno3D.centro_de(Vector2i(12, 5), 0.0)
	br = _barril(Vector2i(11, 5))
	await avanzar(3)
	br.encender(0.2)
	await avanzar_s(0.6)
	_ok("9.3 la explosión le agrieta la barda y lo aturde", v.agrietada and not v.sin_armadura and v.fase == Verraco3D.Fase.ATURDIDO and is_equal_approx(v.vida, v.vida_max))
	await _fuera(br, [Vector2i(11, 5)])
	br = _barril(Vector2i(11, 5))
	await avanzar(3)
	br.encender(0.2)
	await avanzar_s(0.6)
	await _fuera(br, [Vector2i(11, 5)])
	_ok("9.4 la segunda se la tira", v.sin_armadura and is_equal_approx(v.vida, v.vida_max))
	br = _barril(Vector2i(11, 5))
	await avanzar(3)
	br.encender(0.2)
	await avanzar_s(0.6)
	_ok("9.5 sin barda, le hiere", v.vida < v.vida_max, "vida %.1f" % v.vida)
	await _fuera(br, [Vector2i(11, 5)])
	await _fuera(v)
	await _arrolla()


## 31/12/2026 (Pablo: «que la carga del jabali pueda dañar a los mismos sumicios»): les quita lo mismo que a la jugadora, también a uno cubierto de frente con la tapadera.
func _arrolla() -> void:
	var quitado: Dictionary = {}
	for caso in ["sin escudo", "madera", "metal"]:
		var c := Vector2i(12, 5)
		var g: Combate3D = _goblin(c) if caso == "sin escudo" else Escudo3D.invocar_goblin_escudo(maqueta as Node3D, Terreno3D.centro_de(c, Terreno3D.y_pies(c)), jugador as Jugador3D, lanzador, caso)
		g.quieto = true
		g.vida_max = 100.0
		g.health = 100.0
		g.mirada = Vector3.LEFT
		g.pj.mirar(g.mirada, 1.0)
		await avanzar_s(0.3)
		var cubierto: bool = g.escudo != null and g.escudo.esta_activo() and g.escudo.es_de_frente(Vector3.RIGHT)
		var v: Verraco3D = _verraco(Vector2i(9, 5))
		await avanzar(3)
		v.dir = Vector3.RIGHT
		v._queda_u = 9.0
		v._cambiar(Verraco3D.Fase.EMBISTE)
		var t0: float = reloj.t
		while reloj.t - t0 < 2.0 and v.enemigos_apartados == 0:
			await process_frame
		await avanzar(3)
		quitado[caso] = 100.0 - g.health
		_ok("9.6 la embestida hiere al sumicio (%s)" % caso, v.enemigos_apartados == 1 and g.health < 100.0 and cubierto == (caso != "sin escudo"), "le quita %.1f, cubierto %s" % [quitado[caso], cubierto])
		await _fuera(g)
		await _fuera(v)
	_ok("9.7 el escudo no le rebaja nada", is_equal_approx(quitado["sin escudo"], quitado["madera"]) and is_equal_approx(quitado["sin escudo"], quitado["metal"]), str(quitado))
	_ok("9.8 le quita más que antes (15 menos su defensa)", float(quitado["sin escudo"]) > 15.0, "de %.0f" % Verraco3D.DANO_EMBESTIDA)


func _peso() -> void:
	print("--- 10. un solo peso")
	var c := Vector2i(12, 6)
	colocar_jugador(c)
	await avanzar(3)
	_ok("10.1 la jugadora no pesa", Peso.en_casilla(self, c) == 0)
	colocar_jugador(Vector2i(2, 6))
	var g: Combate3D = _goblin(c)
	await avanzar(3)
	Choques.PESO_COMUN = false
	var antes: int = Peso.en_casilla(self, c)
	Choques.PESO_COMUN = true
	_ok("10.2 un goblin pesa 1 (antes 0)", antes == 0 and Peso.en_casilla(self, c) == 1)
	await _fuera(g)
	var br: Barril3D = _barril(c)
	await avanzar(3)
	_ok("10.3 un barril pesa 1", Peso.en_casilla(self, c) == 1)
	await _fuera(br, [c])
	var v: Verraco3D = _verraco(c)
	v.set_physics_process(false)
	await avanzar(3)
	_ok("10.4 el jabalí pesa 3", Peso.en_casilla(self, c) == 3)
	await _fuera(v)
	var r: BloqueEmpujable3D = _bloque(c, "roca", "mediana")
	await avanzar(3)
	_ok("10.5 la roca mediana, 2, como siempre", Peso.en_casilla(self, c) == 2)
	await _fuera(r, [r.celda])
	var ro: BloqueEmpujable3D = _bloque(Vector2i(10, 5), "roca", "mediana")
	var ja := Rompible3D.new()
	ja.preparar(Vector2i(11, 5), "jarron", "", 0, false, "", maqueta)
	maqueta.add_child(ja)
	await avanzar(3)
	_ok("10.6 una roca empujada rompe el jarrón y pasa", ro.empujar(ESTE) and ja.roto_ya)
	await avanzar_s(3.0)
	await _fuera(ro, [ro.celda])
