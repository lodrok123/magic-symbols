extends "res://herramientas/escenario_base.gd"
## REGLA DEL MUNDO «RAYO O MURO» (1/12/2026, Pablo: «puedes poner 2 líneas pero no línea + muro»; «rechazo sutil en el propio libro borrando los dos»). Sin ventana:
##   godot --headless --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/prueba_rayo_o_muro.gd
## En `PruebaPtNuevos1` (kit real de demo, con ᛁ) comprueba en el libro (`Grimorio.add_sigil`, el camino de todos los trazos):
##   1 · repetir la MISMA orientación de ᛁ se admite (2 horizontales, 2 verticales);
##   2 · la orientación CONTRARIA borra todas las ᛁ de la página, no entra, deja el resto de glifos y su deshacer, avisa y emite `lineas_anuladas`;
##   3 · con la página llena manda el rechazo de siempre y no se borra nada;
##   4 · `equipar_glifo_nuevo` no escribe una ᛁ donde borraría las del jugador;
##   5 · con `Sigils.LINEAS_SIN_MEZCLA = false` se mezclan como antes;
##   6 · el rayo mide 2 · 4 · 6 m con 1 · 2 · 3 ᛁ (tope 6);
##   7 · (10/12/2026, ᛁ partida en Haz y Muro) el libro DICE por qué borra: «Haz o Muro: no caben los dos en una página»;
##   8 · con solo el Haz, trazar la vertical se rechaza con «Aún no conoces el Muro» (y al revés), sin escribir nada;
##   9 · el alias antiguo `linea` desbloquea (y bloquea) los DOS glifos y nunca se guarda como tal.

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
	_ok("0 el kit de la escena tiene el haz y el muro (10/12: ᛁ partida en dos glifos)", Repertoire.sigil_active("haz") and Repertoire.sigil_active("muro"))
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
	_ok("2 avisa en el libro con el motivo: «%s»" % Sigils.AVISO_LINEAS_SIN_MEZCLA, lanzador.feedback_text == "Haz o Muro: no caben los dos en una página" and lanzador.feedback_text == Sigils.AVISO_LINEAS_SIN_MEZCLA, lanzador.feedback_text)
	_ok("2 el aviso dura lo bastante para leerlo y el contador de anulaciones sube", Time.get_ticks_msec() < lanzador.feedback_until and lanzador.anulaciones_lineas >= 1)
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
	var donde: int = lanzador.equipar_glifo_nuevo("haz")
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
	# 22/12/2026: la prueba pedía 2 · 4 · 6 · 6, pero desde el 18/12 (2b1bfcfa4, DECISIONES_VIGENTES «el haz, cerca») el Haz llega a 4 casillas fijas con cualquier número de ᛁ.
	_ok("6 el rayo mide 4 m con 1..4 ᛁ (alcance fijo desde el 18/12)", alcances == [4.0, 4.0, 4.0, 4.0], str(alcances))

	# 7 · El mensaje sale por el mismo aviso del libro que los demás rechazos (`feedback_text`, que dibuja el Spellbook y recoge el libro rojo).
	_pagina_limpia()
	lanzador.feedback_text = ""
	lanzador.place_sigil("linea_x")
	lanzador.place_sigil("linea_z")
	_ok("7 al mezclar, `feedback_text` dice «Haz o Muro: no caben los dos en una página»", lanzador.feedback_text == "Haz o Muro: no caben los dos en una página", lanzador.feedback_text)

	# 8 · Un glifo que no se tiene: rechazo con mensaje.
	Repertoire.lock_sigil("muro")
	_pagina_limpia()
	lanzador.feedback_text = ""
	lanzador.place_sigil("linea_z")
	_ok("8 con solo el Haz, la vertical se rechaza con «Aún no conoces el Muro»", lanzador.feedback_text == "Aún no conoces el Muro" and lanzador.sigils_used() == 0, lanzador.feedback_text)
	lanzador.place_sigil("linea_x")
	_ok("8 y el Haz sí entra", _cuenta("linea_x") == 1 and lanzador.sigils_used() == 1)
	Repertoire.unlock_sigil("muro")
	Repertoire.lock_sigil("haz")
	_pagina_limpia()
	lanzador.feedback_text = ""
	lanzador.place_sigil("linea_x")
	_ok("8 con solo el Muro, la horizontal se rechaza con «Aún no conoces el Haz»", lanzador.feedback_text == "Aún no conoces el Haz" and lanzador.sigils_used() == 0, lanzador.feedback_text)
	Repertoire.unlock_sigil("haz")

	# 9 · El alias `linea` (partidas viejas, flags `global.glifo.linea`, mapas con `glifo=linea`).
	Repertoire.lock_sigil("linea")
	_ok("9 bloquear `linea` quita los dos", not Repertoire.sigil_active("haz") and not Repertoire.sigil_active("muro") and not Repertoire.sigil_active("linea"))
	_ok("9 desbloquear `linea` da el haz Y el muro", Repertoire.unlock_sigil("linea") and Repertoire.sigil_active("haz") and Repertoire.sigil_active("muro") and Repertoire.sigil_active("linea"))
	_ok("9 y no se guarda como tal (el repertorio solo tiene haz y muro)", not Repertoire.active_sigils().has("linea") and Repertoire.active_sigils().has("haz") and Repertoire.active_sigils().has("muro"))
	_ok("9 con los dos, el reconocedor sigue entendiendo el gesto `linea`", Repertoire.active_sigils_gestos().has("linea"))
	Repertoire.lock_sigil("linea")
	_ok("9 `conseguir_sigil(\"linea\")` da los dos y los deja por escribir en el libro", Repertoire.conseguir_sigil("linea") and Repertoire.tomar_por_escribir().size() >= 2)
	Repertoire.desde_dic({"glifos": ["flecha", "linea"]})
	_ok("9 una partida vieja con `linea` en sus glifos carga el haz y el muro", Repertoire.sigil_active("haz") and Repertoire.sigil_active("muro"))
	Repertoire.unlock_sigil("linea")

	# 10 · (22/12/2026, Pablo: «una sola forma por hechizo») la regla lee la tabla de categorías (`Sigils.CATEGORIAS`): dos glifos de FORMA distintos no coexisten, repetir el mismo sí.
	#      Haz y muro chocan en cualquier nivel; crecer y altura (fuera de la demo, y los laboratorios los mezclan con haz y muro) solo en un nivel de la ruta.
	var ruta_antes: bool = Repertoire.engarce_suma
	Repertoire.engarce_suma = false
	_ok("10 fuera de la ruta, haz y muro chocan", Sigils.formas_chocan("linea_x", "linea_z") and Sigils.formas_chocan("haz", "muro"))
	_ok("10 fuera de la ruta, crecer y altura siguen mezclándose con haz y muro (laboratorios)", not Sigils.formas_chocan("linea_x", "pulso") and not Sigils.formas_chocan("levitacion", "linea_z"))
	Repertoire.engarce_suma = true
	_ok("10 en la ruta, dos formas distintas chocan (haz/crecer, muro/altura, también por el alias levitación, crecer/altura)",
		Sigils.formas_chocan("linea_x", "pulso") and Sigils.formas_chocan("linea_z", "altura") and Sigils.formas_chocan("levitacion", "linea_x") and Sigils.formas_chocan("pulso", "altura"))
	_ok("10 repetir la misma forma no choca, y lo que no es de Forma nunca choca",
		not Sigils.formas_chocan("linea_x", "linea_x") and not Sigils.formas_chocan("pulso", "pulso") and not Sigils.formas_chocan("linea_x", "flecha") and not Sigils.formas_chocan("raido", "suelo") and not Sigils.formas_chocan("barrera", "linea_z"))
	var max_antes: int = Repertoire.max_glifos
	var tenia_crecer: bool = Repertoire.sigil_active("pulso")
	Repertoire.max_glifos = 0
	Repertoire.unlock_sigil("pulso")
	_pagina_limpia()
	lanzador.place_sigil("linea_x")
	lanzador.place_sigil("pulso")
	_ok("10 en el libro de un nivel de la ruta, escribir crecer con un haz borra el haz y crecer no entra", Repertoire.sigil_active("pulso") and _cuenta("linea_x") == 0 and _cuenta("pulso") == 0 and _anulaciones.size() == 1 and lanzador.feedback_text == Sigils.AVISO_LINEAS_SIN_MEZCLA,
		"%s · anulaciones %d · «%s»" % [str(lanzador.current_components), _anulaciones.size(), lanzador.feedback_text])
	_pagina_limpia()
	lanzador.place_sigil("pulso")
	lanzador.place_sigil("pulso")
	_ok("10 y repetir crecer sí entra", _cuenta("pulso") == 2 and _anulaciones.is_empty())
	Repertoire.engarce_suma = false
	_pagina_limpia()
	lanzador.place_sigil("linea_x")
	lanzador.place_sigil("pulso")
	_ok("10 fuera de la ruta, haz y crecer conviven en el libro como antes", _cuenta("linea_x") == 1 and _cuenta("pulso") == 1 and _anulaciones.is_empty())
	Repertoire.engarce_suma = ruta_antes
	if not tenia_crecer:
		Repertoire.lock_sigil("pulso")
	Repertoire.max_glifos = max_antes

	# 11 · (22/12/2026) ni con el libro sin tope de huecos pasa un hechizo de 6 glifos.
	Repertoire.max_sigils_per_page = 0
	_pagina_limpia()
	for _k in range(Hechizo.MAX_GLIFOS + 2):
		lanzador.place_sigil("flecha")
	_ok("11 sin tope de huecos, la página se queda en %d glifos (Hechizo.MAX_GLIFOS)" % Hechizo.MAX_GLIFOS, lanzador.sigils_used() == Hechizo.MAX_GLIFOS, str(lanzador.sigils_used()))
	# …ni al cargar una partida o una página hecha a mano con ocho.
	var paginas_antes: Array = Repertoire.paginas.duplicate(true)
	Repertoire.paginas = [{"elemento": "fuego", "glifos": ["flecha", "flecha", "flecha", "flecha", "flecha", "flecha", "flecha", "flecha"]}]
	lanzador.cargar_paginas()
	lanzador.select_page(0)
	_ok("11 y una página guardada con ocho glifos se carga con %d" % Hechizo.MAX_GLIFOS, lanzador.sigils_used() == Hechizo.MAX_GLIFOS, str(lanzador.sigils_used()))
	Repertoire.paginas = paginas_antes
	lanzador.cargar_paginas()
	Repertoire.max_sigils_per_page = 6

	lanzador.select_page(0)
	lanzador.clear_sequence()
	Repertoire.max_sigils_per_page = limite_antes
