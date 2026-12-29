extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · PtCebo, la sala de prueba del cebo: carga sin avisos con sus cinco piezas, el kit más suelo, Carga, rebote y buscar; sin fuego en el suelo el goblin no enciende nada;
## la solución (Suelo, y Suelo + 2 Cargas) pasa la reja andando y corriendo de verdad; con la flecha a mano el brasero se enciende pero no se llega, y con flecha + buscar desde (9,4) sí (la otra solución); la reja se cierra y, abierto el
## cofre, se queda abierta; Alt+F6 repone la sala (también el vigía) sin duplicar nada. Mide tiempos del juego: va con fotogramas fijos.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_cebo.gd

const RUTA: String = "res://escenas/PruebaPtCebo.tscn"

var z: Puzle3D
var mandos: Node
var br: Reactivo3D
var rj: Node
var _cal: Dictionary = {}


## Cada tecla se calibra UNA vez: calibrando en cada tramo se pierde casi 1 s y la sala va al segundo.
func _empuje(tecla: Key) -> Vector2:
	if not _cal.has(tecla):
		_cal[tecla] = await super(tecla)
	return _cal[tecla]


func _alt(tecla: Key) -> void:
	for pulsada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = tecla
		ev.physical_keycode = tecla
		ev.alt_pressed = true
		ev.pressed = pulsada
		Input.parse_input_event(ev)
	await avanzar(4)


func _gob() -> Combate3D:
	var n: Variant = z.pieza("cebo_goblin").nodo
	return n as Combate3D if is_instance_valid(n) and not (n as Node).is_queued_for_deletion() else null


func _x(n: Node3D) -> float:
	return n.position.x / Terreno3D.casilla


func _ruta(cs: Array) -> bool:
	var ok: bool = true
	for c in cs:
		ok = await mover_hacia(c, 6.0, 0.25)
	return ok


