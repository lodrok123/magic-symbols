extends "res://herramientas/prueba_canouro_ruta_especiales.gd"
## 01/01/2027 · EL CANOURO DE LA RUTA RESPONDE MÁS EN LA FASE 2: decide con lo que ella ha hecho, echa el aliento al levantarse, no ruge solo, huye a la antorcha lejana, la manada
## acaba en un salto de verdad (y se corta), la caída dura 3,5 s, y el rugido de la última llama apaga el fuego que ella tenga en el aire. Con `ESPECIALES = false`, lo de antes.
## Aparte de prueba_canouro_ruta_especiales.gd para que corran a la vez.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_canouro_ruta_fase2.gd


func _escenario() -> void:
	kit_de_pruebas = false
	seed(31)
	Partida.carpeta = "user://fraga_canouro_f2_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	await _caso_memoria()
	await _caso_levantarse()
	await _caso_sin_rugido()
	await _caso_lejana()
	await _caso_manada()
	await _caso_anillo_en_el_aire()
	await _caso_apagado()


# ---------------------------------------------------------------------------------------------------------------- utilidades
## Punto a `casillas` del jefe, hacia el centro (dentro de la arena).
func _junto_a_el(casillas: float) -> Vector3:
	var hacia: Vector3 = g._pos(g.CENTRO) - c.position
	hacia.y = 0.0
	if hacia.length() < 0.1:
		hacia = Vector3.RIGHT
	var p: Vector3 = c.position + hacia.normalized() * casillas * Terreno3D.casilla
	p.y = g._pos(g.CENTRO).y
	return p


func _poner_ella(p: Vector3) -> void:
	jugador.get("pj").position = p
	jugador.position = p


## El fuego de su flecha sigue quemando: sin devolverle la vida, varias seguidas lo pasan a la fase 3 a mitad del caso.
func _flecha_al_jefe(casillas: float) -> void:
	c.health = Guion.LIMITE
	c.quemando = 0.0
	var desde: Vector3 = _junto_a_el(casillas)
	_poner_ella(desde)
	_fuego_de_ella(["flecha"], desde, c.position)


func _avisos_suyos() -> int:
	return get_nodes_in_group(AvisoAtaque3D.GRUPO).filter(func(a) -> bool: return not a.is_queued_for_deletion() and is_same(a.dueno, c)).size()


func _fuego_en_el_aire() -> int:
	return lanzador.get_children().filter(func(n: Node) -> bool: return n is HechizoVivo and not n.is_queued_for_deletion() and n.elemento == "fuego" and n.proyectil and n.activo).size()


func _de_especial(suceso: String) -> Array:
	return eventos("canouro_especial").filter(func(e: Dictionary) -> bool: return e.get("suceso") == suceso)


## Con el mando callado, hasta que fija el salto; entonces enciende la antorcha marcada y lo ciega.
func _cegar_en_el_salto() -> bool:
	lab.level = 0
	if not await _hasta(func() -> bool: return g.paso == P.FIJA, 20.0):
		return false
	var antorcha: Vector3 = g.exteriores[g._indice].global_position
	_poner_ella(antorcha.move_toward(g._pos(g.CENTRO), 6.0) * Vector3(1, 0, 1) + Vector3.UP * g._pos(g.CENTRO).y)
	g.exteriores[g._indice].encender_llama()
	return await _hasta(func() -> bool: return g.paso == P.CAIDO, 4.0)


func _manada() -> bool:
	if not await _hasta(func() -> bool: return g.paso == P.PATRULLA and lab.action == "" and c.stun_timer <= 0.0, 20.0):
		return false
	_poner_ella(g._pos(g.CENTRO))
	lab.cd.clear()
	lab.previous = ""
	g._reloj = 0.0
	return await _forzar("manada")


