extends "res://herramientas/prueba_quimica_entorno.gd"
## QUÍMICA DEL AGUA y segunda tanda (22/12/2026, docs/QUIMICA_ENTORNO_2026-12-21.md), sobre la escena real y su simulación de agua, sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_quimica_agua.gd
## 1 el agua que inunda apaga y moja, y la del río no · 2 quien arde se apaga al entrar en el agua · 3 apagar levanta vapor que tapa · 4 la llama seca lo que tiene al lado ·
## 5 la resina flota, se empuja, prende la orilla y se hunde con tierra · 6 agua y tierra apagan ramas, resina y caja · 7 el agua se lleva el gas · 8 y enfría la cera ·
## 9 la lava enciende barriles y piezas · 10 el bejín estalla · 11 apagada, lo de antes. Cada caso lleva su control.

const AGUA_Q = preload("res://mundo/quimica_agua_3d.gd")
const CERA = preload("res://objetos/sello_cera_3d.gd")


func _escenario() -> void:
	await cargar()
	await _empapa()
	await _inunda()
	await _escurrir()
	await _vapor()
	await _seca()
	await _flota()
	await _escurrir()
	await _apagar_piezas()
	await _gas_lavado()
	await _cera()
	await _lava()
	await _bejin()
	await _todo_apagado()


## Casillas de suelo normal, libres y con las ocho de alrededor libres, separadas entre sí.
func _llanos(cuantos: int) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	var lado: int = Terreno3D.lado_del_mapa()
	for y in range(2, lado - 2):
		for x in range(2, lado - 2):
			var c := Vector2i(x, y)
			var vale: bool = r.all(func(q: Vector2i) -> bool: return maxi(absi(q.x - x), absi(q.y - y)) >= 5)
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q := c + Vector2i(dx, dy)
					vale = vale and not Terreno3D.bloqueada(q) and Terreno3D.altura_en(q) == 0 and not Terreno3D.letra_de(q) in ["~", "b", " ", "#", "c", "v"]
			if vale:
				r.append(c)
				if r.size() >= cuantos:
					return r
	return r


func _en(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


## Mantiene agua de verdad sobre `c` (la simulación la derrama: se repone cada fotograma).
func _inundar_celda(c: Vector2i, segundos: float) -> void:
	var t0: float = reloj.t
	while reloj.t - t0 < segundos:
		if Terreno3D.agua_sim.profundidad_casilla(c) < 0.3:
			Terreno3D.agua_sim.anadir(_en(c), 0.6, 0.8)
		await avanzar(1)


## Quita el agua que los casos anteriores dejaron en el suelo (la simulación la conserva: un llano no desagua) y lo que quedó húmedo.
func _escurrir() -> void:
	for vez in 12:
		for y in Terreno3D.lado_del_mapa():
			for x in Terreno3D.lado_del_mapa():
				var c := Vector2i(x, y)
				if not Terreno3D.letra_de(c) in ["~", "b"] and Terreno3D.agua_sim.profundidad_casilla(c) > 0.0:
					Terreno3D.agua_sim.quitar(_en(c), 50.0, Terreno3D.casilla * 0.75)
		await avanzar(2)
	for c in Terreno3D.estados.celdas(EstadosSuelo3D.MOJADA):
		Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, false)


func _orilla() -> Array:
	var lado: int = Terreno3D.lado_del_mapa()
	for y in range(3, lado - 3):
		for x in range(3, lado - 3):
			var c := Vector2i(x, y)
			if Terreno3D.letra_de(c) == "~" and Terreno3D.es_agua(c):
				for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
					var q: Vector2i = c + d
					if not Terreno3D.bloqueada(q) and not Terreno3D.es_agua(q) and Terreno3D.letra_de(q) != "b" and Terreno3D.altura_en(q) == 0:
						return [c, q]
	return []


func _caja(p: Vector3) -> Rompible3D:
	var o: Rompible3D = Rompible3D.new()
	o.preparar(Vector2i(-50, -50), "caja", "", 0, false, "")
	maqueta.add_child(o)
	o.global_position = p
	return o


