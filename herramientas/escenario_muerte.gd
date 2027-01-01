extends "res://herramientas/escenario_base.gd"
## Escenario 14.3 · pantalla de muerte (A3): al morir, la UI se esconde, el mundo se desenfoca, sale «Has muerto» (0,6 s de fundido + 1,5 s)
## y el jugador reaparece en el último guardado con la UI de vuelta. Lo escribe el Juego (16/10). Mide con tiempo de juego, no de pared.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/escenario_muerte.gd

const DESDE := Vector2i(6, 24)


func _escenario() -> void:
	await cargar()
	colocar_jugador(DESDE)
	await avanzar(5)
	var pj: Node = jugador
	var pm: PantallaMuerte = pj.pantalla_muerte
	_ok("1 el jugador tiene pantalla de muerte", pm != null)
	if pm == null:
		return
	var capas_visibles: Array = []
	for n in get_root().find_children("*", "CanvasLayer", true, false):
		if n != pm and (n as CanvasLayer).visible:
			capas_visibles.append(n)
	_ok("1 hay interfaz visible antes de morir", capas_visibles.size() > 0, str(capas_visibles.size()))
	_ok("1 la pantalla está apagada", not pm.visible and not pm.activa)

	var inicio: Vector3 = pj.puntos_inicio
	pj.global_position = inicio + Vector3(3, 0, 0)
	await avanzar(2)
	var vida_max: float = float(pj.get("vida_max")) if pj.get("vida_max") != null else 100.0
	pj.recibir_dano(100000)
	var t0: float = reloj.t
	await avanzar(2)
	_ok("2 el jugador está muerto", bool(pj.muerto))
	_ok("2 sale la pantalla de muerte", pm.visible and pm.activa and pm.fase == "fundido", pm.fase)
	var ocultas: bool = true
	for n in capas_visibles:
		if (n as CanvasLayer).visible:
			ocultas = false
	_ok("2 toda la interfaz queda fuera", ocultas)
	# 27/12/2026: la pantalla se acortó el 6/12 (DIARIO; pantalla_muerte.gd: 0,35 + 0,8 + 0,3 y salida 0,4). Las esperas salen de sus T_*, contadas desde el golpe.
	await avanzar_s(PantallaMuerte.T_FUNDIDO + PantallaMuerte.T_MANTIENE * 0.5 - (reloj.t - t0))
	_ok("3 pasado el fundido (T_FUNDIDO) se mantiene", pm.fase == "mantiene", pm.fase)
	_ok("3 «Has muerto» es visible y rojo apagado", pm.get("_texto").modulate.a > 0.95 and pm.COLOR_TEXTO == Color("8a2a2a"))
	_ok("3 sigue muerto mientras se mantiene", bool(pj.muerto))
	await avanzar_s(PantallaMuerte.T_FUNDIDO + PantallaMuerte.T_MANTIENE + PantallaMuerte.T_NEGRO * 0.5 - (reloj.t - t0))
	_ok("4 pasado T_MANTIENE empieza el fundido a negro", pm.fase == "negro" or pm.fase == "salida", pm.fase)
	await avanzar_s(PantallaMuerte.T_NEGRO * 0.5 + 0.1)
	_ok("5 el jugador reaparece", not bool(pj.muerto))
	_ok("5 reaparece en el último guardado", pj.global_position.distance_to(inicio) < 1.0, str(pj.global_position))
	await avanzar_s(PantallaMuerte.T_SALIDA + 0.2)
	_ok("6 la pantalla se apaga", not pm.visible and not pm.activa)
	var vueltas: bool = true
	for n in capas_visibles:
		if is_instance_valid(n) and not (n as CanvasLayer).visible:
			vueltas = false
	_ok("6 la interfaz vuelve como estaba", vueltas)
	_ok("6 PlayLog anota inicio y reaparición", eventos("pantalla_muerte").size() >= 2, str(eventos("pantalla_muerte").size()))

	# Con espera de tecla: no reaparece hasta pulsar, y no antes de 2 s
	pm.esperar_tecla = true
	pj.set("_t_inv", 0.0)                  # tras reaparecer hay 1,2 s de invulnerabilidad
	pj.recibir_dano(100000)
	await avanzar_s(1.0)
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.pressed = true
	Input.parse_input_event(ev)
	await avanzar(2)
	_ok("7 antes de 2 s la tecla no hace nada", bool(pj.muerto) and pm.fase == "mantiene", pm.fase)
	await avanzar_s(2.0)
	_ok("7 sin pulsar sigue esperando", bool(pj.muerto) and pm.fase == "mantiene")
	var ev2 := InputEventKey.new()
	ev2.keycode = KEY_SPACE
	ev2.pressed = true
	Input.parse_input_event(ev2)
	await avanzar_s(1.3)
	_ok("7 al pulsar una tecla (pasados 2 s) reaparece", not bool(pj.muerto))
	pm.esperar_tecla = false

	# 31/12/2026 (MS-1067): si otro la reanima durante el fundido, la pantalla no la reaparece encima: ni la mueve ni le cambia la vida.
	await avanzar_s(PantallaMuerte.T_SALIDA + 0.2)
	pj.set("_t_inv", 0.0)
	pj.recibir_dano(100000)
	await avanzar(2)
	_ok("8 (preparación) muerta otra vez, con la pantalla puesta", bool(pj.muerto) and pm.activa)
	pj.set("muerto", false)
	pj.set("vida", 37.0)
	var reanimada: Vector3 = inicio + Vector3(3, 0, 0)
	pj.global_position = reanimada
	await avanzar_s(PantallaMuerte.T_FUNDIDO + PantallaMuerte.T_MANTIENE + PantallaMuerte.T_NEGRO + PantallaMuerte.T_SALIDA + 0.3)
	_ok("8 ya viva, no la mueve", Vector2(pj.global_position.x - reanimada.x, pj.global_position.z - reanimada.z).length() < 0.5, "%s / %s" % [pj.global_position, reanimada])
	_ok("8 ni le cambia la vida", is_equal_approx(float(pj.get("vida")), 37.0), str(pj.get("vida")))
	_ok("8 la secuencia termina", not pm.visible and not pm.activa and pm.fase == "")
	vueltas = true
	for n in capas_visibles:
		if is_instance_valid(n) and not (n as CanvasLayer).visible:
			vueltas = false
	_ok("8 y la interfaz vuelve", vueltas)
