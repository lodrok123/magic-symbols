extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · «El cebo» (gs_cebo) en su sitio de la ruta: el calabozo hondo de GondPrision, y el vigía con `relevo=`. Goblin con su patrulla de verdad y ella corriendo de verdad.
##   1 monta sin avisos · 2 la solución de Suelo desde los dos extremos de la patrulla · 3 segundo intento con el mismo goblin · 4 fallos hasta que muere y relevo sin premio
##   5 el relevo espera a que no esté ni lo vea · 6 flecha + buscar sí, flecha sola no · 7 abierto el cofre, ni relevos ni goblin al recargar · 8 morir a mitad · 9 la escalera.
## Mide tiempos del juego: va con fotogramas fijos. Las partidas van a una carpeta propia.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_gond_cebo.gd
##   10 ella se queda mirando y él llega igual al fuego (playtest de Pablo) · 11 «¡Puzle resuelto!» espera al cofre · 12 pegada a la pared no cuenta como salir.
##   … -- 3 4        (solo esos apartados; el 1 va siempre)

const RUTA: String = "res://escenas/PruebaGondPrision.tscn"
const CARPETA: String = "user://prueba_gond_cebo/"

const INICIO := Vector2i(34, 31)            ## la esquina, antes de subir al brasero
const PREVIA := Vector2i(34, 30)
const BRASERO := Vector2i(35, 30)           ## la casilla de delante del brasero
const REFUGIO := Vector2i(31, 35)           ## al pie de la escalera: fuera de `de` y sin verlo
const A_LA_VISTA := Vector2i(33, 30)        ## fuera de `de`, pero en la línea del pasillo de arriba
const ANTES_RECODO := Vector2i(33, 31)
const TRAS_REJA := Vector2i(28, 31)
const NACE := Vector2i(41, 30)

var z: Puzle3D
var br: Reactivo3D
var rj: Node
var vg: Puzle3D.VigiaPuzle
var jg: Jugador3D
var _cal: Dictionary = {}
var _limpias: int = 0                       ## veces que ha sonado `todos_derrotados`
var _oeste: float = 0.0                     ## lo más al oeste que ha llegado persiguiéndola en el último fallo (casillas)
var _patrulla: Array = []                   ## [x oeste, x este] en casillas


## Cada tecla se calibra UNA vez (en la galería, que es ancha): calibrando en cada tramo se pierde casi 1 s y la sala va al segundo.
func _empuje(tecla: Key) -> Vector2:
	if not _cal.has(tecla):
		_cal[tecla] = await super(tecla)
	return _cal[tecla]


func _x(n: Node3D) -> float:
	return n.position.x / Terreno3D.casilla


## Los enemigos de la sala que siguen ahí (vivos o cayendo).
func _goblins() -> Array:
	var r: Array = []
	for n in get_nodes_in_group("combate3d"):
		var c: Combate3D = n as Combate3D
		if c != null and not c.is_queued_for_deletion() and not c.muerto and vg.de.has(Terreno3D.celda_de(c.casa)):
			r.append(c)
	return r


func _gob() -> Combate3D:
	var l: Array = _goblins()
	return l[0] as Combate3D if not l.is_empty() else null


func _botines() -> int:
	return maqueta.get_children().filter(func(n: Node) -> bool: return n is Combate3D.Botin3D and not n.is_queued_for_deletion()).size()


func _ruta(cs: Array) -> bool:
	var ok: bool = true
	for c in cs:
		ok = await mover_hacia(c, 8.0, 0.25)
	return ok


## `limpia` false = se vuelve a cargar con las flags que haya (como volver al nivel).
func _montar(limpia: bool = true) -> bool:
	if limpia:
		Flags.nuevo()
		Estado.nuevo()
		for g in ["rebote", "buscar", "suelo", "retardo"]:
			Flags.i().poner("global.glifo." + g)
	if maqueta != null:
		maqueta.queue_free()
		maqueta = null
		await avanzar(8)
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return false
	await avanzar(20)
	Combate3D.DIST_DORMIR = 1000.0             # sin ventana no hay cámara que lo despierte: dormido no patrulla
	jg = jugador as Jugador3D
	z = maqueta.get_node_or_null("Puzles") as Puzle3D
	if z == null or z.pieza("cat8_vg") == null:
		return false
	br = z.pieza("cat8_br").nodo as Reactivo3D
	rj = z.pieza("cat8_rj").nodo
	vg = z.pieza("cat8_vg").nodo as Puzle3D.VigiaPuzle
	_limpias = 0
	vg.todos_derrotados.connect(func() -> void: _limpias += 1)
	if _cal.is_empty():
		colocar_jugador(Vector2i(10, 20))
		await avanzar(10)
		await _empuje(KEY_W)
		await _empuje(KEY_D)
		await _empuje(KEY_S)
		await _empuje(KEY_A)
	return true


