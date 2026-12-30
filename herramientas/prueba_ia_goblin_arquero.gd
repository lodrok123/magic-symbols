extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · LA IA NUEVA DEL GOBLIN ARQUERO (enemigos/arquero_tactica.gd): el BRINCO tras disparar (A1), la HUIDA con destino y el brinco de ESCAPE (A2) y el ADELANTO condicionado (A3).
## Sobre la ArenaCombate real, con goblins y jugadora de verdad; la jugadora se mueve a mano (teletransporte fotograma a fotograma a velocidad constante) y los muros de prueba son casillas
## bloqueadas un rato. El agua honda se mira al final en el Bosque (la arena no tiene). Los cuatro interruptores están apagados de serie: la prueba los enciende y los deja como estaban.
##   1  todo apagado: tras disparar no se mueve; con ella encima retrocede recto de espaldas; apunta a donde está;
##   2  RECOLOCA: tras la flecha brinca BRINCO_DIST de lado, misma distancia y línea libre; alterna; con un muro a un lado sale al otro; con dos no brinca;
##   3  el brinco no atraviesa muros ni cae a agua honda;
##   4  un impacto a mitad del brinco lo corta y vuelve al suelo;
##   5  HUIDA: con pared detrás se va de lado; con un guerrero cerca elige el sitio que lo deja en medio;
##   6  ESCAPE: brinco largo alejándose, con enfriamiento; arrinconado, lo de siempre (pega con el arco);
##   7  ADELANTO: recta → le da; se para o gira tras fijarse la línea → no; menos de ADELANTO_T recta → apunta a donde está; el círculo va en el punto adelantado;
##   8  con ADELANTO el arquero de puesto no cambia.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ia_goblin_arquero.gd

const CASILLA_A := Vector2i(13, 6)
const Fase = ArqueroTactica.Fase
var _j: Jugador3D = null
var _muros: Array = []


func _arquero(c: Vector2i = CASILLA_A) -> Combate3D:
	return _goblin(c, "goblin_archer_chibi")


func _goblin(c: Vector2i, id: String) -> Combate3D:
	var r: Dictionary = {"clase": "combate", "id": id, "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "P_%s_%d_%d" % [id, c.x, c.y], "nombre": id,
		"debil": "", "resiste": "", "fijo": false, "quieto": false, "premia_tinta": false, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	var g: Combate3D = Combate3D.recrear(r, maqueta as Node3D, _j, lanzador)
	if g != null:
		g.health = 1.0e6
		g.vida_max = 1.0e6
	return g


func _quitar(g: Combate3D) -> void:
	if g != null and is_instance_valid(g):
		g.retirar()


func _poner(p: Vector3) -> void:
	_j.global_position = Vector3(p.x, _j.global_position.y, p.z)
	_j._empuje = Vector3.ZERO


func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _bloquear(c: Vector2i) -> void:
	if not Terreno3D.bloqueada(c):
		Terreno3D.bloquear_celda(c)
		_muros.append(c)


func _desbloquear() -> void:
	for c in _muros:
		Terreno3D.liberar_celda(c)
	_muros.clear()


func _flechas() -> Array:
	return maqueta.get_children().filter(func(n: Node) -> bool: return n.has_meta("flecha_goblin") and not n.is_queued_for_deletion())


func _interruptores(recoloca: bool, huida: bool, escape: bool, adelanto: bool) -> void:
	ArqueroTactica.RECOLOCA = recoloca
	ArqueroTactica.HUIDA = huida
	ArqueroTactica.ESCAPE = escape
	ArqueroTactica.ADELANTO = adelanto


func _reset() -> void:
	_desbloquear()
	CoordinadorEncuentro.reiniciar()
	Engine.time_scale = 1.0
	_j.bloqueado = false
	_j.vida = 1.0e6
	_j._t_inv = 0.0
	_j._t_golpe = 0.0
	_j._empuje = Vector3.ZERO
	var t0: float = reloj.t
	while not _flechas().is_empty() and reloj.t - t0 < 2.0:
		await avanzar(1)
	await avanzar(3)


## Un arquero en `c` y la jugadora en `rel` respecto a él. La jugadora se coloca ANTES y se deja llegar a la cámara (los brincos y el apunte miran dónde está).
func _montar(rel: Vector3 = Vector3(-4.0, 0.0, 0.0), c: Vector2i = CASILLA_A) -> Combate3D:
	await _reset()
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c)) + rel
	var t0: float = reloj.t
	while reloj.t - t0 < 1.5:
		_poner(p)
		await avanzar(1)
	var g: Combate3D = _arquero(c)
	if g == null or g._tactica == null:
		_ok("0 hay un arquero con táctica", false)
		return null
	_poner(p)
	return g


