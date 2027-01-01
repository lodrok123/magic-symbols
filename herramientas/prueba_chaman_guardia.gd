extends "res://herramientas/escenario_base.gd"
## EL CHAMÁN PROTECTOR (31/12/2026; enemigos/chaman_3d.gd, `Chaman3D.GUARDIA_RAPIDA`): sobre la sala real.
##   1 · la jugadora quieta en la 2,2 y los guerreros salen a por ella: el chamán va con ellos y los protege (con el interruptor apagado, no).
##   2 · el hechizo rápido: sale en menos de 1 s desde que un aliado entra en peligro (ella encima o herido), a uno, y no al que ya lleva escudo.
##   3 · el escudo pequeño absorbe 12, el fuego lo quema y no recorta uno de 25; el ritual lo sube a 25.
##   4 · un golpe durante el gesto lo corta; el ritual que traza no se corta; sin aliados huye; el druida no lo usa.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_chaman_guardia.gd

const RUTA_SALA: String = "res://escenas/PruebaSalaChaman.tscn"
var _z: Puzle3D = null
var _ch: Chaman3D = null
var _j: Jugador3D = null
var _gs: Array = []


func _pos(c: Vector2i) -> Vector3:
	return Vector3((float(c.x) + 0.5) * Terreno3D.casilla, Terreno3D.y_pies(c), (float(c.y) + 0.5) * Terreno3D.casilla)


func _jugadora(p: Vector3) -> void:
	_j.pj.position = p
	_j.position = p
	_j.vida = 100000.0
	_j._t_inv = 0.0
	_j._empuje = Vector3.ZERO


func _sala() -> bool:
	if maqueta != null:
		maqueta.queue_free()
		await avanzar(5)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_SALA, true)
	if maqueta == null or jugador == null:
		return false
	Repertoire.activate_all()
	await avanzar(3)
	_j = jugador as Jugador3D
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ch = _z.nodo("chaman_a") as Chaman3D
	_gs = []
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and not (n is Chaman3D) and not (n as Combate3D).muerto:
			_gs.append(n)
	return _ch != null and _gs.size() == 2


func _dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _escudo(c: Combate3D) -> EscudoNaturaleza3D:
	return c.escudo_natural if c.escudo_natural != null and is_instance_valid(c.escudo_natural) and c.escudo_natural.activo() else null


## Deja la sala lista para probar el hechizo: guerreros quietos en su sitio, sin escudos, el chamán sin ritual y ella lejos de los tres.
func _preparar() -> void:
	for g in _gs:
		var c: Combate3D = g
		c.quieto = true
		if c.escudo_natural != null and is_instance_valid(c.escudo_natural):
			c.escudo_natural.queue_free()
		c.escudo_natural = null
		c.health = c.vida_max
	(_gs[0] as Combate3D).position = _pos(Vector2i(14, 4))
	(_gs[1] as Combate3D).position = _pos(Vector2i(14, 6))
	_ch.position = _pos(Vector2i(16, 5))
	_ch._cd_ritual = 999.0
	_ch._cd_guardia = 0.0
	_jugadora(_pos(Vector2i(4, 2)))


## s hasta que `c` lleva escudo (-1 si no llega en `tope`).
func _hasta_escudo(c: Combate3D, tope: float) -> float:
	var t0: float = reloj.t
	while reloj.t - t0 < tope:
		await process_frame
		_j.vida = 100000.0
		if _escudo(c) != null:
			return reloj.t - t0
	return -1.0


func _escenario() -> void:
	_ok("0 la guardia está encendida de serie", Chaman3D.GUARDIA_RAPIDA)
	await _en_la_sala(true)
	await _en_la_sala(false)
	Chaman3D.GUARDIA_RAPIDA = true
	await _el_hechizo()
	Chaman3D.GUARDIA_RAPIDA = true