## Llega al brasero, espera, deja el fuego (salvo `planta` false) y corre: a la reja, o a esconderse (`huye`).
func _al_brasero(espera: float, planta: bool = true) -> void:
	colocar_jugador(INICIO)
	await avanzar(6)
	_tecla(KEY_SHIFT, true)
	await _ruta([PREVIA, BRASERO])
	await avanzar_s(espera)
	if planta:
		lanzar("fuego", ["suelo"], Vector3(1, 0, 0))
	await avanzar(3)


func _jugada(nombre: String, espera: float) -> bool:
	await _al_brasero(espera)
	await _ruta([PREVIA, INICIO, Vector2i(30, 31)])
	var t: float = reloj.t
	while not bool(rj.get("abierta")) and reloj.t - t < 10.0:
		await process_frame
	var abrio: bool = bool(rj.get("abierta"))
	var queda: float = float(br.rele_dura) - float(br.get("_t_rele")) if br.is_lit else 0.0
	var dentro: bool = await _ruta([TRAS_REJA])
	_tecla(KEY_SHIFT, false)
	var g: Combate3D = _gob()
	_ok(nombre + ": pasa la reja", abrio and dentro and _x(jugador) < 29.0, "abrió=%s x=%.1f, al brasero le quedaban %.1f s al llegar; goblin %s" % [abrio, _x(jugador), queda,
		"muerto" if g == null else "con %.0f de vida" % g.health])
	return abrio and dentro


## El intento falla: no corre a la reja sino al pie de la escalera. Espera allí a que el vigía vuelva a estar listo (o a que caiga). Devuelve los s que tarda desde que se va.
func _fallar(planta: bool) -> float:
	var g: Combate3D = _gob()
	_oeste = _x(g)
	var apunta: Callable = func() -> void:
		if is_instance_valid(g):
			_oeste = minf(_oeste, _x(g))
	process_frame.connect(apunta)
	await _al_brasero(0.5, planta)
	var t: float = reloj.t
	await _ruta([PREVIA, INICIO, Vector2i(31, 31), REFUGIO])
	_tecla(KEY_SHIFT, false)
	await avanzar_s(0.3)
	while bool(vg.get("_cargado")) and not _goblins().is_empty() and reloj.t - t < 40.0:
		await process_frame
	process_frame.disconnect(apunta)
	return reloj.t - t


func _matar() -> void:
	var g: Combate3D = _gob()
	if g != null:
		g.receive_damage(9999.0)


func _morir() -> void:
	jg.set("_t_inv", 0.0)
	jg.vida = 1.0
	jg.recibir_dano(100000)
	var t: float = reloj.t
	await avanzar(3)
	while jg.muerto and reloj.t - t < 15.0:
		await process_frame
	await avanzar_s(1.0)
	jg.vida = Estado.i().vida_max


func _escenario() -> void:
	kit_de_pruebas = false
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"
	Engine.set_meta("lab_sin_raton", true)
	var solo: PackedStringArray = OS.get_cmdline_user_args()
	if not await _montar():
		_ok("1 el nivel monta con la sala", false)
		return
	_ok("1 el nodo Puzles no avisa de piezas malas", (z.avisos as Array).is_empty(), str(z.avisos))
	var faltan: Array = ["cat8_br", "cat8_ga", "cat8_vg", "cat8_rj", "cat8_cofre"].filter(func(id: String) -> bool: return z.pieza(id) == null or not is_instance_valid(z.pieza(id).nodo))
	_ok("1 las cinco piezas existen", faltan.is_empty(), "faltan %s" % str(faltan))
	_ok("1 un solo goblin, la reja cerrada y el brasero apagado", _goblins().size() == 1 and not bool(rj.get("abierta")) and not br.is_lit, "%d" % _goblins().size())
	for n in ["2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12"]:
		if solo.is_empty() or solo.has(n):
			await call("_p" + n)
	Combate3D.DIST_DORMIR = 16.0
	Partida.carpeta = Partida.CARPETA_DEFECTO
	Partida.ruta_flags_v1 = Partida.RUTA_FLAGS_V1
	Partida.ruta_misiones_v1 = Partida.RUTA_MISIONES_V1