func _censo() -> Array:
	return [get_nodes_in_group("combate3d").size(), (maqueta.get("_goblins") as Array).size(),
		maqueta.get_children().filter(func(n: Node) -> bool: return n is Pj3D and not n.is_queued_for_deletion()).size(),
		maqueta.get_children().filter(func(n: Node) -> bool: return n is Combate3D and not n.is_queued_for_deletion()).size(),
		maqueta.find_children("cebo_vg*", "", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()]


func _montar() -> bool:
	Flags.nuevo()
	Estado.nuevo()
	Partida.carpeta = "user://prueba_pt_cebo/"
	Engine.set_meta("lab_sin_raton", true)
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return false
	await avanzar(20)
	z = maqueta.get_node_or_null("Puzles") as Puzle3D
	mandos = maqueta.get_node_or_null("Cebo")
	if z == null or mandos == null:
		_ok("1 están el nodo Puzles y los mandos", false)
		return false
	return true


func _escenario() -> void:
	if not await _montar():
		return
	_ok("1 el nodo Puzles no avisa de piezas malas", (z.avisos as Array).is_empty(), str(z.avisos))
	var faltan: Array = ["cebo_br", "cebo_goblin", "cebo_vg", "cebo_rj", "cebo_cofre"].filter(func(id: String) -> bool: return z.pieza(id) == null or not is_instance_valid(z.pieza(id).nodo))
	_ok("1 las cinco piezas existen", faltan.is_empty(), "faltan %s" % str(faltan))
	if not faltan.is_empty():
		return
	br = z.pieza("cebo_br").nodo as Reactivo3D
	rj = z.pieza("cebo_rj").nodo

	var sellos: Array = ["flecha", "haz", "muro", "suelo", "retardo", "rebote", "buscar"].filter(func(s: String) -> bool: return not Repertoire.sigil_active(s))
	_ok("2 fuego, agua, flecha, haz, muro, suelo, Carga, rebote y buscar", Repertoire.element_active("fuego") and Repertoire.element_active("agua") and sellos.is_empty(),
		"faltan %s · %s" % [str(sellos), str(Repertoire.active_sigils())])
	_ok("2 tres huecos de glifo", Repertoire.max_sigils_per_page == 3, str(Repertoire.max_sigils_per_page))
	_ok("2 no se apunta nada en la partida (flags global.glifo.*)", Flags.i().nombres("global.glifo.").is_empty(), str(Flags.i().nombres("global.glifo.")))
	_ok("3 la reja empieza cerrada", not bool(rj.get("abierta")) and not br.is_lit)

	await _sin_fuego()
	await _alt(KEY_F6)

	await _jugada("4 Suelo solo", 0, 0.5)
	await _alt(KEY_F6)
	await _jugada("5 Suelo + 2 Cargas", 2, 1.0)

	# Alt+F6 con el goblin muerto: otro entero, y el vigía lo vuelve a lanzar.
	var g: Combate3D = _gob()
	if g != null and not g.muerto:
		g.receive_damage(9999.0)
	await avanzar_s(2.0)
	_ok("8 el panel dice que está vencido", String((mandos.get("_goblin_txt") as Label).text).contains("vencido"), (mandos.get("_goblin_txt") as Label).text)
	var sitio: Vector3 = jugador.position
	jugador.set("vida", 10.0)
	await _alt(KEY_F6)
	_ok("8 Alt+F6: goblin nuevo, con la vida entera y en su casilla", _gob() != null and not _gob().muerto and is_equal_approx(_gob().health, _gob().vida_max) and Terreno3D.celda_de(_gob().position) == Vector2i(17, 3),
		"%s" % ("sin goblin" if _gob() == null else "%.0f/%.0f %s" % [_gob().health, _gob().vida_max, Terreno3D.celda_de(_gob().position)]))
	_ok("8 devuelve la vida, apaga y cierra, sin fuegos en el suelo y sin moverla", is_equal_approx(float(jugador.get("vida")), Estado.i().vida_max) and not br.is_lit and not bool(rj.get("abierta"))
		and lanzador.suelos_vivos().is_empty() and jugador.position.distance_to(sitio) < 0.1)
	await _jugada("9 tras reponer, Suelo solo", 0, 0.5)

	await _alt(KEY_F6)
	await avanzar_s(1.0)
	var censo: Array = _censo()
	await _alt(KEY_F6)
	await _alt(KEY_F6)
	await avanzar_s(1.0)
	_ok("10 Alt+F6 dos veces seguidas no duplica goblins, modelos ni vigías", _censo() == censo and censo[0] == 1 and censo[4] == 1, "%s · antes %s (combate, _goblins, modelos, Combate3D, vigías)" % [_censo(), censo])

	await _atajo("11 flecha desde (10,3) a -45°", ["flecha"], Vector2i(10, 3), -45.0)
	await _atajo("11 flecha desde (10,4) a -63°", ["flecha"], Vector2i(10, 4), -63.0)
	await _atajo("11 flecha + buscar desde (10,4)", ["flecha", "buscar"], Vector2i(10, 4), -90.0)
	# La otra solución (28/12): no se tapa. Vale también sin goblin, así que matarlo no deja la sala sin salida.
	await _atajo("11 otra solución, flecha + buscar desde (9,4)", ["flecha", "buscar"], Vector2i(9, 4), -90.0, true)

	await _cofre()


## Ella se deja ver y corre, sin lanzar nada: el goblin pasa junto al brasero y no lo enciende.
func _sin_fuego() -> void:
	colocar_jugador(Vector2i(10, 4))
	await avanzar(10)
	await _empuje(KEY_W)
	await _empuje(KEY_D)
	await _ruta([Vector2i(10, 3), Vector2i(11, 3)])
	await avanzar_s(0.5)
	await _ruta([Vector2i(10, 3), Vector2i(10, 4), Vector2i(6, 4)])
	var encendido: bool = false
	var min_x: float = 99.0
	var t: float = reloj.t
	while reloj.t - t < 12.0:
		await process_frame
		encendido = encendido or br.is_lit
		if _gob() != null:
			min_x = minf(min_x, _x(_gob()))
	_ok("3 sin fuego en el suelo el goblin la persigue pasado el brasero y no enciende nada", min_x < 10.9 and not encendido and not bool(rj.get("abierta")), "llegó a x=%.1f" % min_x)


## Llega al brasero, tarda `espera` s en lanzar, corre a la reja, espera a que abra y pasa.
func _jugada(nombre: String, cargas: int, espera: float) -> void:
	colocar_jugador(Vector2i(10, 4))
	await avanzar(10)
	await _empuje(KEY_W)
	await _empuje(KEY_D)
	_tecla(KEY_SHIFT, true)
	await _ruta([Vector2i(10, 3), Vector2i(11, 3)])
	await avanzar_s(espera)
	var glifos: Array = ["suelo"]
	for i in range(cargas):
		glifos.append("retardo")
	lanzar("fuego", glifos, Vector3(1, 0, 0))
	await avanzar(3)
	await _ruta([Vector2i(10, 3), Vector2i(10, 4), Vector2i(6, 4)])
	var t: float = reloj.t
	while not bool(rj.get("abierta")) and reloj.t - t < 10.0:
		await process_frame
	var abrio: bool = bool(rj.get("abierta"))
	var queda: float = float(br.rele_dura) - float(br.get("_t_rele")) if br.is_lit else 0.0
	var dentro: bool = await _ruta([Vector2i(4, 4)])
	_tecla(KEY_SHIFT, false)
	var g: Combate3D = _gob()
	var vivo: bool = g != null and not g.muerto
	_ok(nombre + ": pasa la reja", abrio and dentro and _x(jugador) < 5.0, "abrió=%s, x=%.1f, al brasero le quedaban %.1f s al llegar ella" % [abrio, _x(jugador), queda])
	if cargas == 0:
		_ok(nombre + ": el goblin sigue vivo", vivo, "vida %.0f" % (g.health if vivo else 0.0))
	else:
		_ok(nombre + ": el goblin muere al pisarlo", not vivo, "vida %.0f" % (g.health if vivo else 0.0))
	t = reloj.t
	while br.is_lit and reloj.t - t < 10.0:
		await process_frame
	await avanzar_s(0.5)
	_ok(nombre + ": al apagarse el brasero la reja se cierra", not br.is_lit and not bool(rj.get("abierta")))


## Sin goblin: dispara desde `desde` a `grados` y sale corriendo a la vez. El brasero se tiene que encender y no se tiene que llegar (con `llega`, sí).
func _atajo(nombre: String, glifos: Array, desde: Vector2i, grados: float, llega: bool = false) -> void:
	await _alt(KEY_F6)
	_gob().retirar()
	colocar_jugador(desde)
	await avanzar(10)
	var r: float = deg_to_rad(grados)
	var encendido: Array = [false]
	var apunta: Callable = func(si: bool) -> void:
		if si:
			encendido[0] = true
	br.llama.connect(apunta)
	_tecla(KEY_SHIFT, true)
	lanzar("fuego", glifos, Vector3(cos(r), 0, sin(r)))
	var dentro: bool = await _ruta([Vector2i(10, 4), Vector2i(4, 4)] if desde.y == 3 else [Vector2i(4, 4)])
	_tecla(KEY_SHIFT, false)
	await avanzar_s(2.6)
	br.llama.disconnect(apunta)
	_ok(nombre + ": enciende el brasero", bool(encendido[0]))
	if llega:
		_ok(nombre + ": corriendo se pasa la reja", dentro and _x(jugador) < 5.0, "x=%.1f" % _x(jugador))
		return
	_ok(nombre + ": corriendo no se pasa", not dentro and _x(jugador) > 5.0, "x=%.1f" % _x(jugador))


## Ella dentro con la reja cerrada (no se queda encerrada): abre el cofre y la reja se queda abierta.
func _cofre() -> void:
	await _alt(KEY_F6)
	colocar_jugador(Vector2i(4, 4))
	await avanzar(10)
	var cofre: Node = z.pieza("cebo_cofre").nodo
	await _alt(KEY_F6)
	_ok("12 junto al cofre sin abrir, Alt+F6 no la mueve", celda_jugador() == Vector2i(4, 4) and not bool(rj.get("abierta")), str(celda_jugador()))
	_tecla(KEY_E, true)
	await avanzar(3)
	_tecla(KEY_E, false)
	await avanzar_s(4.0)
	_ok("12 con la reja cerrada se abre el cofre con E y la reja se abre", bool(cofre.get("es_abierto")) and bool(rj.get("abierta")), "cofre=%s reja=%s" % [cofre.get("es_abierto"), rj.get("abierta")])
	br.encender_llama()
	await avanzar_s(float(br.rele_dura) + 1.0)
	_ok("12 el brasero se enciende y se apaga y la reja sigue abierta", not br.is_lit and bool(rj.get("abierta")))
	await _alt(KEY_F6)
	await avanzar_s(0.5)
	_ok("12 Alt+F6 con el cofre abierto deja la reja abierta", bool(rj.get("abierta")))