## 1 · La escena de la partida de Pablo: quieta en la 2,2.
func _en_la_sala(activa: bool) -> void:
	print("--- 1 · quieta en la 2,2, guardia %s" % ("encendida" if activa else "apagada"))
	Chaman3D.GUARDIA_RAPIDA = activa
	var bien: bool = await _sala()
	_ok("1.0 sala con su chamán y sus dos guerreros", bien)
	if not bien:
		return
	var p: Vector3 = _pos(Vector2i(2, 2))
	_jugadora(p)
	var salida: Vector3 = _ch.position
	_ch._cd_ritual = 999.0                     # solo la hoja: con el ritual salen ya escudados a 25 y, sin nadie que se los gaste, no hay a quién proteger
	var con_escudo_cerca: bool = false
	for i in range(175):                       # 35 s: los guerreros tardan unos 22 en llegarle
		await avanzar_s(0.2)
		_j.vida = 100000.0
		for g in _gs:
			var e: EscudoNaturaleza3D = _escudo(g)
			if e != null and e.vida_max < EscudoNaturaleza3D.VIDA and _dist((g as Combate3D).position, p) < 8.0:
				con_escudo_cerca = true
	var g_cerca: float = minf(_dist(_ch.position, (_gs[0] as Combate3D).position), _dist(_ch.position, (_gs[1] as Combate3D).position))
	if activa:
		_ok("1.1 el chamán sale tras sus guerreros y llega con ellos", g_cerca <= Chaman3D.GUARDIA_ALCANCE and _dist(_ch.position, salida) > 8.0, "(a %.1f u del más cercano, ha andado %.1f)" % [g_cerca, _dist(_ch.position, salida)])
		var centro: Vector3 = ((_gs[0] as Combate3D).position + (_gs[1] as Combate3D).position) * 0.5
		_ok("1.2 se queda por detrás del grupo respecto a ella", _dist(_ch.position, p) > _dist(centro, p), "(él %.1f, el grupo %.1f)" % [_dist(_ch.position, p), _dist(centro, p)])
		_ok("1.3 y los protege junto a ella con la hoja de guardia", con_escudo_cerca and _ch.guardias_puestas > 0, "(%d empezadas, %d puestas)" % [_ch.guardias, _ch.guardias_puestas])
	else:
		_ok("1.4 apagada: ni hoja de guardia ni escudos pequeños", _ch.guardias == 0 and not con_escudo_cerca, "(%d)" % _ch.guardias)
		_ok("1.5 apagada: se queda atrás, como antes", g_cerca > Chaman3D.GUARDIA_ALCANCE, "(a %.1f u)" % g_cerca)


