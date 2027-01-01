extends "res://herramientas/escenario_base.gd"
## QUÍMICA DEL ENTORNO (21/12/2026, docs/QUIMICA_ENTORNO_2026-12-21.md) sobre la escena real (PruebaBosque), sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_quimica_entorno.gd
## 1 seto y tronco (la tabla de su material manda) · 2 barril · 3 el gas es una mecha · 4 la explosión prende · 5 choque térmico en el muro normal ·
## 6 el agua de una tinaja llega a todo eso · 7 con la regla apagada, lo de antes · 8 la previsión dice lo que pasa · 9 (22/12) la puerta común: el incendio, la explosión y el gas
## alcanzan a setas, ramas, cajas y colmenas, y una regla se puede apagar en un solo nivel · 10 (22/12) el jarrón de fuego prende lo que toca ·
## 11 (22/12) el cofre `fragil=si` revienta con una explosión y los demás no · 12 (22/12) la hojarasca del seto seco se tuesta y se va con él.

const QUIMICA = preload("res://mundo/quimica_entorno_3d.gd")
const TINAJA = preload("res://objetos/tinaja_fragil_3d.gd")
const PREVISION = preload("res://presentacion/prevision_reaccion_3d.gd")
const FUERA: Vector3 = Vector3(400.0, 0.0, 400.0)     ## lejos del mapa: allí las piezas sueltas no se tocan entre sí ni con el nivel

var _x: float = 0.0
var _runas: Dictionary = {}


func _r(el: String) -> RuneData:
	if not _runas.has(el):
		_runas[el] = load("res://nucleo/%s_rune.tres" % el)
	return _runas[el]


func _sitio() -> Vector3:
	_x += 20.0
	return FUERA + Vector3(_x, 0.0, 0.0)


func _pieza(tipo: String, p: Vector3) -> Reactivo3D:
	var o := Reactivo3D.new()
	o.preparar(tipo, Vector2i(-50, -50), "", lanzador.fx, null)
	maqueta.add_child(o)
	o.global_position = p
	return o


func _barril(p: Vector3) -> Barril3D:
	var b := Barril3D.new()
	b.preparar(Vector2i(-50, -50))
	maqueta.add_child(b)
	b.global_position = p
	return b


func _muro(p: Vector3, golpes: int = 2) -> MuroAgrietado3D:
	var m := MuroAgrietado3D.new()
	m.preparar(Vector2i(-50, -50), golpes)
	maqueta.add_child(m)
	m.global_position = p
	return m


func _nube(p: Vector3, vida: float = 30.0, radio: float = 1.5) -> NubeVeneno3D:
	return NubeVeneno3D.crear(maqueta, p, vida, radio, jugador as Jugador3D)


func _goblin(p: Vector3) -> Combate3D:
	var modelo := Pj3D.new()
	maqueta.add_child(modelo)
	modelo.cargar("goblin_warrior_chibi")
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	modelo.set_alto(0.85)
	modelo.position = p
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.altura = 0.85
	g.quieto = true
	g.position = p
	g.casa = p
	g.health = 100.0
	g.vida_max = 100.0
	return g


func _arde(o: Reactivo3D) -> bool:
	return o.estado == Reactivo3D.EstadoObj.ARDIENDO


func _escenario() -> void:
	await cargar()
	await _seto_y_tronco()
	await _barriles()
	await _gas()
	await _explosion()
	await _muros()
	await _muros_toque_y_muro()
	await _tinaja()
	await _puerta_comun()
	_jarron()
	await _cofre_fragil()
	await _hojarasca()
	await _apagada()
	_prevision()


