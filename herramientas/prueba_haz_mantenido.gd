extends "res://herramientas/prueba_tapadera_calor.gd"
## 28/12/2026 · HAZ MANTENIDO (`Hechizo.HAZ_MANTENIDO`; playtest: mantener la tecla desde el principio debe sostener el chorro y lo que se ve debe calentar), por el camino real de teclas en
## PtEscudos: una sola pulsación suelta la tapadera, el toque corto calienta poco, soltar en el conjuro no sostiene, cancelar no dispara, la flecha sigue sobrecargando y apagado no cambia nada.
## Sin ventana: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_haz_mantenido.gd

class Brasero extends Reactivo3D:
	var calor: float = 0.0
	func calentar(segundos: float, _elemento: String) -> void:
		calor += segundos


var _brasero: Brasero = null


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_SALA, true)
	if maqueta == null or lanzador == null:
		return
	Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 4)
	var corto_antes: bool = Hechizo.HAZ_CORTO
	var mantenido_antes: bool = Hechizo.HAZ_MANTENIDO
	_ok("0 de serie el interruptor está encendido (30/12) y los números son 0,35 y 0,6", mantenido_antes and is_equal_approx(Hechizo.HAZ_MANTENIDO_SALE_S, 0.35) and is_equal_approx(Hechizo.HAZ_CALIENTA_S, 0.6))
	Hechizo.HAZ_CORTO = true
	Hechizo.HAZ_MANTENIDO = true
	await _una_pulsacion()
	await _toques()
	await _cancelar()
	await _flecha()
	await _otros_caminos()
	Hechizo.HAZ_MANTENIDO = false
	await _apagado()
	Hechizo.HAZ_CORTO = corto_antes
	Hechizo.HAZ_MANTENIDO = mantenido_antes
	if _dichos < 30:
		_ok("la prueba ha llegado al final", false, "solo %d comprobaciones" % _dichos)


func _preparar(elemento: String, glifos: Array) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()


func _n(tipo: String) -> int:
	return eventos(tipo).size()


## Fotogramas (30 = 1 s real) hasta que `cond`, con tope.
func _fotogramas(cond: Callable, tope: int = 150) -> int:
	var n: int = 0
	while not cond.call() and n < tope:
		await process_frame
		n += 1
	return n


func _sosteniendo() -> bool:
	return not lanzador._haz_sost.is_empty() and bool(lanzador._haz_sost["activo"])


## Deja a la jugadora en su casilla, sin goblins, y un brasero delante (hacia el norte) que apunta el calor que le llega. Apunta el ratón hacia él.
func _banco() -> void:
	await _retirar_goblins()
	if is_instance_valid(_brasero):
		_brasero.queue_free()
	var c: Vector2i = CASILLAS[0]
	colocar_jugador(c + Vector2i(0, 2))
	_brasero = Brasero.new()
	_brasero.preparar("brasero", c + Vector2i(0, 1), "", maqueta.get("_fx") as Vfx3D, null)
	_brasero.position = Terreno3D.centro_de(c + Vector2i(0, 1), Terreno3D.y_pies(c + Vector2i(0, 1)))
	maqueta.add_child(_brasero)
	await avanzar_s(1.0)
	_raton(_brasero.position)
	await avanzar(2)


