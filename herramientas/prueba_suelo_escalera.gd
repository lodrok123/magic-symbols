extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · LA ESCALERA (MS-1038, magia/glifo_suelo.gd): tierra + suelo + flecha + altura levanta peldaños de 0,52 que se suben andando. En el nivel PtPosicion (cornisas a +1); el corte con agua, en el Bosque.
##   tools\Godot_v4.7.2-stable_win64.exe --headless --fixed-fps 30 --path . --script res://herramientas/prueba_suelo_escalera.gd

const ESCENA: String = "res://escenas/PruebaPtPosicion.tscn"
const NORTE := Vector3(0, 0, -1)
const ESTE := Vector3(1, 0, 0)
const YO := Vector2i(8, 26)           ## en medio del claro de abajo (cornisa a +1 en la fila 22)
const DOS_ANTES := Vector2i(8, 24)    ## a dos casillas de la cornisa (8,22)
const PEGADA := Vector2i(8, 23)       ## pegada a la cornisa
const LLANO := Vector2i(3, 25)        ## hacia el este hay casillas llanas de sobra
const ALTO: float = Lanzador3D.ALTO_PLATAFORMA_TIERRA


func _h(glifos: Dictionary) -> Hechizo:
	return Hechizo.construir(load("res://nucleo/earth_rune.tres") as RuneData, glifos)


func _escalera(alturas: int, rayas: int = 0) -> Hechizo:
	var g: Dictionary = {"suelo": 1, "flecha": 1}
	if alturas > 0:
		g["altura"] = alturas
	if rayas > 0:
		g["linea_x"] = rayas
	return _h(g)


func _lanzar(h: Hechizo, desde: Vector2i, dir: Vector3) -> int:
	colocar_jugador(desde)
	return lanzador.lanzar_hechizo(h, jugador.position, dir)


func _celdas(plan: Dictionary) -> Array:
	return (plan["pasos"] as Array).map(func(p: Dictionary) -> Vector2i: return p["c"])


func _plan(h: Hechizo, desde: Vector2i, dir: Vector3) -> Dictionary:
	colocar_jugador(desde)
	return GlifoSuelo.plan_tramo(lanzador, h, jugador.position, dir)


## Cotas sobre `base` de las casillas con plataforma, redondeadas: {casilla: alto}.
func _cotas(base: float) -> Dictionary:
	var r: Dictionary = {}
	for c in Terreno3D.plataformas_tierra:
		r[c] = snappedf(float(Terreno3D.plataformas_tierra[c]) - base, 0.01)
	return r


func _piezas() -> Array:
	return lanzador._plataformas_tierra.map(func(e: Dictionary) -> Node: return e["nodo"])


func _nodos_en_el_mundo() -> int:
	return lanzador.mundo.get_children().filter(func(n: Node) -> bool: return String(n.name).contains("PlataformaTierra") or (n is Area3D and n.is_in_group("peso") and (n as Area3D).collision_mask == 0)).size()


func _limpiar() -> void:
	for e in lanzador._plataformas_tierra:
		(e as Dictionary)["resta"] = 0.0
	lanzador._avanzar_caducidades(0.1)
	for s in lanzador.suelos_vivos():
		(s as GlifoSuelo).retirar("prueba")
	await avanzar_s(1.0)


func _escenario() -> void:
	# Aquí se mira la regla ANTIGUA (el tramo llano quieto con la flecha): sin el suelo que avanza, de serie desde el 31/12/2026. Se restaura al acabar.
	var avanza_antes: bool = GlifoSuelo.SUELO_AVANZA
	GlifoSuelo.SUELO_AVANZA = false
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	await cargar(ESCENA)
	if lanzador == null:
		return
	await avanzar(20)
	colocar_jugador(YO)
	await avanzar(5)
	_recetas()
	await _peldanos()
	await _cornisa()
	await _sima()
	await _sin_escalera()
	await _crece_y_caduca()
	await _subir()
	await _caducar_encima()
	await _enemigo_y_peso()
	await _panel()
	await _agua()
	GlifoSuelo.ESCALERA = true
	GlifoSuelo.SUELO_AVANZA = avanza_antes