## Avanza con ella quieta en `p` hasta que suelte una flecha (la primera nueva). Devuelve los s, o -1.
func _hasta_flecha(g: Combate3D, p: Vector3, max_s: float = 5.0) -> float:
	var antes: Array = _flechas()
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		_poner(p)
		await avanzar(1)
		for f in _flechas():
			if not antes.has(f):
				return reloj.t - t0
	return -1.0


## Segundos entre un aviso y el siguiente con ella quieta.
func _ciclo(g: Combate3D, p: Vector3) -> float:
	var marcas: Array = []
	var n: int = g.avisos_dados
	var t0: float = reloj.t
	while marcas.size() < 4 and reloj.t - t0 < 14.0:
		_poner(p)
		await avanzar(1)
		if g.avisos_dados > n:
			n = g.avisos_dados
			marcas.append(reloj.t)
	return (float(marcas[-1]) - float(marcas[0])) / (marcas.size() - 1) if marcas.size() > 1 else -1.0


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	for id in ["escudo_a", "escudo_b", "coraza_arena", "limo_brasa_arena", "tumba_arena", "mouro_arena", "compana_arena"]:
		var m: Node = z.nodo(id) if z != null else null
		if m is Combate3D:
			(m as Combate3D).retirar()
		elif m != null:
			m.queue_free()
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and is_instance_valid(n):
			(n as Combate3D).retirar()
	_j = jugador as Jugador3D
	_j.vida = 1.0e6
	await avanzar(5)
	var antes: Array = [ArqueroTactica.RECOLOCA, ArqueroTactica.HUIDA, ArqueroTactica.ESCAPE, ArqueroTactica.ADELANTO]
	_ok("0 los cuatro interruptores vienen encendidos de serie (30/12)", not antes.has(false))
	_interruptores(false, false, false, false)
	# Sin ventana, la vista es un cuadrado de 1152 px con la cámara sobre la jugadora: a más de ~2,8 u de lado el arquero «no sale en pantalla» y en vez de disparar se acerca (regla del 18/12,
	# ARQUERO_SOLO_EN_PANTALLA). Con ventana apaisada cabe de sobra; aquí se apaga mientras dura la prueba.
	var antes_pantalla: bool = Combate3D.ARQUERO_SOLO_EN_PANTALLA
	Combate3D.ARQUERO_SOLO_EN_PANTALLA = false
	await _caso_apagado()
	await _caso_recoloca()
	await _caso_muros()
	await _caso_cortado()
	await _caso_huida()
	await _caso_escape()
	await _caso_adelanto()
	await _caso_puesto()
	_interruptores(false, false, false, false)
	await _reset()
	await _caso_agua()
	_interruptores(antes[0], antes[1], antes[2], antes[3])
	Combate3D.ARQUERO_SOLO_EN_PANTALLA = antes_pantalla