func _una_pulsacion() -> void:
	var caso: int = 0
	for glifos in [["linea_x"], ["linea_x", "linea_x"]]:
		var g := await _nuevo("metal", caso)
		caso += 1
		var e: Escudo3D = g.escudo
		var nombre: String = "1 %d ᛁ:" % glifos.size()
		_preparar("fuego", glifos)
		_raton(g.position)
		await avanzar(2)
		var casts: int = _n("cast")
		var empieza: int = _n("haz_sostenido_empieza")
		var cargas: int = _n("sobrecarga_lista")
		_tecla(KEY_1, true)
		await avanzar(3)
		_ok(nombre + " apuntando, la guía pide mantener", lanzador._guia == null or lanzador._guia.text.begins_with("Mantén [1]"), lanzador._guia.text if lanzador._guia != null else "sin guía")
		var sale: int = 3 + await _fotogramas(func() -> bool: return not lanzador.modo_lanzar, 60)
		_ok(nombre + " sale solo a los 0,35 s con la tecla puesta", not lanzador.modo_lanzar and sale >= 10 and sale <= 13, "%.2f s" % (sale / 30.0))
		var total: int = sale + await _fotogramas(func() -> bool: return e.estado != "entero", 120)
		print("MEDIDA  %d ᛁ: tapadera suelta a los %.2f s de pulsar" % [glifos.size(), total / 30.0])
		_ok(nombre + " una sola pulsación mantenida suelta la tapadera en menos de 3 s", e.estado == "suelto" and total < 90, "%.2f s · %s" % [total / 30.0, e.estado])
		_ok(nombre + " un solo lanzamiento, un solo sostén y sin sobrecarga", _n("cast") == casts + 1 and _n("haz_sostenido_empieza") == empieza + 1 and _n("sobrecarga_lista") == cargas)
		_tecla(KEY_1, false)
		await avanzar(3)
		_ok(nombre + " al soltar se corta", lanzador._haz_sost.is_empty() and lanzador._tecla_sujeta == -1)
		await avanzar_s(1.0)


func _toques() -> void:
	for glifos in [["linea_x"], ["linea_x", "linea_x"]]:
		await _banco()
		_preparar("fuego", glifos)
		var mult: float = (lanzador.resumen_pagina(0)["hechizo"] as Hechizo).mult_efecto_haz()
		var casts: int = _n("cast")
		var empieza: int = _n("haz_sostenido_empieza")
		_tecla(KEY_1, true)
		await avanzar(3)
		_ok("2 antes de salir (previsión pintándose) no calienta", _brasero.calor == 0.0, "%.3f" % _brasero.calor)
		_tecla(KEY_1, false)
		await _fotogramas(func() -> bool: return _n("cast") > casts)
		await avanzar_s(1.5)
		_ok("2 %d ᛁ: un toque corto calienta, y no más de HAZ_CALIENTA_S × %.1f" % [glifos.size(), mult], _brasero.calor > 0.5 * mult and _brasero.calor <= Hechizo.HAZ_CALIENTA_S * mult + 0.001, "%.3f de %.3f" % [_brasero.calor, Hechizo.HAZ_CALIENTA_S * mult])
		_ok("2 %d ᛁ: y no queda sosteniendo" % glifos.size(), _n("haz_sostenido_empieza") == empieza and lanzador._haz_sost.is_empty())
	# Soltar durante el conjuro (ya salió solo, aún no ha nacido).
	await _banco()
	_preparar("fuego", ["linea_x"])
	var casts2: int = _n("cast")
	var empieza2: int = _n("haz_sostenido_empieza")
	_tecla(KEY_1, true)
	await _fotogramas(func() -> bool: return lanzador.conjurando, 60)
	var en_conjuro: bool = lanzador.conjurando and _n("cast") == casts2
	_tecla(KEY_1, false)
	await _fotogramas(func() -> bool: return _n("cast") > casts2)
	await avanzar(3)
	_ok("3 soltar durante el conjuro: el chorro sale normal, con su ventana, y no sostiene", en_conjuro and _n("cast") == casts2 + 1 and not _sosteniendo() and not lanzador._haz_sost.is_empty() and _n("haz_sostenido_empieza") == empieza2, "conjurando %s" % en_conjuro)
	# La segunda pulsación sigue valiendo.
	_tecla(KEY_1, true)
	await avanzar(2)
	_ok("3 la segunda pulsación sigue sosteniendo", _sosteniendo())
	var antes: float = _brasero.calor
	await avanzar_s(0.6)
	_ok("3 sostenido calienta por los pasos, sin contar doble", _brasero.calor > antes + 0.5 and _brasero.calor <= antes + 0.6 + 0.05, "%.2f → %.2f" % [antes, _brasero.calor])
	_tecla(KEY_1, false)
	await avanzar(2)
	var al_soltar: float = _brasero.calor
	await avanzar_s(0.6)
	_ok("3 tras soltar, el último dibujo no calienta", is_equal_approx(_brasero.calor, al_soltar) and lanzador._haz_sost.is_empty(), "%.2f → %.2f" % [al_soltar, _brasero.calor])