func _recetas() -> void:
	_ok("E0 peldaños: 0, 1, 2, 3 y tope %d" % GlifoSuelo.ESCALERA_MAX_PELDANOS, GlifoSuelo.peldanos_de(_escalera(0)) == 0 and GlifoSuelo.peldanos_de(_escalera(1)) == 1
		and GlifoSuelo.peldanos_de(_escalera(2)) == 2 and GlifoSuelo.peldanos_de(_escalera(3)) == 3 and GlifoSuelo.peldanos_de(_escalera(6)) == 4)
	_ok("E0 es_escalera solo con tierra + suelo + flecha + altura, y sigue siendo tramo", GlifoSuelo.es_escalera(_escalera(1)) and GlifoSuelo.es_tramo(_escalera(1)) and GlifoSuelo.es_fila(_escalera(1))
		and not GlifoSuelo.es_escalera(_escalera(0)) and not GlifoSuelo.es_escalera(_h({"suelo": 1, "altura": 1})) and not GlifoSuelo.es_escalera(Hechizo.construir(load("res://nucleo/fire_rune.tres"), {"suelo": 1, "flecha": 1, "altura": 1})))
	_ok("E0 largo: peldaños + rayas, tope %d" % GlifoSuelo.ESCALERA_MAX_CAS, GlifoSuelo.largo_tramo(_escalera(1)) == 1 and GlifoSuelo.largo_tramo(_escalera(2, 1)) == 3 and GlifoSuelo.largo_tramo(_escalera(4, 9)) == GlifoSuelo.ESCALERA_MAX_CAS)
	_ok("E0 sin altura el largo no cambia (2, 3 y tope)", GlifoSuelo.largo_tramo(_escalera(0)) == 2 and GlifoSuelo.largo_tramo(_escalera(0, 1)) == 3 and GlifoSuelo.largo_tramo(_escalera(0, 9)) == GlifoSuelo.TRAMO_MAX_CAS)
	var n1: Array[String] = Lanzador3D.notas_de(_escalera(1))
	var n2: Array[String] = Lanzador3D.notas_de(_escalera(2, 1))
	_ok("E0 las notas dicen la escalera y el rellano", n1.has("Escalera: 1 peldaño hacia donde apuntas") and n2.has("Escalera: 2 peldaños hacia donde apuntas + 1 de rellano"), "%s | %s" % [n1, n2])
	_ok("E0 …y las del tramo llano no cambian", Lanzador3D.notas_de(_escalera(0)).has("Tiende suelo: 2 casillas hacia donde apuntas"))


func _peldanos() -> void:
	var base: float = Terreno3D.y_pies(LLANO)
	for alturas in [1, 2, 3, 6]:
		var k: int = mini(alturas, 4)
		var puestas: int = _lanzar(_escalera(alturas), LLANO, ESTE)
		await avanzar_s(1.0)
		var quiere: Dictionary = {}
		for i in range(1, k + 1):
			quiere[LLANO + Vector2i(i, 0)] = snappedf(ALTO * i, 0.01)
		_ok("E1 %d altura(s) en llano: %d peldaño(s) de 0,52 en 0,52 y nada más" % [alturas, k], puestas == k and _cotas(base) == quiere, "%d %s" % [puestas, _cotas(base)])
		var saltos: Array = []
		var antes: float = base
		for i in range(1, k + 1):
			var y: float = Terreno3D.y_pies(LLANO + Vector2i(i, 0))
			saltos.append(snappedf(y - antes, 0.001))
			antes = y
		_ok("E2 %d altura(s): cada paso, pies incluidos, sube ≤ TOLERANCIA_SUELO" % alturas, saltos.all(func(v: float) -> bool: return v > 0.0 and v <= Jugador3D.TOLERANCIA_SUELO), str(saltos))
		_ok("E1 %d altura(s): %d piezas de 0,52 apiladas (ninguna estirada)" % [alturas, k * (k + 1) / 2], lanzador._plataformas_tierra.size() == k * (k + 1) / 2
			and lanzador._plataformas_tierra.all(func(e: Dictionary) -> bool: return is_equal_approx(float(e["alto"]), ALTO)), str(lanzador._plataformas_tierra.size()))
		await _limpiar()
	var p: int = _lanzar(_escalera(2, 1), LLANO, ESTE)
	await avanzar_s(1.0)
	var c: Dictionary = _cotas(base)
	_ok("E4 2 alturas + 1 raya: la tercera casilla (rellano) a la cota de la segunda", p == 3 and c.size() == 3 and c.get(LLANO + Vector2i(3, 0)) == c.get(LLANO + Vector2i(2, 0)) and c.get(LLANO + Vector2i(2, 0)) == 1.04, str(c))
	await _limpiar()


