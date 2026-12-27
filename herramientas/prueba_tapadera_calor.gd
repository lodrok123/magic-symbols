extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · METAL AL ROJO (Pablo: «haz que el metal se caliente y lo suelte»; Escudo3D «METAL AL ROJO» y TapaderaSuelo3D), con el goblin real y hechizos lanzados de verdad
## (teclas, ratón y Lanzador3D en PtEscudos). Sin ventana: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_tapadera_calor.gd

const RUTA_SALA: String = "res://escenas/PruebaPtEscudos.tscn"
const CASILLAS: Array = [Vector2i(5, 38), Vector2i(9, 38), Vector2i(13, 38), Vector2i(7, 43), Vector2i(5, 27), Vector2i(9, 27), Vector2i(13, 27), Vector2i(7, 17), Vector2i(12, 17)]


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_SALA, true)
	if maqueta == null or lanzador == null:
		return
	var choques: Array = []
	for n in [Escudo3D.CLIP_QUEMA, Escudo3D.CLIP_RECOGE]:
		for rol in Pj3D.SINONIMOS:
			for c in Pj3D.SINONIMOS[rol]:
				if String(n).to_lower().contains(String(c).to_lower()):
					choques.append("%s ⊃ %s" % [n, c])
	_ok("0 los clips nuevos no se confunden con los roles de Pj3D", choques.is_empty(), str(choques))
	await _no_calientan()
	await _haz_sostenido()
	await _agua()
	await _ciclo()
	await _otros()
	if _dichos < 30:
		_ok("la prueba ha llegado al final", false, "solo %d comprobaciones" % _dichos)


func _raton(meta: Vector3) -> void:
	var p: Vector2 = lanzador.camara.unproject_position(Vector3(meta.x, float(jugador.call("y_pies_actual")), meta.z))
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * p
	ev.global_position = ev.position
	Input.parse_input_event(ev)


## Apunta y pulsa la tecla 1, como la jugadora. Con `sostener`, la vuelve a mantener en cuanto sale el haz (soltarla: `_tecla(KEY_1, false)`).
func _con_teclas(elemento: String, glifo: String, meta: Vector3, sostener: bool) -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.place_sigil(glifo)
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	_raton(meta)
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
	if not sostener:
		return true
	_tecla(KEY_1, true)
	await avanzar(2)
	return not lanzador._haz_sost.is_empty() and bool(lanzador._haz_sost["activo"])


func _retirar_goblins() -> void:
	for n in get_nodes_in_group("combate3d"):
		var viejo: Combate3D = n as Combate3D
		if viejo != null and viejo.pj != null and is_instance_valid(viejo.pj) and viejo.pj.visible:
			viejo.pj.position = Vector3(0.0, -50.0, 0.0)
			viejo.position = viejo.pj.position
			viejo.pj.visible = false
			viejo.process_mode = Node.PROCESS_MODE_DISABLED
			viejo.pj.process_mode = Node.PROCESS_MODE_DISABLED
	await avanzar(3)


func _goblin(material: String, casilla: Vector2i) -> Combate3D:
	var g: Combate3D = Escudo3D.invocar_goblin_escudo(maqueta as Node3D, Terreno3D.centro_de(casilla, Terreno3D.y_pies(casilla)), jugador as Jugador3D, lanzador, material)
	g.quieto = true
	g.mirada = Vector3(0.0, 0.0, 1.0)
	g.pj.mirar(g.mirada, 1.0)
	g.health = 1000.0
	g.vida_max = 1000.0
	return g


func _nuevo(material: String, i: int) -> Combate3D:
	await _retirar_goblins()
	colocar_jugador((CASILLAS[i] as Vector2i) + Vector2i(0, 2))
	var g: Combate3D = _goblin(material, CASILLAS[i])
	await avanzar_s(0.8)
	return g


## Calienta a mano (como el haz) hasta que la suelte.
func _hasta_soltar(g: Combate3D) -> void:
	var n: int = 0
	while g.escudo.estado == "entero" and n < 90:
		g.calentar(1.0 / 30.0, "fuego")
		await process_frame
		n += 1


## Avanza hasta que `cond` o `max_s`. Devuelve los segundos.
func _hasta(cond: Callable, max_s: float) -> float:
	var t0: float = reloj.t
	while not cond.call() and reloj.t - t0 < max_s:
		await process_frame
	return reloj.t - t0