func _inunda() -> void:
	var ll: Array[Vector2i] = _llanos(5)
	_ok("1 hay simulación y suelo donde probar", Terreno3D.agua_sim != null and ll.size() == 5, str(ll))
	if ll.size() < 5:
		return
	var br: Reactivo3D = _pieza("brasero", _en(ll[0]))
	br.encender_llama()
	var seto: Reactivo3D = _pieza("seto", _en(ll[1]))
	var ba: Barril3D = _barril(_en(ll[2]))
	var lejos: Reactivo3D = _pieza("brasero", _en(ll[3]))
	lejos.encender_llama()
	await avanzar(2)
	_inundar_celda(ll[0], 3.0)
	_inundar_celda(ll[1], 3.0)
	await _inundar_celda(ll[2], 3.0)
	_ok("1 la inundación apaga el brasero", not br.is_lit)
	_ok("1 y moja el seto y el barril", seto.esta_mojado() and ba.mojado_s > 0.0)
	_ok("1 el brasero que no toca sigue encendido", lejos.is_lit)
	# el que bloquea su casilla: el agua no entra, se queda pegada
	var c: Vector2i = ll[4]
	Terreno3D.bloquear_celda(c)
	var pared: Reactivo3D = _pieza("brasero", _en(c))
	pared.encender_llama()
	await _inundar_celda(c + Vector2i(1, 0), 3.0)
	_ok("1 también el que bloquea su casilla, si el agua lo rodea", not pared.is_lit)
	Terreno3D.liberar_celda(c)
	# la orilla del río no es una inundación
	var o: Array = _orilla()
	_ok("1 hay orilla", o.size() == 2)
	if o.size() == 2:
		_ok("1 el río no cuenta como inundación", not AGUA_Q.agua_encima(o[0]))
		Terreno3D.bloquear_celda(o[1])
		var or_: Reactivo3D = _pieza("brasero", _en(o[1]))
		or_.encender_llama()
		await avanzar_s(1.5)
		_ok("1 y el brasero de la orilla sigue encendido", or_.is_lit)
		or_.queue_free()
		Terreno3D.liberar_celda(o[1])
	for n in [br, seto, ba, lejos, pared]:
		n.queue_free()
	await avanzar(2)


func _empapa() -> void:
	var o: Array = _orilla()
	if o.is_empty():
		return
	var j: Jugador3D = jugador as Jugador3D
	var antes: Vector3 = j.position
	j.position = _en(_llanos(2)[1])            # la entrada del nivel está en la orilla húmeda
	j.pj.position = j.position
	await avanzar(3)
	j.aplicar_estado("fuego", 6.0)
	await avanzar_s(0.5)
	_ok("2 CONTROL: en seco la jugadora sigue ardiendo", j.esta_quemada())
	j.position = _en(o[0])
	j.pj.position = j.position
	await avanzar_s(0.6)
	_ok("2 al entrar en el río se apaga", not j.esta_quemada())
	j.position = antes
	j.pj.position = antes
	var g: Combate3D = _goblin(_en(_llanos(1)[0]))
	g.prender_por_contacto(6.0)
	await avanzar_s(0.5)
	_ok("2 CONTROL: en seco el goblin arde", g.esta_ardiendo())
	await _inundar_celda(Terreno3D.celda_de(g.global_position), 0.8)
	_ok("2 el agua del suelo lo apaga y lo deja mojado", not g.esta_ardiendo() and g.mojado > 0.0 and not g.puede_prender())
	await avanzar_s(0.2)
	g.queue_free()
	await avanzar(2)


