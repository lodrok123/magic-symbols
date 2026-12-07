extends "res://herramientas/escenario_base.gd"
## TANDA 1 DE LA AUDITORÍA DE GAMEFEEL (6/12, docs/AUDITORIA_GAMEFEEL_2026-12-06.md §5). Sobre la escena real del Bosque:
##   1 la voltereta dura DUR_VOLTERETA y va más rápida que correr; al acabar, el clip vuelve a su velocidad;
##   2 media vuelta sin patinar (`Sensacion3D.velocidad_suelo`): en línea recta, la cuenta de siempre; invertir corriendo, ≤ 0,35 s (antes 0,50);
##   3 la voltereta CANCELA el conjuro antes de que salga el hechizo: no sale nada y vuelven la tinta y la recarga;
##   4 con el hechizo ya fuera, la voltereta corta el resto del clip de lanzar;
##   5 con el hechizo ya fuera, andar corta el clip pasados T_COLA_LANZAR s, y la guardia puede subir; antes de salir, la guardia no;
##   6 una página con la recarga a punto de acabar guarda la pulsación y lanza al acabar; con la recarga lejos, se niega;
##   7 un toque de Ctrl dado y soltado DENTRO del hitstop rueda al acabar la congelación;
##   8 la pantalla de muerte: reaparece en menos de 2 s, y una tecla la salta.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/escenario_gamefeel_tanda1.gd

var _disparos: int = 0


func _al_fase(fase: String, _elemento: String, _pos: Vector3) -> void:
	if fase == "disparo":
		_disparos += 1


func _jugadora(c: Vector2i) -> Jugador3D:
	colocar_jugador(c)
	var j: Jugador3D = jugador as Jugador3D
	j.vida = 1000.0
	j._t_inv = 0.0
	j._roll_cd = 0.0
	j._t_roll = 0.0
	j._t_pegar = 0.0
	j._pegar_cd = 0.0
	j._pegar_guardado = 0.0
	j._roll_guardado = 0.0
	j._t_gesto = 0.0
	j._t_hitstop = 0.0
	j._empuje = Vector3.ZERO
	j.vel_suelo = Vector3.ZERO
	return j


func _pulsar(tecla: Key) -> void:
	_tecla(tecla, true)
	await avanzar(2)
	_tecla(tecla, false)
	await avanzar(1)


## Prepara la página 1 con `elemento` + flecha y la lanza con conjuro hacia +X. Devuelve si salió.
func _lanzar(j: Jugador3D, elemento: String) -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.place_sigil("flecha")
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	return lanzador.lanzar_pagina_ya(0, j.position, Vector3(1, 0, 0), true)


