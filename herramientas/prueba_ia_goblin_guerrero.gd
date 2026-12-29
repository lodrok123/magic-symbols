extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · LA IA NUEVA DEL GOBLIN GUERRERO: la EMBESTIDA (enemigos/goblin_embestida.gd) y el FLANQUEO y CUBRIR AL ARQUERO (`Combate3D._recolocar`). Sobre la ArenaCombate real, con goblins y
## jugadora de verdad. La jugadora «se aleja andando» moviéndola ALEJA_V u/s. Los tres interruptores están apagados de serie: la prueba los enciende y los deja como estaban.
##   1  apagada: aunque ella se aleje dentro de la franja, no hay embestida;
##   2  encendida: se aleja → tras EMB_T_ALEJA, aviso parable en franja, EMB_AVISO quieto, corre (clip `run`) y le pega EMB_DANO aunque siga andando hacia atrás; el aviso acaba al golpear;
##   2b la voltereta justo antes del contacto da tiempo bruja, no recibe daño y él queda vendido como si hubiera fallado;
##   3  se aparta de lado en el aviso: sin daño y vendido EMB_VENDIDO_FALLO s sin atacar ni moverse;
##   4  la guardia la para (sin daño de vida);
##   5  un muro la para;
##   6  un impacto durante el aviso la corta (enfriamiento EMB_CD_CORTADO);
##   7  a menos de EMB_MIN no embiste (golpe de siempre); quieta en la franja tampoco antes de EMB_T_PERSIGUE; escapándose sin alejarse, embiste al cumplirse;
##   8  con tres guerreros nunca hay más de MAX_ATACANTES atacando;
##   9  FLANQUEO_REAL: el que espera se va al lado contrario de los que atacan y se queda quieto;
##   10 CUBRE_ARQUERO: el que espera acaba entre ella y el arquero amenazado.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ia_goblin_guerrero.gd

const CASILLA_G := Vector2i(14, 11)
const CENTRO := Vector2i(11, 10)
const Fase = GoblinEmbestida.Fase
const ALEJA_V: float = 1.2                  ## u/s a los que «anda hacia atrás» (algo más que su andar, 1,12)
var _j: Jugador3D = null
var _gd: Guardia = null