func _seto_y_tronco() -> void:
	var s: Reactivo3D = _pieza("seto", _sitio())
	await avanzar(2)
	_ok("1 seto + viento: se mece y lo deja pasar", s.reaccion_a(_r("wind")) == "agita" and not s.spell_reacts(_r("wind")))
	_ok("1 seto + rayo: nada", s.reaccion_a(_r("lightning")) == "" and not s.spell_reacts(_r("lightning")))
	s.on_spell_hit(_r("water"))
	_ok("1 seto + agua: se moja y no puede prender", s.esta_mojado() and not s.can_burn())
	s.ignite()
	_ok("1 mojado, el contagio no lo prende", not _arde(s))
	s.on_spell_hit(_r("fire"))
	_ok("1 mojado, el primer fuego solo lo seca", not _arde(s) and not s.esta_mojado())
	s.on_spell_hit(_r("fire"))
	_ok("1 y el segundo lo prende", _arde(s))
	# reverdecer, con un modelo de verdad (sin modelo no hay carbonización que mirar)
	var caja := MeshInstance3D.new()
	caja.mesh = BoxMesh.new()
	(caja.mesh as BoxMesh).material = StandardMaterial3D.new()
	var cuerpo := Node3D.new()
	cuerpo.add_child(caja)
	var v := Reactivo3D.new()
	v.preparar("seto", Vector2i(-50, -50), "", lanzador.fx, cuerpo)
	v.add_child(cuerpo)
	maqueta.add_child(v)
	v.global_position = _sitio()
	await avanzar(2)
	v.on_spell_hit(_r("fire"))
	await avanzar_s(1.2)
	v.on_spell_hit(_r("water"))
	var quemado: float = v._combustion.progreso if v._combustion != null else -1.0
	_ok("1 apagado a medio arder queda chamuscado", not _arde(v) and quemado > 0.05, "%.2f" % quemado)
	v.on_spell_hit(_r("water"))
	await avanzar_s(1.5)
	_ok("1 y regarlo otra vez lo reverdece", v._combustion != null and v._combustion.progreso <= 0.0 and v.esta_mojado())
	var s2: Reactivo3D = _pieza("seto", _sitio())
	s2.on_spell_hit(_r("ice"))
	await avanzar(2)
	_ok("1 seto + hielo: congelado, no prende", s2._congelado_s > 0.0 and not s2.can_burn())
	await avanzar_s(Reactivo3D.CONGELADO_S + 0.4)
	_ok("1 y se descongela solo", s2._congelado_s <= 0.0 and s2.can_burn())

	var t: Reactivo3D = _pieza("tronco", _sitio())
	await avanzar(2)
	t.on_spell_hit(_r("ice"))
	_ok("1 tronco + hielo: escarcha, no prende", t._escarcha_s > 0.0 and not t.can_burn())
	_ok("1 con escarcha el fuego solo la derrite", t.reaccion_a(_r("fire")) == "derrite")
	t.on_spell_hit(_r("fire"))
	_ok("1 derretida, ya puede prender y aún no arde", t._escarcha_s <= 0.0 and t.can_burn() and not _arde(t))
	t.on_spell_hit(_r("lightning"))
	await avanzar_s(1.0)
	_ok("1 tronco + rayo: chamuscado sin arder", not _arde(t) and t._k >= Reactivo3D.CHAMUSCA_K - 0.01, "k %.2f" % t._k)
	t.on_spell_hit(_r("water"))
	_ok("1 tronco + agua: mojado", t.esta_mojado())

	var a: Reactivo3D = _pieza("tronco", _sitio())
	var b: Reactivo3D = _pieza("tronco", _sitio())
	await avanzar(2)
	b.on_spell_hit(_r("earth"))
	_ok("1 tronco + tierra: astillado; otra vez, nada", b.astillado and b.reaccion_a(_r("earth")) == "")
	a.on_spell_hit(_r("fire"))
	b.on_spell_hit(_r("fire"))
	var ta: float = -1.0
	var tb: float = -1.0
	var t0: float = reloj.t
	while reloj.t - t0 < 30.0 and (ta < 0.0 or tb < 0.0):
		await avanzar(1)
		if ta < 0.0 and (not is_instance_valid(a) or not _arde(a)):
			ta = reloj.t - t0
		if tb < 0.0 and (not is_instance_valid(b) or not _arde(b)):
			tb = reloj.t - t0
	_ok("1 astillado arde la mitad de tiempo", ta > 0.0 and tb > 0.0 and absf(tb - ta * Reactivo3D.ARDE_ASTILLADO_X) < 0.2, "%.2f s y %.2f s" % [ta, tb])


func _barriles() -> void:
	var b: Barril3D = _barril(_sitio())
	await avanzar(2)
	b.on_spell_hit(_r("water"))
	_ok("2 barril + agua: mojado, no puede prender", b.mojado_s > 0.0 and not b.puede_prender() and b._mat.albedo_color != Color.WHITE)
	b.on_spell_hit(_r("fire"))
	_ok("2 el primer fuego lo seca sin encenderlo", not b.encendido and b.mojado_s <= 0.0 and b._mat.albedo_color == Color.WHITE)
	b.on_spell_hit(_r("ice"))
	_ok("2 barril + hielo: escarcha", b.escarcha_s > 0.0 and not b.puede_prender())
	await avanzar_s(Barril3D.ESCARCHA_S + 0.3)
	_ok("2 la escarcha se va sola", b.escarcha_s <= 0.0 and b.puede_prender() and b._mat.albedo_color == Color.WHITE)
	b.on_spell_hit(_r("fire"))
	_ok("2 encendido", b.encendido)
	b.on_spell_hit(_r("ice"))
	_ok("2 encendido + hielo: se apaga", not b.encendido)
	b.on_spell_hit(_r("earth"))
	_ok("2 barril + tierra: la mecha queda a la mitad", b.astillado and absf(b.t_mecha - Barril3D.T_MECHA * Barril3D.MECHA_X) < 0.001 and b.reaccion_a(_r("earth")) == "")
	b.on_spell_hit(_r("fire"))
	var t: float = b._t
	b.on_spell_hit(_r("wind"))
	_ok("2 encendido + viento: aviva la mecha", absf(b._t - t * Barril3D.MECHA_X) < 0.001)
	var c: Barril3D = _barril(b.global_position + Vector3(1.8, 0.0, 0.0))
	c.on_spell_hit(_r("water"))
	await avanzar_s(Barril3D.T_MECHA)
	_ok("2 el barril mojado corta la cadena: la explosión vecina solo lo seca", b.explotado and not c.encendido and not c.explotado and c.mojado_s <= 0.0)