func _p2() -> void:
	await _montar()
	colocar_jugador(PREVIA)
	var oeste: float = 99.0
	var este: float = 0.0
	var t: float = reloj.t
	while reloj.t - t < 16.0:
		await process_frame
		if vg.de.has(Terreno3D.celda_de(jg.position)):
			break
		oeste = minf(oeste, _x(_gob()))
		este = maxf(este, _x(_gob()))
	_patrulla = [oeste, este]
	_ok("2 patrulla a los dos lados de su casilla", oeste < float(NACE.x) and este > float(NACE.x) + 1.0, "de x=%.2f a x=%.2f" % [oeste, este])
	for x in _patrulla:
		for espera in [0.5, 1.5, 3.0, 5.0]:
			await _montar()
			var g: Combate3D = _gob()
			var clavar: Callable = func() -> void:
				if is_instance_valid(g) and g.objetivo == null:
					g.position.x = float(x) * Terreno3D.casilla
			process_frame.connect(clavar)
			await _jugada("2 sale de x=%.2f y ella tarda %.1f s en lanzar" % [x, espera], espera)
			process_frame.disconnect(clavar)


func _p3() -> void:
	for planta in [true, false]:
		await _montar()
		var nombre: String = "3 planta y no corre" if planta else "3 se deja ver sin plantar"
		var g: Combate3D = _gob()
		var s: float = await _fallar(planta)
		_ok(nombre + ": la reja está cerrada y el vigía vuelve a estar listo", not bool(rj.get("abierta")) and not bool(vg.get("_cargado")) and is_instance_valid(g) and not g.muerto,
			"%.1f s desde que se va (él llegó a x=%.1f); goblin %.0f de vida, %s" % [s, _oeste, g.health if is_instance_valid(g) else 0.0, g.estado if is_instance_valid(g) else "-"])
		_ok(nombre + ": puede repetir antes de 20 s (vuelve corriendo, `va_corriendo`; andando eran 33)", s < 20.0, "%.1f s" % s)
		await _jugada(nombre + ", y a la segunda", 0.5)
		_ok(nombre + ": con el mismo goblin, sin relevo", vg.relevos == 0 and (not is_instance_valid(g) or _gob() == g or g.muerto), "relevos %d" % vg.relevos)


func _p4() -> void:
	await _montar()
	var primero: Combate3D = _gob()
	var golpes: int = 0
	var vidas: Array = [primero.health]
	var tiempos: Array = []
	while golpes < 12 and is_instance_valid(primero) and not primero.muerto:
		var s: float = await _fallar(true)
		golpes += 1
		var h: float = primero.health if is_instance_valid(primero) and not primero.muerto else 0.0
		vidas.append(snappedf(h, 0.1))
		tiempos.append(snappedf(s, 0.1))
	_ok("4 a fuerza de fallar el goblin muere", vg.relevos >= 0 and (not is_instance_valid(primero) or primero.muerto), "%d golpes · vida %s · s hasta poder repetir %s" % [golpes, str(vidas), str(tiempos)])
	var botines: int = _botines()
	var t: float = reloj.t
	while vg.relevos == 0 and reloj.t - t < 15.0:
		await process_frame
	await avanzar_s(1.0)
	var g: Combate3D = _gob()
	_ok("4 llega el relevo, uno solo", vg.relevos == 1 and _goblins().size() == 1 and g != primero, "relevos %d, goblins %d, %.1f s después" % [vg.relevos, _goblins().size(), reloj.t - t])
	_ok("4 la sala no se da por limpia", not vg.completo and _limpias == 0, "completo=%s limpias=%d" % [vg.completo, _limpias])
	if g == null:
		return
	_ok("4 el relevo está entero, sin premio y es la pieza del mapa", is_equal_approx(g.health, g.vida_max) and not g.premia_tinta and not g.suelta_recogibles and g.oro == 0 and g.cuota_botin == 0.0
		and z.pieza("cat8_ga").nodo == g, "%.0f/%.0f oro %d" % [g.health, g.vida_max, g.oro])
	await _jugada("4 con el relevo se resuelve", 0.5)
	# Y matarlo no suelta nada.
	g = _gob()
	if g != null:
		botines = _botines()
		g.receive_damage(9999.0)
		await avanzar_s(0.5)
		_ok("4 al morir el relevo no suelta nada", _botines() <= botines, "%d → %d" % [botines, _botines()])


