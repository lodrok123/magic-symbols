extends "res://herramientas/escenario_base.gd"
## 19/12/2026 · F2 DE LA TIERRA: SIMAS CON LO QUE YA HAY (tanda tierra_identidad, láminas 1, 2, 3 y 8, aceptadas por Pablo). En la sima de la sala `tierra_regla_agua`
## del nivel PtTierra (4 de ancho, 2 de hondo):
##   1 · la piedra que levita, al caer sobre la sima, se ENCAJA: una losa pisable a la cota del borde, que caduca como la del tramo.
##   2 · el muro de tierra que viaja (muro + flecha) cae en la primera fila de la sima y la rellena; un segundo muro pasa por encima y rellena la siguiente.
##   3 · una roca empujada (por el haz de púas o andando) a la sima cae y la rellena PARA SIEMPRE; ya no pesa ni vuelve a su sitio.
##   4 · un goblin empujado al vacío cae y muere (sin botín); con sus piernas no entra.
##   5 · sobre el agua, la losa sale y se desvanece (veredicto de F1): no queda nada pisable.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_tierra_sima.gd

const RUTA: String = "res://escenas/PruebaPtTierra.tscn"
const NORTE := Vector3(0, 0, -1)

var _orillas: Array[Vector2i] = []                ## casillas firmes con dos de sima al norte y firme detrás (de oeste a este)
var _agua_orilla: Vector2i = Vector2i(-1, -1)


func _pagina(elemento: String, glifos: Array = []) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = 100.0


func _soltar(dir: Vector3) -> bool:
	var salio: bool = lanzador.lanzar_pagina_ya(0, jugador.position, dir)
	await avanzar(3)
	return salio