# ---------------------------------------------------------------------------------------------------------------- 1 · memoria
func _caso_memoria() -> void:
	if not await _en_fase(2):
		_ok("1 fase 2 lista", false)
		return
	lab.level = 0
	_poner_ella(g._pos(g.CENTRO))
	await _seguir(0.3)
	# a · le pega de cerca con él sin velo
	# Desde lejos, el mismo daño no cuenta.
	g._exponer(6.0)
	g._estado(P.CAIDO, 6.0)
	_poner_ella(_junto_a_el(4.0))
	await _seguir(0.2)
	lab._olvidar_vuelta()
	var vida: float = c.health
	c.receive_damage(20.0)
	await _seguir(0.2)
	_ok("1 a 4 casillas no cuenta como golpe de cerca", c.health < vida and not lab._mem_pego, str([vida, c.health, lab._mem_pego]))
	vida = c.health
	_flecha_al_jefe(2.0)
	vida = c.health
	await _seguir(1.5)
	_ok("1 la flecha desde 2 casillas le quita vida y cuenta", c.health < vida and lab._mem_pego, str([vida, c.health, lab._mem_pego]))
	c.health = Guion.LIMITE
	c.quemando = 0.0
	g._velo()
	_apagar_braseros()
	lab._mem_antorcha = false
	lab.level = 3
	_poner_ella(_junto_a_el(3.0))
	_elige_por("fase 2 aliento si le pegó de cerca", "aliento", "le_pego_de_cerca")
	_ok("1 al decidir se limpia la memoria", not lab._mem_pego and not lab._mem_rodo and lab._t_vuelta == 0.0)
	lab.level = 0
	# b · encendió una antorcha que no lo cegó, y ya está apagada
	await _hasta(func() -> bool: return g.paso == P.PATRULLA, 20.0)
	lab._olvidar_vuelta()
	var lejana: int = 0
	for i in g.exteriores.size():
		if g._plano(g.exteriores[i].global_position, c.position) > g._plano(g.exteriores[lejana].global_position, c.position):
			lejana = i
	var r: Reactivo3D = g.exteriores[lejana]
	_poner_ella(r.global_position.move_toward(g._pos(g.CENTRO), 5.0) * Vector3(1, 0, 1) + Vector3.UP * g._pos(g.CENTRO).y)
	r.encender_llama()
	await _seguir(0.3)
	r.apagar_llama()
	await _seguir(0.2)
	_poner_ella(g._pos(g.CENTRO))
	lab._t_quieta = 0.0
	lab.level = 3
	_elige_por("fase 2 aullido por una antorcha que ya se apagó", "aullido", "antorcha_encendida")
	lab.level = 0
	# c y d · quieta, rodando, andando
	await _hasta(func() -> bool: return g.paso == P.PATRULLA, 20.0)
	_apagar_braseros()
	_poner_ella(g._pos(g.CENTRO))
	await _seguir(0.2)
	lab._olvidar_vuelta()
	(jugador as Jugador3D)._iniciar_voltereta(Vector3.RIGHT)
	await _seguir(1.0)
	lab._t_quieta = 0.0
	_ok("1 la voltereta se apunta", lab._mem_rodo)
	lab.level = 3
	_elige_por("fase 2 manada si rueda", "manada", "no_para")
	lab.level = 0
	lab._olvidar_vuelta()
	var base: Vector3 = g._pos(g.CENTRO)
	for i in 180:
		_poner_ella(base + Vector3(sin(i * 0.06) * 2.0, 0.0, 0.0))
		jugador.set("vida", 9999.0)
		await physics_frame
	lab._t_quieta = 0.0
	_ok("1 andando casi toda la vuelta", lab._no_para(), str([lab._t_andando, lab._t_vuelta]))
	lab.level = 3
	_elige_por("fase 2 manada si no para", "manada", "no_para")


