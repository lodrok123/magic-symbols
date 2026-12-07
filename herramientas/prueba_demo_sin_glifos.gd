extends "res://herramientas/escenario_base.gd"
## Contrato de páginas SIN glifos: tierra se prepara (desde el 7/12/2026, su piedra que levita; antes, su losa) y, desde el 7/12/2026 (Pablo, D02), fuego y agua también: son el TOQUE BÁSICO (antes el libro los rechazaba).
## Ejecutar con --headless --fixed-fps 30 --script res://herramientas/prueba_demo_sin_glifos.gd
## No usar escenario_base.lanzar: altera la gravedad para pruebas de puzles.

var salidas: Array = []

func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	await cargar("res://escenas/PruebaPtNuevos1.tscn")
	if lanzador == null or jugador == null:
		_ok("escena preparada", false)
		return
	Repertoire.unlock_element("tierra")
	lanzador.lanzamiento_inteligente = false
	lanzador.fichas_combate.clear()
	lanzador.lanzado.connect(func(el: String, forma: String, n: int) -> void: salidas.append([el, forma, n]))
	for elemento in ["fuego", "agua", "tierra"]:
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element(elemento)
		lanzador.cooldown_left[0] = 0.0
		var tinta_antes: float = lanzador.tinta.actual
		var tiempo_antes: float = Engine.time_scale
		var n_antes: int = salidas.size()
		lanzador.cast_page(0)
		_ok(elemento + ": preparar no dispara", salidas.size() == n_antes)
		_ok(elemento + ": preparar no cobra tinta", is_equal_approx(lanzador.tinta.actual, tinta_antes))
		# 7/12/2026 (Pablo, D02): fuego y agua sin glifos YA NO se rechazan: son el toque básico (prueba_toque_basico.gd mira qué hacen). Los tres sellos solos entran en apuntado.
		_ok(elemento + ": solo sello entra en apuntado (fuego y agua son un toque básico)", lanzador.modo_lanzar and not lanzador.feedback_text.contains("glifo"), lanzador.feedback_text)
		lanzador._cancelar_modo()
		_ok(elemento + ": tiempo restaurado", is_equal_approx(Engine.time_scale, tiempo_antes))
		lanzador.soltar_pagina(0)
		lanzador.soltar_pagina(0)
		await avanzar(12)
		_ok(elemento + ": soltar dos veces tras rechazo/cancelacion no dispara", salidas.size() == n_antes)
		_ok(elemento + ": no activa recarga", lanzador.cooldown_left[0] <= 0.0)
		# Ruta rápida: las repeticiones de pulsación no deben producir salidas.
		lanzador.pulsar_pagina(0)
		lanzador.pulsar_pagina(0)
		_ok(elemento + ": mantener/repetir no dispara", salidas.size() == n_antes)
		lanzador._cancelar_modo()
		lanzador.soltar_pagina(0)
		await avanzar(12)
		_ok(elemento + ": cancelar rapido no deja lanzamiento diferido", salidas.size() == n_antes and not lanzador.modo_lanzar)
		_ok(elemento + ": cancelar rapido restaura tiempo", is_equal_approx(Engine.time_scale, tiempo_antes))
	# Tierra positiva: origen en suelo despejado; hechizo original, sin alterar gravedad.
	# La posición de arranque de este mapa no es (6,8): buscar suelo válido
	# cerca de ella, pasando por el rechazo real (alcance, pared, ocupación).
	lanzador.cast_page(0)
	var datos: Dictionary = lanzador._preparado.duplicate()
	lanzador._cancelar_modo()
	var origen: Vector3 = jugador.position
	var encontrado: bool = false
	var celda: Vector2i = Terreno3D.celda_de(jugador.position)
	for y in range(-3, 4):
		for x in range(-3, 4):
			var candidata: Vector3 = Terreno3D.centro_de(celda + Vector2i(x, y), 0.0)
			if lanzador.rechazo_de_construccion(datos, candidata, Vector3.RIGHT) == "":
				origen = candidata
				encontrado = true
				break
		if encontrado:
			break
	_ok("tierra: hay destino libre dentro del alcance", encontrado, str(origen))
	if not encontrado:
		return
	var tinta_antes: float = lanzador.tinta.actual
	var fuera: Vector3 = jugador.position + Vector3.RIGHT * Terreno3D.casilla * 100.0
	# 7/12/2026 (Pablo): la tierra sola es la PIEDRA que levita junto a la jugadora, no algo que se construya en el punto apuntado: ya no hay alcance que la rechace
	# (el escalón, que sí tenía alcance y casilla, es ahora suelo + tierra: prueba_glifo_suelo / prueba_plataforma_tierra).
	_ok("tierra: la piedra no depende del punto apuntado (lejos NO se rechaza)", lanzador.rechazo_de_construccion(datos, fuera, Vector3.RIGHT) == "", lanzador.rechazo_de_construccion(datos, fuera, Vector3.RIGHT))
	_ok("tierra: preguntar el rechazo no cobra ni dispara", is_equal_approx(lanzador.tinta.actual, tinta_antes) and salidas.is_empty() and lanzador.cooldown_left[0] <= 0.0)
	var n_antes: int = salidas.size()
	var salio: bool = lanzador.lanzar_pagina_ya(0, origen, Vector3.RIGHT)
	_ok("tierra: lanzamiento sin glifos aceptado", salio)
	_ok("tierra: cobra tinta al confirmar", lanzador.tinta.actual < tinta_antes)
	_ok("tierra: exactamente una salida y manifestacion positiva", salidas.size() == n_antes + 1 and int(salidas.back()[2]) > 0)
	lanzador.soltar_pagina(0)
	lanzador.soltar_pagina(0)
	await avanzar(60)
	_ok("tierra: soltar de nuevo no duplica el hechizo", salidas.size() == n_antes + 1)
