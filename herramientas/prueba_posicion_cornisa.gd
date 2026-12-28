extends "res://herramientas/escenario_base.gd"
## 27/12/2026 (MS-1044) · CORNISAS CON POSICIÓN (`Lanzador3D.POSICION_SOBRE_CORNISA`): con Posición el muro de agua, el muro de tierra y el bloque de tierra se ponen encima de una cornisa,
## y al muro de agua (que no levanta terreno) Posición deja de aplicarle las reglas del bloque; al de tierra, sí (sigue sin ponerse sobre ti ni sobre un enemigo). En el nivel PtPosicion (cornisa a +1 en la fila 22).
##   tools\Godot_v4.7.2-stable_win64.exe --headless --fixed-fps 30 --path . --script res://herramientas/prueba_posicion_cornisa.gd

const ESCENA: String = "res://escenas/PruebaPtPosicion.tscn"
const NORTE := Vector3(0, 0, -1)
const ESTE := Vector3(1, 0, 0)
const YO := Vector2i(8, 24)          ## a dos casillas de la cornisa
const C := Vector2i(8, 22)           ## la casilla de cornisa apuntada
const LLANO := Vector2i(3, 25)       ## hacia el este hay casillas llanas de sobra
const DESTINO_LLANO := Vector2i(5, 25)
const PAGINA_TIERRA: int = 1         ## tierra + suelo + posición (el hechizo se cambia por el del caso)
const PAGINA_AGUA: int = 2           ## agua + posición (ídem)