func _vapor() -> void:
	var c: Vector2i = _llanos(6)[5]
	var br: Reactivo3D = _pieza("brasero", _en(c))
	br.encender_llama()
	await avanzar(2)
	var a: Vector3 = _en(c + Vector2i(-3, 0)) + Vector3.UP
	var b: Vector3 = _en(c + Vector2i(3, 0)) + Vector3.UP
	_ok("3 CONTROL: antes no hay nada que tape", not CoberturaVapor.oculta(a, b))
	br.on_spell_hit(_r("water"))
	await avanzar(2)
	_ok("3 el brasero apagado con agua levanta vapor en su casilla y las de al lado", Terreno3D.estados.tiene(c, EstadosSuelo3D.VAPOR) and Terreno3D.estados.tiene(c + Vector2i(1, 0), EstadosSuelo3D.VAPOR))
	_ok("3 y corta la vista de lado a lado", CoberturaVapor.oculta(a, b))
	await avanzar_s(EstadosSuelo3D.VAPOR_S + 0.3)
	_ok("3 se va solo", not CoberturaVapor.oculta(a, b))
	br.queue_free()
	await avanzar(2)


func _seca() -> void:
	var ll: Array[Vector2i] = _llanos(4)
	var br: Reactivo3D = _pieza("brasero", _en(ll[2]))
	br.encender_llama()
	var cerca: Reactivo3D = _pieza("seto", _en(ll[2] + Vector2i(1, 0)))
	var lejos: Reactivo3D = _pieza("seto", _en(ll[3]))
	await avanzar(2)
	cerca.on_spell_hit(_r("water"))
	lejos.on_spell_hit(_r("water"))
	for c in [ll[2] + Vector2i(0, 1), ll[3] + Vector2i(0, 1)]:
		Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, true)
	await avanzar_s(Reactivo3D.T_MOJADO / (1.0 + AGUA_Q.SECA_COSA_X) + 1.0)
	_ok("4 junto al brasero el seto se ha secado y el suelo casi; lejos siguen mojados", not cerca.esta_mojado() and lejos.esta_mojado())
	await avanzar_s(1.5)
	_ok("4 el suelo junto a la llama se seca antes", not Terreno3D.estados.tiene(ll[2] + Vector2i(0, 1), EstadosSuelo3D.MOJADA) and Terreno3D.estados.tiene(ll[3] + Vector2i(0, 1), EstadosSuelo3D.MOJADA))
	for n in [br, cerca, lejos]:
		n.queue_free()
	await avanzar(2)


func _manchas() -> Array:
	return get_nodes_in_group("mancha_resina").filter(func(m: Node) -> bool: return is_instance_valid(m) and not bool(m.get("_fin")))


func _flota() -> void:
	var o: Array = _orilla()
	if o.is_empty():
		return
	var agua: Vector3 = _en(o[0])
	var seco: Vector3 = _en(_llanos(1)[0])
	JarronCargado.romper_en(self, "resina", seco, jugador, "lanzado")
	_ok("5 CONTROL: en tierra la resina hace lo de siempre", _manchas().is_empty())
	var seto: Reactivo3D = _pieza("seto", _en(o[1]))
	var br: Reactivo3D = _pieza("brasero", _en(o[1]))
	await avanzar(2)
	var r: Dictionary = JarronCargado.romper_en(self, "resina", agua, jugador, "lanzado")
	_ok("5 en el agua flota ardiendo", String(r["efecto"]) == "flota" and _manchas().size() == 1)
	if _manchas().is_empty():
		return
	var m: Node3D = _manchas()[0]
	await avanzar_s(0.8)
	_ok("5 prende el seto de la orilla y enciende el brasero apagado", _arde(seto) and br.is_lit)
	_ok("5 está a ras del agua", absf(m.global_position.y - Terreno3D.agua_sim.superficie_en(m.global_position)) < 0.15, "%.2f" % (m.global_position.y - Terreno3D.agua_sim.superficie_en(m.global_position)))
	var p0: Vector3 = m.global_position
	var fuera: Vector3 = Vector3((o[0] - o[1]).x, 0.0, (o[0] - o[1]).y)
	m.call("on_spell_hit", _r("water"), fuera)
	_ok("5 el agua no la apaga: la empuja", int(m.get("empujones")) == 1 and bool(m.call("esta_ardiendo")))
	await avanzar_s(1.0)
	_ok("5 se ha apartado de la orilla y sigue sobre el agua", (m.global_position - p0).dot(fuera) > 0.4 and Terreno3D.agua_sim.profundidad_en(m.global_position) > 0.05, "%.2f u" % (m.global_position - p0).dot(fuera))
	m.call("on_spell_hit", _r("earth"), Vector3.RIGHT)
	_ok("5 la tierra la hunde", not bool(m.call("esta_ardiendo")))
	for i in 5:
		AGUA_Q.verter_resina(self, agua)
	await avanzar(2)
	_ok("5 nunca hay más de tres", _manchas().size() == 3, str(_manchas().size()))
	for x in _manchas():
		x.call("apagar")
	seto.queue_free()
	br.queue_free()
	await avanzar_s(2.0)
	_ok("5 y al acabar no queda ninguna", get_nodes_in_group("mancha_resina").is_empty())