func _cornisa() -> void:
	var cornisa := Vector2i(8, 22)
	var base: float = Terreno3D.y_pies(DOS_ANTES)
	_ok("E3 la cornisa está a +1", Terreno3D.altura_en(cornisa) == 1 and Terreno3D.altura_en(PEGADA) == 0, "%.3f" % (Terreno3D.y_pies(cornisa) - base))
	var n: int = _lanzar(_escalera(1), DOS_ANTES, NORTE)
	await avanzar_s(1.0)
	var alto_cornisa: float = Terreno3D.y_pies(cornisa) - Terreno3D.y_pies(PEGADA)
	_ok("E3 desde dos casillas, 1 altura: un peldaño, y de él a la cornisa ≤ 0,55", n == 1 and _cotas(base) == {PEGADA: 0.52} and alto_cornisa <= Jugador3D.TOLERANCIA_SUELO, "%d %s, falta %.3f" % [n, _cotas(base), alto_cornisa])
	await _limpiar()
	var plan: Dictionary = _plan(_escalera(1), PEGADA, NORTE)
	var motivo: String = GlifoSuelo.rechazo(lanzador, _escalera(1), jugador.position, NORTE)
	_ok("E3 pegada a la cornisa se rechaza con motivo, y no levanta nada", motivo == "hay una pared" and String(plan["motivo"]) == motivo and lanzador.lanzar_hechizo(_escalera(1), jugador.position, NORTE) == 0 and Terreno3D.plataformas_tierra.is_empty(), "«%s»" % motivo)
	var p2: Dictionary = _plan(_escalera(2, 1), DOS_ANTES, NORTE)
	_ok("E3 2 alturas: la cornisa (1,035) ya está a la cota del peldaño 2: no se construye encima y la escalera sigue (la corta el cofre)", _celdas(p2) == [PEGADA] and String(p2["motivo"]) == "", "%s" % [p2["pasos"]])
	var p4: Dictionary = _plan(_escalera(4), YO, NORTE)
	_ok("E3 4 alturas hacia la cornisa: sobre ella se apilan los peldaños 3 y 4", _celdas(p4) == [Vector2i(8, 25), Vector2i(8, 24), Vector2i(8, 23), cornisa] and int((p4["pasos"] as Array)[3]["desde"]) == 3 and int((p4["pasos"] as Array)[3]["hasta"]) == 4, "%s" % [p4["pasos"]])


func _sima() -> void:
	var yo := Vector2i(5, 9)
	var sima := Vector2i(5, 7)
	var base: float = Terreno3D.y_pies(yo)
	_ok("E5 (5,7) es sima", Terreno3D.es_vacio(sima))
	var n: int = _lanzar(_escalera(2), yo, NORTE)
	await avanzar_s(1.0)
	_ok("E5 sobre el vacío los peldaños se apilan desde la cota del borde", n == 2 and _cotas(base) == {Vector2i(5, 8): 0.52, sima: 1.04}, "%d %s" % [n, _cotas(base)])
	await _limpiar()