# ---------------------------------------------------------------------------------------------------------------- 2 · al levantarse (y la caída de 3,5)
func _caso_levantarse() -> void:
	if not await _en_fase(2):
		_ok("2 fase 2 lista", false)
		return
	_ok("2 lo ciega en el salto", await _cegar_en_el_salto(), str(g.paso))
	_ok("2 la caída por antorcha dura 3,5 s", is_equal_approx(g.duracion, 3.5) and absf(float(c._cv2._t_niebla) - 3.5) < 0.2, str([g.duracion, c._cv2._t_niebla]))
	lab.level = 3
	await _seguir(0.3)
	_flecha_al_jefe(2.0)
	var sitio: Vector3 = c.position
	var sale: bool = await _hasta(func() -> bool: return lab.action == "aliento" or g.paso == P.SALTO, 5.0)
	_ok("2 al levantarse echa el aliento desde donde está", sale and lab.action == "aliento" and g.paso == P.CAIDO and c.position.distance_to(sitio) < 0.05 and g.levantandose, str([lab.action, g.paso]))
	_ok("2 con el motivo le_pego_de_cerca", _motivo() == "le_pego_de_cerca", _motivo())
	_ok("2 acaba el aliento", await _hasta(func() -> bool: return lab.action == "", 7.0))
	_ok("2 y salta a la orilla, sin encadenar otro", await _hasta(func() -> bool: return g.paso == P.SALTO, 1.0) and lab.action == "" and not g.levantandose, str([g.paso, lab.action]))
	_ok("2 llega a la orilla", await _hasta(func() -> bool: return g.paso == P.PATRULLA, 3.0))
	# Cegado durante el aliento al levantarse: premio y al suelo.
	_ok("2 lo vuelve a cegar", await _cegar_en_el_salto(), str(g.paso))
	lab.level = 3
	lab.cd.clear()
	lab.previous = ""
	await _seguir(0.3)
	_flecha_al_jefe(2.0)
	_ok("2 otro aliento al levantarse", await _hasta(func() -> bool: return lab.action == "aliento", 5.0), str([g.paso, lab.action]))
	await _seguir(0.4)
	_apagar_braseros()
	await _seguir(0.1)
	_poner_ella(c.position + Vector3(0.0, 0.0, 3.0) * lab.u)
	g._encendidas.clear()
	var cerca: int = 0
	for i in g.exteriores.size():
		if g._plano(g.exteriores[i].global_position, c.position) < g._plano(g.exteriores[cerca].global_position, c.position):
			cerca = i
	# La antorcha más cercana puede quedar a más de DESTELLO del sitio donde cayó: se le acerca para medir solo la respuesta.
	if g._plano(g.exteriores[cerca].global_position, c.position) > g.DESTELLO:
		c.position = c.position.move_toward(g.exteriores[cerca].global_position * Vector3(1, 0, 1) + Vector3.UP * c.position.y, g._plano(g.exteriores[cerca].global_position, c.position) - g.DESTELLO + 0.3)
	_poner_ella(g.exteriores[cerca].global_position.move_toward(g._pos(g.CENTRO), 6.0) * Vector3(1, 0, 1) + Vector3.UP * g._pos(g.CENTRO).y)
	g.exteriores[cerca].encender_llama()
	await _seguir(0.2)
	_ok("2 la antorcha corta el aliento: 5 s y en el suelo", lab.action == "" and g.paso == P.CAIDO and c._cv2.expuesto() and float(c._cv2._t_niebla) > 4.5, str([lab.action, g.paso, c._cv2._t_niebla]))


# ---------------------------------------------------------------------------------------------------------------- 3 · sin rugido en las vueltas pares
## Pasos vistos en `vueltas` vueltas, con ella quieta en el centro.
func _pasos_de(vueltas: int) -> Dictionary:
	var vistos: Dictionary = {}
	var desde: int = g._turno
	var fin: float = reloj.t + 60.0
	while reloj.t < fin and g._turno < desde + vueltas:
		jugador.set("vida", 9999.0)
		vistos[g.paso] = true
		await avanzar(1)
	return vistos


func _caso_sin_rugido() -> void:
	if not await _en_fase(2):
		_ok("3 fase 2 lista", false)
		return
	lab.level = 0
	var vistos: Dictionary = await _pasos_de(4)
	_ok("3 en cuatro vueltas hay amagos y ningún rugido", vistos.has(P.AMAGO) and not vistos.has(P.RUGIDO), str(vistos.keys()))