func _gas() -> void:
	# una llama del mapa enciende el gas, y el gas lleva el fuego
	var p: Vector3 = _sitio()
	var br: Reactivo3D = _pieza("brasero", p + Vector3(-2.0, 0.0, 0.0))
	var seto: Reactivo3D = _pieza("seto", p + Vector3(2.0, 0.0, 0.0))
	var regado: Reactivo3D = _pieza("seto", p + Vector3(0.0, 0.0, 2.4))
	var barril: Barril3D = _barril(p + Vector3(0.0, 0.0, -2.0))
	regado.on_spell_hit(_r("water"))
	var gob: Combate3D = _goblin(p + Vector3(0.6, 0.0, 0.0))
	var nube: NubeVeneno3D = _nube(p)
	await avanzar_s(0.6)
	_ok("3 con el brasero apagado el gas no arde", is_instance_valid(nube) and not nube.ardiendo)
	br.encender_llama()
	await avanzar_s(0.6)
	_ok("3 el brasero encendido prende la nube que lo cubre", is_instance_valid(nube) and nube.ardiendo)
	await avanzar_s(0.4)
	_ok("3 el gas que arde prende el seto que cubre", _arde(seto))
	_ok("3 y no el seto regado", not _arde(regado))
	_ok("3 y enciende el barril", barril.encendido or barril.explotado)
	_ok("3 y al enemigo", gob.esta_ardiendo())
	# un enemigo que arde
	var p2: Vector3 = _sitio()
	var g2: Combate3D = _goblin(p2)
	var n2: NubeVeneno3D = _nube(p2)
	await avanzar_s(0.5)
	_ok("3 un enemigo sin arder no lo prende", is_instance_valid(n2) and not n2.ardiendo)
	g2.prender_por_contacto(3.0)
	await avanzar_s(0.5)
	_ok("3 un enemigo que arde prende el gas en el que está", is_instance_valid(n2) and n2.ardiendo)
	# lo permanente no se gasta solo
	var p3: Vector3 = _sitio()
	var b3: Reactivo3D = _pieza("brasero", p3)
	b3.encender_llama()
	var n3: NubeVeneno3D = _nube(p3, 0.0)
	await avanzar_s(0.8)
	_ok("3 la nube permanente no la prende una llama vecina", is_instance_valid(n3) and not n3.ardiendo and n3.permanente)
	n3.on_spell_hit(_r("fire"))
	_ok("3 pero sí un hechizo de fuego, como siempre", n3.ardiendo)
	n3.retirar()
	# de nube a nube
	var p4: Vector3 = _sitio()
	var a4: NubeVeneno3D = _nube(p4)
	var b4: NubeVeneno3D = _nube(p4 + Vector3(4.0, 0.0, 0.0))
	var c4: NubeVeneno3D = _nube(p4 + Vector3(12.0, 0.0, 0.0))
	a4.quemar(4.0)
	await avanzar_s(0.6)
	_ok("3 el fuego pasa a la nube que toca y no a la que está lejos", is_instance_valid(b4) and b4.ardiendo and not c4.ardiendo)