func _firme(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and not Terreno3D.es_vacio(c) and not Terreno3D.es_agua(c) and not Terreno3D.bloqueada(c)


func _sima(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and Terreno3D.es_vacio(c)


func _buscar() -> void:
	for y in range(Terreno3D.mapa.size()):
		for x in range(Terreno3D.mapa[y].length()):
			var c := Vector2i(x, y)
			if not _firme(c):
				continue
			if _sima(c + Vector2i(0, -1)) and _sima(c + Vector2i(0, -2)):
				_orillas.append(c)
			if _agua_orilla.x < 0 and Terreno3D.es_agua(c + Vector2i(0, -1)) and Terreno3D.es_agua(c + Vector2i(0, -2)):
				_agua_orilla = c


func _limpiar() -> void:
	for pl in lanzador._plataformas_tierra.duplicate():
		pl["resta"] = 0.0
	var pt: PiedraTierra = lanzador.piedra_tierra()
	if pt != null:
		pt.queue_free()
		lanzador._piedra_tierra = null
	await avanzar_s(1.0)


func _escenario() -> void:
	# Aquí se mira la regla ANTIGUA (la losa quieta del tramo sobre el agua, apartado 5): sin el suelo que avanza, de serie desde el 31/12/2026. Se restaura al acabar.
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
	await avanzar_s(3.0)
	_buscar()
	_ok("0 la sala tiene una sima de 2 de hondo con 4 orillas", _orillas.size() >= 4 and _agua_orilla.x >= 0, "%s · agua %s" % [str(_orillas), str(_agua_orilla)])
	if _orillas.size() < 4:
		return
	var o0: Vector2i = _orillas[0]
	var o1: Vector2i = _orillas[1]
	var o2: Vector2i = _orillas[2]
	var o3: Vector2i = _orillas[3]

	# --- 1 · la piedra se encaja en la sima ---
	colocar_jugador(o1)
	await avanzar(3)
	_pagina("tierra")
	await _soltar(NORTE)
	var pt: PiedraTierra = lanzador.piedra_tierra()
	await avanzar_s(1.0)
	var c_pt: Vector2i = Terreno3D.celda_de(pt.global_position) if pt != null else Vector2i(-1, -1)
	_ok("1.0 la piedra flota sobre la sima", pt != null and _sima(c_pt), str(c_pt))
	var y_borde: float = Terreno3D.y_pies(o1)
	if pt != null:
		pt.resta = 0.05
	await avanzar_s(1.0)
	_ok("1.1 al caer se ENCAJA: la casilla de sima se pisa", Terreno3D.plataformas_tierra.has(c_pt) and not is_instance_valid(pt) and lanzador.piedra_tierra() == null, str(Terreno3D.plataformas_tierra.keys()))
	_ok("1.2 …a la cota del borde (una losa encima)", Terreno3D.plataformas_tierra.has(c_pt) and absf(float(Terreno3D.plataformas_tierra[c_pt]) - y_borde) < 0.5, "%.2f vs borde %.2f" % [float(Terreno3D.plataformas_tierra.get(c_pt, -99.0)), y_borde])
	await _limpiar()
	_ok("1.3 y caduca como la losa del tramo", not Terreno3D.plataformas_tierra.has(c_pt))

	# --- 2 · el muro que viaja cae a la sima, fila a fila ---
	colocar_jugador(o1)
	await avanzar(3)
	_pagina("tierra", ["linea_z", "flecha"])
	var salio2: bool = await _soltar(NORTE)
	await avanzar_s(2.0)
	var f1: Vector2i = o1 + Vector2i(0, -1)
	var f2: Vector2i = o1 + Vector2i(0, -2)
	_ok("2.1 el muro de tierra con flecha cae en la primera fila de la sima y la rellena", salio2 and Terreno3D.plataformas_tierra.has(f1), str(Terreno3D.plataformas_tierra.keys()))
	_ok("2.2 …y ahí acaba: la segunda fila sigue vacía", not Terreno3D.plataformas_tierra.has(f2))
	_ok("2.3 no deja bloques sólidos en la sima", Terreno3D.altura_en(f1) == 0)
	for pl in lanzador._plataformas_tierra:
		pl["resta"] = 30.0                                   # que la primera fila aguante mientras sale el segundo muro
	_pagina("tierra", ["linea_z", "flecha"])
	var salio2b: bool = await _soltar(NORTE)
	await avanzar_s(2.0)
	_ok("2.4 un segundo muro pasa por encima y rellena la segunda fila", salio2b and Terreno3D.plataformas_tierra.has(f2) and Terreno3D.plataformas_tierra.has(f1), str(Terreno3D.plataformas_tierra.keys()))
	await _limpiar()

	# --- 3 · rocas a la sima, para siempre ---
	var roca := BloqueEmpujable3D.new()
	roca.preparar(o0, "roca", maqueta)
	maqueta.add_child(roca)
	colocar_jugador(o0 + Vector2i(0, 1))
	await avanzar(3)
	_pagina("tierra", ["linea_x"])
	var salio3: bool = await _soltar(NORTE)
	await avanzar_s(1.5)
	var r1: Vector2i = o0 + Vector2i(0, -1)
	_ok("3.1 el haz de púas empuja la roca a la sima y la rellena", salio3 and roca.en_sima and roca.celda == r1 and Terreno3D.plataformas_tierra.has(r1), "en_sima %s · celda %s" % [str(roca.en_sima), str(roca.celda)])
	_ok("3.2 ya no pesa ni se empuja", not roca.is_in_group("peso") and not roca.is_in_group("empujable"))
	var roca2 := BloqueEmpujable3D.new()
	roca2.preparar(o3, "roca", maqueta)
	maqueta.add_child(roca2)
	await avanzar(3)
	var cedio: bool = roca2.empujar(Vector2i(0, -1), true)
	await avanzar_s(1.0)
	_ok("3.3 empujada andando contra el borde, también cae y rellena", cedio and roca2.en_sima and Terreno3D.plataformas_tierra.has(o3 + Vector2i(0, -1)))
	await avanzar_s(BloqueEmpujable3D.T_PERDIDO + 6.0)
	_ok("3.4 sigue ahí pasado el tiempo: es para siempre (no vuelve a su sitio)", roca.celda == r1 and Terreno3D.plataformas_tierra.has(r1) and roca2.en_sima, "celda %s" % str(roca.celda))

	# --- 4 · goblin empujado a la sima ---
	var modelo := Pj3D.new()
	modelo.id = "goblin_warrior"
	maqueta.add_child(modelo)
	modelo.global_position = Terreno3D.centro_de(o2, Terreno3D.y_pies(o2))
	var g: Combate3D = Combate3D.equipar(modelo, lanzador.mundo, jugador, lanzador)
	colocar_jugador(o0 + Vector2i(0, 2))
	await avanzar(3)
	var paso := Vector3(0, 0, -Terreno3D.casilla * 0.6)
	_ok("4.1 con sus piernas no entra en la sima", not g._puede_estar(g.position + paso, false))
	_ok("4.2 empujado, sí", g._puede_estar(g.position + paso, true))
	var cayo: Array = [false]
	g.hundido.connect(func(e: Combate3D) -> void: cayo[0] = e.cayo_a_sima and e.se_hundio)
	g.position += paso
	await avanzar_s(1.5)
	_ok("4.3 cae y muere, sin botín", cayo[0])

	# --- 5 · sobre el agua la losa sale y se desvanece ---
	colocar_jugador(_agua_orilla)
	await avanzar(3)
	var h0: int = TierraHundida.hundidas
	_pagina("tierra", ["suelo", "flecha"])
	await _soltar(NORTE)
	await avanzar_s(0.4)
	var losas: int = 0
	for n in lanzador.mundo.get_children():
		if n is TierraHundida and n.get_node_or_null("Losa") != null:
			losas += 1
	_ok("5.1 sobre el agua sale la misma losa (que se desvanece)", TierraHundida.hundidas == h0 + 1 and losas >= 1, "hundidas +%d · losas %d" % [TierraHundida.hundidas - h0, losas])
	_ok("5.2 …y no se pisa", not Terreno3D.plataformas_tierra.has(_agua_orilla + Vector2i(0, -1)))
	await avanzar_s(2.5)
	var quedan: int = 0
	for n in lanzador.mundo.get_children():
		if n is TierraHundida:
			quedan += 1
	_ok("5.3 se borra sola", quedan == 0, str(quedan))
	GlifoSuelo.SUELO_AVANZA = avanza_antes