# ---------------------------------------------------------------------------------------------------------------- 4 · la antorcha lejana
func _caso_lejana() -> void:
	if not await _en_fase(2):
		_ok("4 fase 2 lista", false)
		return
	_ok("4 lo ciega en el salto", await _cegar_en_el_salto(), str(g.paso))
	_apagar_braseros()
	var ella: Vector3 = g._pos(g.CENTRO)
	var antes: int = _de_especial("huye_lejos").size()
	var ok_salto: bool = await _hasta(func() -> bool:
		_poner_ella(ella)
		return g.paso == P.SALTO and g._siguiente == P.PATRULLA, 6.0)
	var indice: int = g._indice
	ella = g.exteriores[indice].global_position.move_toward(g._pos(g.CENTRO), 4.0) * Vector3(1, 0, 1) + Vector3.UP * g._pos(g.CENTRO).y
	var esperado: int = -1
	var lejos: float = -1.0
	for i in g.exteriores.size():
		var d: float = g._plano(g.exteriores[i].global_position, ella)
		if absi(i - indice) <= 3 and d > lejos:
			lejos = d
			esperado = i
	_poner_ella(ella)
	_ok("4 salta a la orilla", ok_salto and await _hasta(func() -> bool:
		_poner_ella(ella)
		return g.paso == P.PATRULLA, 3.0))
	_ok("4 huye a la antorcha más lejana de ella (a 3 puestos o menos)", g.huida == esperado and esperado != indice and _de_especial("huye_lejos").size() == antes + 1, str([indice, esperado, g.huida]))
	var aros: Array = []
	var llega: bool = await _hasta(func() -> bool:
		_poner_ella(ella)
		if g.paso == P.PATRULLA and g._aro_objetivo.visible and g._plano(g._aro_objetivo.global_position, g.exteriores[esperado].global_position) > 0.1:
			aros.append(g._indice)
		return g.paso == P.FIJA, 20.0)
	_ok("4 se posa en esa", llega and g._indice == esperado and g._plano(c.position, g._puesto(esperado)) < 0.1, str([g._indice, esperado, g.paso]))
	_ok("4 el aro azul no sale en otra", aros.is_empty(), str(aros))
	_ok("4 una sola vez por ceguera", await _hasta(func() -> bool: return g.paso == P.PATRULLA and g._reloj < 0.2, 20.0) and g.huida == -1, str(g.huida))