func _caso_apagado() -> void:
	var g: Combate3D = await _montar()
	if g == null:
		return
	var p: Vector3 = _j.position
	var pos0: Vector3 = g.position
	_ok("1 apagado: dispara", await _hasta_flecha(g, p) >= 0.0)
	await avanzar_s(0.8)
	_ok("1 apagado: tras disparar no se mueve (%.3f u)" % _plano(g.position, pos0), _plano(g.position, pos0) < 0.02 and g._tactica.brincos == 0)
	var ciclo: float = await _ciclo(g, p)
	print("MEDIDA ciclo de disparo sin RECOLOCA: %.2f s" % ciclo)
	_ok("1 apagado: ciclo medido (%.2f s)" % ciclo, ciclo > 0.0)
	print("MEDIDA arquero: andar %.3f u/s · acercarse y retroceder %.3f u/s · jugadora andar %.2f, correr %.2f u/s" % [g.v_base("walk"), g.v_base("run"), _j._vel_andar, _j._vel_correr])
	# apunta a donde está, aunque ande en línea recta
	var base: Vector3 = g.position + Vector3(-4.0, 0.0, -2.0)
	var t0: float = reloj.t
	var max_err: float = 0.0
	var max_circulo: float = 0.0
	while reloj.t - t0 < 3.0:
		_poner(base + Vector3(0.0, 0.0, 1.12 * (reloj.t - t0)))
		await avanzar(1)
		max_err = maxf(max_err, g._apunte_vivo().distance_to(_j.position + Vector3(0.0, 0.8, 0.0)))
		if g._carga > 0.0 and g._aviso != null and is_instance_valid(g._aviso):
			max_circulo = maxf(max_circulo, _plano(g._aviso.centro, _j.position))
	_ok("1 apagado: apunta a donde está (error %.3f u) y el círculo va con ella (%.3f u)" % [max_err, max_circulo], max_err < 0.001 and max_circulo < 0.1)
	_quitar(g)
	# retrocede recto, de espaldas
	g = await _montar(Vector3(-2.0, 0.0, 0.0))
	pos0 = g.position
	t0 = reloj.t
	while reloj.t - t0 < 0.5:
		_poner(g.position + Vector3(-2.0, 0.0, 0.0))
		await avanzar(1)
	var movido: Vector3 = g.position - pos0
	var vel: float = movido.length() / (reloj.t - t0)
	print("MEDIDA retroceso: %.3f u/s · clip «%s»" % [vel, g.pj.animacion_actual])
	_ok("1 apagado: retrocede recto (%.2f, %.2f) mirándola" % [movido.x, movido.z], movido.x > 0.25 and absf(movido.z) < 0.02 and g.mirada.x < -0.99)
	_quitar(g)


func _caso_recoloca() -> void:
	_interruptores(true, false, false, false)
	var g: Combate3D = await _montar()
	if g == null:
		return
	var s: ArqueroTactica = g._tactica
	var p: Vector3 = _j.position
	var lados: Array = []
	for i in range(3):
		if await _hasta_flecha(g, p) < 0.0:
			_ok("2 dispara", false)
			break
		var pos0: Vector3 = g.position
		var d0: float = _plano(pos0, p)
		var t0: float = reloj.t
		var alto: float = 0.0
		var cargo: bool = false
		while s.activo() and reloj.t - t0 < 2.0:
			_poner(p)
			await avanzar(1)
			alto = maxf(alto, g._salto_y)
			cargo = cargo or (s.activo() and (g._carga > 0.0 or g._golpe_pendiente))
		var t_total: float = reloj.t - t0
		var u: Vector3 = g.position - s._origen             # desde donde arrancó (al ver la flecha ya había dado un paso de física)
		pos0 = s._origen
		d0 = _plano(pos0, p)
		lados.append(signf(u.z))
		_ok("2 brinco %d: %.2f u en %.2f s (alto %.2f), de lado (x %.2f, z %.2f)" % [i + 1, u.length(), t_total, alto, u.x, u.z],
			absf(_plano(g.position, pos0) - ArqueroTactica.BRINCO_DIST) < 0.08 and absf(u.z) > absf(u.x) * 2.0 and alto > 0.2 and g._salto_y == 0.0 and t_total < 0.65 and not cargo)
		var d1: float = _plano(g.position, p)
		_ok("2 brinco %d: misma distancia (%.2f → %.2f), en la franja y con línea libre" % [i + 1, d0, d1], absf(d1 - d0) < 0.08 and d1 >= Combate3D.ARQUERO_MIN * Combate3D.ARQUERO_HISTERESIS
			and d1 <= Combate3D.ARQUERO_ALCANCE + 0.01 and Terreno3D.linea_libre(g.position, p))
	_ok("2 alterna el lado %s" % str(lados), lados.size() == 3 and lados[0] != lados[1] and lados[1] != lados[2])
	var ciclo: float = await _ciclo(g, p)
	print("MEDIDA ciclo de disparo con RECOLOCA: %.2f s" % ciclo)
	_ok("2 ciclo con RECOLOCA medido (%.2f s)" % ciclo, ciclo > 0.0)
	_quitar(g)