func _explosion() -> void:
	var p: Vector3 = _sitio()
	var b: Barril3D = _barril(p)
	var dentro: Reactivo3D = _pieza("tronco", p + Vector3(2.0, 0.0, 0.0))
	var fuera: Reactivo3D = _pieza("tronco", p + Vector3(-(Barril3D.RADIO + 4.0), 0.0, 0.0))
	var br: Reactivo3D = _pieza("brasero", p + Vector3(0.0, 0.0, 2.0))
	var n: NubeVeneno3D = _nube(p + Vector3(0.0, 0.0, -2.0))
	b.encender()
	await avanzar_s(Barril3D.T_MECHA + 0.2)
	_ok("4 la explosión prende el tronco de su radio y no el de fuera", b.explotado and _arde(dentro) and not _arde(fuera))
	_ok("4 y el gas", is_instance_valid(n) and n.ardiendo)
	_ok("4 no enciende un brasero apagado (los puzles de llama no se resuelven a bombazos)", not br.is_lit)
	# la hierba del nivel
	var c: Vector2i = Vector2i(-1, -1)
	for cc in _celdas_mapa():
		if bool(maqueta.call("_es_hierba", cc)) and bool(maqueta.call("_puede_prender", cc)) and not Terreno3D.bloqueada(cc):
			c = cc
			break
	if c.x < 0:
		_ok("4 hay hierba en el nivel para probarla", false)
		return
	var antes: int = (maqueta.get("_hf") as Dictionary).size()
	QUIMICA.explosion(self, Terreno3D.centro_de(c, Terreno3D.y_pies(c)), Barril3D.RADIO)
	await avanzar(2)
	_ok("4 y la hierba", (maqueta.get("_hf") as Dictionary).size() > antes, "%d → %d casillas" % [antes, (maqueta.get("_hf") as Dictionary).size()])


func _celdas_mapa() -> Array:
	var l: Array = []
	for y in range(80):
		for x in range(120):
			if Terreno3D.en_mapa(Vector2i(x, y)):
				l.append(Vector2i(x, y))
	return l


func _muros() -> void:
	var m: MuroAgrietado3D = _muro(_sitio())
	await avanzar(2)
	_ok("5 en frío el agua no le hace nada", m.reaccion_a(_r("water")) == "" and not m.spell_reacts(_r("water")))
	_ok("5 la previsión del fuego dice que lo pone al rojo", m.reaccion_a(_r("fire")) == "calienta")
	m.on_spell_hit(_r("fire"))
	await avanzar_s(0.5)
	_ok("5 al rojo, con su luz", m.caliente and m.calor_visual > 0.0 and m._luz_calor != null and m.recibidos == 0)
	_ok("5 la previsión del agua dice que lo rompe", m.reaccion_a(_r("water")) == "rompe")
	m.on_spell_hit(_r("water"))
	_ok("5 fuego y agua lo rompen", m.roto_ya)
	await avanzar_s(1.2)
	_ok("5 roto, la luz del calor se ha ido", m._luz_calor == null or not m._luz_calor.is_visible_in_tree() or m._luz_calor.light_energy <= 0.01)
	var f: MuroAgrietado3D = _muro(_sitio())
	await avanzar(2)
	f.on_spell_hit(_r("fire"))
	await avanzar_s(MuroAgrietado3D.CALOR_DEFECTO + 2.5)
	_ok("5 se enfría solo y deja de contar", not f.caliente and f.calor_visual <= 0.0 and not f.is_processing() and f.reaccion_a(_r("ice")) == "")
	var d: MuroAgrietado3D = _muro(_sitio(), 3)
	await avanzar(2)
	d.on_spell_hit(_r("fire"))
	_ok("5 al de 3 golpes la previsión le dice «agrieta»", d.reaccion_a(_r("ice")) == "agrieta")
	d.on_spell_hit(_r("ice"))
	_ok("5 el de 3 golpes aguanta un choque y queda a uno", not d.roto_ya and d.recibidos == QUIMICA.CHOQUE_GOLPES and not d.caliente)
	d.on_spell_hit(_r("earth"))
	_ok("5 y la tierra lo remata", d.roto_ya)
	var h: MuroAgrietado3D = _muro(_sitio(), 1)
	await avanzar(2)
	h.on_spell_hit(_r("fire"))
	await avanzar_s(0.5)
	h.on_spell_hit(_r("earth"))
	await avanzar_s(1.2)
	_ok("5 roto por la tierra estando al rojo: tampoco deja luz", h.roto_ya and (h._luz_calor == null or not h._luz_calor.is_visible_in_tree() or h._luz_calor.light_energy <= 0.01))


## 13 (01/01/2027, MS-1154) · LA PEÑA RESPONDE AL TOQUE Y AL MURO: con hechizos de verdad, en una casilla de verdad. Antes solo le llegaban la flecha y el haz.
func _sitio_muro() -> Vector2i:
	for c in _celdas_mapa():
		var bien: bool = true
		for dx in range(-3, 3):
			for dy in range(-2, 3):
				var v: Vector2i = c + Vector2i(dx, dy)
				if Terreno3D.letra_de(v) == "#" or Terreno3D.es_agua(v) or Terreno3D.es_vacio(v) or Terreno3D.bloqueada(v) or Terreno3D.altura_en(v) != Terreno3D.altura_en(c):
					bien = false
		if bien and HechizoVivo.nodos_en(lanzador, "reactivo3d", {c: true}).is_empty():
			return c
	return Vector2i(-1, -1)