func _cancelar() -> void:
	await _banco()
	_preparar("fuego", ["linea_x"])
	var casts: int = _n("cast")
	_tecla(KEY_1, true)
	await avanzar(4)
	for pulsado in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_RIGHT
		ev.pressed = pulsado
		Input.parse_input_event(ev)
		await avanzar(1)
	await avanzar_s(1.5)
	_ok("4 cancelar con la tecla puesta no dispara después", _n("cast") == casts and not lanzador.modo_lanzar and lanzador._haz_sost.is_empty() and _brasero.calor == 0.0)
	_tecla(KEY_1, false)
	await avanzar_s(0.5)
	_ok("4 ni al soltar", _n("cast") == casts and lanzador._tecla_sujeta == -1)


func _flecha() -> void:
	await _banco()
	_preparar("fuego", ["flecha"])
	var casts: int = _n("cast")
	var cargas: int = _n("sobrecarga_lista")
	_tecla(KEY_1, true)
	await avanzar(33)
	_ok("5 la flecha no sale sola y sobrecarga", lanzador.modo_lanzar and _n("cast") == casts and _n("sobrecarga_lista") == cargas + 1 and bool(lanzador._preparado.get("sobrecarga", false)))
	_tecla(KEY_1, false)
	await _fotogramas(func() -> bool: return _n("cast") > casts)
	_ok("5 y sale al soltar", _n("cast") == casts + 1)
	await avanzar_s(1.5)


func _otros_caminos() -> void:
	# Pulsación guardada (recarga a punto de acabar).
	await _banco()
	_preparar("fuego", ["linea_x"])
	lanzador.cooldown_total[0] = 1.0
	lanzador.cooldown_left[0] = 0.2
	var guardadas: int = _n("pulsacion_guardada")
	_tecla(KEY_1, true)
	await _fotogramas(_sosteniendo, 90)
	_ok("6 por el buffer, mantener también sostiene", _sosteniendo() and _n("pulsacion_guardada") == guardadas + 1)
	# Se pierde el evento de soltar (lo consume otro): la acción deja de estar pulsada.
	Input.action_release("pagina_1")
	await avanzar(3)
	_ok("6 sin evento de soltar, el chorro no se queda pegado", lanzador._haz_sost.is_empty() and lanzador._tecla_sujeta == -1)
	_tecla(KEY_1, false)
	await avanzar_s(1.0)
	# Lanzamiento inteligente.
	var inteligente: bool = lanzador.lanzamiento_inteligente
	lanzador.lanzamiento_inteligente = true
	await _banco()
	_preparar("fuego", ["linea_x"])
	_tecla(KEY_1, true)
	await _fotogramas(_sosteniendo, 90)
	_ok("6 con lanzamiento inteligente, mantener sostiene", _sosteniendo())
	_tecla(KEY_1, false)
	await avanzar(3)
	_ok("6 y soltar corta", lanzador._haz_sost.is_empty())
	lanzador.lanzamiento_inteligente = inteligente
	await avanzar_s(1.0)


func _apagado() -> void:
	await _banco()
	_preparar("fuego", ["linea_x"])
	var casts: int = _n("cast")
	_tecla(KEY_1, true)
	await avanzar(30)
	_ok("7 apagado: mantener 1 s no dispara solo", lanzador.modo_lanzar and _n("cast") == casts and lanzador._tecla_sujeta == -1 and (lanzador._guia == null or lanzador._guia.text.begins_with("Suelta")))
	lanzador._cancelar_modo()
	_tecla(KEY_1, false)
	await avanzar_s(0.5)
	_preparar("fuego", ["linea_x"])
	_tecla(KEY_1, true)
	await avanzar(3)
	_tecla(KEY_1, false)
	await _fotogramas(func() -> bool: return _n("cast") > casts)
	await avanzar_s(1.5)
	_ok("7 apagado: un toque lanza y da 0 de calor", _n("cast") == casts + 1 and _brasero.calor == 0.0, "%.3f" % _brasero.calor)