func _sin_escalera() -> void:
	var base: float = Terreno3D.y_pies(LLANO)
	var h: Hechizo = _escalera(2)
	GlifoSuelo.ESCALERA = false
	_ok("E6 ESCALERA apagada: vuelve el tramo llano de 2 casillas y sus notas", not GlifoSuelo.es_escalera(h) and GlifoSuelo.largo_tramo(h) == 2 and Lanzador3D.notas_de(h).has("Tiende suelo: 2 casillas hacia donde apuntas"))
	var n: int = _lanzar(h, LLANO, ESTE)
	await avanzar_s(1.0)
	_ok("E6 …y al lanzarlo no levanta peldaños (capas a ras)", n == 2 and Terreno3D.plataformas_tierra.is_empty() and lanzador.suelos_vivos().size() == 2, "%d %s %d" % [n, _cotas(base), lanzador.suelos_vivos().size()])
	await _limpiar()
	GlifoSuelo.ESCALERA = true
	n = _lanzar(_h({"suelo": 1, "altura": 2}), LLANO, ESTE)
	await avanzar_s(1.0)
	_ok("E6 sin flecha: el escalón único de siempre", n == 1 and _cotas(base) == {LLANO + Vector2i(1, 0): 0.52}, "%d %s" % [n, _cotas(base)])
	await _limpiar()


func _crece_y_caduca() -> void:
	var h: Hechizo = _escalera(3)
	var dura: float = GlifoSuelo.vida_escalera(h)
	_ok("E7 la escalera dura la vida de la tierra + ESCALERA_VIDA_POR_PELDANO_S por peldaño", is_equal_approx(dura, GlifoSuelo.vida_de(GlifoSuelo.Caso.PLATAFORMA_TIERRA, h) + 3.0 * GlifoSuelo.ESCALERA_VIDA_POR_PELDANO_S), "%.1f s" % dura)
	_lanzar(h, LLANO, ESTE)
	var a0: int = Terreno3D.plataformas_tierra.size()
	await avanzar_s(GlifoSuelo.TRAMO_PASO_S + 0.02)
	var a1: int = Terreno3D.plataformas_tierra.size()
	await avanzar_s(GlifoSuelo.TRAMO_PASO_S + 0.02)
	var a2: int = Terreno3D.plataformas_tierra.size()
	_ok("E7 crece casilla a casilla cada TRAMO_PASO_S (1, 2, 3)", a0 == 1 and a1 == 2 and a2 == 3 and lanzador._tramos.is_empty(), "%d %d %d" % [a0, a1, a2])
	var piezas: Array = _piezas()
	# 27/12: toda la escalera caduca A LA VEZ (las primeras casillas nacen antes y duran ese poco más): de tres cotas a ninguna en un solo paso
	var espera: float = 0.0
	while Terreno3D.plataformas_tierra.size() == 3 and espera < dura + 2.0:
		await process_frame
		espera += 1.0 / 30.0
	await avanzar(2)                              # dos fotogramas de margen: el redondeo del reloj puede separar dos casillas un paso
	_ok("E7 las tres casillas caducan a la vez (en dos fotogramas), a los %.1f s" % dura, Terreno3D.plataformas_tierra.is_empty() and espera > dura - 1.0 and espera < dura + 0.5, "quedan %d tras %.1f s" % [Terreno3D.plataformas_tierra.size(), espera])
	await avanzar_s(0.8)
	_ok("E7 caduca sola a los %.1f s: cotas limpias y sin piezas «PlataformaTierra»" % dura, Terreno3D.plataformas_tierra.is_empty() and lanzador._plataformas_tierra.is_empty()
		and piezas.size() == 6 and piezas.all(func(p: Variant) -> bool: return not is_instance_valid(p)) and _nodos_en_el_mundo() == 0, "piezas %d, nodos %d" % [piezas.size(), _nodos_en_el_mundo()])


## Andando de verdad con la tecla W (cámara A: W = norte), sin salto. Devuelve los segundos hasta llegar a la casilla, o -1.
func _andar_hasta(c: Vector2i, max_s: float) -> float:
	var inicio: float = reloj.t
	_tecla(KEY_W, true)
	while reloj.t - inicio < max_s and celda_jugador().y > c.y:
		await process_frame
	await avanzar_s(0.15)
	_tecla(KEY_W, false)
	await avanzar(4)
	return reloj.t - inicio if celda_jugador() == c else -1.0