func _caso_muros() -> void:
	_interruptores(true, false, false, false)
	# un muro a cada lado por turnos, y los dos a la vez
	for caso in [[1], [-1], [1, -1]]:
		var g: Combate3D = await _montar()
		if g == null:
			return
		for lado in caso:
			_bloquear(CASILLA_A + Vector2i(0, int(lado)))
		var p: Vector3 = _j.position
		var pos0: Vector3 = g.position
		if await _hasta_flecha(g, p) < 0.0:
			_ok("2 dispara con muros", false)
			_quitar(g)
			continue
		var t0: float = reloj.t
		var dentro: bool = true
		while reloj.t - t0 < 0.8:
			_poner(p)
			await avanzar(1)
			dentro = dentro and not Terreno3D.bloqueada(Terreno3D.celda_de(g.position))
		var u: Vector3 = g.position - pos0
		if (caso as Array).size() == 1:
			_ok("2/3 muro al lado %+d: brinca al otro (z %.2f) y no entra en el muro" % [int(caso[0]), u.z], g._tactica.brincos == 1 and signf(u.z) == -float(caso[0]) and dentro)
		else:
			_ok("2/3 muros a los dos lados: no brinca (%.3f u)" % u.length(), g._tactica.brincos == 0 and u.length() < 0.02 and dentro)
		_quitar(g)


func _caso_cortado() -> void:
	_interruptores(true, false, false, false)
	var g: Combate3D = await _montar()
	if g == null:
		return
	var s: ArqueroTactica = g._tactica
	var p: Vector3 = _j.position
	if await _hasta_flecha(g, p) < 0.0:
		_ok("4 dispara", false)
		return
	var t0: float = reloj.t
	while g._salto_y < 0.15 and reloj.t - t0 < 1.0:
		_poner(p)
		await avanzar(1)
	var en_el_aire: bool = s.fase == Fase.BRINCO and g._salto_y > 0.1
	var pos0: Vector3 = g.position
	g.receive_damage(1.0)
	for i in range(6):
		_poner(p)
		await avanzar(1)
	_ok("4 un impacto en el aire lo corta (cortados %d)" % s.cortados, en_el_aire and s.fase == Fase.LIBRE and s.cortados == 1)
	_ok("4 vuelve al suelo (salto %.3f) y cae donde estaba (%.2f u)" % [g._salto_y, _plano(g.position, pos0)], g._salto_y == 0.0 and _plano(g.position, pos0) < 0.35 and g.pj.scale.y > 0.0)
	_ok("4 y vuelve a disparar", await _hasta_flecha(g, p) >= 0.0)
	_quitar(g)