## Peña nueva en `c` (se retira la anterior) y la jugadora a `lejos` casillas a su oeste.
func _pena(c: Vector2i, golpes: int, termica: bool, lejos: int = 1) -> MuroAgrietado3D:
	var m := MuroAgrietado3D.new()
	m.preparar(c, golpes, maqueta)
	if termica:
		m.como_termica()
	maqueta.add_child(m)
	colocar_jugador(c - Vector2i(lejos, 0))
	return m


func _hechizo(elemento: String, glifos: Array) -> bool:
	lanzador.tinta.actual = 100.0
	var salio: bool = lanzar(elemento, glifos, Vector3.RIGHT)
	await avanzar_s(1.2)
	return salio


## La tierra sin flecha sale EN EL PUNTO señalado (como en el juego), no a los pies: la jugadora a dos casillas y el muro sobre la peña.
func _muro_de_tierra_en(c: Vector2i) -> void:
	lanzador.tinta.actual = 100.0
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.place_sigil("linea_z")
	lanzador.cooldown_left[0] = 0.0
	_ok("13 el muro de tierra sale sobre la peña", lanzador.lanzar_pagina_ya(0, Terreno3D.centro_de(c, jugador.position.y), Vector3.RIGHT))
	await avanzar_s(1.2)


## Retira la peña y deja que se acaben las zonas, el agua y las recargas del caso anterior.
func _fuera(m: MuroAgrietado3D, c: Vector2i) -> void:
	Terreno3D.liberar_celda(c)
	m.queue_free()
	await avanzar_s(8.0)


func _muros_toque_y_muro() -> void:
	var c: Vector2i = _sitio_muro()
	_ok("13 hay una casilla libre para la peña", c.x >= 0, str(c))
	if c.x < 0:
		return
	var pj_vida: float = float(jugador.get("vida"))
	for termica in [true, false]:
		var n: String = "térmica" if termica else "muro"
		# toque en frío: nada
		var m: MuroAgrietado3D = _pena(c, 2, termica)
		await avanzar(3)
		await _hechizo("agua", [])
		_ok("13 %s: toque de agua en frío, nada" % n, not m.roto_ya and not m.caliente and m.recibidos == 0)
		# toque de fuego solo: al rojo y se enfría sin partirse
		await _hechizo("fuego", [])
		_ok("13 %s: el toque de fuego la pone al rojo una vez" % n, m.caliente and m.calentamientos == 1 and not m.roto_ya, "calentamientos %d" % m.calentamientos)
		await avanzar_s(MuroAgrietado3D.CALOR_DEFECTO + 2.5)
		_ok("13 %s: y se enfría sin partirse" % n, not m.caliente and not m.roto_ya and m.recibidos == 0 and m.calentamientos == 1, "calentamientos %d" % m.calentamientos)
		# toque + toque
		await _hechizo("fuego", [])
		await _hechizo("agua", [])
		_ok("13 %s: toque de fuego y toque de agua la parten y libera la casilla" % n, m.roto_ya and not Terreno3D.bloqueada(c) and not m.is_in_group(HechizoVivo.GRUPO_TOCABLE))
		await _fuera(m, c)
		# muro + muro (el muro se planta en la casilla de delante: la jugadora, pegada a la peña)
		m = _pena(c, 2, termica)
		await avanzar(3)
		await _hechizo("fuego", ["linea_z"])
		_ok("13 %s: el muro de fuego la pone al rojo" % n, m.caliente and m.calentamientos == 1 and not m.roto_ya, "caliente %s, calentamientos %d" % [m.caliente, m.calentamientos])
		await avanzar_s(3.0)
		_ok("13 %s: el muro mantenido no la vuelve a golpear en cada pulso" % n, m.calentamientos == 1, "calentamientos %d" % m.calentamientos)
		await _hechizo("agua", ["linea_z"])
		_ok("13 %s: y el muro de agua la parte" % n, m.roto_ya)
		await _fuera(m, c)
		# flecha + muro
		m = _pena(c, 2, termica, 2)
		await avanzar(3)
		await _hechizo("fuego", ["flecha"])
		_ok("13 %s: la flecha de fuego la calienta" % n, m.caliente and not m.roto_ya)
		colocar_jugador(c - Vector2i(1, 0))
		await avanzar(3)
		await _hechizo("agua", ["linea_z"])
		_ok("13 %s: flecha de fuego y muro de agua la parten" % n, m.roto_ya)
		await _fuera(m, c)
	# Golpes de tierra: cada lanzamiento cuenta UNO, aunque el muro siga en pie.
	for forma in [["flecha"], ["flecha", "permanencia"], ["linea_z"]]:
		var t: MuroAgrietado3D = _pena(c, 6, false, 2)
		await avanzar(3)
		if forma == ["linea_z"]:
			await _muro_de_tierra_en(c)
		else:
			await _hechizo("tierra", forma)
		await avanzar_s(4.0)
		_ok("13 tierra %s: un lanzamiento, un golpe" % "+".join(PackedStringArray(forma)), t.recibidos == 1, "recibidos %d" % t.recibidos)
		await _fuera(t, c)
	var tt: MuroAgrietado3D = _pena(c, 2, true, 2)
	await avanzar(3)
	await _muro_de_tierra_en(c)
	_ok("13 térmica: el muro de tierra no le hace nada", not tt.roto_ya and tt.recibidos == 0)
	await _fuera(tt, c)
	var tc: MuroAgrietado3D = _pena(c, 2, false)
	await avanzar(3)
	await _hechizo("tierra", [])
	await avanzar_s(8.0)
	_aviso("13 tierra sola (la piedra escudo, no hay toque de tierra) sobre el muro", "recibidos %d" % tc.recibidos)
	await _fuera(tc, c)
	# las columnas siguen sin hacer caso: ni se apuntan como tocables
	var col := MuroAgrietado3D.new()
	col.como_columna("s")
	col.preparar(c, 2, maqueta)
	maqueta.add_child(col)
	await avanzar(3)
	colocar_jugador(c - Vector2i(2, 0))
	await _hechizo("tierra", ["linea_z"])
	await _hechizo("fuego", [])
	_ok("13 la columna del pulso no hace caso", not col.roto_ya and col.recibidos == 0 and not col.caliente and not col.is_in_group(HechizoVivo.GRUPO_TOCABLE))
	await _fuera(col, c)
	jugador.set("vida", pj_vida)


