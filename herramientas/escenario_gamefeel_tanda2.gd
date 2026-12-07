extends "res://herramientas/escenario_base.gd"
## TANDA 2 DE LA AUDITORÍA DE GAMEFEEL (7/12, docs/AUDITORIA_GAMEFEEL_2026-12-06.md §5: claridad). Sobre la escena real del Bosque (y el lab del libro rojo para el punto 5):
##   1 «No puedes» con motivo (3.1): cada rechazo suena UN solo fallo (`sello_no`, nunca `no_puedes` aparte) y escribe su motivo en el aviso de la demo; la tinta va en su color;
##   2 temblor único (4.3): uno flojo no corta a uno fuerte, el fuerte sustituye al flojo, decae, acepta dirección y duración;
##   3 último enemigo (4.4): un solo zoom (el de `Sensacion3D.muerte`); el de «sala_limpia» se omite y vuelve con los interruptores;
##   4 reacción grande (4.4): una área que da a cinco enemigos lanza UN rótulo/zoom (veda de 0,3 s);
##   5 libro rojo (3.3): un trazo rechazado suena `sello_no` y destella en rojo; el aro de espera dibuja sin fallos.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/escenario_gamefeel_tanda2.gd

var _creados: Array = []


func _pos(c: Vector2i) -> Vector3:
	return Vector3((float(c.x) + 0.5) * Terreno3D.casilla, Terreno3D.y_pies(c), (float(c.y) + 0.5) * Terreno3D.casilla)


func _goblin(c: Vector2i, quieto: bool = true, debil: String = "") -> Combate3D:
	var p: Vector3 = _pos(c)
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], p)
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.quieto = quieto
	g.position = p
	g.casa = p
	g.health = 100000.0
	g.vida_max = 100000.0
	g.debil = debil
	_creados.append(g)
	_creados.append(modelo)
	return g


func _limpiar() -> void:
	for n in _creados:
		if is_instance_valid(n):
			if n is Combate3D:
				(n as Combate3D)._quitar_aviso()
			(n as Node).queue_free()
	_creados.clear()
	await avanzar(2)


func _pagina(elemento: String, glifos: Array) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()


func _jugadora(c: Vector2i) -> Jugador3D:
	colocar_jugador(c)
	var j: Jugador3D = jugador as Jugador3D
	j.vida = 1000.0
	j._t_inv = 0.0
	j._roll_cd = 0.0
	j._t_roll = 0.0
	j._t_gesto = 0.0
	j._t_pegar = 0.0
	j._t_hitstop = 0.0
	j._empuje = Vector3.ZERO
	return j


## Deja el registro de sonidos y el aviso a cero para medir UN rechazo.
func _a_cero() -> void:
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	lanzador.feedback_text = ""
	lanzador._aviso.text = ""
	lanzador._aviso.modulate.a = 0.0


## Comprueba lo que dejó un rechazo: un solo sonido de fallo, ningún `no_puedes` aparte, y el motivo escrito y visible en el aviso de la demo (con su color).
func _comprobar_rechazo(nombre: String, trozo: String, color: Variant = null) -> void:
	var fallos: int = Sfx.veces("sello_no") + Sfx.veces("no_puedes")
	_ok("1 %s: UN solo sonido de fallo (sello_no)" % nombre, Sfx.veces("sello_no") == 1 and Sfx.veces("no_puedes") == 0 and fallos == 1, str(Sfx.CONTEO))
	_ok("1 %s: el motivo se ve en el aviso de la demo" % nombre, lanzador._aviso.text.contains(trozo) and lanzador._aviso.modulate.a > 0.99, "«%s»" % lanzador._aviso.text)
	_ok("1 %s: y también en el feedback del libro antiguo" % nombre, lanzador.feedback_text.contains(trozo), lanzador.feedback_text)
	if color != null:
		var c: Color = lanzador._aviso.get_theme_color("font_color")
		_ok("1 %s: con su color" % nombre, c.is_equal_approx(color as Color), str(c))


## Cuántos rótulos 3D con ese texto hay ahora mismo en la escena.
func _rotulos(texto: String) -> int:
	return maqueta.get_children().filter(func(n: Node) -> bool: return n is Label3D and (n as Label3D).text == texto and not n.is_queued_for_deletion()).size()


