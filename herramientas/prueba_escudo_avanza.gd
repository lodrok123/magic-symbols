extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · AVANZA CUBIERTO (`Escudo3D.AVANZA_CUBIERTO`): con el escudo de madera ardiendo o aguantando un chorro, el guerrero sigue avanzando detrás de él. Sobre la ArenaCombate, con
## el haz de fuego DE VERDAD (ratón, tecla 1 mantenida y lanzador) y un goblin cada vez. La jugadora, al oeste; el goblin, al este.
##   1  con el interruptor apagado (de serie viene encendido desde el 30/12): quieto y con el bucle del brazo, como siempre;
##   2  encendido, ella quieta a 3, 4 y 5 u: sin daño mientras aguanta, arde, avanza (u/s, clip `run`), no embiste, a 4 u llega y golpea; a qué distancia se consume;
##   3  consumido: el haz ya le quita vida y queda aturdido;
##   4  por la espalda, andando cubierto, sí recibe daño;  5  un muro de fuego en medio lo frena;  6  el agua lo apaga y conserva el escudo;
##   7  la tapadera de metal igual con el interruptor encendido o apagado;  8  ella retrocediendo andando (solo se mide).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_escudo_avanza.gd

const CASILLA_G := Vector2i(17, 6)
const RETIRADA_V: float = 1.12             ## u/s: el andar de la jugadora

var _j: Jugador3D = null
var _g: Combate3D = null
var _n: int = 0


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	_ok("0 AVANZA_CUBIERTO viene encendido de serie (30/12)", Escudo3D.AVANZA_CUBIERTO)
	var avanza_antes: bool = Escudo3D.AVANZA_CUBIERTO
	Escudo3D.AVANZA_CUBIERTO = false                    # el primer caso mide el comportamiento de antes
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	_j = jugador as Jugador3D
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	for id in ["escudo_a", "escudo_b", "coraza_arena", "limo_brasa_arena"]:
		var n: Node = z.nodo(id) if z != null else null
		if n is Combate3D:
			(n as Combate3D).retirar()
	for id in ["compana_arena", "mouro_arena", "tumba_arena"]:
		var n: Node = z.nodo(id) if z != null else null
		if n != null:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var emb: bool = GoblinEmbestida.ACTIVO
	GoblinEmbestida.ACTIVO = true                       # para ver que cubierto no embiste

	await _caso_apagado()
	Escudo3D.AVANZA_CUBIERTO = true
	for d in [3.0, 4.0, 5.0]:
		await _caso_quieta(d)
	await _caso_espalda()
	await _caso_muro()
	await _caso_agua()
	await _caso_retirada()
	await _caso_metal()
	Escudo3D.AVANZA_CUBIERTO = avanza_antes
	GoblinEmbestida.ACTIVO = emb
	_quitar()


func _quitar() -> void:
	if _g != null and is_instance_valid(_g):
		_g.retirar()
	_g = null


func _apagar_fuegos() -> void:
	for z in lanzador._zonas_v2:
		if is_instance_valid(z):
			(z as Node).queue_free()
	lanzador._zonas_v2 = []
	Combate3D.olvidar_fuego()


