extends "res://herramientas/escenario_base.gd"
## REGLA DEL MUNDO «RAYO O MURO» (1/12/2026, Pablo: «puedes poner 2 líneas pero no línea + muro»; «rechazo sutil en el propio libro borrando los dos»). Sin ventana:
##   godot --headless --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/prueba_rayo_o_muro.gd
## En `PruebaPtNuevos1` (kit real de demo, con ᛁ) comprueba en el libro (`Grimorio.add_sigil`, el camino de todos los trazos):
##   1 · repetir la MISMA orientación de ᛁ se admite (2 horizontales, 2 verticales);
##   2 · la orientación CONTRARIA borra todas las ᛁ de la página, no entra, deja el resto de glifos y su deshacer, avisa y emite `lineas_anuladas`;
##   3 · con la página llena manda el rechazo de siempre y no se borra nada;
##   4 · `equipar_glifo_nuevo` no escribe una ᛁ donde borraría las del jugador;
##   5 · con `Sigils.LINEAS_SIN_MEZCLA = false` se mezclan como antes;
##   6 · el rayo mide 2 · 4 · 6 m con 1 · 2 · 3 ᛁ (tope 6).

var _anulaciones: Array = []


func _cuenta(glifo: String) -> int:
	var n: int = 0
	for c in lanzador.current_components:
		for s in (c["sigils"] as Array):
			if String(s) == glifo:
				n += 1
	return n


func _verticales_en_paginas() -> int:
	var n: int = 0
	for p in lanzador.pages:
		for c in (p["components"] as Array):
			n += (c["sigils"] as Array).count("linea_z")
	return n


func _pagina_limpia() -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	(lanzador.undo_history as Array).clear()
	_anulaciones.clear()


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	await cargar("res://escenas/PruebaPtNuevos1.tscn")
	if lanzador == null:
		_ok("escena preparada", false)
		return
	_ok("0 el kit de la escena tiene la línea", Repertoire.sigil_active("linea"))
	_ok("0 la regla está encendida de serie", Sigils.LINEAS_SIN_MEZCLA)
	var limite_antes: int = Repertoire.max_sigils_per_page
	Repertoire.max_sigils_per_page = 6
	lanzador.lineas_anuladas.connect(func(sectores: Array, nuevo: String, _s: Vector2) -> void: _anulaciones.append([sectores.size(), nuevo]))

	# 1 · Misma orientación: se suma.
	_pagina_limpia()
	lanzador.place_sigil("linea_x")
	lanzador.place_sigil("linea_x")
	_ok("1 dos ᛁ horizontales caben", _cuenta("linea_x") == 2 and lanzador.sigils_used() == 2, str(lanzador.current_components))
	_pagina_limpia()
	lanzador.place_sigil("linea_z")
	lanzador.place_sigil("linea_z")
	lanzador.place_sigil("linea_z")
	_ok("1 tres ᛁ verticales caben", _cuenta("linea_z") == 3 and _anulaciones.is_empty())

	# 2 · Orientación contraria: se borran todas las ᛁ; lo demás se queda.
	_pagina_limpia()
	lanzador.place_sigil("linea_x")
	lanzador.place_sigil("flecha")
	lanzador.place_sigil("linea_x")
	lanzador.place_sigil("linea_z")
	_ok("2 la vertical borra las dos horizontales", _cuenta("linea_x") == 0, str(lanzador.current_components))
	_ok("2 y ella misma no entra", _cuenta("linea_z") == 0)
	_ok("2 la flecha sigue en su hueco", _cuenta("flecha") == 1 and lanzador.sigils_used() == 1)
	_ok("2 avisa en el libro", lanzador.feedback_text.contains("anulan"), lanzador.feedback_text)
	_ok("2 emite `lineas_anuladas` con los 2 huecos vaciados y la ᛁ nueva", _anulaciones.size() == 1 and _anulaciones[0] == [2, "linea_z"], str(_anulaciones))
	_ok("2 el deshacer solo guarda la flecha", (lanzador.undo_history as Array).size() == 1)
	lanzador.undo_last()
	_ok("2 deshacer quita la flecha y deja la página vacía", lanzador.sigils_used() == 0)
	_pagina_limpia()
	lanzador.place_sigil("linea_z")
	lanzador.place_sigil("linea_x")
	_ok("2 y al revés: la horizontal borra la vertical", lanzador.sigils_used() == 0 and _anulaciones.size() == 1)
	lanzador.place_sigil("linea_x")
	_ok("2 tras borrarse, la página admite la ᛁ nueva", _cuenta("linea_x") == 1)

	# 3 · Página llena: manda el rechazo de siempre.
	_pagina_limpia()
	Repertoire.max_sigils_per_page = 2
	lanzador.place_sigil("linea_x")
	lanzador.place_sigil("flecha")
	lanzador.place_sigil("linea_z")
	_ok("3 con la página llena no se borra nada", _cuenta("linea_x") == 1 and _cuenta("flecha") == 1 and _anulaciones.is_empty(), lanzador.feedback_text)
	Repertoire.max_sigils_per_page = 6

	# 4 · Un glifo recién conseguido no se escribe donde borraría las líneas del jugador.
	for k in range(lanzador.pages.size()):
		lanzador.select_page(k)
		lanzador.clear_sequence()
		lanzador.place_element("fuego")
		lanzador.place_sigil("linea_z")
	lanzador.select_page(0)
	_anulaciones.clear()
	var antes: int = _verticales_en_paginas()
	var donde: int = lanzador.equipar_glifo_nuevo("linea")
	var despues: int = _verticales_en_paginas()
	_ok("4 equipar una ᛁ no borra los muros escritos", donde == -1 and antes > 0 and despues == antes and _anulaciones.is_empty(), "página %d, verticales %d → %d" % [donde, antes, despues])

	# 5 · Interruptor apagado: se mezclan como antes.
	Sigils.LINEAS_SIN_MEZCLA = false
	_pagina_limpia()
	lanzador.place_sigil("linea_x")
	lanzador.place_sigil("linea_z")
	_ok("5 sin la regla, horizontal y vertical conviven", _cuenta("linea_x") == 1 and _cuenta("linea_z") == 1 and _anulaciones.is_empty())
	Sigils.LINEAS_SIN_MEZCLA = true

	# 6 · Alcance del rayo.
	var alcances: Array = []
	for n in range(1, 5):
		alcances.append(Hechizo.construir(Grimorio.FIRE_RUNE, {"linea_x": n}).alcance_haz)
	_ok("6 el rayo mide 2 · 4 · 6 · 6 m con 1..4 ᛁ", alcances == [2.0, 4.0, 6.0, 6.0], str(alcances))

	lanzador.select_page(0)
	lanzador.clear_sequence()
	Repertoire.max_sigils_per_page = limite_antes