func _apagar_piezas() -> void:
	var ra: Recolectable3D = _planta("ramas", _sitio())
	var rt: Recolectable3D = _planta("ramas", _sitio())
	var rc: Recolectable3D = _planta("ramas", _sitio())
	var re: Recolectable3D = _planta("tronco_resina", _sitio())
	var ca: Rompible3D = _caja(_sitio())
	var cc: Rompible3D = _caja(_sitio())
	await avanzar(3)
	_ok("6 a las ramas sanas el agua no les hace nada", not ra.spell_reacts(_r("water")))
	for n in [ra, rt, rc, re]:
		n.on_spell_hit(_r("fire"))
	_ok("6 CONTROL: arden", ra.arde_t > 0.0 and rt.arde_t > 0.0 and re.arde_t > 0.0)
	ca.prender_fuego()
	cc.prender_fuego()
	_ok("6 la caja arde", ca.ardiendo and cc.ardiendo)
	await avanzar_s(0.5)
	_ok("6 ardiendo, agua y tierra las alcanzan", ra.spell_reacts(_r("water")) and rt.spell_reacts(_r("earth")) and not ra.spell_reacts(_r("fire")))
	ra.on_spell_hit(_r("water"))
	rt.on_spell_hit(_r("earth"))
	re.on_spell_hit(_r("water"))
	ca.on_spell_hit(_r("water"))
	_ok("6 el agua apaga las ramas y la resina, y la tierra las otras ramas", ra.arde_t <= 0.0 and re.arde_t <= 0.0 and rt.arde_t <= 0.0 and rc.arde_t > 0.0)
	_ok("6 dan carbón y ámbar igual", ra.objeto == "carbon" and rt.objeto == "carbon" and re.objeto == "ambar", "%s %s %s" % [ra.objeto, rt.objeto, re.objeto])
	_ok("6 la caja apagada queda entera", not ca.ardiendo and not ca.roto_ya)
	await avanzar_s(Rompible3D.T_ARDE_CAJA + 0.5)
	_ok("6 y no se consume; la otra sí", not ca.roto_ya and (not is_instance_valid(cc) or cc.roto_ya))
	_ok("6 puede volver a prender", ca.prender_fuego())
	for n in [ra, rt, rc, re, ca]:
		n.queue_free()


func _gas_lavado() -> void:
	var n: NubeVeneno3D = _nube(_sitio())
	var p: NubeVeneno3D = _nube(_sitio(), 0.0)
	var q: NubeVeneno3D = _nube(_sitio())
	await avanzar(2)
	_ok("7 a la nube permanente no le hace nada", not p.spell_reacts(_r("water")))
	n.on_spell_hit(_r("water"))
	await avanzar_s(NubeVeneno3D.T_LAVA + 0.3)
	_ok("7 el agua se lleva la nube", not is_instance_valid(n) and is_instance_valid(p) and is_instance_valid(q))
	q.quemar(4.0)
	q.on_spell_hit(_r("water"))
	_ok("7 y apaga la que arde", not q.ardiendo)
	p.retirar()