func _el_hechizo() -> void:
	print("--- 2 · el hechizo rápido")
	if not await _sala():
		_ok("2.0 sala", false)
		return
	_preparar()
	var g0: Combate3D = _gs[0]
	var g1: Combate3D = _gs[1]
	await avanzar_s(1.5)
	_ok("2.1 sin peligro no lo usa", _ch.guardias == 0 and _escudo(g0) == null and _escudo(g1) == null)
	_jugadora(g0.position + Vector3(-3.0, 0, -0.5))
	var t: float = await _hasta_escudo(g0, 3.0)
	_ok("2.2 con ella a 3 u: el escudo pequeño llega en menos de 1 s", t >= 0.0 and t <= 1.0, "(%.2f s)" % t)
	_ok("2.3 el gesto dura lo suyo (no es instantáneo)", t >= Chaman3D.GUARDIA_GESTO_S + Chaman3D.GUARDIA_VUELO_S - 0.1, "(%.2f s)" % t)
	_ok("2.4 es a UNO y absorbe 12", _escudo(g1) == null and _escudo(g0) != null and is_equal_approx(_escudo(g0).vida, 12.0) and is_equal_approx(_escudo(g0).vida_max, 12.0))
	_ok("2.5 espera 3 s antes del siguiente", _ch._cd_guardia > 2.0 and _ch.a_quien_proteger() == null, "(%.2f s)" % _ch._cd_guardia)
	print("--- 3 · el escudo pequeño")
	_ch.quieto = true
	g0.receive_damage(8.0)
	_ok("3.1 absorbe 8 sin perder vida", is_equal_approx(g0.health, g0.vida_max) and is_equal_approx(_escudo(g0).vida, 4.0))
	g0.receive_damage(10.0)
	_ok("3.2 lo que pasa de 12 sí hiere (6)", is_equal_approx(g0.health, g0.vida_max - 6.0) and _escudo(g0) == null, "(vida %.1f)" % g0.health)
	g0.health = g0.vida_max
	EscudoNaturaleza3D.poner(g0, Chaman3D.GUARDIA_ABSORBE)
	g0._num_elemento = "fuego"
	g0.receive_damage(5.0)
	g0._num_elemento = ""
	_ok("3.3 el fuego lo quema de un golpe", _escudo(g0) == null and is_equal_approx(g0.health, g0.vida_max))
	var grande: EscudoNaturaleza3D = EscudoNaturaleza3D.poner(g0)
	EscudoNaturaleza3D.poner(g0, Chaman3D.GUARDIA_ABSORBE)
	_ok("3.4 no recorta ni sustituye uno de 25", _escudo(g0) == grande and is_equal_approx(grande.vida, 25.0) and is_equal_approx(grande.vida_max, 25.0), "(%.1f de %.1f)" % [grande.vida, grande.vida_max])
	_ch.quieto = false
	_ch._cd_guardia = 0.0
	_jugadora(g0.position + Vector3(-3.0, 0, -0.5))
	await avanzar_s(0.2)
	_ok("3.5 no elige al que ya lleva el de 25", _ch.guardia_de != g0 and _ch.a_quien_proteger() != g0)
	_preparar()
	await avanzar_s(1.5)
	EscudoNaturaleza3D.poner(g1, Chaman3D.GUARDIA_ABSORBE)
	_ok("3.6 para el ritual, el escudo pequeño no cuenta (lo subirá a 25)", _ch.aliados_sin_escudo().has(g1))
	EscudoNaturaleza3D.poner(g1)
	_ok("3.7 ...y al subirlo queda entero", is_equal_approx(_escudo(g1).vida, 25.0) and is_equal_approx(_escudo(g1).vida_max, 25.0) and not _ch.aliados_sin_escudo().has(g1))

	print("--- 4 · cuándo salta y cuándo no")
	_preparar()
	await avanzar_s(1.5)
	g1.receive_damage(2.0)
	t = await _hasta_escudo(g1, 3.0)
	_ok("4.1 un aliado recién herido (ella lejos): protegido en menos de 1 s", t >= 0.0 and t <= 1.0, "(%.2f s)" % t)
	_preparar()
	await avanzar_s(1.5)
	g1.health = g1.vida_max * 0.4
	await avanzar_s(1.3)
	_preparar_sin_curar(g0, g1)
	_jugadora((g0.position + g1.position) * 0.5 + Vector3(-2.0, 0, 0))
	g1.health = g1.vida_max * 0.4
	await avanzar_s(0.2)
	_ok("4.2 de dos en peligro, el de menos vida", _ch.guardia_de == g1, "(%s)" % str(_ch.guardia_de))
	_preparar()
	await avanzar_s(1.5)
	_ch.position = _pos(Vector2i(2, 2))
	_jugadora(g0.position + Vector3(0, 0, -3.0))
	_ok("4.3 a más de 8 u no llega", _ch.a_quien_proteger() == null)
	_preparar()
	await avanzar_s(1.5)
	var rotas0: int = _ch.guardias_rotas
	_jugadora(g0.position + Vector3(-3.0, 0, -0.5))
	await avanzar_s(0.2)
	_ok("4.4 está haciendo el gesto, quieto y con el clip de lanzar", _ch.c_estado == "guardando" and _ch.moviendo == 0 and _ch.pj.animacion_actual == "lanzar", "(%s, %s)" % [_ch.c_estado, _ch.pj.animacion_actual])
	_ch._golpe_firme = true
	_ch.receive_damage(0.5)
	_ch._golpe_firme = false
	_ok("4.5 un golpe ligero en firme no lo corta", _ch.c_estado == "guardando")
	_ch.receive_damage(1.0)
	_ok("4.6 un golpe durante el gesto lo corta y la espera cuenta entera", _ch.c_estado == "vigila" and _ch.guardias_rotas == rotas0 + 1 and is_equal_approx(_ch._cd_guardia, Chaman3D.GUARDIA_CD_S), "(cd %.2f)" % _ch._cd_guardia)
	await avanzar_s(1.0)
	_ok("4.7 y no sale nada", _escudo(g0) == null and _escudo(g1) == null)
	_preparar()
	await avanzar_s(1.5)
	_ch._cd_ritual = 0.0
	var t0: float = reloj.t
	while _ch.c_estado != "ritual" and reloj.t - t0 < 10.0:
		await process_frame
	var rotos0: int = _ch.rituales_rotos
	var guardias0: int = _ch.guardias
	_jugadora(g0.position + Vector3(-3.0, 0, -0.5))
	await avanzar_s(0.6)
	_ok("4.8 mientras traza el ritual no lo corta para proteger", _ch.c_estado == "ritual" and _ch.guardias == guardias0 and _ch.rituales_rotos == rotos0, "(%s)" % _ch.c_estado)

	print("--- 5 · el druida y sin aliados")
	_preparar()
	_ch.quieto = true
	var dr: Druida3D = Druida3D.invocar_druida(maqueta as Node3D, g0.position + Vector3(2.0, 0, 0), _j, lanzador)
	_jugadora(g0.position + Vector3(-3.0, 0, -0.5))
	await avanzar_s(2.0)
	_ok("5.1 el druida no usa la hoja de guardia", dr != null and dr.guardias == 0 and _escudo(g0) == null)
	if dr != null:
		dr.retirar()
	for g in _gs:
		(g as Combate3D).receive_damage(10000.0)
	await avanzar(5)
	_ch.quieto = false
	_ch._cd_ritual = 0.0
	_ch.c_estado = "vigila"
	_ch.position = _pos(Vector2i(10, 5))
	_jugadora(_pos(Vector2i(8, 5)))
	var d0: float = _dist(_ch.position, _j.position)
	guardias0 = _ch.guardias
	await avanzar_s(3.0)
	_ok("5.2 sin aliados huye y no protege a nadie", _dist(_ch.position, _j.position) > d0 + 1.0 and _ch.guardias == guardias0, "(%.1f → %.1f u)" % [d0, _dist(_ch.position, _j.position)])


## Vuelve a dejarlos sanos y sin escudos sin tocar el reloj (la «herida» de antes ya ha caducado).
func _preparar_sin_curar(g0: Combate3D, g1: Combate3D) -> void:
	for g in [g0, g1]:
		var c: Combate3D = g
		if c.escudo_natural != null and is_instance_valid(c.escudo_natural):
			c.escudo_natural.queue_free()
		c.escudo_natural = null
		c.health = c.vida_max
	_ch._cd_guardia = 0.0