# ---------------------------------------------------------------------------------------------------------------- 5 · la manada
func _caso_manada() -> void:
	if not await _en_fase(2):
		_ok("5 fase 2 lista", false)
		return
	# golpea si no se mueve
	_ok("5 empieza la manada", await _manada(), str([g.paso, lab.action]))
	await avanzar(2)
	var lejos: float = lab.dist(c.position, jugador.position) / lab.u
	var siluetas: Array = lab.bodies.filter(func(b: Dictionary) -> bool: return b.active and b.n.visible)
	_ok("5 tres figuras: él, cambiado de sitio y a 1,5 casillas o más, y dos siluetas", siluetas.size() == 2 and lab._lejos_orilla and lejos >= 1.5, str([siluetas.size(), lab._lejos_orilla, lejos]))
	await _seguir(1.0)
	_ok("5 antes de 1,6 s no hay círculo", _avisos_suyos() == 0)
	await _seguir(0.75)
	_ok("5 a los 1,8 s hay círculo donde está ella", _avisos_suyos() == 1 and lab._salto_destino.distance_to(g._seguro(jugador.position)) < 0.1, str([_avisos_suyos(), lab._salto_destino]))
	jugador.set("vida", 100.0)
	var t0: float = reloj.t
	var n: int = 0
	while n < 150 and g.paso != P.GARRA:
		await avanzar(1)
		n += 1
	_ok("5 salta y pega 14 si no se mueve", g.paso == P.GARRA and is_equal_approx(float(jugador.get("vida")), 86.0), str([g.paso, jugador.get("vida"), reloj.t - t0]))
	var salto: Array = _de_especial("salto_manada")
	_ok("5 el registro apunta destino y que golpea", not salto.is_empty() and salto.back()["datos"]["golpea"] == true and salto.back()["datos"].has("destino"), str(salto.size()))
	_ok("5 vuelve a la orilla sin restos", await _hasta(func() -> bool: return g.paso == P.PATRULLA, 5.0) and _avisos_suyos() == 0 and lab.bodies.is_empty())
	# el aviso dura 2 s como mínimo hasta el golpe; si se aparta, no golpea
	_ok("5 empieza otra manada", await _manada(), str([g.paso, lab.action]))
	_ok("5 sale el círculo", await _hasta(func() -> bool: return _avisos_suyos() == 1, 2.5))
	var puesto_aviso: float = reloj.t
	var destino: Vector3 = lab._salto_destino
	var aparte: Vector3 = destino + Vector3(3.2, 0.0, 0.0)
	if not g._dentro(aparte):
		aparte = destino - Vector3(3.2, 0.0, 0.0)
	_poner_ella(aparte)
	jugador.set("vida", 100.0)
	n = 0
	while n < 150 and g.paso != P.GARRA:
		await avanzar(1)
		n += 1
	_ok("5 del círculo al golpe pasan 2 s o más", reloj.t - puesto_aviso >= 1.95, str(reloj.t - puesto_aviso))
	_ok("5 si se aparta no golpea", g.paso == P.GARRA and is_equal_approx(float(jugador.get("vida")), 100.0), str([jugador.get("vida"), lab.dist(c.position, jugador.position)]))
	# se corta con una flecha de verdad
	_ok("5 empieza la que se corta", await _manada(), str([g.paso, lab.action]))
	await _seguir(0.5)
	_flecha_al_jefe(2.0)
	var cortada: bool = await _hasta(func() -> bool: return lab.action == "", 2.0)
	_ok("5 la flecha al de verdad la corta: 5 s", cortada and c._cv2.expuesto() and float(c._cv2._t_niebla) > 4.5, str([lab.action, c._cv2._t_niebla]))
	_ok("5 queda en el suelo, no cegado", g.paso == P.CAIDO and _avisos_suyos() == 0 and lab._salto_destino == Vector3.INF, str([g.paso, _avisos_suyos()]))
	lab.level = 0
	_ok("5 y vuelve saltando a la orilla", await _hasta(func() -> bool: return g.paso == P.SALTO, 7.0) and await _hasta(func() -> bool: return g.paso == P.PATRULLA, 3.0), str(g.paso))
	lab.level = 3
	# la delata otra luz
	_ok("5 empieza la que delata una luz", await _manada(), str([g.paso, lab.action]))
	await _seguir(1.9)
	g._exponer(1.5)
	await _seguir(0.2)
	_ok("5 con otra luz cae donde está, sin avisos ni siluetas", lab.action == "" and g.paso == P.CAIDO and _avisos_suyos() == 0 and lab.bodies.is_empty(), str([lab.action, g.paso, _avisos_suyos()]))
	lab.level = 0
	_ok("5 y vuelve saltando", await _hasta(func() -> bool: return g.paso == P.SALTO and g._siguiente == P.PATRULLA, 4.0), str(g.paso))
	lab.level = 3
	# cambio de fase a mitad
	_ok("5 empieza la que corta la fase", await _manada(), str([g.paso, lab.action]))
	await _seguir(1.9)
	c.health = Guion.UMBRAL_3
	await _seguir(0.2)
	_ok("5 al cambiar de fase no quedan avisos, siluetas ni salto pendiente", g.fase == 3 and lab.action == "" and _avisos_suyos() == 0 and lab.bodies.is_empty() and lab._salto_destino == Vector3.INF and g.paso != P.GARRA, str([g.fase, g.paso, _avisos_suyos()]))