## Un guerrero nuevo con escudo y la jugadora `dist` u al oeste, ya persiguiéndola.
func _nuevo(dist: float, material: String = "madera", quieto: bool = false) -> Combate3D:
	_tecla(KEY_1, false)
	_quitar()
	await avanzar_s(0.3)
	_apagar_fuegos()
	CoordinadorEncuentro.reiniciar()
	var p: Vector3 = Terreno3D.centro_de(CASILLA_G, Terreno3D.y_pies(CASILLA_G))
	_poner(p + Vector3(-dist, 0.0, 0.0))
	await avanzar_s(1.5)                                  # que la cámara llegue: el ratón apunta a través de ella
	_n += 1
	var r: Dictionary = {"clase": "combate", "id": "goblin_warrior_chibi", "casa": p, "nombre_nodo": "Avanza%d" % _n, "nombre": "avanza", "debil": "", "resiste": "", "fijo": false,
		"quieto": quieto, "premia_tinta": false, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	_g = Combate3D.recrear(r, maqueta as Node3D, _j, lanzador)
	Escudo3D.equipar(_g, true, material)
	_g.health = 1.0e6
	_g.vida_max = 1.0e6
	_g.mirada = Vector3(-1.0, 0.0, 0.0)
	_g.pj.mirar(_g.mirada, 1.0)
	_g.objetivo = _j
	_g.estado = "persigue"
	_g.ultima_pos = _j.position
	_j.vida = 1.0e6
	return _g


func _poner(p: Vector3) -> void:
	var y: float = _j.position.y
	colocar_jugador(Terreno3D.celda_de(p))
	_j.position = Vector3(p.x, y, p.z)
	if _j.pj != null:
		_j.pj.position = _j.position
	_j._empuje = Vector3.ZERO


func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _raton(meta: Vector3) -> void:
	var p: Vector2 = lanzador.camara.unproject_position(Vector3(meta.x, float(jugador.call("y_pies_actual")), meta.z))
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * p
	ev.global_position = ev.position
	Input.parse_input_event(ev)


## Lanza el haz de fuego hacia el goblin y deja la tecla mantenida. Devuelve si quedó sostenido.
func _haz() -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("linea_x")
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	_raton(_g.position)
	await avanzar(2)
	var antes: int = eventos("cast").size()
	_tecla(KEY_1, true)
	await avanzar(3)
	_tecla(KEY_1, false)
	var n: int = 0
	while eventos("cast").size() == antes and n < 120:
		await process_frame
		n += 1
	if eventos("cast").size() == antes:
		return false
	_tecla(KEY_1, true)
	await avanzar(2)
	return not lanzador._haz_sost.is_empty() and bool(lanzador._haz_sost["activo"])


## Un fotograma con el haz puesto sobre él (y la tinta llena).
func _paso() -> void:
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	_raton(_g.position)
	await process_frame


func _caso_apagado() -> void:
	await _nuevo(4.0)
	var salio: bool = await _haz()
	_ok("1 sale el haz de fuego sostenido", salio)
	var t0: float = reloj.t
	while reloj.t - t0 < 0.8:
		await _paso()
	var p0: Vector3 = _g.position
	while reloj.t - t0 < 2.0:
		await _paso()
	var e: Escudo3D = _g.escudo
	_ok("1 apagado: arde, ocupado y quieto", e.esta_ardiendo() and e.ocupa_al_goblin() and _plano(p0, _g.position) < 0.05, "%s · movido %.2f" % [e.estado, _plano(p0, _g.position)])
	_ok("1 apagado: con el bucle del brazo ardiendo", _g.pj.animacion_actual == Escudo3D.ESTADO_BRAZO_ARDIENDO, _g.pj.animacion_actual)
	_tecla(KEY_1, false)


func _caso_quieta(dist: float) -> void:
	await _nuevo(dist)
	var caso: String = "2 (a %.0f u)" % dist
	var e: Escudo3D = _g.escudo
	var embestidas0: int = eventos("goblin_embestida_aviso").size()
	var avisos0: int = eventos("escudo_avanza").size()
	var salio: bool = await _haz()
	_ok(caso + " sale el haz", salio)
	var t0: float = reloj.t
	var vida0: float = _g.health
	var vida_intacta: bool = true
	var ardio: bool = false
	var bucle: bool = false
	var t_consume: float = -1.0
	var d_consume: float = -1.0
	var t_golpe: float = -1.0
	var metros: float = 0.0
	var segundos: float = 0.0
	var clips: Dictionary = {}
	var vel_anim_mal: int = 0
	var antes: Vector3 = _g.position
	var t_antes: float = reloj.t
	while reloj.t - t0 < 7.0:
		var j_antes: float = _j.vida
		await _paso()
		var dt: float = reloj.t - t_antes
		t_antes = reloj.t
		if t_consume < 0.0:
			ardio = ardio or e.esta_ardiendo()
			bucle = bucle or _g.pj.animacion_actual in [Escudo3D.ESTADO_BRAZO_ARDIENDO, Escudo3D.ESTADO_AGUANTA]
			if e.estado == "quemado":
				t_consume = reloj.t - t0
				d_consume = _plano(_g.position, _j.position)
			else:
				vida_intacta = vida_intacta and _g.health >= vida0
				# andando cubierto: con el clip puesto, sin golpe en marcha y habiendo acabado el gesto
				if e.avanza_cubierto() and e._planta_t <= 0.0 and _g._ataque <= 0.0 and _g.moviendo > 0 and _g.pj.animacion_actual == "run":
					metros += _plano(antes, _g.position)
					segundos += dt
					clips[_g.pj.animacion_actual] = true
					# pies que no patinan: el clip va a lo que pide el suelo (u/s · duración / zancada)
					var esperada: float = _g._v_avance * _g.pj.duracion("run") / _g.zancada_goblin("run")
					if absf(_g.pj.velocidad_animacion() - clampf(esperada, Combate3D.CLIP_ANDAR_MIN, Combate3D.CLIP_ANDAR_MAX)) > 0.05:
						vel_anim_mal += 1
				elif e.avanza_cubierto() and e._planta_t <= 0.0 and _g._ataque <= 0.0 and _g.moviendo > 0:
					clips[_g.pj.animacion_actual] = true
		if t_golpe < 0.0 and _j.vida < j_antes and _g._ataque > 0.0:
			t_golpe = reloj.t - t0
		antes = _g.position
	var v: float = metros / segundos if segundos > 0.0 else 0.0
	print("DATO  %s avanza a %.2f u/s (%.2f s andando; paso natural %.2f) · se consume a los %.2f s a %.2f u · primer golpe %s · clips %s" % [caso, v, segundos, e.v_cubierto(),
		t_consume, d_consume, ("a los %.2f s" % t_golpe) if t_golpe >= 0.0 else "ninguno", str(clips.keys())])
	_ok(caso + " el escudo arde y se consume; hasta entonces no pierde vida", ardio and t_consume > 0.0 and vida_intacta, "consumo %.2f" % t_consume)
	_ok(caso + " sin bucle del brazo ni de aguante mientras avanza", not bucle)
	_ok(caso + " avanza a su paso natural corriendo", segundos > 0.5 and absf(v - e.v_cubierto()) < 0.15 and e.v_cubierto() > 1.0 and clips.keys() == ["run"], "%.2f u/s · %s" % [v, str(clips.keys())])
	_ok(caso + " el clip va a la velocidad del suelo (pies sin patinar)", vel_anim_mal == 0, "%d fotogramas mal" % vel_anim_mal)
	_ok(caso + " apunta una vez que avanza y no embiste", eventos("escudo_avanza").size() == avisos0 + 1 and eventos("goblin_embestida_aviso").size() == embestidas0)
	if dist <= 4.0:
		_ok(caso + " llega y golpea antes de que se consuma", t_golpe >= 0.0 and t_golpe < t_consume + 0.01, "golpe %.2f · consumo %.2f" % [t_golpe, t_consume])
	# 3 · con el escudo consumido, el siguiente haz (uno sostenido dura como mucho HAZ_SOSTENIDO_MAX_S, menos que la quema)
	_tecla(KEY_1, false)
	await avanzar_s(0.6)
	var h1: float = _g.health
	await _haz()
	var t1: float = reloj.t
	while reloj.t - t1 < 1.0:
		await _paso()
	_ok("3 (a %.0f u) consumido, el siguiente haz le quita vida" % dist, _g.health < h1, "%.1f" % (h1 - _g.health))
	var ev: Array = eventos("escudo_consumido")
	_ok("3 (a %.0f u) el registro del consumo lleva la distancia" % dist, not ev.is_empty() and (ev.back() as Dictionary).has("distancia"), str(ev.back()) if not ev.is_empty() else "")
	_tecla(KEY_1, false)
	if dist == 4.0:
		await _nuevo(dist)
		e = _g.escudo
		await _haz()
		t0 = reloj.t
		while e.estado != "quemado" and reloj.t - t0 < 7.0:
			await _paso()
		_ok("3 al consumirse queda aturdido (mano quemada)", e.estado == "quemado" and _g.stun_timer > 0.5, "stun %.2f" % _g.stun_timer)
		var h0: float = _g.health
		_tecla(KEY_1, false)
		_g.on_spell_hit(load("res://nucleo/fire_rune.tres"), Vector3(1, 0, 0), Hechizo.construir(load("res://nucleo/fire_rune.tres"), {}))
		_ok("3 el siguiente disparo de frente ya le quita vida", _g.health < h0, "%.1f" % (h0 - _g.health))


## Un goblin ya andando cubierto (prendido a mano), a `dist` u.
func _cubierto(dist: float, arde_s: float = Escudo3D.T_CONSUMO) -> Combate3D:
	await _nuevo(dist)
	_g.escudo.prender()
	_g.escudo.arde_t = arde_s
	await avanzar_s(0.8)
	return _g


func _caso_espalda() -> void:
	await _cubierto(5.0)
	var p0: Vector3 = _g.position
	await avanzar_s(0.2)
	_ok("4 (está andando cubierto)", _g.escudo.avanza_cubierto() and _plano(p0, _g.position) > 0.1, "%.2f" % _plano(p0, _g.position))
	var h0: float = _g.health
	var rune: RuneData = load("res://nucleo/fire_rune.tres")
	_g.on_spell_hit(rune, _g.mirada, Hechizo.construir(rune, {}))
	_ok("4 por la espalda sí recibe daño", _g.health < h0, "%.1f" % (h0 - _g.health))


func _caso_muro() -> void:
	await _nuevo(6.0)
	var z := Lanzador3D.ZonaV2.new()
	z.lanz = lanzador
	z.elemento = "fuego"
	z.vida = 60.0
	var cx: int = Terreno3D.celda_de((_g.position + _j.position) * 0.5).x
	for y in range(1, 13):
		z.celdas[Vector2i(cx, y)] = true
	lanzador.add_child(z)
	lanzador._zonas_v2.append(z)
	Combate3D.olvidar_fuego()
	_g.escudo.prender()
	_g.escudo.arde_t = 60.0
	var piso: bool = false
	var t0: float = reloj.t
	while reloj.t - t0 < 7.0:
		await avanzar(1)
		piso = piso or z.celdas.has(Terreno3D.celda_de(_g.position))
	var queda: float = _plano(_g.position, _j.position)
	_ok("5 un muro de fuego en medio lo frena (no lo pisa ni llega)", not piso and queda > 2.0 and _g.escudo.avanza_cubierto(), "queda a %.2f u" % queda)
	_apagar_fuegos()
	var p0: Vector3 = _g.position
	await avanzar_s(1.0)
	_ok("5 quitado el muro, sigue avanzando cubierto", _plano(p0, _g.position) > 0.6, "%.2f u en 1 s" % _plano(p0, _g.position))


func _caso_agua() -> void:
	await _cubierto(5.0)
	var rune: RuneData = load("res://nucleo/water_rune.tres")
	_g.on_spell_hit(rune, Vector3(1, 0, 0), Hechizo.construir(rune, {}))
	await avanzar_s(0.5)
	var e: Escudo3D = _g.escudo
	_ok("6 el agua lo apaga y conserva el escudo", e.estado == "entero" and e.esta_activo() and not e.avanza_cubierto() and not e.ocupa_al_goblin(), e.estado)


func _caso_retirada() -> void:
	for d in [2.0, 3.0]:
		await _nuevo(d)
		var e: Escudo3D = _g.escudo
		await _haz()
		var t0: float = reloj.t
		var t_antes: float = reloj.t
		var minima: float = INF
		var golpes: int = 0
		while e.estado != "quemado" and reloj.t - t0 < 7.0:
			var j_antes: float = _j.vida
			await _paso()
			_poner(_j.position + Vector3(-RETIRADA_V * (reloj.t - t_antes), 0.0, 0.0))
			t_antes = reloj.t
			minima = minf(minima, _plano(_g.position, _j.position))
			if _j.vida < j_antes and _g._ataque > 0.0:
				golpes += 1
		print("DATO  8 retrocediendo desde %.0f u a %.2f u/s: mínima %.2f u, al consumirse %.2f u, golpes %d" % [d, RETIRADA_V, minima, _plano(_g.position, _j.position), golpes])
		_tecla(KEY_1, false)


func _caso_metal() -> void:
	var medidas: Array = []
	for encendido in [false, true]:
		Escudo3D.AVANZA_CUBIERTO = encendido
		await _nuevo(5.0, "metal")
		var p0: Vector3 = _g.position
		for i in 45:
			_g.calentar(1.0 / 30.0, "agua")
			await process_frame
		var e: Escudo3D = _g.escudo
		medidas.append([e.ocupa_al_goblin(), e.avanza_cubierto(), _g.pj.animacion_actual, snappedf(_plano(p0, _g.position), 0.1)])
	Escudo3D.AVANZA_CUBIERTO = true
	_ok("7 la tapadera de metal se porta igual con el interruptor apagado o encendido (plantada, aguantando)", medidas[0] == medidas[1] and bool(medidas[0][0]) and medidas[0][2] == Escudo3D.ESTADO_AGUANTA,
		str(medidas))