func _caso_huida() -> void:
	_interruptores(false, true, false, false)
	# pared detrás: la casilla al este y sus dos diagonales
	var g: Combate3D = await _montar(Vector3(-2.0, 0.0, 0.0))
	if g == null:
		return
	for dz in [-1, 0, 1]:
		_bloquear(CASILLA_A + Vector2i(1, dz))
	var p: Vector3 = _j.position
	var pos0: Vector3 = g.position
	var t0: float = reloj.t
	while reloj.t - t0 < 3.0:
		_poner(p)
		await avanzar(1)
	var u: Vector3 = g.position - pos0
	_ok("5 con pared detrás se va al lado libre (x %.2f, z %.2f) y acaba a %.2f u de ella" % [u.x, u.z, _plano(g.position, p)],
		absf(u.z) > 0.5 and absf(u.z) > absf(u.x) and _plano(g.position, p) >= Combate3D.ARQUERO_MIN and g._tactica.replanes > 0)
	_quitar(g)
	# con un guerrero a un lado, por cada lado
	for lado in [1.0, -1.0]:
		g = await _montar(Vector3(-2.0, 0.0, 0.0))
		p = _j.position
		var w: Combate3D = _goblin(CASILLA_A + Vector2i(0, 2), "goblin_warrior_chibi")
		w.set_physics_process(false)
		w.position = p + Vector3(1.0, 0.0, 1.7 * lado)
		pos0 = g.position
		var meta: Vector3 = Vector3.INF
		var de_espaldas: bool = true
		t0 = reloj.t
		while reloj.t - t0 < 4.0:
			_poner(p)
			await avanzar(1)
			var m: Vector3 = g._tactica.meta
			if m == Vector3.INF or g.moviendo == 0 or not g._arq_retrocede:
				continue
			if meta == Vector3.INF:
				meta = m
			var rumbo: Vector3 = (m - g.position).normalized()
			var a_ella: Vector3 = (p - g.position).normalized()
			var atras: bool = rad_to_deg(rumbo.angle_to(-a_ella)) <= ArqueroTactica.HUIDA_DE_ESPALDAS
			de_espaldas = de_espaldas and g.mirada.dot(a_ella if atras else rumbo) > 0.98
		var a: Vector3 = meta - p
		var b: Vector3 = w.position - p
		a.y = 0.0
		b.y = 0.0
		var k: float = b.dot(a) / maxf(a.length_squared(), 0.0001)
		var fuera: float = (b - a * k).length()
		_ok("5 guerrero en %+d: el destino lo deja en medio (a %.2f del camino, %.2f u de la línea)" % [int(lado), k, fuera], meta != Vector3.INF and k > 0.1 and k < 0.9 and fuera <= ArqueroTactica.ESCOLTA_ANCHO)
		_ok("5 guerrero en %+d: acaba con él más cerca de ella (%.2f) que el arquero (%.2f), y del mismo lado (z %.2f)" % [int(lado), _plano(w.position, p), _plano(g.position, p), g.position.z - pos0.z],
			_plano(w.position, p) < _plano(g.position, p) and (g.position.z - pos0.z) * lado > 0.1)
		_ok("5 guerrero en %+d: hacia atrás anda mirándola; de lado, mirando hacia donde va" % int(lado), de_espaldas)
		_quitar(w)
		_quitar(g)


func _caso_escape() -> void:
	_interruptores(false, false, true, false)
	var g: Combate3D = await _montar(Vector3(-1.2, 0.0, 0.0))
	if g == null:
		return
	var s: ArqueroTactica = g._tactica
	var p: Vector3 = _j.position
	var pos0: Vector3 = g.position
	var t0: float = reloj.t
	while s.escapes == 0 and reloj.t - t0 < 1.0:
		_poner(p)
		await avanzar(1)
	while s.activo() and reloj.t - t0 < 2.0:
		_poner(p)
		await avanzar(1)
	_ok("6 con ella a 1,2 u brinca %.2f u (acaba a %.2f u de ella) en %.2f s" % [_plano(g.position, pos0), _plano(g.position, p), reloj.t - t0],
		s.escapes == 1 and absf(_plano(g.position, pos0) - ArqueroTactica.ESCAPE_LARGO) < 0.1 and _plano(g.position, p) > 2.4 and g._salto_y == 0.0,
		"escapes %d, salto %.3f, fase %d" % [s.escapes, g._salto_y, int(s.fase)])
	_ok("6 con enfriamiento (%.2f s)" % s.cd, s.cd > ArqueroTactica.ESCAPE_CD - 1.0)
	t0 = reloj.t
	while reloj.t - t0 < 2.0:
		_j._t_inv = 1.0e9
		_poner(g.position + Vector3(-1.2, 0.0, 0.0))
		await avanzar(1)
	_ok("6 dentro del enfriamiento no repite (escapes %d)" % s.escapes, s.escapes == 1)
	_quitar(g)
	# arrinconado de verdad: las ocho casillas de alrededor cerradas. Con A2 apagada se deja escrito lo que pasa hoy (no llega a dar el golpe).
	for nueva in [true, false]:
		_interruptores(false, nueva, nueva, false)
		g = await _montar(Vector3(-1.0, 0.0, 0.0))
		s = g._tactica
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if dx != 0 or dy != 0:
					_bloquear(CASILLA_A + Vector2i(dx, dy))
		var vida0: float = _j.vida
		t0 = reloj.t
		while reloj.t - t0 < 4.0 and _j.vida == vida0:
			_j._t_inv = 0.0
			_poner(g.position + Vector3(-1.0, 0.0, 0.0))
			await avanzar(1)
		if nueva:
			_ok("6 arrinconado: sin brinco (escapes %d) y pega con el arco (%.0f de daño)" % [s.escapes, vida0 - _j.vida], s.escapes == 0 and absf((vida0 - _j.vida) - Combate3D.DANO_GOLPE) < 0.01)
		else:
			_aviso("6 arrinconado con todo apagado (como hoy): %.0f de daño en 4 s" % (vida0 - _j.vida))
		_quitar(g)


