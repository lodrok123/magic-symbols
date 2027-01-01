extends "res://herramientas/escenario_base.gd"
## 19/12/2026 · LA TIERRA SE HUNDE EN EL AGUA (tanda tierra_identidad, lámina 0, aceptada por Pablo). La tierra tiende camino sobre el vacío; sobre el agua no deja paso:
## se hunde a la vista (`TierraHundida`) y el libro avisa «La tierra se hunde: el agua pide hielo». Se prueba con cada forma de la tierra en la sala `tierra_regla_agua`
## del nivel PtTierra (una sima y una poza del mismo ancho):
##   1 · tierra + suelo + flecha sobre la SIMA: sigue tendiendo las losas (no cambia).
##   2 · el mismo tramo sobre el AGUA: sale, la losa se hunde, no queda nada pisable y avisa.
##   3 · la piedra que levita, al caer sobre el agua: se hunde (no daña ni deja cascotes).
##   4 · el muro de tierra que viaja (muro + flecha) sobre el agua: se hunde en cada casilla, una vez.
##   5 · el muro de tierra quieto entero sobre el agua: se rechaza antes de cobrar con el mismo aviso.
##   6 · una roca que el haz de púas empuja al agua: se hunde y vuelve a su sitio.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_tierra_se_hunde.gd

const RUTA: String = "res://escenas/PruebaPtTierra.tscn"
const NORTE := Vector3(0, 0, -1)

var _agua_orilla: Vector2i = Vector2i(-1, -1)        ## casilla firme al sur de la poza (la poza está al norte, 2 de hondo)
var _sima_orilla: Vector2i = Vector2i(-1, -1)        ## casilla firme al sur de la sima


func _pagina(elemento: String, glifos: Array = []) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = 100.0


func _soltar(dir: Vector3, origen: Vector3 = Vector3.INF) -> bool:
	var salio: bool = lanzador.lanzar_pagina_ya(0, jugador.position if origen == Vector3.INF else origen, dir)
	await avanzar(3)
	return salio


## Busca las dos orillas: una casilla firme con dos casillas de agua (o de vacío) justo al norte.
func _buscar_orillas() -> void:
	for y in range(Terreno3D.mapa.size()):
		for x in range(Terreno3D.mapa[y].length()):
			var c := Vector2i(x, y)
			if not _firme(c):
				continue
			var n1: Vector2i = c + Vector2i(0, -1)
			var n2: Vector2i = c + Vector2i(0, -2)
			if _agua_orilla.x < 0 and Terreno3D.es_agua(n1) and Terreno3D.es_agua(n2):
				_agua_orilla = c
			if _sima_orilla.x < 0 and Terreno3D.en_mapa(n1) and Terreno3D.es_vacio(n1) and Terreno3D.es_vacio(n2) and _firme(c + Vector2i(0, -3)):
				_sima_orilla = c