func _desviacion(cam: Camera3D, base: Vector2) -> Vector2:
	return Vector2(cam.h_offset - base.x, cam.v_offset - base.y)


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Sfx.REGISTRAR = true
	await cargar(RUTA_BOSQUE, false)
	if maqueta == null or jugador == null or lanzador == null:
		return
	Repertoire.activate_all()
	await avanzar(20)
	var j: Jugador3D = _jugadora(Vector2i(11, 33))
	await avanzar(3)

	# 1 · «No puedes» con motivo
	_pagina("fuego", ["flecha"])
	lanzador.cooldown_left[0] = 5.0
	_a_cero()
	var n0: int = int(Sensacion3D.cuenta["no_puedes"])
	_ok("1 recarga: se niega", not lanzador._preparar_pagina(0))
	_comprobar_rechazo("recarga", "Recargando", Lanzador3D.COLOR_AVISO_RECARGA)
	_ok("1 recarga: el HUD sigue pidiendo el temblor de la página (cuenta +1)", int(Sensacion3D.cuenta["no_puedes"]) == n0 + 1)

	_pagina("fuego", ["flecha"])
	lanzador.tinta.actual = 0.0
	lanzador.tinta.frascos = 0      # con frasco de reserva sí se puede pagar
	_a_cero()
	_ok("1 tinta: se niega", not lanzador._preparar_pagina(0))
	_comprobar_rechazo("tinta", "Tinta insuficiente", Lanzador3D.COLOR_AVISO_TINTA)
	_ok("1 tinta: su color es distinto del de la recarga y el genérico", not Lanzador3D.COLOR_AVISO_TINTA.is_equal_approx(Lanzador3D.COLOR_AVISO_RECARGA) and not Lanzador3D.COLOR_AVISO_TINTA.is_equal_approx(Lanzador3D.COLOR_AVISO_NO))

	_pagina("fuego", ["flecha"])
	j._t_gesto = 1.0
	_a_cero()
	_ok("1 ahora no: se niega", not lanzador._preparar_pagina(0))
	_comprobar_rechazo("ahora no", "Ahora no puedes", Lanzador3D.COLOR_AVISO_NO)
	j._t_gesto = 0.0

	# 7/12/2026 (Pablo, D02): fuego y agua sin glifos ya no se niegan (son un toque básico); la página sin glifos que se sigue negando es la de otro elemento (hielo).
	_pagina("hielo", [])
	_a_cero()
	_ok("1 página sin glifos (antes MUDO): se niega", not lanzador._preparar_pagina(0))
	_comprobar_rechazo("sin glifos", "le falta algún glifo", Lanzador3D.COLOR_AVISO_NO)

	_pagina("fuego", ["flecha"])
	lanzador._preparado = {}
	_a_cero()
	lanzador._avisar_sin_construir("hay un muro")
	_comprobar_rechazo("construcción", "Ahí no se puede construir", Lanzador3D.COLOR_AVISO_NO)

	# atril: un sello que la sala no permite
	_pagina("fuego", ["flecha"])
	lanzador.prestamo_indice = 0
	lanzador.prestamo_permite = PackedStringArray(["agua"])
	_a_cero()
	var atril_niega: bool = not lanzador._preparar_pagina(0)
	if atril_niega:
		_comprobar_rechazo("atril", AtrilPrestamo3D.texto_permite(lanzador).substr(0, 8))
	else:
		_aviso("1 atril: el préstamo de prueba no rechazó la página (no se pudo montar el caso)", str(lanzador.feedback_text))
	lanzador.prestamo_indice = -1
	lanzador.prestamo_permite = PackedStringArray()

	# el comportamiento de antes sigue a un interruptor de distancia (dos sonidos)
	Sensacion3D.SONIDO_NO_PUEDES_PROPIO = true
	_pagina("fuego", ["flecha"])
	lanzador.cooldown_left[0] = 5.0
	_a_cero()
	lanzador._preparar_pagina(0)
	_ok("1 con SONIDO_NO_PUEDES_PROPIO = true vuelve el doble sonido de antes", Sfx.veces("sello_no") == 1 and Sfx.veces("no_puedes") == 1, str(Sfx.CONTEO))
	Sensacion3D.SONIDO_NO_PUEDES_PROPIO = false
	lanzador.cooldown_left[0] = 0.0

	# 2 · Temblor único
	var fx: Vfx3D = maqueta.get("_fx") as Vfx3D
	var cam: Camera3D = maqueta.get_viewport().get_camera_3d()
	_ok("2 hay Vfx3D y cámara", fx != null and cam != null)
	if fx != null and cam != null:
		await avanzar_s(0.6)
		var base0: Vector2 = Vector2(cam.h_offset, cam.v_offset)
		fx.temblor(0.8)
		var fuerte: float = float(cam.get_meta("temblor_fuerza", 0.0))
		await avanzar(2)
		fx.temblor(0.1)      # el «Bloqueado» flojo no corta al fuerte
		_ok("2 un temblor flojo NO sustituye a uno fuerte en marcha", is_equal_approx(float(cam.get_meta("temblor_fuerza", 0.0)), fuerte), "%.4f vs %.4f" % [float(cam.get_meta("temblor_fuerza", 0.0)), fuerte])
		fx.temblor(1.0)      # uno más fuerte sí
		_ok("2 uno más fuerte SÍ lo sustituye", float(cam.get_meta("temblor_fuerza", 0.0)) > fuerte + 0.0001)
		await avanzar_s(0.6)
		var fin: Vector2 = _desviacion(cam, base0)
		_ok("2 al acabar la cámara vuelve a donde estaba y no queda meta", fin.length() < 0.0001 and not cam.has_meta("temblor_base"), str(fin))
		# a medias de uno que decae, uno que aún pega menos que lo que le queda se descarta; pasado el tiempo, uno flojo ya entra
		fx.temblor(0.5)
		var f_a: float = float(cam.get_meta("temblor_fuerza", 0.0))
		await avanzar_s(0.3)       # queda ~ 1/6 de su fuerza
		fx.temblor(0.2)
		_ok("2 casi al final del temblor, uno más flojo que el original pero más fuerte que lo que le queda sí entra", float(cam.get_meta("temblor_fuerza", 0.0)) < f_a and float(cam.get_meta("temblor_fuerza", 0.0)) > 0.0)
		await avanzar_s(0.6)
		# dirección y decaimiento: sin desvío al azar, sobre el eje horizontal de la cámara
		var desvio_viejo: float = Vfx3D.DESVIO_TEMBLOR_DIR
		Vfx3D.DESVIO_TEMBLOR_DIR = 0.0
		var base1: Vector2 = Vector2(cam.h_offset, cam.v_offset)
		fx.temblor(1.0, cam.global_transform.basis.x)
		var pico_1: float = 0.0
		var pico_2: float = 0.0
		var max_v: float = 0.0
		var t: float = 0.0
		while t < Vfx3D.T_TEMBLOR + 0.1:
			t += await avanzar_s(1.0 / 60.0)
			var d: Vector2 = _desviacion(cam, base1)
			max_v = maxf(max_v, absf(d.y))
			if t < Vfx3D.T_TEMBLOR * 0.5:
				pico_1 = maxf(pico_1, absf(d.x))
			elif t < Vfx3D.T_TEMBLOR:
				pico_2 = maxf(pico_2, absf(d.x))
		_ok("2 con dirección: sacude sobre ese eje (h %.4f, v %.4f)" % [pico_1, max_v], pico_1 > 0.0 and max_v < pico_1 * 0.05)
		_ok("2 decae: la segunda mitad pega menos que la primera (%.4f < %.4f)" % [pico_2, pico_1], pico_2 < pico_1 * 0.6)
		Vfx3D.DESVIO_TEMBLOR_DIR = desvio_viejo
		await avanzar_s(0.3)
		fx.temblor(0.5, Vector3.ZERO, 0.9)
		_ok("2 acepta duración propia (0,9 s)", is_equal_approx(float(cam.get_meta("temblor_dura", 0.0)), 0.9))
		await avanzar_s(1.2)
		# Sensacion3D.temblor_golpe: en un fotograma gana el mayor y lleva SU dirección
		var g0: int = int(Sensacion3D.cuenta["temblor_golpe"])
		Sensacion3D.temblor_golpe(fx, 0.3, Vector3.LEFT)
		Sensacion3D.temblor_golpe(fx, 0.6, Vector3.RIGHT)
		Sensacion3D.temblor_golpe(fx, 0.2, Vector3.UP)
		await avanzar(2)
		_ok("2 temblor_golpe: tres golpes en un fotograma = UN temblor, el mayor (%.2f)" % Sensacion3D.ultimo_temblor, int(Sensacion3D.cuenta["temblor_golpe"]) == g0 + 1 and absf(Sensacion3D.ultimo_temblor - 0.6) < 0.001)
		await avanzar_s(0.6)

	# 3 · Último enemigo: un solo zoom
	j = _jugadora(Vector2i(11, 33))
	var g: Combate3D = _goblin(Vector2i(9, 33), true, "")
	await avanzar(3)
	var z0: int = int(Sensacion3D.cuenta["zoom"])
	var u0: int = int(Sensacion3D.cuenta["ultimo"])
	g.receive_damage(100000.0)
	_ok("3 cae el último: cámara lenta y UN zoom de la sensación", int(Sensacion3D.cuenta["ultimo"]) == u0 + 1 and int(Sensacion3D.cuenta["zoom"]) == z0 + 1, "zoom %d → %d" % [z0, int(Sensacion3D.cuenta["zoom"])])
	var r: Dictionary = Logros3D.reproducir("sala_limpia", j.position, j, fx)
	_ok("3 el logro «sala_limpia» ya NO hace su zoom del 10 %", not bool(r.get("hizo_zoom", true)) and not Logros3D.zoom_activo(), str(r.get("hizo_zoom")))
	_ok("3 sigue con su texto, sonido e hitstop", bool(r.get("hizo_texto", false)) and bool(r.get("hizo_sfx", false)) and bool(r.get("hizo_hitstop", false)))
	await avanzar(45)
	Logros3D.restaurar_tiempo()
	Engine.time_scale = 1.0
	await avanzar(10)
	Sensacion3D.ACTIVA = false
	r = Logros3D.reproducir("sala_limpia", j.position, j, fx)
	_ok("3 con la sensación apagada no hay otro zoom: el del logro se queda", bool(r.get("hizo_zoom", false)), str(r.get("hizo_zoom")))
	Sensacion3D.ACTIVA = true
	await avanzar_s(1.5)
	Logros3D.SIN_ZOOM_SALA_LIMPIA = false
	r = Logros3D.reproducir("sala_limpia", j.position, j, fx)
	_ok("3 con SIN_ZOOM_SALA_LIMPIA = false vuelven los dos zooms de antes", bool(r.get("hizo_zoom", false)), str(r.get("hizo_zoom")))
	Logros3D.SIN_ZOOM_SALA_LIMPIA = true
	await avanzar_s(1.5)
	Logros3D.restaurar_tiempo()
	Engine.time_scale = 1.0
	await _limpiar()

	# 4 · Reacción grande con veda
	j = _jugadora(Vector2i(11, 33))
	var cinco: Array = []
	for k in range(5):
		cinco.append(_goblin(Vector2i(8, 30 + k), true, ""))
	await avanzar(3)
	Sensacion3D._reaccion_ultima_ms = -1
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	var r0: int = int(Sensacion3D.cuenta["reaccion"])
	var v0: int = int(Sensacion3D.cuenta.get("reaccion_vedada", 0))
	var z1: int = int(Sensacion3D.cuenta["zoom"])
	var rotulos0: int = _rotulos("¡Vapor!")
	var todas: bool = true
	for e in cinco:
		todas = Sensacion3D.reaccion_grande(e as Node3D, "¡Vapor!", Color.WHITE, (e as Node3D).position) and todas
	_ok("4 las cinco devuelven true (quien llama no pone su texto pequeño)", todas)
	_ok("4 un área sobre cinco enemigos = UNA reacción grande (+1) y cuatro vedadas", int(Sensacion3D.cuenta["reaccion"]) == r0 + 1 and int(Sensacion3D.cuenta["reaccion_vedada"]) == v0 + 4, "%d / %d" % [int(Sensacion3D.cuenta["reaccion"]) - r0, int(Sensacion3D.cuenta["reaccion_vedada"]) - v0])
	_ok("4 un solo rótulo grande, un solo zoom y un solo sonido", _rotulos("¡Vapor!") == rotulos0 + 1 and int(Sensacion3D.cuenta["zoom"]) == z1 + 1 and Sfx.veces("reaccion_grande") == 1, "%d rótulos · %d zooms · %d sonidos" % [_rotulos("¡Vapor!") - rotulos0, int(Sensacion3D.cuenta["zoom"]) - z1, Sfx.veces("reaccion_grande")])
	OS.delay_msec(int(Sensacion3D.VEDA_REACCION * 1000.0) + 30)
	Sensacion3D.reaccion_grande(cinco[0] as Node3D, "¡Vapor!", Color.WHITE, (cinco[0] as Node3D).position)
	_ok("4 pasada la veda (0,3 s) otra reacción sí sale", int(Sensacion3D.cuenta["reaccion"]) == r0 + 2)
	var v_viejo: float = Sensacion3D.VEDA_REACCION
	Sensacion3D.VEDA_REACCION = 0.0
	var r2: int = int(Sensacion3D.cuenta["reaccion"])
	Sensacion3D.reaccion_grande(cinco[1] as Node3D, "¡Vapor!", Color.WHITE, (cinco[1] as Node3D).position)
	Sensacion3D.reaccion_grande(cinco[2] as Node3D, "¡Vapor!", Color.WHITE, (cinco[2] as Node3D).position)
	_ok("4 con VEDA_REACCION = 0 vuelve el comportamiento de antes", int(Sensacion3D.cuenta["reaccion"]) == r2 + 2)
	Sensacion3D.VEDA_REACCION = v_viejo
	await avanzar_s(1.0)
	await _limpiar()

	# 5 · Libro rojo: rechazo con sonido y destello; aro de espera
	maqueta.queue_free()
	lanzador = null
	jugador = null
	await avanzar(5)
	await cargar("res://laboratorios/LabLibroRojo.tscn", false)
	if lanzador == null:
		_ok("5 el lab del libro rojo carga", false)
		return
	for _i in range(60):
		if paused:
			break
		await process_frame
	var lr: LibroRojo = get_first_node_in_group("spellcaster").get_tree().root.find_child("LibroRojo", true, false) as LibroRojo
	_ok("5 el lab monta el libro rojo", lr != null)
	if lr == null:
		return
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lr.elegir_destino("nucleo")
	var c0: Vector2 = lr.zona_trazado()["centro"]
	var espiral := PackedVector2Array()
	for k in range(60):
		var a: float = float(k) * 0.45
		espiral.append(c0 + Vector2(cos(a), sin(a)) * (10.0 + float(k) * 2.0))
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	var entro: bool = lr.cerrar_gesto([espiral])
	_ok("5 el garabato no entra", not entro and lr._trazo_rechazado)
	_ok("5 un rechazo que el lanzador ya suena no suena DOS veces: un solo sello_no", Sfx.veces("sello_no") == 1, str(Sfx.CONTEO))
	# los rechazos propios del libro (tope de glifos, hijo…) eran mudos: ahora suenan
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	lr._rechazar([espiral], "Ya hay 6 glifos en total: quita o mueve uno", {})
	_ok("5 un rechazo del propio libro (tope de glifos), antes MUDO, suena un sello_no", Sfx.veces("sello_no") == 1, str(Sfx.CONTEO))
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	lr.cerrar_gesto([PackedVector2Array([c0, c0 + Vector2(3.0, 0.0)])])
	_ok("5 un trazo demasiado corto: un solo sello_no (el del lanzador, no dos)", Sfx.veces("sello_no") == 1, "%s · %s" % [str(Sfx.CONTEO), lr.aviso])
	_ok("5 y el trazo destella (arranca el destello rojo)", lr._t_rechazo >= 0.0)
	await avanzar(int(ceil((LibroRojo.T_FLASH_RECHAZO + 0.2) * 30.0)))      # en fotogramas: el libro pausa el árbol y el reloj del armazón se para
	_ok("5 el destello se apaga solo", lr._t_rechazo < 0.0 and lr._trazo_rechazado)
	var silencio_viejo: String = LibroRojo.SONIDO_RECHAZO
	LibroRojo.SONIDO_RECHAZO = ""
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	lr._rechazar([espiral], "prueba", {})
	_ok("5 con SONIDO_RECHAZO vacío vuelve el rechazo mudo de antes", Sfx.veces("sello_no") == 0)
	LibroRojo.SONIDO_RECHAZO = silencio_viejo
	# la espera: con un trazo cerrado y la cuenta en marcha el aro se dibuja (aquí solo se comprueba que el dibujo no da error y la cuenta corre)
	lr._trazo_rechazado = false
	lr._trazos = [espiral]
	lr._cuenta = LibroRojo.PAUSA_GESTO
	await avanzar(2)
	_ok("5 mientras espera el reconocimiento la cuenta baja (el aro la sigue)", lr._cuenta < LibroRojo.PAUSA_GESTO and LibroRojo.ESPERA_VISIBLE)
	lr._trazos.clear()
	lr._cuenta = 0.0
	Sfx.REGISTRAR = false