## Un disparo con ella andando en +Z a `vel` u/s. `que` = "recta" | "para" | "gira" | "tarde" (arranca poco antes de fijarse la línea). Devuelve lo medido.
func _disparo(vel: float, que: String) -> Dictionary:
	# corriendo (3 u/s) sale más atrás: que la flecha llegue con ella a unas 4 u (más lejos, el tope de ADELANTO_MAX se queda corto y se escapa)
	var g: Combate3D = await _montar(Vector3(-4.0, 0.0, -5.0 if vel > 2.0 else -3.0), Vector2i(13, 4 if vel < 2.0 else 5))
	if g == null:
		return {}
	var p: Vector3 = _j.position
	var res: Dictionary = {"fijado": false, "salio": false, "dano": 0.0, "adelanto": -1.0, "circulo": 0.0, "adelantadas": 0}
	var vida0: float = _j.vida
	var t0: float = reloj.t
	var t_carga: float = -1.0
	var anterior: float = reloj.t
	var antes: Array = _flechas()
	var flecha: Node = null                  # ojo: una vez liberada compara igual que null, por eso se mira `res["salio"]`
	while reloj.t - t0 < 6.0:
		var dt: float = reloj.t - anterior
		anterior = reloj.t
		var andando: bool = true
		var rumbo := Vector3(0.0, 0.0, 1.0)
		if que == "tarde":
			andando = t_carga >= 0.0 and reloj.t - t_carga > 0.6
		if res["fijado"] and que == "para":
			andando = false
		if res["fijado"] and que == "gira":
			rumbo = Vector3(-1.0, 0.0, 0.0)
		if andando:
			p += rumbo * vel * dt
		_poner(p)
		_j._t_inv = 0.0
		await avanzar(1)
		if t_carga < 0.0 and g._carga > 0.0:
			t_carga = reloj.t
		if not res["fijado"]:
			if g._apunte_es_fijo:
				res["fijado"] = true
				res["adelanto"] = _plano(g._apunte_fijado, _j.position)
			elif (g._carga > 0.0 or g._golpe_pendiente) and g._aviso != null and is_instance_valid(g._aviso):
				res["circulo"] = _plano(g._aviso.centro, _j.position)
		if not res["salio"]:
			for f in _flechas():
				if not antes.has(f):
					flecha = f
					res["salio"] = true
		elif not is_instance_valid(flecha) or flecha.is_queued_for_deletion():
			break
	await avanzar(2)
	res["dano"] = vida0 - _j.vida
	res["adelantadas"] = g._tactica.adelantadas
	print("      disparo %.2f %s: %s" % [vel, que, str(res)])
	_quitar(g)
	return res