func _no_calientan() -> void:
	var g := await _nuevo("metal", 0)
	var e: Escudo3D = g.escudo
	var brillo: bool = not e._entero._mat_calor.is_empty()
	for m in e._entero._mat_calor:
		brillo = brillo and m.emission_enabled and m.emission_energy_multiplier > 0.0
	_ok("0 al nacer ya tiene el brillo en frío", brillo and e.calor == 0.0, "%d materiales" % e._entero._mat_calor.size())
	var salio: bool = await _con_teclas("fuego", "flecha", g.position, false)
	await avanzar_s(1.2)
	_ok("1 una flecha de fuego la para el escudo y no calienta", salio and e.bloqueos >= 1 and e.calor == 0.0 and e.estado == "entero", "calor %.2f · bloqueos %d" % [e.calor, e.bloqueos])
	salio = await _con_teclas("fuego", "linea_x", g.position, false)
	await avanzar_s(2.0)
	_ok("1 un haz suelto no calienta", salio and e.bloqueos >= 2 and e.calor == 0.0 and e.estado == "entero", "calor %.2f · bloqueos %d" % [e.calor, e.bloqueos])
	_ok("1 previsión: el haz de fuego «calienta» y la flecha no", e.reaccion_a(_hz("fire", true)) == "calienta" and e.reaccion_a(_hz("fire", false)) == "", "%s · %s" % [e.reaccion_a(_hz("fire", true)), e.reaccion_a(_hz("fire", false))])


func _hz(a: String, haz: bool) -> Hechizo:
	var r: RuneData = load("res://nucleo/%s_rune.tres" % a)
	return Hechizo.construir(r, {"linea_x": 1} if haz else {})     # `haz` sale de los glifos: no se puede poner a mano


func _haz_sostenido() -> void:
	var g := await _nuevo("metal", 1)
	var e: Escudo3D = g.escudo
	var detras: Combate3D = _goblin("madera", (CASILLAS[1] as Vector2i) + Vector2i(0, -1))
	detras.escudo.queue_free()
	detras.escudo = null
	await avanzar_s(0.5)
	var vida_detras: float = detras.health
	var defensa: float = g.defensa
	var salio: bool = await _con_teclas("fuego", "linea_x", g.position, true)
	await _hasta(func() -> bool: return e.calor > 0.0, 1.0)
	var t0: float = reloj.t
	var c0: float = e.calor
	await avanzar_s(0.6)
	_ok("2 el haz sostenido la calienta, y a la mitad el de detrás sigue tapado", salio and e.calor > c0 + 0.25 and e.calor < 0.75 and detras.health == vida_detras, "calor %.2f → %.2f · detrás %.0f" % [c0, e.calor, detras.health])
	await _hasta(func() -> bool: return e.estado != "entero", 3.0)
	var t: float = reloj.t - t0 + c0 * Escudo3D.T_AL_ROJO
	_ok("2 al rojo en ~1,5 s de haz (no en 0,75) y la suelta", e.estado == "suelto" and t > 1.25 and t < 1.85, "%.2f s · %s" % [t, e.estado])
	_ok("2 suelta: sin escudo activo, caja apagada, defensa de goblin y vida intacta", not e.esta_activo() and e._choque.collision_layer == 0 and g.defensa < defensa and g.health == 1000.0, "def %.0f → %.0f · vida %.0f" % [defensa, g.defensa, g.health])
	var s: TapaderaSuelo3D = e.quieto_en_suelo()
	_ok("2 la tapadera está en el mundo, con su malla y su tamaño, y sin área que tape", s != null and s.pieza != null and s.pieza.id == Escudo3D.ID_TAPADERA and is_equal_approx(s.global_transform.basis.get_scale().x, Escudo3D.ESCALA_EN_BRAZO) and s.find_children("*", "CollisionObject3D", true, false).is_empty())
	await avanzar_s(0.9)
	s = e.quieto_en_suelo()
	var c: Vector2i = Terreno3D.celda_de(s.global_position)
	var baja: float = s.global_position.y - Terreno3D.y_pies(c)
	_ok("2 quieta, en casilla pisable, a ras de suelo y al rojo", not s.en_vuelo() and Terreno3D.pisable(c, 0, false, 0, false) and not Terreno3D.es_agua(c) and baja > 0.0 and baja < 0.15 and s.calor > 0.85, "%s · y +%.3f · calor %.2f" % [c, baja, s.calor])
	_ok("2 el mismo haz pasa ahora al de detrás", detras.health < vida_detras, "%.0f → %.0f" % [vida_detras, detras.health])
	_tecla(KEY_1, false)
	await avanzar_s(0.8)
	var vida: float = g.health
	salio = await _con_teclas("fuego", "linea_x", g.position, false)
	await avanzar_s(1.0)
	_ok("2 y a él ya lo alcanza un haz", salio and g.health < vida, "%.0f → %.0f" % [vida, g.health])
	# El haz sostenido sobre la del suelo la mantiene caliente.
	await avanzar_s(1.5)
	var antes: float = s.calor
	g.pj.position = Vector3(0.0, -50.0, 0.0)
	g.position = g.pj.position
	g.quieto = true
	salio = await _con_teclas("fuego", "linea_x", s.global_position, true)
	await avanzar_s(1.0)
	_ok("2 el haz sobre la del suelo la vuelve a calentar", salio and s.calor > antes + 0.2, "%.2f → %.2f" % [antes, s.calor])
	_tecla(KEY_1, false)
	await avanzar_s(0.5)
	salio = await _con_teclas("agua", "linea_x", s.global_position, false)
	await avanzar_s(1.0)
	_ok("2 el agua la enfría de golpe con vapor en su casilla", salio and s.calor == 0.0 and Terreno3D.estados.tiene(Terreno3D.celda_de(s.global_position), EstadosSuelo3D.VAPOR), "calor %.2f" % s.calor)