func _p5() -> void:
	await _montar()
	colocar_jugador(REFUGIO)
	await avanzar_s(0.5)
	colocar_jugador(BRASERO + Vector2i(1, 0))
	_matar()
	await avanzar_s(9.0)
	_ok("5 con ella dentro de `de` no llega relevo", vg.relevos == 0 and _goblins().is_empty(), "relevos %d" % vg.relevos)
	var libre: bool = Terreno3D.linea_libre(Terreno3D.centro_de(A_LA_VISTA, 0.0), Terreno3D.centro_de(NACE, 0.0))
	colocar_jugador(A_LA_VISTA)
	await avanzar_s(8.0)
	_ok("5 fuera de `de` pero viendo el sitio tampoco", libre and vg.relevos == 0 and _goblins().is_empty(), "línea libre=%s relevos %d" % [libre, vg.relevos])
	colocar_jugador(REFUGIO)
	await avanzar_s(1.0)
	_ok("5 en cuanto se esconde, llega", vg.relevos == 1 and _goblins().size() == 1, "relevos %d, goblins %d" % [vg.relevos, _goblins().size()])
	_matar()
	await avanzar_s(2.0)
	_ok("5 el siguiente relevo espera sus 4 s", vg.relevos == 1, "relevos %d" % vg.relevos)
	await avanzar_s(3.5)
	_ok("5 y llega", vg.relevos == 2 and _goblins().size() == 1, "relevos %d, goblins %d" % [vg.relevos, _goblins().size()])


func _p6() -> void:
	for caso in [["flecha + buscar antes del recodo", ["flecha", "buscar"], ANTES_RECODO, -90.0, true], ["flecha sola", ["flecha"], INICIO, -63.0, false]]:
		await _montar()
		colocar_jugador(caso[2])
		await avanzar(10)
		var encendido: Array = [false]
		br.llama.connect(func(si: bool) -> void:
			if si:
				encendido[0] = true)
		var r: float = deg_to_rad(float(caso[3]))
		_tecla(KEY_SHIFT, true)
		lanzar("fuego", caso[1], Vector3(cos(r), 0, sin(r)))
		var dentro: bool = await _ruta([TRAS_REJA])
		_tecla(KEY_SHIFT, false)
		await avanzar_s(2.6)
		var pasa: bool = dentro and _x(jugador) < 29.0
		_ok("6 %s: enciende el brasero y %s" % [caso[0], "pasa" if caso[4] else "no llega"], bool(encendido[0]) and pasa == bool(caso[4]), "encendido=%s x=%.1f" % [encendido[0], _x(jugador)])


func _p7() -> void:
	await _montar()
	if not await _jugada("7 pasa", 0.5):
		return
	var cofre: Node = z.pieza("cat8_cofre").nodo
	_tecla(KEY_E, true)
	await avanzar(3)
	_tecla(KEY_E, false)
	await avanzar_s(4.0)
	_ok("7 se abre el cofre y la reja se queda abierta", bool(cofre.get("es_abierto")) and Flags.i().tiene("gondprision.gs_cebo.cofre") and bool(rj.get("abierta")),
		"cofre=%s reja=%s" % [cofre.get("es_abierto"), rj.get("abierta")])
	br.encender_llama()
	await avanzar_s(float(br.rele_dura) + 1.0)
	_ok("7 el brasero se apaga y la reja sigue abierta", not br.is_lit and bool(rj.get("abierta")))
	_matar()
	colocar_jugador(REFUGIO)
	await avanzar_s(10.0)
	_ok("7 con el cofre abierto no hay más relevos ni aviso de sala limpia", vg.completo and vg.relevos == 0 and _goblins().is_empty() and _limpias == 0, "relevos %d goblins %d" % [vg.relevos, _goblins().size()])
	await _montar(false)
	await avanzar_s(1.0)
	_ok("7 al volver al nivel el goblin no está y la reja está abierta", vg.completo and _goblins().is_empty() and bool(rj.get("abierta")), "goblins %d reja=%s" % [_goblins().size(), rj.get("abierta")])