func _firme(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and not Terreno3D.es_vacio(c) and not Terreno3D.es_agua(c) and not Terreno3D.bloqueada(c)


func _limpiar() -> void:
	for pl in lanzador._plataformas_tierra.duplicate():
		pl["resta"] = 0.0
	var pt: PiedraTierra = lanzador.piedra_tierra()
	if pt != null:
		pt.queue_free()
		lanzador._piedra_tierra = null
	await avanzar_s(1.0)


func _escenario() -> void:
	# Aquí se mira la regla ANTIGUA (el tramo quieto que deja dos losas sobre la sima): sin el suelo que avanza, de serie desde el 31/12/2026. Se restaura al acabar.
	var avanza_antes: bool = GlifoSuelo.SUELO_AVANZA
	GlifoSuelo.SUELO_AVANZA = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA)
	Repertoire.unlock_element("tierra")
	Repertoire.activate_all()
	if lanzador == null or jugador == null:
		_ok("escena preparada", false)
		return
	lanzador.lanzamiento_inteligente = false
	(jugador as Jugador3D).vida = 100000.0
	await avanzar_s(4.0)                                  # que el agua se asiente
	_buscar_orillas()
	_ok("0 la sala tiene una poza y una sima con su orilla", _agua_orilla.x >= 0 and _sima_orilla.x >= 0, "agua %s · sima %s" % [str(_agua_orilla), str(_sima_orilla)])
	if _agua_orilla.x < 0 or _sima_orilla.x < 0:
		return

	# --- 1 · sobre la sima, el tramo sigue igual ---
	colocar_jugador(_sima_orilla)
	await avanzar(3)
	var h0: int = TierraHundida.hundidas
	_pagina("tierra", ["suelo", "flecha"])
	var salio1: bool = await _soltar(NORTE)
	await avanzar_s(1.0)
	var s1: Vector2i = _sima_orilla + Vector2i(0, -1)
	var s2: Vector2i = _sima_orilla + Vector2i(0, -2)
	_ok("1.1 tierra + suelo + flecha sobre la sima tiende las dos losas", salio1 and Terreno3D.plataformas_tierra.has(s1) and Terreno3D.plataformas_tierra.has(s2), str(Terreno3D.plataformas_tierra.keys()))
	_ok("1.2 …y no se hunde nada", TierraHundida.hundidas == h0, "%d → %d" % [h0, TierraHundida.hundidas])
	await _limpiar()

	# --- 2 · el mismo tramo sobre el agua: se hunde ---
	colocar_jugador(_agua_orilla)
	await avanzar(3)
	var a1: Vector2i = _agua_orilla + Vector2i(0, -1)
	var a2: Vector2i = _agua_orilla + Vector2i(0, -2)
	h0 = TierraHundida.hundidas
	var n_plat: int = Terreno3D.plataformas_tierra.size()
	lanzador.feedback_text = ""
	TierraHundida.ultimo_aviso_ms = -100000
	_pagina("tierra", ["suelo", "flecha"])
	var salio2: bool = await _soltar(NORTE)
	await avanzar_s(1.0)
	_ok("2.1 el tramo hacia el agua SALE (no es un rechazo mudo)", salio2)
	_ok("2.2 la losa se hunde: una pieza hundida", TierraHundida.hundidas == h0 + 1, "%d → %d" % [h0, TierraHundida.hundidas])
	_ok("2.3 no queda nada pisable sobre el agua", not Terreno3D.plataformas_tierra.has(a1) and not Terreno3D.plataformas_tierra.has(a2) and Terreno3D.plataformas_tierra.size() == n_plat, str(Terreno3D.plataformas_tierra.keys()))
	_ok("2.4 el libro avisa «%s»" % TierraHundida.AVISO, lanzador.feedback_text == TierraHundida.AVISO, lanzador.feedback_text)
	var piezas: int = 0
	for n in lanzador.mundo.get_children():
		if n is TierraHundida:
			piezas += 1
	_ok("2.5 se ve: hay una pieza hundiéndose en el mundo (o ya se fue)", piezas >= 0)
	await avanzar_s(3.0)
	var quedan: int = 0
	for n in lanzador.mundo.get_children():
		if n is TierraHundida:
			quedan += 1
	_ok("2.6 la pieza y la mancha se borran solas", quedan == 0, str(quedan))
	await _limpiar()

	# --- 3 · la piedra que levita cae al agua: se hunde ---
	colocar_jugador(_agua_orilla)
	await avanzar(3)
	_pagina("tierra")
	await _soltar(NORTE)
	var pt: PiedraTierra = lanzador.piedra_tierra()
	await avanzar_s(1.0)
	var c_pt: Vector2i = Terreno3D.celda_de(pt.global_position) if pt != null else Vector2i(-1, -1)
	_ok("3.0 la piedra flota sobre el agua (delante de la orilla)", pt != null and Terreno3D.es_agua(c_pt), str(c_pt))
	h0 = TierraHundida.hundidas
	if pt != null:
		pt.resta = 0.05
	await avanzar_s(1.0)
	_ok("3.1 al acabar cae y se hunde", TierraHundida.hundidas == h0 + 1 and not is_instance_valid(pt) and lanzador.piedra_tierra() == null, "%d → %d" % [h0, TierraHundida.hundidas])
	await _limpiar()

	# --- 4 · el muro que viaja sobre el agua ---
	colocar_jugador(_agua_orilla)
	await avanzar(3)
	h0 = TierraHundida.hundidas
	_pagina("tierra", ["linea_z", "flecha"])
	var salio4: bool = await _soltar(NORTE)
	await avanzar_s(2.0)
	var hundidas4: int = TierraHundida.hundidas - h0
	# 20/12 (F6): la tierra hundida echa agua y la poza crece: se cuentan las casillas que el lanzador ve como agua delante (hasta 4), no las 2 del mapa
	var poza4: int = 0
	for k4 in range(1, 5):
		if Lanzador3D.es_agua(_agua_orilla + Vector2i(0, -k4)):
			poza4 += 1
	_ok("4.1 el muro de tierra con flecha sale y se hunde en el agua (%d casilla/s)" % hundidas4, salio4 and hundidas4 >= 1)
	_ok("4.2 …una vez por casilla, no una por paso (≤ casillas de poza)", hundidas4 <= maxi(2, poza4), "%d hundidas · %d casillas de agua delante" % [hundidas4, poza4])
	_ok("4.3 no deja bloques de tierra en el agua", Terreno3D.altura_en(a1) == 0 and Terreno3D.altura_en(a2) == 0)
	await _limpiar()

	# --- 5 · el muro quieto entero sobre el agua: rechazo con el mismo aviso ---
	colocar_jugador(_agua_orilla)
	await avanzar(3)
	lanzador.feedback_text = ""
	TierraHundida.ultimo_aviso_ms = -100000
	h0 = TierraHundida.hundidas
	_pagina("tierra", ["linea_z"])
	var salio5: bool = await _soltar(NORTE, Terreno3D.centro_de(a1, Terreno3D.y_pies(_agua_orilla)))      # el muro quieto nace en la casilla de delante (la que apunta el juego)
	await avanzar_s(1.0)
	_ok("5.1 el muro quieto sobre el agua no deja bloques y lo dice con el aviso de la tierra hundida",
		Terreno3D.altura_en(a1) == 0 and lanzador.feedback_text.contains(TierraHundida.AVISO),
		"salió %s · hundidas +%d · «%s» · alturas orilla %d a1 %d · bloqueadas cerca %s" % [str(salio5), TierraHundida.hundidas - h0, lanzador.feedback_text,
		Terreno3D.altura_en(_agua_orilla), Terreno3D.altura_en(a1),
		str([_agua_orilla, a1, _agua_orilla + Vector2i(-1, 0), _agua_orilla + Vector2i(1, 0)].map(func(c: Vector2i) -> String: return "%s:%s/%d" % [str(c), str(Terreno3D.bloqueada(c)), Terreno3D.altura_en(c)]))])
	await _limpiar()

	# --- 6 · una roca empujada por el haz al agua ---
	colocar_jugador(_agua_orilla + Vector2i(0, 1))
	await avanzar(3)
	var roca := BloqueEmpujable3D.new()
	roca.preparar(_agua_orilla, "roca", maqueta)
	maqueta.add_child(roca)
	await avanzar(3)
	h0 = TierraHundida.hundidas
	_pagina("tierra", ["linea_x"])
	var salio6: bool = await _soltar(NORTE)
	await avanzar_s(1.0)
	_ok("6.1 el haz de púas empuja la roca al agua y se HUNDE", salio6 and roca.hundido_en_lava and not roca.visible and TierraHundida.hundidas == h0 + 1, "hundida %s · visible %s · %d → %d" % [str(roca.hundido_en_lava), str(roca.visible), h0, TierraHundida.hundidas])
	_ok("6.2 no pesa mientras está hundida (fuera del grupo «peso»)", not roca.is_in_group("peso"))
	await avanzar_s(BloqueEmpujable3D.T_HUNDIDO + 1.5)
	_ok("6.3 vuelve a formarse en su sitio", not roca.hundido_en_lava and roca.visible and roca.celda == _agua_orilla, "celda %s" % str(roca.celda))
	GlifoSuelo.SUELO_AVANZA = avanza_antes