func _tinaja() -> void:
	# en una casilla de verdad: el derrame se reparte por el suelo del nivel
	var c: Vector2i = Vector2i(-1, -1)
	for cc in _celdas_mapa():
		var bien: bool = true
		for v in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN]:
			if Terreno3D.letra_de(cc + v) == "#" or Terreno3D.es_agua(cc + v) or Terreno3D.bloqueada(cc + v) or Terreno3D.altura_en(cc + v) != Terreno3D.altura_en(cc):
				bien = false
		if bien:
			c = cc
			break
	_ok("6 hay sitio para la tinaja", c.x >= 0)
	var en: Callable = func(v: Vector2i) -> Vector3: return Terreno3D.centro_de(v, Terreno3D.y_pies(v))
	var s: Reactivo3D = _pieza("seto", en.call(c + Vector2i.RIGHT))
	var b: Barril3D = _barril(en.call(c + Vector2i.LEFT))
	var m: MuroAgrietado3D = _muro(en.call(c + Vector2i.DOWN))
	var tj: Node3D = TINAJA.new()
	tj.call("preparar", c)
	maqueta.add_child(tj)
	await avanzar(2)
	m.on_spell_hit(_r("fire"))
	tj.call("romper")
	_ok("6 el agua de la tinaja moja el seto y el barril", s.esta_mojado() and b.mojado_s > 0.0)
	_ok("6 y parte el muro al rojo (sin hechizo de agua)", m.roto_ya)


func _planta(que: String, p: Vector3) -> Recolectable3D:
	var r := Recolectable3D.new()
	r.preparar(Vector2i(-50, -50), "", 0.0, null, que)
	maqueta.add_child(r)
	r.global_position = p
	return r


func _colmena(p: Vector3) -> Colmena3D:
	var c := Colmena3D.new()
	c.preparar(Vector2i(-50, -50))
	maqueta.add_child(c)
	c.global_position = p
	return c