func _agua() -> void:
	var caso: int = 2
	for a in [["flecha", false], ["linea_x", false], ["linea_x", true]]:
		var g := await _nuevo("metal", caso)
		caso += 1
		var e: Escudo3D = g.escudo
		e.mantener_caliente = true
		await avanzar_s(0.3)
		var nombre: String = "3 agua %s%s en caliente:" % [a[0], " sostenido" if bool(a[1]) else ""]
		_ok(nombre + " la previsión dice «vapor» y nace a 0,8", is_equal_approx(e.calor, 0.8) and e.reaccion_a(_hz("water", true)) == "vapor", "%.2f" % e.calor)
		var salio: bool = await _con_teclas("agua", String(a[0]), g.position, bool(a[1]))
		await _hasta(func() -> bool: return g.health < 1000.0, 2.0)
		var cegado: float = g.cegado
		await avanzar_s(0.8)
		_ok(nombre + " 12 de daño una sola vez, ciego, sin mojar y con la tapadera", salio and is_equal_approx(g.health, 1000.0 - Escudo3D.DANO_VAPOR) and cegado > 1.5 and e.estado == "entero" and e.mojado_t <= 0.0, "vida %.1f · cegado %.2f · mojado %.1f · %s" % [g.health, cegado, e.mojado_t, e.estado])
		_ok(nombre + " ciego no se gira a cubrirse", not e.cubrirse(Vector3(0.0, 0.0, 1.0)))
		if bool(a[1]):
			_tecla(KEY_1, false)
		await avanzar_s(2.0)
		_ok(nombre + " con `mantener_caliente` vuelve a 0,8", is_equal_approx(e.calor, 0.8), "%.2f" % e.calor)
	var f := await _nuevo("metal", 5)
	f.escudo._poner_calor(0.3)
	var salio2: bool = await _con_teclas("agua", "flecha", f.position, false)
	await avanzar_s(1.0)
	_ok("3 templada (0,3): el agua moja como siempre, sin daño, y la enfría", salio2 and f.health == 1000.0 and f.cegado <= 0.0 and f.escudo.calor == 0.0 and f.escudo.mojado_t > 0.0, "vida %.0f · calor %.2f · mojado %.1f" % [f.health, f.escudo.calor, f.escudo.mojado_t])