func _caso_adelanto() -> void:
	_interruptores(false, false, false, true)
	for vel in [1.12, 3.0]:
		var r: Dictionary = await _disparo(vel, "recta")
		_ok("7 recta a %.2f u/s: apunta %.2f u por delante y le llega (%.0f de daño)" % [vel, r.get("adelanto", -1.0), r.get("dano", 0.0)],
			r.get("salio", false) and r["adelanto"] > 0.75 and r["adelanto"] <= ArqueroTactica.ADELANTO_MAX + 0.05 and r["dano"] > 0.0 and r["adelantadas"] == 1)
		_ok("7 recta a %.2f u/s: el círculo de aviso va por delante de ella (%.2f u)" % [vel, r.get("circulo", 0.0)], r.get("circulo", 0.0) > 0.75)
	for que in ["para", "gira"]:
		var r2: Dictionary = await _disparo(1.12, que)
		_ok("7 «%s» al fijarse la línea: no le da (adelanto %.2f, daño %.0f)" % [que, r2.get("adelanto", -1.0), r2.get("dano", -1.0)],
			r2.get("salio", false) and r2["adelanto"] > 0.75 and r2["dano"] == 0.0)
	var r3: Dictionary = await _disparo(1.12, "tarde")
	_ok("7 menos de ADELANTO_T en recta: apunta a donde está (adelanto %.3f, círculo %.3f)" % [r3.get("adelanto", -1.0), r3.get("circulo", -1.0)],
		r3.get("salio", false) and r3["adelanto"] < 0.08 and r3["circulo"] < 0.1 and r3["adelantadas"] == 0)
	# para comparar, lo de antes: la misma andada recta sin ADELANTO
	_interruptores(false, false, false, false)
	var r4: Dictionary = await _disparo(1.12, "recta")
	print("MEDIDA sin ADELANTO, recta a 1,12 u/s: apunte a %.2f u de ella al fijar, daño %.0f" % [r4.get("adelanto", -1.0), r4.get("dano", -1.0)])


func _caso_puesto() -> void:
	_interruptores(false, false, false, true)
	var g: Combate3D = await _montar(Vector3(-4.0, 0.0, -3.0), Vector2i(13, 4))
	if g == null:
		return
	g.fijo = true
	var base: Vector3 = _j.position
	var t0: float = reloj.t
	var max_err: float = 0.0
	var max_circulo: float = 0.0
	var avisos: int = 0
	while reloj.t - t0 < 3.0:
		_poner(base + Vector3(0.0, 0.0, 1.12 * (reloj.t - t0)))
		await avanzar(1)
		var pecho: Vector3 = _j.position + Vector3(0.0, 0.8, 0.0)
		max_err = maxf(max_err, g._apunte_vivo().distance_to(g._con_adelanto(g._origen_flecha(), pecho)))
		if g._carga > 0.0 and g._aviso != null and is_instance_valid(g._aviso):
			avisos += 1
			max_circulo = maxf(max_circulo, _plano(g._aviso.centro, _j.position))
	_ok("8 el de puesto apunta como siempre (error %.4f u) y su círculo va con ella (%.3f u)" % [max_err, max_circulo], max_err < 0.0001 and avisos > 0 and max_circulo < 0.1 and g._tactica.adelantadas == 0,
		"avisos %d, adelantadas %d" % [avisos, g._tactica.adelantadas])
	_quitar(g)


func _caso_agua() -> void:
	maqueta.queue_free()
	await avanzar(5)
	CoordinadorEncuentro.reiniciar()
	await cargar(RUTA_BOSQUE)
	if maqueta == null or lanzador == null:
		return
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and is_instance_valid(n):
			(n as Combate3D).set_physics_process(false)
	_j = jugador as Jugador3D
	var g: Combate3D = _arquero(celda_jugador())
	if g == null or g._tactica == null:
		_ok("3 hay un arquero en el Bosque", false)
		return
	g.set_physics_process(false)
	for y in range(2, 40):
		for x in range(2, 60):
			var agua := Vector2i(x, y)
			if not Terreno3D.en_mapa(agua) or not g._es_agua_honda(agua):
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var orilla: Vector2i = agua + d
				if not Terreno3D.en_mapa(orilla) or Terreno3D.es_agua(orilla) or Terreno3D.bloqueada(orilla) or not Terreno3D.pisable(orilla, Terreno3D.altura_en(orilla), false, Terreno3D.altura_en(orilla), false):
					continue
				g.position = Terreno3D.centro_de(orilla, Terreno3D.y_pies(orilla))
				var dentro: Vector3 = g.position.lerp(Terreno3D.centro_de(agua, g.position.y), 0.65)
				var control: bool = g._tactica._tramo_andable(g.position.lerp(dentro, 0.2))
				_ok("3 el brinco no cae a agua honda (orilla %s, agua %s)" % [str(orilla), str(agua)], control and Terreno3D.celda_de(dentro) == agua and not g._tactica._tramo_andable(dentro))
				_quitar(g)
				return
	_ok("3 hay una orilla de agua honda en el Bosque para probar", false)
	_quitar(g)