func _subir() -> void:
	# control: sin escalera no se llega a la cornisa
	colocar_jugador(DOS_ANTES)
	await avanzar(5)
	var t0: float = await _andar_hasta(Vector2i(8, 22), 6.0)
	_ok("E8 control: sin escalera, andando no se sube a la cornisa", t0 < 0.0 and Terreno3D.altura_en(celda_jugador()) == 0, str(celda_jugador()))
	# 1 altura desde dos casillas, con la duración de serie
	colocar_jugador(DOS_ANTES)
	await avanzar(5)
	var saltos: int = int(jugador.get("saltos"))
	lanzador.lanzar_hechizo(_escalera(1), jugador.position, NORTE)
	await avanzar_s(0.3)
	var t: float = await _andar_hasta(Vector2i(8, 22), 6.0)
	_ok("E8 1 altura desde dos casillas: la jugadora SUBE andando a la cornisa, sin saltar", t >= 0.0 and Terreno3D.altura_en(celda_jugador()) == 1 and int(jugador.get("saltos")) == saltos
		and absf(jugador.position.y - Terreno3D.y_pies(Vector2i(8, 22))) < 0.05, "en %s a y %.2f, %.1f s" % [celda_jugador(), jugador.position.y, t])
	await _limpiar()
	# 4 peldaños seguidos hasta 2,08 (sobre la cornisa), con la duración de serie
	colocar_jugador(YO)
	await avanzar(5)
	var base: float = jugador.position.y
	saltos = int(jugador.get("saltos"))
	lanzador.lanzar_hechizo(_escalera(4), jugador.position, NORTE)
	await avanzar_s(0.55)
	t = await _andar_hasta(Vector2i(8, 22), 7.5)
	_ok("E9 4 peldaños: sube andando los cuatro hasta 2,08, sin saltar y antes de que caduquen", t >= 0.0 and absf(jugador.position.y - base - ALTO * 4.0) < 0.05 and int(jugador.get("saltos")) == saltos,
		"en %s a %.2f sobre la salida, %.1f s de %.1f" % [celda_jugador(), jugador.position.y - base, t, GlifoSuelo.vida_escalera(_escalera(4))])
	await _limpiar()


func _caducar_encima() -> void:
	# subida en un peldaño 3 sobre llano (1,56) hasta que caduca: se MIDE, no es contrato
	_lanzar(_escalera(3), LLANO, ESTE)
	await avanzar_s(0.8)
	colocar_jugador(LLANO + Vector2i(3, 0))
	await avanzar(5)
	var vida: float = float(jugador.get("vida"))
	var y: float = jugador.position.y
	await avanzar_s(GlifoSuelo.vida_escalera(_escalera(3)) + 1.0)
	_aviso("E10 al caducar con la jugadora en el peldaño 3 (llano)", "cae %.2f u y pierde %.1f de vida" % [y - jugador.position.y, vida - float(jugador.get("vida"))])
	await _limpiar()


func _enemigo_y_peso() -> void:
	_lanzar(_escalera(3), LLANO, ESTE)
	await avanzar_s(0.8)
	for i in [1, 3]:
		var c: Vector2i = LLANO + Vector2i(i, 0)
		_aviso("E11 peso en placa sobre el peldaño %d" % i, "Peso.en_casilla = %d (una pieza por cada 0,52 apilado)" % preload("res://nucleo/peso_3d.gd").en_casilla(self, c))
	var p: Vector3 = Terreno3D.centro_de(LLANO + Vector2i(0, 1), Terreno3D.y_pies(LLANO + Vector2i(0, 1)))
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], p)
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.quieto = true
	g.position = p
	g.casa = p
	g.health = 100000.0
	g.vida_max = 100000.0
	await avanzar(3)
	g.position = Terreno3D.centro_de(LLANO + Vector2i(3, 0), Terreno3D.y_pies(LLANO))
	await avanzar_s(0.6)
	_aviso("E11 un goblin quieto puesto a ras de suelo en la casilla del peldaño 3", "queda a %.2f u sobre el suelo (no se prueba que ande ni que suba por la escalera)" % (g.position.y - Terreno3D.y_pies(LLANO)))
	g.queue_free()
	modelo.queue_free()
	await _limpiar()


func _pulsar(k: Key) -> void:
	_tecla(k, true)
	_tecla(k, false)
	await avanzar(3)