func _ciclo() -> void:
	var g := await _nuevo("metal", 6)
	var e: Escudo3D = g.escudo
	var huerfanos: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	await _hasta_soltar(g)
	await avanzar_s(3.0)
	var s: TapaderaSuelo3D = e.quieto_en_suelo()
	_ok("4 caliente no la recoge (y se va enfriando)", e.estado == "suelto" and s != null and s.calor > Escudo3D.CALOR_COGIBLE and s.calor < 0.9 and e._recoge_t <= 0.0, "calor %.2f" % s.calor)
	s.calor = 0.26
	var t: float = await _hasta(func() -> bool: return e._recoge_t > 0.0, 4.0)
	_ok("4 fría, va y se agacha", e._recoge_t > 0.0 and g.pj.animacion_actual == Escudo3D.ESTADO_RECOGE, "%.2f s · %s" % [t, g.pj.animacion_actual])
	await avanzar_s(0.3)
	g.receive_damage(1.0)
	await avanzar(2)
	_ok("4 un golpe mientras se agacha corta el gesto", e._recoge_t <= 0.0 and e.estado == "suelto", "%.2f" % e._recoge_t)
	await _hasta(func() -> bool: return e._recoge_t > 0.0, 3.0)
	var reposo: Vector3 = s.global_position
	_ok("4 …y lo empieza de nuevo entero", e._recoge_t > Escudo3D.T_RECOGER - 0.1, "%.2f" % e._recoge_t)
	await _hasta(func() -> bool: return e._recoge_t < Escudo3D.T_RECOGER * 0.2, 2.0)
	_ok("4 la malla sube durante el gesto, y aún no protege", s.global_position.y > reposo.y + 0.03 and s.global_position.distance_to(reposo) > 0.1 and e.estado == "suelto" and not e.esta_activo(), "y %.2f → %.2f · a %.2f u de su sitio" % [reposo.y, s.global_position.y, s.global_position.distance_to(reposo)])
	g.receive_damage(1.0)
	await avanzar_s(0.3)
	_ok("4 cortado a medias, vuelve a su sitio", e.estado == "suelto" and s.global_position.distance_to(reposo) < 0.02, "a %.3f u" % s.global_position.distance_to(reposo))
	await _hasta(func() -> bool: return e._recoge_t > 0.0 and e._recoge_t < 0.08, 3.0)
	var cerca: float = s.global_position.distance_to(e.global_position)
	_ok("4 llega al brazo justo al acabar", cerca < 0.12, "a %.3f u" % cerca)
	await _hasta(func() -> bool: return e.estado == "entero", 2.0)
	_ok("4 la recupera: protege otra vez, con su caja y su defensa", e.estado == "entero" and e.esta_activo() and e.recogidas == 1 and e.quieto_en_suelo() == null and e._entero.get_parent() == e and e._choque.collision_layer != 0 and g.defensa >= Dano.DEF_ESCUDO)
	await avanzar_s(0.5)
	await _hasta_soltar(g)
	await avanzar_s(1.0)
	s = e.quieto_en_suelo()
	_ok("4 se puede volver a calentar y la vuelve a soltar", e.estado == "suelto" and s != null, "%s · mirada %s" % [e.estado, g.mirada])
	if s == null:
		return
	s.calor = 0.0
	await avanzar_s(3.0)
	_ok("4 la segunda vez no vuelve: perdida en el suelo", e.estado == "suelto" and e._recoge_t <= 0.0 and e.quieto_en_suelo() == s and eventos("tapadera_perdida").size() >= 1)
	g.receive_damage(100000.0)
	await avanzar_s(2.0)
	_ok("4 muerto el goblin, la del suelo se desvanece", not is_instance_valid(s))
	_ok("4 sin nodos huérfanos de más", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= huerfanos, "%.0f → %.0f" % [huerfanos, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	_ok("4 eventos", eventos("tapadera_suelta").size() >= 2 and eventos("tapadera_recogida").size() >= 1 and eventos("tapadera_vapor").size() >= 3)


func _otros() -> void:
	# De pie y sin `quieto`: anda hasta ella. La jugadora, lejos.
	var g := await _nuevo("metal", 7)
	var e: Escudo3D = g.escudo
	await _hasta_soltar(g)
	await avanzar_s(1.2)
	var s: TapaderaSuelo3D = e.quieto_en_suelo()
	g.position = s.global_position + Vector3(2.5, 0.0, 0.0)
	g.position.y = g.casa.y
	Combate3D.DORMIR_LEJANOS = false            # con ella a 48 u, si le tocaba mirar antes de echar a andar se dormía y la prueba fallaba 1 de cada 18 veces
	colocar_jugador((CASILLAS[0] as Vector2i))
	g.quieto = false
	s.calor = 0.0
	await _hasta(func() -> bool: return e.estado == "entero", 6.0)
	Combate3D.DORMIR_LEJANOS = true
	_ok("5 sin `quieto`, anda hasta ella y la recupera", e.estado == "entero" and e.recogidas == 1, "%s · a %.2f u" % [e.estado, g.position.distance_to(s.global_position) if is_instance_valid(s) else 0.0])
	g = await _nuevo("madera", 8)
	await _con_teclas("fuego", "linea_x", g.position, true)
	await avanzar_s(0.6)
	_ok("6 la madera no cambia: prende y no acumula calor", g.escudo.calor == 0.0 and g.escudo.estado == "ardiendo" and g.escudo.reaccion_a(_hz("water", true)) == "apaga", "%.2f · %s" % [g.escudo.calor, g.escudo.estado])
	_tecla(KEY_1, false)
	# Los dos avisos del haz (goblin y caja) en el mismo fotograma cuentan uno.
	g = await _nuevo("metal", 0)
	var caja: Escudo3D.ChoqueEscudo = g.escudo._choque
	await process_frame
	g.calentar(0.3, "fuego")
	caja.calentar(0.3, "fuego")
	_ok("6 dos avisos en un fotograma calientan una vez", is_equal_approx(g.escudo.calor, 0.3 / Escudo3D.T_AL_ROJO), "%.3f" % g.escudo.calor)
	Escudo3D.METAL_SE_CALIENTA = false
	g = await _nuevo("metal", 1)
	await _con_teclas("fuego", "linea_x", g.position, true)
	await avanzar_s(2.5)
	_ok("6 interruptor apagado: como antes (aguanta, no se calienta)", g.escudo.calor == 0.0 and g.escudo.estado == "entero" and g.escudo.esta_aguantando() and g.escudo.reaccion_a(_hz("fire", true)) == "", "%.2f · %s" % [g.escudo.calor, g.escudo.estado])
	_tecla(KEY_1, false)
	Escudo3D.METAL_SE_CALIENTA = true