func _goblin(c: Vector2i = CASILLA_G, id: String = "goblin_warrior_chibi") -> Combate3D:
	var r: Dictionary = {"clase": "combate", "id": id, "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "P_%s_%d_%d" % [id, c.x, c.y], "nombre": id,
		"debil": "", "resiste": "", "fijo": false, "quieto": false, "premia_tinta": true, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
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


func _reset() -> void:
	for k in [KEY_C, KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_F, KEY_SPACE, KEY_CTRL]:
		_tecla(k as Key, false)
	Guardia.ACTIVA = true
	Engine.time_scale = 1.0
	CoordinadorEncuentro.reiniciar()
	_j.bloqueado = false
	_j.vida = 1.0e6
	_j._t_inv = 0.0
	_j._t_golpe = 0.0
	_j._t_roll = 0.0
	_j._roll_cd = 0.0
	_j._empuje = Vector3.ZERO
	_gd.reiniciar()
	_gd.paradas = 0
	await avanzar(3)


## Un guerrero nuevo con la jugadora `dist` u al oeste de él.
func _montar(dist: float) -> Combate3D:
	await _reset()
	var g: Combate3D = _goblin()
	if g == null or g._embestida == null:
		_ok("0 hay un guerrero con embestida", false)
		return null
	_poner(g.position + Vector3(-dist, 0.0, 0.0))
	return g


## Un fotograma con ella andando hacia `hacia`.
func _andar(hacia: Vector3) -> void:
	_poner(_j.position + hacia * ALEJA_V / 30.0)
	await avanzar(1)


## Ella se aleja andando (hacia `hacia`) hasta que él empieza el aviso (máx `max_s`). Devuelve los s que tardó, o -1.
func _provocar(g: Combate3D, hacia: Vector3 = Vector3(-1, 0, 0), max_s: float = 3.0) -> float:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		await _andar(hacia)
		if g._embestida.fase == Fase.AVISO:
			return reloj.t - t0
	return -1.0


## Avanza hasta que su fase sea `f` (máx `max_s`). Devuelve los s o -1.
func _hasta(g: Combate3D, f: int, max_s: float) -> float:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		if g._embestida.fase == f:
			return reloj.t - t0
		await avanzar(1)
	return -1.0


## Mide cuánto dura el VENDIDO y si en ese rato ataca o se mueve (con la jugadora a 0,8 u, al alcance de su golpe).
func _medir_vendido(g: Combate3D) -> Dictionary:
	var pos0: Vector3 = g.position
	var vida0: float = _j.vida
	var t0: float = reloj.t
	var ataco: bool = false
	_poner(g.position + Vector3(-0.8, 0.0, 0.0))
	while g._embestida.fase == Fase.VENDIDO and reloj.t - t0 < 3.0:
		_j._t_inv = 0.0
		await avanzar(1)
		if g._embestida.fase == Fase.VENDIDO:
			ataco = ataco or g._golpe_pendiente or g._carga > 0.0 or _j.vida < vida0
	return {"s": reloj.t - t0, "movido": _plano(g.position, pos0), "ataco": ataco}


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
	_gd = _j.guardia
	_ok("0 la jugadora tiene guardia", _gd != null)
	if _gd == null:
		return
	var antes_emb: bool = GoblinEmbestida.ACTIVO
	var antes_fla: bool = Combate3D.FLANQUEO_REAL
	var antes_cub: bool = Combate3D.CUBRE_ARQUERO
	var antes_max: int = CoordinadorEncuentro.MAX_ATACANTES
	_ok("0 los tres interruptores vienen apagados de serie", not antes_emb and not antes_fla and not antes_cub)
	Combate3D.FLANQUEO_REAL = false
	Combate3D.CUBRE_ARQUERO = false
	await _caso_apagada()
	GoblinEmbestida.ACTIVO = true
	await _caso_alejandose()
	await _caso_voltereta()
	await _caso_de_lado()
	await _caso_guardia()
	await _caso_muro()
	await _caso_cortada()
	await _caso_rangos()
	await _caso_coordinador()
	await _caso_flanqueo()
	await _caso_arquero()
	GoblinEmbestida.ACTIVO = antes_emb
	Combate3D.FLANQUEO_REAL = antes_fla
	Combate3D.CUBRE_ARQUERO = antes_cub
	CoordinadorEncuentro.MAX_ATACANTES = antes_max


func _caso_apagada() -> void:
	GoblinEmbestida.ACTIVO = false
	var g: Combate3D = await _montar(4.2)
	if g == null:
		return
	var t: float = await _provocar(g, Vector3(-1, 0, 0), 2.0)
	_ok("1 apagada: alejándose desde 4,2 u no hay embestida", t < 0.0 and g._embestida.embestidas == 0 and g.estado == "persigue")
	_quitar(g)
	await avanzar(3)


func _caso_alejandose() -> void:
	var g: Combate3D = await _montar(4.2)
	if g == null:
		return
	var s: GoblinEmbestida = g._embestida
	var t_disparo: float = await _provocar(g)
	_ok("2 alejándose empieza el aviso tras EMB_T_ALEJA (%.2f s)" % t_disparo, t_disparo >= GoblinEmbestida.EMB_T_ALEJA - 0.04 and t_disparo <= GoblinEmbestida.EMB_T_ALEJA + 0.25)
	if t_disparo < 0.0:
		_quitar(g)
		return
	var av: AvisoAtaque3D = g._aviso
	var d0: float = _plano(_j.position, g.position)
	_ok("2 aviso rectangular y parable, desde sus pies", av != null and av.forma == "rect" and not av.imparable and _plano(av.centro, g.position) < 0.05)
	_ok("2 largo %.2f u (ella a %.2f + %.1f, tope %.1f) y mitad de ancho %.2f" % [s.largo, d0, GoblinEmbestida.EMB_PASADO, GoblinEmbestida.EMB_LARGO_MAX, av.ancho if av != null else -1.0],
		av != null and absf(s.largo - minf(d0 + GoblinEmbestida.EMB_PASADO, GoblinEmbestida.EMB_LARGO_MAX)) < 0.08 and av.largo == s.largo and absf(av.ancho - GoblinEmbestida.EMB_ANCHO) < 0.001)
	_ok("2 con ficha del coordinador", g._golpe_pendiente and CoordinadorEncuentro.tiene(g))
	var pos0: Vector3 = g.position
	var vida0: float = _j.vida
	var t0: float = reloj.t
	while s.fase == Fase.AVISO and reloj.t - t0 < 2.0:
		await _andar(Vector3(-1, 0, 0))
	var t_aviso: float = reloj.t - t0
	_ok("2 quieto EMB_AVISO = %.2f s (medido %.2f)" % [GoblinEmbestida.EMB_AVISO, t_aviso], absf(t_aviso - GoblinEmbestida.EMB_AVISO) < 0.07 and _plano(g.position, pos0) < 0.2)
	var queda: float = -1.0
	var clip: String = ""
	var t1: float = reloj.t
	while s.fase == Fase.CARRERA and reloj.t - t1 < 2.0:
		if av != null and is_instance_valid(av) and not av.cancelado and _j.vida == vida0:
			queda = av.queda()
		await _andar(Vector3(-1, 0, 0))
		if s.fase == Fase.CARRERA:
			clip = g.pj.animacion_actual
	_ok("2 en la carrera suena el clip de correr («%s»)" % clip, clip == "run")
	_ok("2 la alcanza aunque siga andando hacia atrás: %.0f de daño" % (vida0 - _j.vida), absf((vida0 - _j.vida) - GoblinEmbestida.EMB_DANO) < 0.01 and s.aciertos == 1)
	_ok("2 el aviso acababa al golpear (le quedaban %.2f s un fotograma antes) y ya no está" % queda, queda >= 0.0 and queda <= 0.12 and g._aviso == null)
	_ok("2 acaba vendido y sin golpe en camino, con enfriamiento %.2f" % s.cd, s.fase == Fase.VENDIDO and not g._golpe_pendiente and absf(s.cd - GoblinEmbestida.EMB_CD) < 0.15)
	print("MEDIDA carrera: %.2f s · %.2f u · clip run dur %.2f, zancada %.2f → pide ×%.2f (tope ×%.1f)" % [reloj.t - t1, s.recorrido, g.pj.duracion("run"), g.zancada_goblin("run"),
		GoblinEmbestida.EMB_VEL * g.pj.duracion("run") / maxf(g.zancada_goblin("run"), 0.001), GoblinEmbestida.EMB_CLIP_MAX])
	var v: Dictionary = await _medir_vendido(g)
	_ok("2 vendido EMB_VENDIDO_ACIERTO = %.2f s (medido %.2f)" % [GoblinEmbestida.EMB_VENDIDO_ACIERTO, v["s"]], absf(float(v["s"]) - GoblinEmbestida.EMB_VENDIDO_ACIERTO) < 0.1)
	_quitar(g)
	await avanzar(3)


func _caso_voltereta() -> void:
	var g: Combate3D = await _montar(4.2)
	if g == null:
		return
	var s: GoblinEmbestida = g._embestida
	if await _provocar(g) < 0.0:
		_ok("2b embiste", false)
		_quitar(g)
		return
	await _hasta(g, Fase.CARRERA, 2.0)
	var av: AvisoAtaque3D = g._aviso
	var n: int = 0
	while s.fase == Fase.CARRERA and av != null and is_instance_valid(av) and av.queda() > AvisoAtaque3D.VENTANA_CUERPO - 0.05 and n < 40:
		await avanzar(1)
		n += 1
	var vida0: float = _j.vida
	var veces0: int = TiempoBruja.veces
	_j._iniciar_voltereta(Vector3(0, 0, 1))
	_ok("2b rodar justo antes del contacto abre el tiempo bruja", TiempoBruja.veces == veces0 + 1)
	await _hasta(g, Fase.VENDIDO, 4.0)
	_ok("2b sin daño y cuenta como fallo (aciertos %d)" % s.aciertos, _j.vida == vida0 and s.aciertos == 0 and is_equal_approx(s._vendido_s, GoblinEmbestida.EMB_VENDIDO_FALLO))
	var t_b: float = reloj.t
	while TiempoBruja.activa() and reloj.t - t_b < 8.0:
		await avanzar(1)
	Engine.time_scale = 1.0
	_quitar(g)
	await avanzar(10)


func _caso_de_lado() -> void:
	var g: Combate3D = await _montar(4.2)
	if g == null:
		return
	var s: GoblinEmbestida = g._embestida
	if await _provocar(g) < 0.0:
		_ok("3 embiste", false)
		_quitar(g)
		return
	var vida0: float = _j.vida
	_poner(_j.position + Vector3(0.0, 0.0, 2.0))
	await _hasta(g, Fase.VENDIDO, 3.0)
	_ok("3 de lado no recibe daño (aciertos %d)" % s.aciertos, _j.vida == vida0 and s.aciertos == 0 and s.embestidas == 1)
	_ok("3 corrió toda la franja sin corregir (%.2f de %.2f u)" % [s.recorrido, s.largo], absf(s.recorrido - s.largo) < 0.05 and absf(g.position.z - s.origen.z) < 0.05)
	var v: Dictionary = await _medir_vendido(g)
	_ok("3 vendido EMB_VENDIDO_FALLO = %.2f s (medido %.2f)" % [GoblinEmbestida.EMB_VENDIDO_FALLO, v["s"]], absf(float(v["s"]) - GoblinEmbestida.EMB_VENDIDO_FALLO) < 0.1)
	_ok("3 sin atacar ni moverse (se movió %.3f u)" % float(v["movido"]), not bool(v["ataco"]) and float(v["movido"]) < 0.02)
	_quitar(g)
	await avanzar(3)


func _caso_guardia() -> void:
	var g: Combate3D = await _montar(4.2)
	if g == null:
		return
	var s: GoblinEmbestida = g._embestida
	if await _provocar(g) < 0.0:
		_ok("4 embiste", false)
		_quitar(g)
		return
	_tecla(KEY_C, true)
	await avanzar_s(0.3)
	_ok("4 guardia levantada antes del golpe", _gd.levantada)
	var vida0: float = _j.vida
	var par0: int = _gd.paradas
	await _hasta(g, Fase.VENDIDO, 3.0)
	_ok("4 la guardia la para: sin daño de vida (%.0f → %.0f), paradas %d" % [vida0, _j.vida, _gd.paradas - par0], _j.vida == vida0 and _gd.paradas == par0 + 1 and s.aciertos == 1)
	_ok("4 y el vendido es el corto", is_equal_approx(s._vendido_s, GoblinEmbestida.EMB_VENDIDO_ACIERTO))
	_tecla(KEY_C, false)
	_quitar(g)
	await avanzar(3)


func _caso_muro() -> void:
	var muro := Vector2i(-1, -1)
	for fy in range(3, 26):
		for fx in range(8, 36):
			var c := Vector2i(fx, fy)
			if muro.x >= 0 or not Terreno3D.en_mapa(c) or not Terreno3D.celda_solida(c, 0):
				continue
			var libre: bool = true
			for k in range(1, 6):
				var q := Vector2i(fx - k, fy)
				if not Terreno3D.en_mapa(q) or Terreno3D.celda_solida(q, 0) or Terreno3D.altura_en(q) != 0:
					libre = false
			if libre:
				muro = c
	_ok("5 hay un muro con 5 casillas libres delante", muro.x >= 0)
	if muro.x < 0:
		return
	await _reset()
	var cara_x: float = Terreno3D.centro_de(muro).x - Terreno3D.casilla * 0.5
	var g: Combate3D = _goblin(Vector2i(muro.x - 4, muro.y))
	if g == null:
		_ok("5 hay guerrero", false)
		return
	g.position.z = Terreno3D.centro_de(muro).z
	var j_x: float = cara_x - 1.4
	g.position.x = j_x - 4.0
	g.casa = g.position
	_poner(Vector3(j_x, 0.0, g.position.z))
	var s: GoblinEmbestida = g._embestida
	if await _provocar(g, Vector3(1, 0, 0)) < 0.0:
		_ok("5 embiste hacia el muro", false)
		_quitar(g)
		return
	_ok("5 la franja se mete en el muro (acaba en x %.2f, cara %.2f)" % [s.origen.x + s.largo, cara_x], s.origen.x + s.largo > cara_x)
	_poner(_j.position + Vector3(0.0, 0.0, 2.0))                  # se aparta: que corra hasta el muro
	var x_max: float = g.position.x
	var t0: float = reloj.t
	while (s.fase == Fase.AVISO or s.fase == Fase.CARRERA) and reloj.t - t0 < 3.0:
		await avanzar(1)
		x_max = maxf(x_max, g.position.x)
	_ok("5 no lo atraviesa (x máx %.2f ≤ %.2f)" % [x_max, cara_x], x_max <= cara_x + 0.001)
	_ok("5 carrera corta (%.2f de %.2f u), vendido y sin aviso" % [s.recorrido, s.largo], s.paradas_por_muro == 1 and s.recorrido < s.largo - 0.1 and s.fase == Fase.VENDIDO and g._aviso == null)
	_quitar(g)
	await avanzar(3)


func _caso_cortada() -> void:
	var g: Combate3D = await _montar(4.2)
	if g == null:
		return
	var s: GoblinEmbestida = g._embestida
	if await _provocar(g) < 0.0:
		_ok("6 embiste", false)
		_quitar(g)
		return
	await avanzar(4)
	var av: AvisoAtaque3D = g._aviso
	var vida0: float = _j.vida
	g.receive_damage(1.0)
	await avanzar(2)
	_ok("6 un impacto en el aviso la corta (fase %d, cortadas %d)" % [int(s.fase), s.cortadas], s.fase == Fase.LIBRE and s.cortadas == 1)
	_ok("6 sin aviso ni golpe en camino ni ficha", (av == null or not is_instance_valid(av) or av.cancelado) and not g._golpe_pendiente and not CoordinadorEncuentro.tiene(g))
	_ok("6 enfriamiento corto (%.2f ≤ %.1f)" % [s.cd, GoblinEmbestida.EMB_CD_CORTADO], s.cd > 1.0 and s.cd <= GoblinEmbestida.EMB_CD_CORTADO + 0.001)
	_ok("6 sin carrera ni daño", s.embestidas == 0 and s.recorrido == 0.0 and _j.vida == vida0)
	_quitar(g)
	await avanzar(3)


func _caso_rangos() -> void:
	var g: Combate3D = await _montar(2.2)
	if g == null:
		return
	var s: GoblinEmbestida = g._embestida
	var vida0: float = _j.vida
	var activa: bool = false
	var t0: float = reloj.t
	# 28/12: con el garrote empieza a pegar a 0,9 u (antes 1,2) y a 0,31 u/s ese trecho de más es 1 s: se le dan 6 s (antes 4).
	while reloj.t - t0 < 6.0 and _j.vida == vida0:
		_j._t_inv = 0.0
		await avanzar(1)
		activa = activa or s.activo()
	_ok("7 a 2,2 u (menos de EMB_MIN) no embiste: golpe de siempre (%.0f de daño)" % (vida0 - _j.vida), not activa and absf((vida0 - _j.vida) - Combate3D.DANO_GOLPE) < 0.01)
	_quitar(g)
	await avanzar(3)
	# quieta en la franja: se acerca corriendo como siempre
	var g2: Combate3D = await _montar(4.4)
	if g2 == null:
		return
	var vida1: float = _j.vida
	activa = false
	t0 = reloj.t
	while reloj.t - t0 < 2.0:
		await avanzar(1)
		activa = activa or g2._embestida.activo()
	# (el chibi persigue con `walk02`, a ~0,3 u/s: en 2 s apenas recorta; no se le exige que llegue)
	_ok("7 quieta a 4,4 u, antes de EMB_T_PERSIGUE, no embiste: se acerca como siempre (acaba a %.2f u)" % _plano(_j.position, g2.position), not activa and _plano(_j.position, g2.position) < 4.2 and vida1 == _j.vida)
	_quitar(g2)
	await avanzar(3)
	# se le escapa sin que cuente como «alejarse»: se le sube el umbral para medir solo el reloj de persecución
	var v_aleja: float = GoblinEmbestida.EMB_V_ALEJA
	GoblinEmbestida.EMB_V_ALEJA = 1.0e6
	var g3: Combate3D = await _montar(4.0)
	if g3 != null:
		t0 = reloj.t
		var t_emb: float = -1.0
		while reloj.t - t0 < 4.0:
			_poner(g3.position + Vector3(-4.0, 0.0, 0.0))
			await avanzar(1)
			if g3._embestida.activo():
				t_emb = reloj.t - t0
				break
		_ok("7 persiguiéndola sin atacar embiste a los EMB_T_PERSIGUE = %.1f s (%.2f)" % [GoblinEmbestida.EMB_T_PERSIGUE, t_emb], t_emb >= GoblinEmbestida.EMB_T_PERSIGUE - 0.1 and t_emb <= GoblinEmbestida.EMB_T_PERSIGUE + 0.3)
		_quitar(g3)
	GoblinEmbestida.EMB_V_ALEJA = v_aleja
	await avanzar(3)


func _caso_coordinador() -> void:
	await _reset()
	var gs: Array = []
	for c in [Vector2i(14, 11), Vector2i(14, 12), Vector2i(14, 10)]:
		var g: Combate3D = _goblin(c)
		if g != null:
			gs.append(g)
	_ok("8 hay tres guerreros", gs.size() == 3)
	if gs.size() == 3:
		# los tres dentro de la franja a la vez, en abanico al este de ella (en fila, los de los lados quedaban fuera de EMB_MAX)
		colocar_jugador(CENTRO)
		for i in range(3):
			_en_angulo(gs[i], [90.0, 60.0, 120.0][i], 3.8)
		CoordinadorEncuentro.reiniciar()
		var max_a: int = 0
		var max_emb: int = 0
		var t0: float = reloj.t
		while reloj.t - t0 < 4.0:
			_j._t_inv = 0.0
			if reloj.t - t0 < 1.5:
				await _andar(Vector3(-1, 0, 0))
			else:
				await avanzar(1)
			var n: int = 0
			var e: int = 0
			for g in gs:
				var cb: Combate3D = g
				var emb: bool = cb._embestida.fase == Fase.AVISO or cb._embestida.fase == Fase.CARRERA
				e += 1 if emb else 0
				n += 1 if emb or cb._golpe_pendiente or cb._carga > 0.0 else 0
			max_a = maxi(max_a, n)
			max_emb = maxi(max_emb, e)
		_ok("8 nunca más de %d atacando (máx %d, de ellos embistiendo %d, fichas negadas %d)" % [CoordinadorEncuentro.MAX_ATACANTES, max_a, max_emb, CoordinadorEncuentro.negadas],
			max_emb >= 1 and max_a <= CoordinadorEncuentro.MAX_ATACANTES and CoordinadorEncuentro.negadas >= 1)
	for g in gs:
		_quitar(g)
	await avanzar(3)


## Coloca a `g` a `radio` u de la jugadora, en el ángulo `grados` (0 = +Z, 90 = +X), ya peleando.
func _en_angulo(g: Combate3D, grados: float, radio: float) -> void:
	var a: float = deg_to_rad(grados)
	g.position = Vector3(_j.position.x + sin(a) * radio, g.position.y, _j.position.z + cos(a) * radio)
	g.objetivo = _j
	g.estado = "persigue"


## Los de `fijos` son estatuas con ficha (no piensan); `g` es el que espera. Avanza `segundos` y devuelve lo que se movió `g` en el último medio segundo.
func _esperar_con_fichas(g: Combate3D, fijos: Array, segundos: float) -> float:
	var t0: float = reloj.t
	var marca: Vector3 = Vector3.INF
	var movido: float = 0.0
	while reloj.t - t0 < segundos:
		for f in fijos:
			CoordinadorEncuentro.soltar(f)              # que la ficha no caduque (caduca con el reloj de pared)
			CoordinadorEncuentro.puede(f)
		_j._t_inv = 1.0e9
		await avanzar(1)
		if reloj.t - t0 >= segundos - 0.5:
			if marca != Vector3.INF:
				movido += _plano(g.position, marca)
			marca = g.position
	return movido


func _caso_flanqueo() -> void:
	for encendido in [true, false]:
		await _reset()
		colocar_jugador(CENTRO)
		var a1: Combate3D = _goblin(CENTRO + Vector2i(1, 0))
		var a2: Combate3D = _goblin(CENTRO + Vector2i(1, 1))
		var w: Combate3D = _goblin(CENTRO + Vector2i(0, 1))
		if a1 == null or a2 == null or w == null:
			_ok("9 hay tres guerreros", false)
			return
		for a in [a1, a2]:
			(a as Combate3D).set_physics_process(false)
		_en_angulo(a1, 90.0, 1.2)
		_en_angulo(a2, 50.0, 1.2)
		_en_angulo(w, 20.0, 1.25)
		CoordinadorEncuentro.reiniciar()
		CoordinadorEncuentro.puede(a1)
		CoordinadorEncuentro.puede(a2)
		Combate3D.FLANQUEO_REAL = encendido
		var movido: float = await _esperar_con_fichas(w, [a1, a2], 6.0)
		var media: Vector3 = ((a1.position - _j.position).normalized() + (a2.position - _j.position).normalized())
		var suyo: Vector3 = w.position - _j.position
		media.y = 0.0
		suyo.y = 0.0
		var ang: float = rad_to_deg(suyo.angle_to(media))
		if encendido:
			_ok("9 el que espera está en el lado contrario (%.0f° de la media de los que atacan) y quieto (%.3f u)" % [ang, movido], ang > 120.0 and movido < 0.03 and w.recolocaciones > 0)
		else:
			_ok("9 apagado no es ese comportamiento: sigue rodeándola (%.0f°, se movió %.2f u en el último medio segundo)" % [ang, movido], movido > 0.1)
		for c in [a1, a2, w]:
			_quitar(c)
		await avanzar(3)
	Combate3D.FLANQUEO_REAL = false


func _caso_arquero() -> void:
	await _reset()
	colocar_jugador(CENTRO)
	var ar: Combate3D = _goblin(CENTRO + Vector2i(1, 0), "goblin_archer_chibi")
	var w: Combate3D = _goblin(CENTRO + Vector2i(0, 1))
	if ar == null or w == null:
		_ok("10 hay arquero y guerrero", false)
		return
	ar.set_physics_process(false)
	_en_angulo(ar, 90.0, 3.0)
	_en_angulo(w, 0.0, 1.25)
	var antes_max: int = CoordinadorEncuentro.MAX_ATACANTES
	CoordinadorEncuentro.MAX_ATACANTES = 1
	CoordinadorEncuentro.reiniciar()
	CoordinadorEncuentro.puede(ar)
	Combate3D.CUBRE_ARQUERO = true
	var movido: float = await _esperar_con_fichas(w, [ar], 5.0)
	var linea: Vector3 = ar.position - _j.position
	var suyo: Vector3 = w.position - _j.position
	linea.y = 0.0
	suyo.y = 0.0
	var k: float = suyo.dot(linea) / linea.length_squared()
	var lado: float = (suyo - linea * k).length()
	_ok("10 acaba entre ella y el arquero (a %.2f del camino, %.2f u de la línea, se mueve %.3f)" % [k, lado, movido], k > 0.15 and k < 0.85 and lado < 0.3 and movido < 0.1)
	Combate3D.CUBRE_ARQUERO = false
	CoordinadorEncuentro.MAX_ATACANTES = antes_max
	_quitar(ar)
	_quitar(w)
	await avanzar(3)