func _p8() -> void:
	await _montar()
	await _al_brasero(0.5)
	_tecla(KEY_SHIFT, false)
	await _morir()
	var g: Combate3D = _gob()
	_ok("8 morir a mitad: vuelve un solo goblin, entero", _goblins().size() == 1 and g != null and is_equal_approx(g.health, g.vida_max) and z.pieza("cat8_ga").nodo == g,
		"%d goblins, reintentos del vigía %d" % [_goblins().size(), vg.reinicios])
	await avanzar_s(3.0)
	await _jugada("8 y se resuelve", 0.5)
	await _montar()
	colocar_jugador(BRASERO + Vector2i(1, 0))
	await avanzar_s(0.5)
	_matar()
	await avanzar_s(1.0)
	await _morir()
	await avanzar_s(8.0)
	g = _gob()
	_ok("8 muerto el goblin y ella antes del relevo: uno solo y sin premio", _goblins().size() == 1 and g != null and g.oro == 0 and not g.premia_tinta, "%d goblins, relevos %d, reintentos %d" % [_goblins().size(), vg.relevos, vg.reinicios])


## Anda (sin soltar la tecla) hasta que la escalera la lleva, y suelta en el acto: si no, seguiría andando al llegar y volvería a pisar el tramo.
func _pisar_escalera(tecla: Key) -> void:
	var esc: Node = get_first_node_in_group("escaleras_planta")
	var n: int = int(esc.get("veces_planta"))
	var t: float = reloj.t
	_tecla(tecla, true)
	while int(esc.get("veces_planta")) == n and reloj.t - t < 8.0:
		await process_frame
	_tecla(tecla, false)
	await avanzar_s(1.5)


func _p9() -> void:
	await _montar()
	vg.set_process(false)                       # aquí solo se mira la escalera: sin goblin que se ponga en medio
	_gob().retirar()
	colocar_jugador(Vector2i(31, 20))
	await avanzar(10)
	await _pisar_escalera(KEY_S)
	_ok("9 la escalera de la galería baja al calabozo hondo", celda_jugador() == Vector2i(31, 35), str(celda_jugador()))
	var llega: bool = await _ruta([Vector2i(31, 31), INICIO, PREVIA])
	_ok("9 desde abajo se anda hasta el pasillo del brasero", llega, str(celda_jugador()))
	await _ruta([INICIO, Vector2i(31, 31), Vector2i(31, 35)])
	await _pisar_escalera(KEY_S)
	_ok("9 y la de abajo sube a la galería", celda_jugador() == Vector2i(31, 21), "%s (%.2f, %.2f)" % [celda_jugador(), _x(jugador), jugador.position.z / Terreno3D.casilla])


## Playtest del 28/12: Pablo dejaba el fuego y se quedaba a la vista. Al verla, el guerrero bajaba a 0,14 casillas/s y el fuego caducaba sin que llegara.
func _p10() -> void:
	for caso in [["a la vista, en el recodo", BRASERO, PREVIA, true], ["a la vista, a dos casillas del brasero", Vector2i(37, 30), Vector2i(36, 30), false]]:
		await _montar()
		await _al_brasero(0.5, false)
		if caso[1] != BRASERO:
			await _ruta([caso[1]])
		lanzar("fuego", ["suelo"], Vector3(1, 0, 0))
		await avanzar(3)
		await _ruta([caso[2]])
		_tecla(KEY_SHIFT, false)
		var g: Combate3D = _gob()
		var prende: bool = false
		var t: float = reloj.t
		while is_instance_valid(g) and g.health >= g.vida_max and reloj.t - t < 15.0:
			await process_frame
		var s: float = reloj.t - t
		for i in 10:
			await process_frame
			prende = prende or br.is_lit
		_ok("10 %s: pisa el fuego antes de 9 s (5 plantado y corre; el fuego dura 20)" % caso[0], s < 9.0, "%.1f s" % s)
		_ok("10 %s: el brasero %s" % [caso[0], "prende" if caso[3] else "no prende (está lejos)"], prende == bool(caso[3]))