func _puerta_comun() -> void:
	# un arbusto que arde asa la seta de al lado y prende las ramas; la de lejos, no
	var p: Vector3 = _sitio()
	var seto: Reactivo3D = _pieza("seto", p)
	var seta: Recolectable3D = _planta("seta", p + Vector3(2.0, 0.0, 0.0))
	var ramas: Recolectable3D = _planta("ramas", p + Vector3(0.0, 0.0, 2.0))
	var lejos: Recolectable3D = _planta("seta", p + Vector3(-8.0, 0.0, 0.0))
	await avanzar(2)
	seto.ignite()
	await avanzar_s(2.5)
	_ok("9 el arbusto que arde asa la seta y hace carbón de las ramas", seta.objeto == "seta_asada" and ramas.objeto == "carbon", "%s, %s" % [seta.objeto, ramas.objeto])
	_ok("9 la seta de lejos sigue cruda", lejos.objeto != "seta_asada", lejos.objeto)
	# la explosión quema la colmena, y el gas que suelta arde con lo que siga ardiendo
	var p2: Vector3 = _sitio()
	var b: Barril3D = _barril(p2)
	var col: Colmena3D = _colmena(p2 + Vector3(2.0, 0.0, 0.0))
	await avanzar(2)
	b.encender()
	await avanzar_s(Barril3D.T_MECHA + 0.2)
	_ok("9 la explosión quema la colmena de su radio", b.explotado and col.estado == "ardiendo", col.estado)
	# la hierba del nivel que arde: seta en su casilla y gas encima
	var c: Vector2i = Vector2i(-1, -1)
	for cc in _celdas_mapa():
		if cc != Vector2i.ZERO and bool(maqueta.call("_es_hierba", cc)) and not (maqueta.get("_hf") as Dictionary).has(cc) and bool(maqueta.call("_puede_prender", cc)) and not Terreno3D.bloqueada(cc):
			c = cc
	_ok("9 hay hierba sin quemar para probar", c.x >= 0)
	var en: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var s2: Recolectable3D = _planta("seta", en)
	var n2: NubeVeneno3D = _nube(en, 30.0, 0.8)
	await avanzar_s(0.5)
	_ok("9 sin fuego, ni se asa ni arde el gas", s2.objeto != "seta_asada" and is_instance_valid(n2) and not n2.ardiendo)
	maqueta.call("_hierba_cerca", en, 0.5, Vector3.ZERO)
	var ardio: bool = false
	for _i in range(60):
		await avanzar_s(0.2)
		ardio = ardio or not is_instance_valid(n2) or n2.ardiendo
		if ardio and s2.objeto == "seta_asada":
			break
	_ok("9 la hierba que arde asa la seta y prende el gas", ardio and s2.objeto == "seta_asada", "%s, gas %s" % [s2.objeto, ardio])
	# una regla apagada solo en este nivel
	var antes: Dictionary = QUIMICA.SIN_EN_NIVEL
	QUIMICA.SIN_EN_NIVEL = {Cartografia.nivel: ["fuego_cuece"]}
	var p3: Vector3 = _sitio()
	var s3: Recolectable3D = _planta("seta", p3 + Vector3(1.5, 0.0, 0.0))
	QUIMICA.llama_vecina(self, p3, 3.0, "hierba")
	_ok("9 apagada en este nivel, la regla no vale; las demás sí", s3.objeto != "seta_asada" and not QUIMICA.vale("fuego_cuece") and QUIMICA.vale("gas_prende"))
	QUIMICA.SIN_EN_NIVEL = antes
	QUIMICA.llama_vecina(self, p3, 3.0, "hierba")
	_ok("9 y al quitarla vuelve", s3.objeto == "seta_asada", s3.objeto)


## 22/12: el jarrón de brasas o de resina prende lo que toca, aunque reviente arriba y en la casilla de delante; no lo de más allá ni lo mojado.
func _jarron() -> void:
	var p: Vector3 = _sitio()
	var alto: Vector3 = Vector3(0.0, 2.2, 0.0)
	var cerca: Reactivo3D = _pieza("seto", p + Vector3(Terreno3D.casilla * 0.55, 0.0, 0.0))
	var lejos: Reactivo3D = _pieza("seto", p + Vector3(-Terreno3D.casilla * 1.5, 0.0, 0.0))
	var mojado: Reactivo3D = _pieza("seto", p + Vector3(0.0, 0.0, Terreno3D.casilla * 0.6))
	mojado.on_spell_hit(_r("water"), Vector3.ZERO)
	JarronCargado.romper_en(self, "resina", p + alto, jugador, "lanzado")
	_ok("10 el jarrón de resina prende el seto que toca", _arde(cerca))
	_ok("10 y no el de casilla y media ni el mojado", not _arde(lejos) and not _arde(mojado))
	var q: Vector3 = _sitio()
	var s1: Reactivo3D = _pieza("seto", q + Vector3(Terreno3D.casilla * 0.55, 0.0, 0.0))
	QUIMICA.apagadas["jarron_prende"] = true
	JarronCargado.romper_en(self, "resina", q + alto, jugador, "lanzado")
	_ok("10 con la regla apagada, solo su casilla", not _arde(s1))
	QUIMICA.apagadas.erase("jarron_prende")
	JarronCargado.romper_en(self, JarronCargado.BRASAS, q + alto, jugador, "lanzado")
	_ok("10 el de brasas también prende lo que toca", _arde(s1))


func _cofre(c: Vector2i, fragil: bool) -> Puzle3D.CofrePuzle:
	var cf := Puzle3D.CofrePuzle.new()
	maqueta.add_child(cf)
	cf.preparar(c, [], "", null, maqueta, "res://arte/piezas/cofre.tscn")
	cf.da = [{"que": "oro", "n": 7}]
	cf.fragil = fragil
	cf.add_to_group("explosionable")
	cf.arrancar()
	return cf


