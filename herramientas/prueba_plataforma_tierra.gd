extends "res://herramientas/escenario_base.gd"
## godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_plataforma_tierra.gd

func _escenario() -> void:
	await cargar()
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = 0
	Repertoire.aim_with_mouse = true
	var ancla := Vector2i(-1, -1)
	var paso := Vector2i.ZERO
	var lado: int = Terreno3D.lado_del_mapa()
	for z in range(lado):
		for x in range(lado):
			var c := Vector2i(x, z)
			if lanzador.puede_construir_en(c) != "" or Terreno3D.altura_en(c) != 0:
				continue
			for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
				if not Terreno3D.es_agua(c + d) or not Terreno3D.es_agua(c + d * 2):
					continue
				var suelo_continuo := true
				for i in range(1, 4):
					var tramo: Vector2i = c - d * i
					if lanzador._rechazo_anclaje_tierra(tramo) != "" or not is_equal_approx(Terreno3D.y_pies(tramo), Terreno3D.y_pies(c)):
						suelo_continuo = false
						break
				if suelo_continuo:
					ancla = c
					paso = d
					break
			if paso != Vector2i.ZERO:
				break
		if paso != Vector2i.ZERO:
			break
	_ok("cuatro casillas de tierra seguidas de dos de agua", paso != Vector2i.ZERO)
	if paso == Vector2i.ZERO:
		return
	var agua: Vector2i = ancla + paso
	var origen: Vector3 = Terreno3D.centro_de(ancla, Terreno3D.y_pies(ancla))
	var dir := Vector3(paso.x, 0, paso.y)
	colocar_jugador(ancla - paso)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	_ok("el sello solo prepara una página lanzable", lanzador.page_ready(0) and lanzador._preparar_pagina(0))
	var datos: Dictionary = lanzador._preparado.duplicate()
	if datos.is_empty():
		return
	# 7/12/2026 (Pablo): la tierra SOLA ya no levanta el escalón: crea la piedra que levita y te sigue (prueba_piedra_tierra). Aquí solo se comprueba que no deja ninguna plataforma.
	_ok("Tierra sola ya no crea un escalón: crea la piedra que levita", lanzador.lanzar_ahora(datos, origen, dir) and not Terreno3D.plataformas_tierra.has(ancla) and lanzador.piedra_tierra() != null)
	lanzador._avanzar_caducidades(30.0)          # se le acaba el tiempo: cae…
	lanzador._avanzar_caducidades(1.0)           # …y se rompe
	_ok("…y al acabar no queda ninguna piedra", lanzador.piedra_tierra() == null and Terreno3D.plataformas_tierra.is_empty())
	lanzador.cooldown_left[0] = 0.0
	# 7/12/2026: el ESCALÓN pisable es ahora suelo + tierra (sobre suelo firme). Con posición (que esta escena «demo» no deja poner en el libro: se construye el hechizo), sobre el agua se rechaza.
	var h_pos: Hechizo = Hechizo.construir(datos["rune"], {"suelo": 1, "posicion": 1})
	_ok("suelo + tierra + posición sobre el agua se rechaza antes del cobro", GlifoSuelo.rechazo(lanzador, h_pos, Terreno3D.centro_de(agua), dir) == "la tierra no cuaja sobre el agua", GlifoSuelo.rechazo(lanzador, h_pos, Terreno3D.centro_de(agua), dir))
	lanzador.cooldown_left[0] = 0.0
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.place_sigil("suelo")
	_ok("suelo + tierra prepara una página lanzable", lanzador._preparar_pagina(0))
	datos = lanzador._preparado.duplicate()
	if datos.is_empty():
		return
	_ok("Suelo + tierra sobre suelo firme crea un escalón pisable", lanzador.lanzar_ahora(datos, origen, dir) and Terreno3D.plataformas_tierra.has(ancla) and is_equal_approx(Terreno3D.y_pies(ancla) - origen.y, Lanzador3D.ALTO_PLATAFORMA_TIERRA))
	_ok("se puede subir andando desde la orilla", jugador._puede_estar(origen))
	lanzador._avanzar_caducidades(30.0)
	lanzador.cooldown_left[0] = 0.0
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	# Esta escena de partida lleva huecos cerrados. Se usan tres sectores del libro con los glifos ya activos.
	lanzador.add_sigil(Vector2.RIGHT, "linea_x")
	lanzador.add_sigil(Vector2.DOWN, "barrera")
	lanzador.add_sigil(Vector2.LEFT, "permanencia")
	_ok("se prepara el puente con permanencia", lanzador._preparar_pagina(0))
	datos = lanzador._preparado.duplicate()
	if datos.is_empty():
		return
	var h: Hechizo = datos["hechizo"]
	var larga: Hechizo = Hechizo.construir(datos["rune"], {"linea_x": 3, "barrera": 1})
	_ok("varias líneas se detienen antes del agua", lanzador.celdas_plataforma_tierra(larga, origen, dir) == [ancla])
	_ok("la receta reconoce el puente y suma permanencia", h.es_plataforma_tierra() and h.permanencia > 0.0, str(h.glifos))
	_ok("lanza el puente desde la orilla", lanzador.lanzar_ahora(datos, origen, dir))
	_ok("el lanzamiento conserva el agua libre", Terreno3D.plataformas_tierra.has(ancla) and not Terreno3D.plataformas_tierra.has(agua) and Terreno3D.es_agua(agua))
	lanzador._avanzar_caducidades(h.persiste + h.permanencia - 0.1)
	_ok("la permanencia mantiene la plataforma hasta su vencimiento", Terreno3D.plataformas_tierra.has(ancla))
	lanzador._avanzar_caducidades(0.2)
	var suelo_interior: Vector2i = ancla - paso
	colocar_jugador(suelo_interior + Vector2i(-paso.y, paso.x))
	var inicio: Vector3 = Terreno3D.centro_de(suelo_interior, Terreno3D.y_pies(suelo_interior))
	_ok("la plataforma enlaza dos casillas secas contiguas", lanzador.celdas_plataforma_tierra(h, inicio, dir) == [suelo_interior, ancla])
	lanzador.cooldown_left[0] = 0.0
	_ok("se construye el paso continuo en seco", lanzador.lanzar_ahora(datos, inicio, dir) and Terreno3D.plataformas_tierra.has(suelo_interior) and Terreno3D.plataformas_tierra.has(ancla))
	colocar_jugador(suelo_interior)
	_ok("el paso entre ambos tramos se hace andando", jugador._puede_estar(Terreno3D.centro_de(ancla)))
	var vacio := Vector2i(-1, ancla.y)
	jugador.position = Terreno3D.centro_de(vacio, origen.y)
	jugador._t_inv = 0.0
	var vida_antes: float = jugador.vida
	jugador.caer_de_plataforma(vacio, ancla)
	for i in range(60):
		jugador._vertical(1.0 / 30.0, false)
	var regreso: Vector2i = Terreno3D.celda_de(jugador.position)
	_ok("la caída al vacío también devuelve a terreno seguro", jugador.en_suelo and Terreno3D.pisable(regreso, 0, true, 1, false))
	# 18/12/2026 (MS-361): caer a la sima quita un daño pequeño (DANO_SIMA, menos la defensa), no mata.
	var quitado: float = vida_antes - jugador.vida
	_ok("caer a la sima quita un daño pequeño", quitado > 0.0 and quitado <= Jugador3D.DANO_SIMA and not jugador.muerto, "quita %.1f de %.1f" % [quitado, vida_antes])
	lanzador._avanzar_caducidades(h.persiste + h.permanencia + 1.0)
	var primera: Vector2i = ancla - paso * 3
	colocar_jugador(primera + Vector2i(-paso.y, paso.x))
	var comienzo: Vector3 = Terreno3D.centro_de(primera, Terreno3D.y_pies(primera))
	# 7/12/2026: regla del mundo «rayo o muro» (Pablo, 1/12; `Sigils.LINEAS_SIN_MEZCLA`): en el libro no se mezclan ᛁ horizontal y vertical (al escribir la contraria se borran todas).
	# El largo del puente es 1 + nº de ᛁ (`Hechizo.longitud_plataforma_tierra`, cualquier orientación), así que se alarga con más ᛁ HORIZONTALES, como la que ya lleva la página.
	for largo in [3, 4]:
		var sector: Vector2 = Vector2.UP if largo == 3 else Vector2(1, -1).normalized()
		lanzador.add_sigil(sector, "linea_x")
		lanzador.cooldown_left[0] = 0.0
		jugador.tinta.actual = jugador.tinta.maxima
		var preparada: bool = lanzador._preparar_pagina(0)
		_ok("el libro prepara el puente de %d casillas con %d líneas horizontales" % [largo, largo - 1], preparada and (lanzador._preparado["hechizo"] as Hechizo).glifos_linea() == largo - 1)
		if not preparada:
			return
		datos = lanzador._preparado.duplicate()
		h = datos["hechizo"]
		var esperadas: Array[Vector2i] = []
		for i in range(largo):
			esperadas.append(primera + paso * i)
		_ok("la previsión ocupa %d casillas contiguas" % largo, lanzador.celdas_plataforma_tierra(h, comienzo, dir) == esperadas)
		_ok("el lanzamiento levanta el mismo tramo de %d casillas" % largo,
			lanzador.lanzar_ahora(datos, comienzo, dir) and Terreno3D.plataformas_tierra.size() == largo
			and esperadas.all(func(c: Vector2i) -> bool: return Terreno3D.plataformas_tierra.has(c)))
		lanzador._avanzar_caducidades(h.persiste + h.permanencia + 1.0)
	# 24/11 (Pablo): el PRECIPICIO. Las dos casillas del medio del tramo de 4 pasan a ser vacío (letra « »): el puente nace en el suelo del
	# borde (`primera`), se tiende sobre el vacío y llega al suelo del otro lado (`ancla`). Desde el vacío no nace nada.
	var huecos: Array[Vector2i] = [primera + paso, primera + paso * 2]
	var letras_antes: Array = []
	for c in huecos:
		letras_antes.append(Terreno3D.letra_de(c))
		Terreno3D.poner_letra(c, " ")
	_ok("el tramo del medio es precipicio (sin suelo)", Terreno3D.es_vacio(huecos[0]) and Terreno3D.es_vacio(huecos[1]) and not jugador._puede_estar(Terreno3D.centro_de(huecos[0], comienzo.y)))
	_ok("desde el vacío no nace el puente (se crea desde la tierra que existe)",
		lanzador.celdas_plataforma_tierra(h, Terreno3D.centro_de(huecos[0], comienzo.y), dir).is_empty())
	var sobre_vacio: Array[Vector2i] = [primera, huecos[0], huecos[1], ancla]
	_ok("desde el borde, el puente se tiende sobre el precipicio hasta el otro lado", lanzador.celdas_plataforma_tierra(h, comienzo, dir) == sobre_vacio,
		str(lanzador.celdas_plataforma_tierra(h, comienzo, dir)))
	lanzador.cooldown_left[0] = 0.0
	jugador.tinta.actual = jugador.tinta.maxima
	_ok("se lanza y cubre el vacío", lanzador.lanzar_ahora(datos, comienzo, dir) and Terreno3D.plataformas_tierra.has(huecos[0]) and Terreno3D.plataformas_tierra.has(huecos[1]))
	_ok("sobre el precipicio se anda a la altura del borde", jugador._puede_estar(Terreno3D.centro_de(huecos[1], Terreno3D.y_pies(huecos[1])))
		and is_equal_approx(Terreno3D.y_pies(huecos[1]), Terreno3D.y_pies(primera)))
	lanzador._avanzar_caducidades(h.persiste + h.permanencia + 1.0)
	_ok("al caducar, el precipicio vuelve a no tener suelo", not Terreno3D.plataformas_tierra.has(huecos[0]) and Terreno3D.es_vacio(huecos[0]))
	for i in range(huecos.size()):
		Terreno3D.poner_letra(huecos[i], String(letras_antes[i]))