# ---------------------------------------------------------------------------------------------------------------- 6 · el fuego en el aire y el anillo
func _caso_anillo_en_el_aire() -> void:
	if not await _en_fase(3):
		_ok("6 fase 3 lista", false)
		return
	var centro: Vector3 = g._pos(g.CENTRO)
	# volando de antes del rugido
	_fuego_de_ella(["flecha"], centro, centro + Vector3(4.0, 0.0, 0.0))
	await avanzar(1)
	_ok("6 hay una flecha en el aire", _fuego_en_el_aire() > 0, str(_fuego_en_el_aire()))
	_golpe_enorme()
	_ok("6 ruge", await _hasta(func() -> bool: return lab._remate == Mando.Remate.RUGE, 1.0))
	await avanzar(2)
	_ok("6 el rugido deshace la flecha que volaba", _fuego_en_el_aire() == 0, str(_fuego_en_el_aire()))
	# lanzada durante el rugido
	_fuego_de_ella(["flecha"], centro, centro + Vector3(-4.0, 0.0, 0.0))
	await avanzar(2)
	_ok("6 la lanzada durante el rugido tampoco vuela", _fuego_en_el_aire() == 0, str(_fuego_en_el_aire()))
	# saliendo de la mano
	_fuego_de_ella(["flecha"], centro, centro + Vector3(0.0, 0.0, 4.0))
	lanzador.tinta.actual = lanzador.tinta.maxima
	lanzador.cooldown_left[0] = 0.0
	var salio: bool = lanzador.lanzar_pagina_ya(0, jugador.position, Vector3.BACK, true)
	_ok("6 hay un conjuro en la mano", salio and lanzador.conjurando, str([salio, lanzador.conjurando]))
	await avanzar(2)
	_ok("6 el rugido corta el conjuro y devuelve la tinta", not lanzador.conjurando and is_equal_approx(lanzador.tinta.actual, lanzador.tinta.maxima), str([lanzador.conjurando, lanzador.tinta.actual]))
	_ok("6 corre el anillo", await _hasta(func() -> bool: return lab.action == "circulo", 3.0), str([lab._remate, lab.action]))
	await _seguir(1.6)
	_ok("6 nada de lo lanzado antes lo prende", lab.action == "circulo" and not lab.hits.has("anillo"), str([lab.action, lab.hits]))
	# haz sostenido: no en los primeros 0,8 s
	var p: Vector3 = lab.target + Vector3(2.15, 0.0, 0.0) * lab.u
	lab.poner_tramo(p)
	var edad: float = lab.age
	lab.age = 0.5
	lab.trace(p, p, true)
	_ok("6 un haz no lo prende a los 0,5 s", not lab.hits.has("anillo"))
	lab.age = edad
	for i in 4:
		if lab.hits.has("anillo"):
			break
		_fuego_de_ella(["flecha", "flecha"], centro, _brasa_del_anillo())
		await _seguir(0.7)
	_ok("6 una flecha lanzada con el anillo corriendo sí lo prende", lab.hits.has("anillo") or lab._remate >= Mando.Remate.PRENDIDO, str([lab._remate, lab.action]))


# ---------------------------------------------------------------------------------------------------------------- 7 · apagado
func _caso_apagado() -> void:
	Ruta.ESPECIALES = false
	await _nueva({HiloDemo.F_VISTO: true, HiloDemo.F_FASE: 2})
	var n: int = 0
	while n < 900 and (g.get("jefe") == null or g.guarida.entrada):
		await avanzar(1)
		n += 1
	await avanzar(5)
	_enganchar()
	_ok("7 sin especiales no hay mando", c != null and lab == null)
	_ok("7 la orilla", await _esperar_paso(P.PATRULLA, 8.0))
	var vistos: Dictionary = await _pasos_de(3)
	_ok("7 sin especiales la vuelta par ruge, como antes", vistos.has(P.RUGIDO), str(vistos.keys()))
	_ok("7 fija el salto", await _hasta(func() -> bool: return g.paso == P.FIJA, 20.0))
	_poner_ella(g.exteriores[g._indice].global_position.move_toward(g._pos(g.CENTRO), 6.0) * Vector3(1, 0, 1) + Vector3.UP * g._pos(g.CENTRO).y)
	g.exteriores[g._indice].encender_llama()
	_ok("7 y la caída dura 5 s, como antes", await _hasta(func() -> bool: return g.paso == P.CAIDO, 4.0) and is_equal_approx(g.duracion, 5.0), str(g.duracion))
	Ruta.ESPECIALES = true