func _cofre_fragil() -> void:
	var c: Vector2i = _celdas_mapa()[0]
	var oro: int = Estado.i().oro
	var duro := _cofre(c, false)
	duro.recibir_explosion(duro.global_position + Vector3(-2.3, 0.0, 0.0))
	_ok("11 un cofre normal aguanta la explosión", duro.es_cerrado and not duro.es_roto and duro.restos == null)
	duro._colision(false)
	duro.queue_free()
	await avanzar(2)
	var cf := _cofre(c, true)
	var avisos: Array = [0]
	cf.reventado.connect(func() -> void: avisos[0] += 1)
	cf.recibir_explosion(cf.global_position + Vector3(-2.3, 0.0, 0.0))
	cf.recibir_explosion(cf.global_position + Vector3(-2.3, 0.0, 0.0))
	await avanzar_s(4.0)
	_ok("11 el frágil revienta una sola vez y ya no se abre", cf.es_roto and not cf.es_cerrado and avisos[0] == 1 and not cf.abrir())
	_ok("11 no da el premio", Estado.i().oro == oro and cf.botin_dado.is_empty())
	_ok("11 se ve roto: el modelo entero se esconde y quedan cuerpo y tapa sueltos", not cf.modelo.visible and cf.restos != null and cf.restos.get("cuerpo") != null and cf.restos.get("tapa") != null)
	_ok("11 la casilla sigue cerrada", Terreno3D.bloqueada(c))
	var tapa: Node3D = cf.restos.get("tapa")
	_ok("11 la tapa acaba en el suelo, ni flotando ni hundida", absf(_suelo_de(tapa) - cf.global_position.y) < 0.05, "%.3f" % (_suelo_de(tapa) - cf.global_position.y))
	cf._colision(false)
	cf.queue_free()
	await avanzar(2)


## Lo más bajo de las mallas de `n`, en el mundo.
func _suelo_de(n: Node3D) -> float:
	var y: float = INF
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for v in mi.mesh.get_faces():
			y = minf(y, (mi.global_transform * v).y)
	return y


func _hojarasca() -> void:
	var s := Reactivo3D.new()
	var modelo: Node3D = (load("res://arte/piezas/seto_seco.tscn") as PackedScene).instantiate() as Node3D
	s.preparar("seto", Vector2i(-50, -50), "", lanzador.fx, modelo)
	if modelo.get_parent() == null:
		s.add_child(modelo)
	maqueta.add_child(s)
	s.global_position = _sitio()
	await avanzar(2)
	var h: MeshInstance3D = s.get("_hojarasca")
	_ok("12 el seto seco trae su hojarasca", h != null and h.visible and h.mesh != null)
	if h == null:
		return
	var caja: AABB = h.mesh.get_aabb()
	_ok("12 cabe en su casilla", caja.size.x < 2.9 and caja.size.z < 2.9 and caja.position.y > -0.1, str(caja))
	s.ignite()
	await avanzar_s(1.5)
	_ok("12 se tuesta al arder", (h.material_override as StandardMaterial3D).albedo_color.r < 0.8)
	await avanzar_s(12.0)
	_ok("12 y se va con el seto", not is_instance_valid(h))


func _apagada() -> void:
	QUIMICA.activa = false
	var s: Reactivo3D = _pieza("seto", _sitio())
	var b: Barril3D = _barril(_sitio())
	var m: MuroAgrietado3D = _muro(_sitio())
	await avanzar(2)
	_ok("7 apagada: el agua no moja el seto, el rayo lo prende y el muro ignora el fuego", s.reaccion_a(_r("water")) == "" and s.reaccion_a(_r("lightning")) == "prende"
		and not m.spell_reacts(_r("fire")) and not b.spell_reacts(_r("water")) and not b.spell_reacts(_r("earth")))
	QUIMICA.activa = true


## Los rótulos: toda reacción nueva tiene texto, y «crece» del seto no usa el del limo.
func _prevision() -> void:
	var s: Reactivo3D = _pieza("seto", _sitio())
	var b: Barril3D = _barril(_sitio())
	var ps: Dictionary = PrevisionHechizo._pieza(s, _r("water"), Vector3.RIGHT, s.global_position)
	var pb: Dictionary = PrevisionHechizo._pieza(b, _r("earth"), Vector3.RIGHT, b.global_position)
	_ok("8 la previsión: seto + agua «reverdece», barril + tierra «astilla»", String(ps.get("reaccion", "")) == "reverdece" and String(pb.get("reaccion", "")) == "astilla")
	var faltan: Array = []
	for k in ["reverdece", "astilla", "agita", "chamusca", "escarcha", "calienta", "derrite", "aviva", "apaga", "moja", "seca", "congela"]:
		if not PREVISION.ESTILO.has(k):
			faltan.append(k)
	_ok("8 todas tienen rótulo", faltan.is_empty(), str(faltan))