## Espera a que la fase de la acción «lanzar» sea `fase` (o a que deje de lanzar). Devuelve si llegó.
func _esperar_fase(j: Jugador3D, fase: String, max_s: float = 4.0) -> bool:
	var t: float = 0.0
	while t < max_s:
		var f: Dictionary = j.fase_accion()
		if f["accion"] == "lanzar" and f["fase"] == fase:
			return true
		t += await avanzar_s(1.0 / 30.0)
	return false


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE, false)
	if maqueta == null or jugador == null or lanzador == null:
		return
	Repertoire.activate_all()
	await avanzar(20)
	lanzador.conjuro_fase.connect(_al_fase)
	var c := Vector2i(11, 33)

	# 1 · voltereta corta y rápida
	var j: Jugador3D = _jugadora(c)
	var p0: Vector3 = j.position
	j._iniciar_voltereta(Vector3(1, 0, 0))
	var dur: float = j._t_roll
	_ok("1 la voltereta dura DUR_VOLTERETA (%.2f s)" % dur, absf(dur - Jugador3D.DUR_VOLTERETA) < 0.01)
	_ok("1 y va más rápida que correr (%.2f u/s)" % j._roll_vel, j._roll_vel > 3.0)
	var t: float = 0.0
	while j._t_roll > 0.0 and t < 2.0:
		t += await avanzar_s(1.0 / 30.0)
	await avanzar(2)
	_ok("1 recorre una casilla (%.2f u en %.2f s)" % [j.position.distance_to(p0), t], j.position.distance_to(p0) > Terreno3D.casilla * 0.8 and t <= Jugador3D.DUR_VOLTERETA + 0.1)
	_ok("1 al acabar, el clip vuelve a velocidad 1", is_equal_approx(j.pj.velocidad_animacion(), 1.0) and not j._roll_acelerado, "%.2f" % j.pj.velocidad_animacion())
	await avanzar_s(1.6)

	# 2 · media vuelta (función estática, sin escena)
	var dt: float = 1.0 / 60.0
	var recta_nueva: Vector3 = Sensacion3D.velocidad_suelo(Vector3(1.0, 0, 0), Vector3(3.0, 0, 0), dt)
	Sensacion3D.FRENO_AL_GIRAR = false
	var recta_vieja: Vector3 = Sensacion3D.velocidad_suelo(Vector3(1.0, 0, 0), Vector3(3.0, 0, 0), dt)
	var v_vieja: Vector3 = Vector3(-3.0, 0, 0)
	var t_vieja: float = 0.0
	while v_vieja.x < 2.99 and t_vieja < 2.0:
		v_vieja = Sensacion3D.velocidad_suelo(v_vieja, Vector3(3.0, 0, 0), dt)
		t_vieja += dt
	Sensacion3D.FRENO_AL_GIRAR = true
	_ok("2 en línea recta, la cuenta de siempre", recta_nueva.is_equal_approx(recta_vieja), "%s · %s" % [recta_nueva, recta_vieja])
	var v: Vector3 = Vector3(-3.0, 0, 0)
	var t_nueva: float = 0.0
	while v.x < 2.99 and t_nueva < 2.0:
		v = Sensacion3D.velocidad_suelo(v, Vector3(3.0, 0, 0), dt)
		t_nueva += dt
	_ok("2 invertir la marcha corriendo: %.2f s (antes %.2f s)" % [t_nueva, t_vieja], t_nueva <= 0.35 and t_nueva < t_vieja - 0.1)      # 0,32 s medidos (frena lo contrario a 30 u/s² y luego acelera a 12)
	var v90: Vector3 = Vector3(0, 0, 3.0)
	for _i in range(6):
		v90 = Sensacion3D.velocidad_suelo(v90, Vector3(3.0, 0, 0), dt)
	_ok("2 giro de 90°: a los 0,1 s ya no queda velocidad lateral", absf(v90.z) < 0.01, "%s" % v90)

	# 3 · la voltereta cancela el conjuro (tierra + flecha: cast point; fuego + flecha: conjuro por reloj)
	for elemento in ["tierra", "fuego"]:
		j = _jugadora(c)
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element(elemento)
		lanzador.place_sigil("flecha")
		lanzador.cooldown_left[0] = 0.0
		lanzador.tinta.rellenar_barra()
		await avanzar(2)
		var tinta0: float = lanzador.tinta.actual
		_disparos = 0
		var lanzo: bool = lanzador.lanzar_pagina_ya(0, j.position, Vector3(1, 0, 0), true)
		_ok("3 %s: se lanza con conjuro y cobra" % elemento, lanzo and lanzador.conjurando and lanzador.tinta.actual < tinta0 and lanzador.cooldown_left[0] > 0.0,
				"tinta %.1f → %.1f · recarga %.2f" % [tinta0, lanzador.tinta.actual, lanzador.cooldown_left[0]])
		await avanzar(3)
		_ok("3 %s: sigue en preparación" % elemento, j.fase_accion() == {"accion": "lanzar", "fase": "preparacion"}, str(j.fase_accion()))
		await _pulsar(KEY_CTRL)
		_ok("3 %s: rueda" % elemento, j._t_roll > 0.0)
		_ok("3 %s: el conjuro se corta y deja de lanzar" % elemento, not lanzador.conjurando and not j._lanzando)
		_ok("3 %s: vuelven la tinta y la recarga" % elemento, lanzador.tinta.actual >= tinta0 - 0.01 and lanzador.cooldown_left[0] <= 0.0,
				"tinta %.1f · recarga %.2f" % [lanzador.tinta.actual, lanzador.cooldown_left[0]])
		await avanzar_s(1.8)
		_ok("3 %s: el hechizo no sale después" % elemento, _disparos == 0, "disparos %d" % _disparos)

	# 4 · con el hechizo fuera, la voltereta corta el clip
	j = _jugadora(c)
	_disparos = 0
	_ok("4 se lanza", await _lanzar_y_ok(j, "tierra"))
	_ok("4 llega a la recuperación", await _esperar_fase(j, "recuperacion"))
	_ok("4 el hechizo ya ha salido y sigue el clip", _disparos == 1 and j._lanzando, "disparos %d" % _disparos)
	await _pulsar(KEY_CTRL)
	_ok("4 rueda en la cola del lanzamiento", j._t_roll > 0.0 and not j._lanzando)
	_ok("4 y no se devuelve nada (la recarga sigue)", lanzador.cooldown_left[0] > 0.0)
	await avanzar_s(1.8)

	# 5 · andar y guardia
	j = _jugadora(c)
	_ok("5 se lanza", await _lanzar_y_ok(j, "tierra"))
	await avanzar(2)
	_ok("5 antes de salir el hechizo, la guardia no puede subir", not j.guardia._puede_estar())
	_ok("5 llega a la recuperación", await _esperar_fase(j, "recuperacion"))
	_ok("5 con el hechizo fuera, la guardia sí puede subir", j.guardia._puede_estar())
	var p1: Vector3 = j.position
	Input.action_press("mover_derecha")
	await avanzar_s(Jugador3D.T_COLA_LANZAR + 0.25)
	Input.action_release("mover_derecha")
	_ok("5 andar corta el clip y se mueve (%.2f u)" % j.position.distance_to(p1), not j._lanzando and j.position.distance_to(p1) > 0.1)
	await avanzar_s(1.5)
	# Un haz sostenido no se corta
	j = _jugadora(c)
	j._lanzando = true
	j._lanzar_sostenido = true
	j._t_lanzar = 1.0
	_ok("5 un gesto sostenido (haz) no cuenta como cola", not j.recuperando_lanzar())
	j._lanzando = false
	j._lanzar_sostenido = false
	j._t_lanzar = 0.0
	await avanzar_s(0.5)

	# 6 · buffer de página por recarga
	j = _jugadora(c)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.place_sigil("flecha")
	lanzador.tinta.rellenar_barra()
	lanzador.cooldown_left[0] = 0.2
	_disparos = 0
	lanzador.pulsar_pagina(0)
	_ok("6 con 0,2 s de recarga, la pulsación se guarda", lanzador._buffer_pagina == 0)
	lanzador.soltar_pagina(0)
	await avanzar_s(2.0)
	_ok("6 y el hechizo sale al acabar la recarga", _disparos == 1, "disparos %d" % _disparos)
	await avanzar_s(1.5)
	j = _jugadora(c)
	lanzador.tinta.rellenar_barra()
	lanzador.cooldown_left[0] = 1.0
	_disparos = 0
	lanzador.pulsar_pagina(0)
	_ok("6 con 1 s de recarga, se niega como siempre", lanzador._buffer_pagina < 0 and not lanzador.modo_lanzar)
	lanzador.soltar_pagina(0)
	await avanzar_s(1.6)
	_ok("6 y no sale nada", _disparos == 0, "disparos %d" % _disparos)

	# 7 · Ctrl dentro del hitstop
	j = _jugadora(c)
	j.hitstop(0.2)
	await avanzar(1)
	_tecla(KEY_CTRL, true)
	await avanzar(2)
	_tecla(KEY_CTRL, false)
	await avanzar(1)
	_ok("7 Ctrl pulsado y soltado dentro del hitstop: no rueda aún, se guarda", j._t_hitstop > 0.0 and j._t_roll <= 0.0 and j._roll_guardado > 0.0, "hitstop %.2f · guardado %.2f" % [j._t_hitstop, j._roll_guardado])
	t = 0.0
	var rodo: bool = false
	while t < 0.6 and not rodo:
		t += await avanzar_s(1.0 / 30.0)
		rodo = j._t_roll > 0.0
	_ok("7 y rueda al acabar la congelación", rodo)
	await avanzar_s(1.6)

	# 8 · pantalla de muerte
	_ok("8 fundido + espera + negro < 2 s (%.2f s)" % (PantallaMuerte.T_FUNDIDO + PantallaMuerte.T_MANTIENE + PantallaMuerte.T_NEGRO), PantallaMuerte.T_FUNDIDO + PantallaMuerte.T_MANTIENE + PantallaMuerte.T_NEGRO < 2.0)
	j = _jugadora(c)
	if j.pantalla_muerte == null:
		_aviso("8 esta escena no monta pantalla de muerte: solo se comprueban las constantes")
		return
	j._morir()
	t = 0.0
	while j.muerto and t < 4.0:
		t += await avanzar_s(1.0 / 30.0)
	_ok("8 reaparece sola en menos de 2 s (%.2f s)" % t, not j.muerto and t < 2.0)
	await avanzar_s(1.0)
	j = _jugadora(c)
	j._morir()
	await avanzar_s(PantallaMuerte.T_SALTAR + 0.1)
	await _pulsar(KEY_SPACE)
	t = PantallaMuerte.T_SALTAR + 0.2
	while j.muerto and t < 4.0:
		t += await avanzar_s(1.0 / 30.0)
	_ok("8 con una tecla se salta la espera (%.2f s)" % t, not j.muerto and t < 1.0)


func _lanzar_y_ok(j: Jugador3D, elemento: String) -> bool:
	await avanzar(1)
	return _lanzar(j, elemento)