func _cera() -> void:
	var s: Area3D = CERA.new()
	maqueta.add_child(s)
	s.global_position = _sitio()
	s.call("preparar", 3.0, "", null)
	s.call("actualizar", true, false)
	await avanzar(2)
	var h := Hechizo.new()
	h.elemento = "agua"
	h.humedad = 1.0
	_ok("8 la cera fría no hace caso al agua", not bool(s.call("spell_reacts", _r("water"), Vector3.ZERO, h)))
	s.call("calentar", 1.5, "fuego")
	_ok("8 a medio fundir", float(s.get("calor")) > 1.0)
	s.call("on_spell_hit", _r("water"), Vector3.ZERO, h)
	_ok("8 el agua la cuaja de golpe", float(s.get("calor")) == 0.0 and not bool(s.get("fundida")))
	s.queue_free()


func _lava() -> void:
	var c: Vector2i = _llanos(4)[1]
	var lv := Lava3D.new()
	lv.preparar([c])
	maqueta.add_child(lv)
	var ba: Barril3D = _barril(_en(c + Vector2i(1, 0)))
	var mo: Barril3D = _barril(_en(c + Vector2i(0, 1)))
	mo.on_spell_hit(_r("water"))
	var se: Recolectable3D = _planta("ramas", _en(c + Vector2i(-1, 0)))
	var le: Barril3D = _barril(_sitio())
	await avanzar_s(1.0)
	_ok("9 la lava enciende el barril de al lado y las ramas", (ba.encendido or ba.explotado) and se.objeto == "carbon", "%s %s" % [ba.encendido, se.objeto])
	_ok("9 al mojado y al lejano no", not mo.encendido and not le.encendido)
	for n in [ba, mo, se, le, lv]:
		if is_instance_valid(n):
			n.queue_free()
	await avanzar(2)


func _bejin() -> void:
	var a: Recolectable3D = _planta("bejin", _sitio())
	var b: Recolectable3D = _planta("bejin", _sitio())
	var g: Combate3D = _goblin(a.global_position + Vector3(1.0, 0.0, 0.0))
	await avanzar(3)
	g.objetivo = jugador if "objetivo" in g else null
	_ok("10 el agua no lo revienta", not a.spell_reacts(_r("water")))
	a.on_spell_hit(_r("fire"))
	b.on_spell_hit(_r("earth"))
	_ok("10 el fuego y la tierra lo revientan y se pierde", a.estallidos == 1 and b.estallidos == 1 and a.recogido_ya and not a.recoger())
	await avanzar(2)
	_ok("10 deja una nube de esporas", get_nodes_in_group("nube_humo_jarron").size() >= 2)
	_ok("10 el goblin de dentro pierde de vista a la jugadora", g.objetivo == null)
	g.queue_free()


func _todo_apagado() -> void:
	QUIMICA.activa = false
	var ra: Recolectable3D = _planta("ramas", _sitio())
	var be: Recolectable3D = _planta("bejin", _sitio())
	var n: NubeVeneno3D = _nube(_sitio())
	var br: Reactivo3D = _pieza("brasero", _en(_llanos(1)[0]))
	br.encender_llama()
	await avanzar(3)
	ra.on_spell_hit(_r("fire"))
	_ok("11 apagada: ni el agua apaga las ramas, ni lava el gas, ni estalla el bejín", not ra.spell_reacts(_r("water")) and not n.spell_reacts(_r("water")) and not be.spell_reacts(_r("fire")))
	await _inundar_celda(Terreno3D.celda_de(br.global_position), 1.5)
	_ok("11 y la inundación no apaga nada", br.is_lit)
	_ok("11 la resina en el agua hace lo de antes", not AGUA_Q.verter_resina(self, _en(_orilla()[0])) if not _orilla().is_empty() else true)
	QUIMICA.activa = true