## Los logros que apunta el diario: `Logros3D` enseña el rótulo del último.
func _p11() -> void:
	await _montar()
	var resueltos: Array = [0]
	var apunta: Callable = func() -> void:
		if Logros3D.texto_visible() == "¡Puzle resuelto!":
			resueltos[0] += 1
	process_frame.connect(apunta)
	br.encender_llama()
	await avanzar_s(float(br.rele_dura) + 1.0)
	_ok("11 abrir la reja y que se cierre no dice «¡Puzle resuelto!»", resueltos[0] == 0 and not bool(rj.get("abierta")), "%d fotogramas" % resueltos[0])
	colocar_jugador(TRAS_REJA)
	await avanzar(5)
	_tecla(KEY_E, true)
	await avanzar(3)
	_tecla(KEY_E, false)
	var cofre: Node = z.pieza("cat8_cofre").nodo
	var t: float = reloj.t
	while not bool(cofre.get("es_abierto")) and reloj.t - t < 6.0:
		await process_frame
	await avanzar_s(0.5)
	_ok("11 al abrir el cofre sale primero «¡Cofre abierto!»", Logros3D.texto_visible() == "¡Cofre abierto!" and resueltos[0] == 0, "«%s»" % Logros3D.texto_visible())
	await avanzar_s(3.0)
	_ok("11 y después «¡Puzle resuelto!»", resueltos[0] > 0, "%d fotogramas" % resueltos[0])
	await avanzar_s(3.0)
	resueltos[0] = 0
	br.encender_llama()
	await avanzar_s(4.0)
	_ok("11 una sola vez", resueltos[0] == 0)
	await _montar(false)
	resueltos[0] = 0
	await avanzar_s(4.0)
	_ok("11 al volver al nivel no se repite", resueltos[0] == 0 and bool(rj.get("abierta")))
	process_frame.disconnect(apunta)


## Partida de Pablo de las 19:39: pegada a la pared del pasillo pisa la casilla del muro, el vigía la daba por ida y el goblin arrancaba al segundo.
func _p12() -> void:
	await _montar()
	await _al_brasero(0.0, false)
	await _ruta([Vector2i(36, 30)])
	_tecla(KEY_SHIFT, false)
	var g: Combate3D = _gob()
	var x0: float = _x(g)
	var t: float = reloj.t
	_tecla(KEY_W, true)
	await avanzar_s(3.0)
	var pared: bool = Terreno3D.celda_de(jugador.global_position).y == 29
	var movido: float = absf(_x(g) - x0)
	_ok("12 pegada a la pared, el goblin sigue plantado a los 3 s", pared and bool(vg.get("_cargado")) and movido < 0.2, "en la pared=%s, movido %.1f casillas" % [pared, movido])
	_tecla(KEY_W, false)
	while is_instance_valid(g) and absf(_x(g) - x0) < 0.3 and reloj.t - t < 9.0:
		await process_frame
	_ok("12 y pasados los 5 s arranca", reloj.t - t < 7.0, "%.1f s" % (reloj.t - t))
	# Solo se mide: Suelo + Flecha desde el recodo, como lo lanzó Pablo.
	await _montar()
	await _al_brasero(0.0, false)
	lanzar("fuego", ["suelo", "flecha"], Vector3(1, 0, 0))
	await avanzar(3)
	await _ruta([PREVIA])
	_tecla(KEY_SHIFT, false)
	t = reloj.t
	while not br.is_lit and reloj.t - t < 12.0:
		await process_frame
	print("MEDIDA 12 Suelo + Flecha: brasero=%s a los %.1f s, goblin %s" % [br.is_lit, reloj.t - t, "muerto" if _gob() == null else "%.0f de vida en x=%.1f" % [_gob().health, _x(_gob())]])