func _punto(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


## Los `datos` de una página del nivel (como los prepara el juego) con el hechizo cambiado por el de `glifos`.
func _datos(pagina: int, glifos: Dictionary) -> Dictionary:
	lanzador.cooldown_left[pagina] = 0.0
	lanzador.tinta.rellenar_barra()
	if not lanzador._preparar_pagina(pagina, true):
		return {}
	var d: Dictionary = lanzador._preparado.duplicate()
	lanzador._preparado = {}
	d["hechizo"] = Hechizo.construir(d["rune"], glifos, 1.0, false)
	return d


func _rechazo(d: Dictionary, c: Vector2i, dir: Vector3, interruptor: bool) -> String:
	Lanzador3D.POSICION_SOBRE_CORNISA = interruptor
	var r: String = lanzador.rechazo_de_construccion(d, _punto(c), dir)
	Lanzador3D.POSICION_SOBRE_CORNISA = true
	return r


func _lanzar(d: Dictionary, c: Vector2i, dir: Vector3) -> bool:
	lanzador.cooldown_left[int(d["indice"])] = 0.0
	lanzador.tinta.rellenar_barra()
	return lanzador.lanzar_ahora(d, _punto(c), dir)


func _bloque(c: Vector2i) -> Dictionary:
	for b in lanzador._bloques:
		if (b["celda"] as Vector2i) == c:
			return b
	return {}


func _solidez_de(c: Vector2i, elemento: String) -> Lanzador3D.SolidezV2:
	for s in lanzador._solideces_v2:
		if is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and s.elemento == elemento and s.celdas.has(c):
			return s
	return null


func _limpiar() -> void:
	await avanzar_s(1.0)                       # que acabe de salir todo lo lanzado antes de recogerlo
	for b in lanzador._bloques.duplicate():
		lanzador._deshacer_bloque(b)
	for s in lanzador._solideces_v2.duplicate():
		if is_instance_valid(s):
			(s as Node).queue_free()
	await avanzar_s(1.0)


func _foto() -> Array:
	return [Terreno3D.alturas.duplicate(), Terreno3D.permanentes.duplicate(), Terreno3D.alturas_temporales.duplicate()]


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	await cargar(ESCENA)
	if lanzador == null:
		return
	await avanzar(20)
	Lanzador3D.POSICION_SOBRE_CORNISA = true
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
		_aviso("0 enemigo del nivel", "en %s (quieto)" % str(Terreno3D.celda_de((n as Node3D).position)))
	colocar_jugador(YO)
	await avanzar(5)
	var inicio: Array = _foto()
	if not _p1():
		return
	await _p2()
	await _p3()
	_p4()
	await _p5()
	await _p6()
	await _p7()
	await _limpiar()
	Lanzador3D.POSICION_SOBRE_CORNISA = true
	_ok("P8 interruptor restaurado y terreno como estaba (alturas, permanentes, temporales)", Lanzador3D.POSICION_SOBRE_CORNISA and _foto() == inicio and lanzador._bloques.is_empty(), "%s / %s" % [_foto(), inicio])


func _p1() -> bool:
	var motivo: String = lanzador.puede_construir_en(C, 1, false, true)
	var bien: bool = Terreno3D.permanentes.has(C) and Terreno3D.altura_en(C) == 1 and Terreno3D.altura_en(YO) == 0 and motivo == ""
	_ok("P1 %s es cornisa a +1 y libre; la jugadora en %s a 0" % [C, YO], bien, "permanente %d, altura %d, «%s»" % [int(Terreno3D.permanentes.get(C, 0)), Terreno3D.altura_en(C), motivo])
	return bien


func _p2() -> void:
	colocar_jugador(YO)
	var d: Dictionary = _datos(PAGINA_AGUA, {"linea_z": 1, "posicion": 1})
	_ok("P2 agua + línea vertical + posición se prepara", not d.is_empty())
	if d.is_empty():
		return
	var h: Hechizo = d["hechizo"]
	_ok("P2 es un muro de agua (con solidez, quieto)", h.elemento == "agua" and h.solidez > 0.0 and not h.viaja, "solidez %.2f, niveles %d" % [h.solidez, h.niveles])
	var apagado: String = _rechazo(d, C, NORTE, false)
	_ok("P2 apagado: «hay una cornisa»", apagado == "hay una cornisa", "«%s»" % apagado)
	var encendido: String = _rechazo(d, C, NORTE, true)
	_ok("P2 encendido: sin rechazo", encendido == "", "«%s»" % encendido)
	var antes: int = Terreno3D.altura_en(C)
	var salio: bool = _lanzar(d, C, NORTE)
	await avanzar_s(0.6)
	var s: Lanzador3D.SolidezV2 = _solidez_de(C, "agua")
	_ok("P2 al lanzarlo queda el muro en C (SolidezV2 de agua)", salio and s != null, "celdas %s, niveles %d" % [str(s.celdas.keys()) if s != null else "-", s.niveles if s != null else 0])
	_ok("P2 la altura de C no cambia", Terreno3D.altura_en(C) == antes, "%d" % Terreno3D.altura_en(C))
	await avanzar_s(2.0)
	if s != null and is_instance_valid(s):
		for c in s.celdas:
			_aviso("P2 agua en la simulación, casilla %s del muro" % str(c), "profundidad %.3f, mojada %s, altura %d" % [Terreno3D.agua_sim.profundidad_casilla(c), str(Terreno3D.agua_sim.casilla_mojada(c)), Terreno3D.altura_en(c)])
	else:
		_aviso("P2 agua en C", "el muro ya no está; profundidad %.3f, mojada %s" % [Terreno3D.agua_sim.profundidad_casilla(C), str(Terreno3D.agua_sim.casilla_mojada(C))])
	await _limpiar()


func _p3() -> void:
	colocar_jugador(YO)
	var d: Dictionary = _datos(PAGINA_TIERRA, {"posicion": 1})
	var h: Hechizo = d.get("hechizo") as Hechizo
	_ok("P3 tierra + posición es un bloque (ni piedra, ni plataforma, ni muro)", h != null and h.elemento == "tierra" and h.solido_quieto and not h.es_piedra_tierra() and not h.es_plataforma_tierra() and h.solidez <= 0.0)
	if h == null:
		return
	var apagado: String = _rechazo(d, C, NORTE, false)
	_ok("P3 apagado: «hay una cornisa»", apagado == "hay una cornisa", "«%s»" % apagado)
	var encendido: String = _rechazo(d, C, NORTE, true)
	_ok("P3 encendido: sin rechazo", encendido == "", "«%s»" % encendido)
	var perm: int = int(Terreno3D.permanentes.get(C, 0))
	var y_antes: float = Terreno3D.y_pies(C)
	var salio: bool = _lanzar(d, C, NORTE)
	await avanzar_s(0.8)
	_ok("P3 altura_en(C) == permanente + 1", salio and Terreno3D.altura_en(C) == perm + 1, "%d" % Terreno3D.altura_en(C))
	_ok("P3 alturas_temporales[C] == 1", int(Terreno3D.alturas_temporales.get(C, 0)) == 1, str(Terreno3D.alturas_temporales.get(C, 0)))
	var b: Dictionary = _bloque(C)
	var nodo: Node3D = null
	if not b.is_empty() and not (b["nodos"] as Array).is_empty():
		nodo = (b["nodos"] as Array)[0]
	var quiere: float = Terreno3D.alto_suelo + Terreno3D.ALTO_NIVEL * (float(perm) + 0.5)
	_ok("P3 el nodo BloqueTierra queda sobre la cornisa", nodo != null and String(nodo.name).begins_with("BloqueTierra") and absf(nodo.position.y - quiere) < 0.01, "y %.3f, esperado %.3f" % [nodo.position.y if nodo != null else -999.0, quiere])
	_ok("P3 y_pies(C) sube un nivel", absf(Terreno3D.y_pies(C) - y_antes - Terreno3D.ALTO_NIVEL) < 0.001, "%.3f → %.3f" % [y_antes, Terreno3D.y_pies(C)])
	# caducidad por el camino de siempre: se avanza el reloj de las caducidades lo que le queda al bloque
	var queda: float = float(b.get("resta", 0.0))
	print("  P3 caducidad: _avanzar_caducidades(%.2f s), lo que le quedaba al bloque" % (queda + 0.05))
	lanzador._avanzar_caducidades(queda + 0.05)
	await avanzar_s(0.5)
	_ok("P3 al caducar: altura_en(C) vuelve a la permanente, sin temporal, permanentes igual",
		Terreno3D.altura_en(C) == perm and not Terreno3D.alturas_temporales.has(C) and int(Terreno3D.permanentes.get(C, 0)) == perm and _bloque(C).is_empty(),
		"altura %d, permanente %d" % [Terreno3D.altura_en(C), int(Terreno3D.permanentes.get(C, 0))])
	await _limpiar()


func _p4() -> void:
	colocar_jugador(YO)
	var d: Dictionary = _datos(PAGINA_TIERRA, {"retardo": 1})
	var h: Hechizo = d.get("hechizo") as Hechizo
	_ok("P4 tierra + retardo es un bloque sin posición", h != null and h.solido_quieto and not h.glifos.has("posicion") and not h.es_piedra_tierra() and h.solidez <= 0.0)
	var r: String = _rechazo(d, C, NORTE, true)
	_ok("P4 sin Posición sigue rechazado con «hay una cornisa»", r == "hay una cornisa", "«%s»" % r)


func _p5() -> void:
	colocar_jugador(YO)
	var d: Dictionary = _datos(PAGINA_TIERRA, {"linea_z": 1, "posicion": 1})
	var h: Hechizo = d.get("hechizo") as Hechizo
	_ok("P5 tierra + línea vertical + posición es un muro", h != null and h.solidez > 0.0 and not h.viaja and not h.es_plataforma_tierra(), "niveles %d" % (h.niveles if h != null else 0))
	if h == null:
		return
	var apagado: String = _rechazo(d, C, NORTE, false)
	_ok("P5 apagado: «hay una cornisa»", apagado == "hay una cornisa", "«%s»" % apagado)
	var encendido: String = _rechazo(d, C, NORTE, true)
	_ok("P5 encendido: sin rechazo", encendido == "", "«%s»" % encendido)
	var perm: int = int(Terreno3D.permanentes.get(C, 0))
	var salio: bool = _lanzar(d, C, NORTE)
	await avanzar_s(0.8)
	var b: Dictionary = _bloque(C)
	var niveles: int = int(b.get("niveles", 0))
	_ok("P5 altura_en(C) == permanente + los niveles del muro (%d)" % niveles, salio and niveles == h.niveles and Terreno3D.altura_en(C) == perm + niveles, "altura %d" % Terreno3D.altura_en(C))
	_ok("P5 alturas_temporales[C] == niveles del muro", niveles > 0 and int(Terreno3D.alturas_temporales.get(C, 0)) == niveles, str(Terreno3D.alturas_temporales.get(C, 0)))
	print("  P5 casillas del muro: %s" % str(lanzador._bloques.map(func(e: Dictionary) -> String: return "%s base %d niveles %d" % [e["celda"], int(e.get("base", 0)), int(e["niveles"])])))
	await _limpiar()
	_ok("P5 recogido: C vuelve a la permanente", Terreno3D.altura_en(C) == perm and not Terreno3D.alturas_temporales.has(C), "%d" % Terreno3D.altura_en(C))


func _p6() -> void:
	for interruptor in [false, true]:
		colocar_jugador(LLANO)
		await avanzar(5)
		var nombre: String = "encendido" if interruptor else "apagado"
		var d: Dictionary = _datos(PAGINA_TIERRA, {"posicion": 1})
		Lanzador3D.POSICION_SOBRE_CORNISA = interruptor      # apagado o encendido durante todo el lanzamiento
		var salio: bool = _lanzar(d, DESTINO_LLANO, ESTE)
		await avanzar_s(0.8)
		_ok("P6 en llano, interruptor %s: altura 1 y temporal 1" % nombre, salio and Terreno3D.altura_en(DESTINO_LLANO) == 1 and int(Terreno3D.alturas_temporales.get(DESTINO_LLANO, 0)) == 1,
			"altura %d, temporal %d" % [Terreno3D.altura_en(DESTINO_LLANO), int(Terreno3D.alturas_temporales.get(DESTINO_LLANO, 0))])
		Lanzador3D.POSICION_SOBRE_CORNISA = true
		await _limpiar()


func _p7() -> void:
	colocar_jugador(LLANO)
	await avanzar(5)
	var p: Vector3 = _punto(DESTINO_LLANO)
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], p)
	if modelo == null:
		_aviso("P7", "no se pudo poner un enemigo: no comprobado")
		return
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.quieto = true
	g.position = p
	g.casa = p
	g.health = 100000.0
	g.vida_max = 100000.0
	await avanzar(3)
	_ok("P7 el enemigo está en la casilla apuntada", lanzador.celda_de(g.position) == DESTINO_LLANO, str(lanzador.celda_de(g.position)))
	var sin: Dictionary = _datos(PAGINA_TIERRA, {"linea_z": 1})
	var con: Dictionary = _datos(PAGINA_TIERRA, {"linea_z": 1, "posicion": 1})
	for interruptor in [false, true]:
		var a: String = _rechazo(sin, DESTINO_LLANO, ESTE, interruptor)
		var b: String = _rechazo(con, DESTINO_LLANO, ESTE, interruptor)
		# El muro de TIERRA levanta terreno: con Posición sigue sin poder ponerse encima de un enemigo, encendido o apagado (solo cambia la cornisa).
		_ok("P7 %s: muro de tierra sobre un enemigo: sin Posición «», con Posición «hay un enemigo»" % ("encendido" if interruptor else "apagado"), a == "" and b == "hay un enemigo", "sin «%s», con «%s»" % [a, b])
	# El muro de AGUA no levanta terreno: encendido, Posición ya no le aplica las reglas del bloque (sin Posición nunca se las aplicó).
	var agua_sin: Dictionary = _datos(PAGINA_AGUA, {"linea_z": 1})
	var agua_con: Dictionary = _datos(PAGINA_AGUA, {"linea_z": 1, "posicion": 1})
	var ag_a: String = _rechazo(agua_sin, DESTINO_LLANO, ESTE, true)
	var ag_ap: String = _rechazo(agua_con, DESTINO_LLANO, ESTE, false)
	var ag_en: String = _rechazo(agua_con, DESTINO_LLANO, ESTE, true)
	_ok("P7 muro de agua sobre un enemigo: apagado «hay un enemigo», encendido «» como sin Posición", ag_a == "" and ag_ap == "hay un enemigo" and ag_en == "", "sin «%s», con apagado «%s», con encendido «%s»" % [ag_a, ag_ap, ag_en])
	g.queue_free()
	modelo.queue_free()
	await avanzar(10)