func _panel() -> void:
	for i in 4:
		await _pulsar(KEY_X)
	var sigils: Array = lanzador.fichas_combate.map(func(f: Dictionary) -> Array: return f["components"][0]["sigils"])
	_ok("E12 la X llega a la tanda «escalera»", sigils == [["suelo", "flecha", "altura"], ["suelo", "flecha", "altura", "altura"], ["suelo", "flecha", "altura", "altura", "linea_x"]], str(sigils))
	colocar_jugador(YO)
	await avanzar(10)
	var llegan: Array = []
	for i in 3:
		lanzador.cooldown_left[i] = 0.0
		lanzador.tinta.rellenar_barra()
		if not lanzador._preparar_pagina(i, true):
			llegan.append(null)
			continue
		var h: Hechizo = lanzador._preparado["hechizo"]
		llegan.append([int(h.glifos.get("altura", 0)), h.suelo, h.glifos_linea()])
		lanzador._preparado = {}
	_ok("E12 las tres páginas llegan al lanzador con su altura y con Suelo", llegan == [[1, true, 0], [2, true, 0], [2, true, 1]], "%s (kit_de_demo %s)" % [llegan, Repertoire.kit_de_demo])
	# por el camino de jugar: pulsar la página, la previsión pinta las casillas, soltar levanta la escalera y no abre la losa que te lleva
	lanzador.cooldown_left[1] = 0.0
	lanzador.tinta.rellenar_barra()
	lanzador.pulsar_pagina(1)
	await avanzar(4)
	var pintadas: int = lanzador._prev_casillas.filter(func(m: MeshInstance3D) -> bool: return m.visible).size()
	_ok("E12 la previsión pinta las 2 casillas de la escalera", lanzador.modo_lanzar and pintadas == 2, "%d pintadas" % pintadas)
	lanzador.soltar_pagina(1)
	await avanzar_s(1.0)
	_ok("E12 al soltar sale la escalera y no hay ventana de losa que te lleva", Terreno3D.plataformas_tierra.size() == 2 and lanzador._losa_ventana.is_empty(), "%s" % [_cotas(Terreno3D.y_pies(YO))])
	await _limpiar()
	await _pulsar(KEY_5)
	var apagada: bool = not GlifoSuelo.ESCALERA
	await _pulsar(KEY_5)
	_ok("E13 la tecla 5 apaga y enciende la escalera", apagada and GlifoSuelo.ESCALERA)


func _agua() -> void:
	maqueta.queue_free()
	await avanzar(10)
	Terreno3D.agua_sim = null
	await cargar(RUTA_BOSQUE)
	if lanzador == null:
		return
	for y in range(1, 79):
		for x in range(1, 79):
			var agua := Vector2i(x, y)
			var orilla: Vector2i = agua + Vector2i(0, 1)
			var yo: Vector2i = agua + Vector2i(0, 2)
			if not Terreno3D.en_mapa(yo) or not Terreno3D.es_agua(agua):
				continue
			var firme: bool = true
			for c in [orilla, yo]:
				firme = firme and not Terreno3D.es_agua(c) and not Terreno3D.es_vacio(c) and not Terreno3D.es_hueco_cauce(c) and not Terreno3D.bloqueada(c)
			if not firme or not is_equal_approx(Terreno3D.y_pies(orilla), Terreno3D.y_pies(yo)):
				continue
			var plan: Dictionary = _plan(_escalera(2), yo, NORTE)
			_ok("E14 agua: la escalera se corta en la orilla", _celdas(plan) == [orilla], "%s desde %s" % [_celdas(plan), yo])
			var p1: Dictionary = _plan(_escalera(2), orilla, NORTE)
			_ok("E14 agua pegada: se rechaza con motivo", String(p1["motivo"]) == "la escalera no se levanta sobre el agua", "«%s»" % p1["motivo"])
			_aviso("E15 lava", "ni PtPosicion ni esta mirada del Bosque tienen lava: el corte sobre lava no se ha comprobado")
			return
	_aviso("E14 el Bosque no tiene una orilla recta donde medir el corte con agua")
	_aviso("E15 lava", "sin casilla de lava: no comprobado")
