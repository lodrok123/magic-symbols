extends SceneTree
## 2/1/2027 · LA ECONOMÍA DE PRUEBA DE MONTE SUMICIO (nucleo/economia_prueba.gd): comprar, cocinar en la olla del pueblo, recoger setas y el apagado.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_economia_sumicio.gd
## 1. La tendera vende patata y zanahoria a 2. 2. La olla nace apagada, se enciende con fuego y cocina. 3. Cuatro setas recogibles.
## 4. La olla no estorba a puertas, lumbres, abrevadero, salidas ni caminos. 5. Apagada, Monte Sumicio queda como antes. 6. Sin la lección, la olla se enciende igual.

const EconomiaPrueba = preload("res://nucleo/economia_prueba.gd")
const LeccionAgua = preload("res://nucleo/leccion_agua.gd")
const Probar = preload("res://escenas/probar_economia_sumicio.gd")
const Maqueta = preload("res://escenas/monte_sumicio_maqueta.gd")
const Interior = preload("res://escenas/interior_palloza.gd")
const Cocina = preload("res://jugador/cocina.gd")
const ESCENA := "res://escenas/PruebaMonteSumicio.tscn"
const AVISO_OLLA := "Necesitas una olla caliente."

var _fallos := 0


func _initialize() -> void:
	_correr.call_deferred()


func _ok(texto: String, cond: bool, detalle: String = "") -> void:
	print(("OK    " if cond else "FALLO ") + texto + ((" · " + detalle) if detalle != "" and not cond else ""))
	if not cond:
		_fallos += 1


func _correr() -> void:
	Partida.carpeta = "user://partidas_prueba_economia_sumicio_%d/" % Time.get_ticks_usec()
	Partida.AUTOGUARDADO = false
	await _encendida()
	await _apagada()
	await _sin_leccion()
	EconomiaPrueba.activa = true
	LeccionAgua.activa = true
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


# ---- utilidades -------------------------------------------------------------------------------------------------------------------

func _visita() -> Node:
	return current_scene.get_node("Visita")


func _eco() -> Node:
	return current_scene.get_node_or_null("EconomiaSumicio")


func _lz() -> Lanzador3D:
	return get_first_node_in_group("spellcaster") as Lanzador3D


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _montar(activa: bool) -> void:
	EconomiaPrueba.activa = activa
	Probar.preparar_partida()
	if not activa:
		Flags.i().poner(EconomiaPrueba.FLAG)       # como una partida guardada con la economía puesta: la visita tiene que quitarla
	change_scene_to_file(ESCENA)
	await process_frame
	for i in 900:
		var v: Node = current_scene.get_node_or_null("Visita") if current_scene != null else null
		if v != null and v.get("_mid") != null and v.is_physics_processing():
			break
		await process_frame
	await _frames(60)
	Probar.poner_libro(_lz())


static func _suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, Terreno3D.y_pies(Terreno3D.celda_de(p)) + Terreno3D.realce_en(p), p.z)


func _mid_en(p: Vector3, frames: int = 20) -> void:
	var mid: Jugador3D = _visita()._mid
	var q := _suelo(p)
	mid.pj.position = q
	mid.position = q
	mid.vy = 0.0
	await _frames(frames)


func _tecla(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = true
	root.push_input(ev, true)
	ev = ev.duplicate() as InputEventKey
	ev.pressed = false
	root.push_input(ev, true)


## Una flecha de fuego desde `desde` hacia la olla.
func _fuego_a(desde: Vector3, olla: Vector3) -> bool:
	await _mid_en(desde)
	var lz := _lz()
	lz.select_page(0)
	lz.cooldown_left[0] = 0.0
	lz.tinta.actual = lz.tinta.maxima
	var dir := olla - lz.jugador.position
	dir.y = 0.0
	var salio: bool = lz.lanzar_pagina_ya(0, lz.jugador.position, dir.normalized())
	await _frames(60)
	return salio


func _ids_oferta() -> Array:
	return Tiendas.oferta("sumicio").map(func(f: Dictionary) -> String: return String(f["objeto"]))


static func _dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _dist_tramo(p: Vector3, a: Vector3, b: Vector3) -> float:
	var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
	return Vector2(p.x, p.z).distance_to(q)


func _dist_camino(p: Vector3, puntos: Array) -> float:
	var d := INF
	for i in range(1, puntos.size()):
		d = minf(d, _dist_tramo(p, puntos[i - 1], puntos[i]))
	return d


func _libre(p: Vector3, radio: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = radio
	q.shape = esfera
	q.collision_mask = Terreno3D.CAPA_SOLIDO
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0.0, 0.62, 0.0))
	var mid: Node = _visita()._mid
	var excluir: Array[RID] = []
	for c in mid.find_children("*", "CollisionObject3D", true, false):
		excluir.append((c as CollisionObject3D).get_rid())
	if mid is CollisionObject3D:
		excluir.append((mid as CollisionObject3D).get_rid())
	q.exclude = excluir
	return current_scene.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


const PASO := 0.5

## Lo que se anda desde `desde` sin saltar: inundación de puntos cada PASO sobre las colisiones de verdad (la casilla bloqueada a medias no cuenta como muro).
func _andable(desde: Vector3) -> Dictionary:
	var inicio := Vector2i(roundi(desde.x / PASO), roundi(desde.z / PASO))
	var vistos := {inicio: _suelo(Vector3(inicio.x * PASO, 0.0, inicio.y * PASO)).y}
	var cola: Array[Vector2i] = [inicio]
	while not cola.is_empty():
		var n: Vector2i = cola.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var v: Vector2i = n + d
			if vistos.has(v) or v.x * PASO < 3.0 or v.x * PASO > 50.0 or v.y * PASO < 10.0 or v.y * PASO > 70.0:
				continue
			var p := Vector3(v.x * PASO, 0.0, v.y * PASO)
			var c := Terreno3D.celda_de(p)
			if not Terreno3D.en_mapa(c) or Terreno3D.es_vacio(c) or Terreno3D.es_agua(c):
				continue
			p = _suelo(p)
			if absf(p.y - float(vistos[n])) > 0.6 or not _libre(p, 0.25):
				continue
			vistos[v] = p.y
			cola.append(v)
	return vistos


func _se_llega(pisable: Dictionary, p: Vector3) -> bool:
	return pisable.has(Vector2i(roundi(p.x / PASO), roundi(p.z / PASO)))


# ---- encendida --------------------------------------------------------------------------------------------------------------------

func _encendida() -> void:
	LeccionAgua.activa = true
	await _montar(true)
	var e := Estado.i()
	var mid: Jugador3D = _visita()._mid
	var maq: Node = current_scene.get_node("Maqueta")

	# 1 · La tienda.
	_ok("1 la flag de la economía está puesta", Flags.i().tiene(EconomiaPrueba.FLAG))
	var precios := {}
	for f in Tiendas.oferta("sumicio"):
		precios[f["objeto"]] = [f["precio"], f["quedan"]]
	_ok("1 la tendera ofrece patata y zanahoria a 2, sin fin", precios.get("patata") == [2, -1] and precios.get("zanahoria") == [2, -1], str(precios))
	_ok("1 la carne no se vende", not precios.has("carne_jabali"), str(precios))
	var abiertas: Array = []
	var al_abrir := func(t: String) -> void: abiertas.append(t)
	Tiendas.i().tienda_abierta.connect(al_abrir)
	var casa: Node3D = maq.casas()[3]
	_visita()._entrar(casa, true)
	var sala: Node = _visita()._casas[casa]
	await _mid_en_dentro(Maqueta.punto(sala.centro + Interior.VECINO) + Vector3(0.0, 0.0, 1.0))
	_tecla(KEY_E)
	await _frames(20)
	var ui: TiendaUI = null
	for n in root.find_children("*", "CanvasLayer", true, false):
		if n is TiendaUI:
			ui = n
	_ok("1 la E ante la tendera abre su tienda con las verduras", abiertas == ["sumicio"] and ui != null and ui.abierta
		and ui.oferta().any(func(f: Dictionary) -> bool: return f["objeto"] == "patata")
		and ui.oferta().any(func(f: Dictionary) -> bool: return f["objeto"] == "zanahoria"), str(abiertas))
	Tiendas.i().tienda_abierta.disconnect(al_abrir)
	if ui != null:
		ui.cerrar()
	paused = false
	_visita()._salir()
	await _frames(20)
	var oro := e.oro
	var tenia := e.cuenta("patata")
	_ok("1 comprar una patata resta 2 de oro y la da", Tiendas.comprar("sumicio", "patata") and e.oro == oro - 2 and e.cuenta("patata") == tenia + 1, "oro %d, patatas %d" % [e.oro, e.cuenta("patata")])
	var guardado := e.oro
	e.gastar_oro(e.oro)
	tenia = e.cuenta("zanahoria")
	_ok("1 sin oro no se compra", not Tiendas.comprar("sumicio", "zanahoria") and e.cuenta("zanahoria") == tenia and e.oro == 0)
	e.dar_oro(guardado)

	# 2 · La olla.
	var eco := _eco()
	var olla: Reactivo3D = eco.olla if eco != null else null
	_ok("2 existe la olla del pueblo", olla != null)
	if olla == null:
		return
	var en_olla := olla.global_position
	var oeste := en_olla + Vector3(-1.9, 0.0, 0.45)
	var componente := olla.get_node_or_null("OllaCocina")
	_ok("2 nace apagada, con su componente", componente != null and not olla.is_lit)
	_ok("2 no está entre los braseros que persigue Buscar", not olla.is_in_group(Reactivo3D.GRUPO_BRASERO))
	_ok("2 es sólida: no se atraviesa, y a 1 u ya no choca", not _libre(en_olla, 0.2) and _libre(en_olla + Vector3(-1.2, 0.0, 0.0), 0.25))
	await _mid_en(oeste, 40)
	mid.vida = 30                                          # con la vida llena no se come: otro aviso
	var aviso := Cocina.preparar(mid, "guiso_jabali", true)
	_ok("2 apagada: no se cocina y avisa", aviso == AVISO_OLLA and e.cuenta("patata") >= 1 and e.cuenta("carne_jabali") == 2, aviso)
	_ok("2 apagada: sin pista de Cocinar", PistaProximidad.accion_actual() != "Cocinar", PistaProximidad.accion_actual())
	_tecla(KEY_E)
	await _frames(10)
	var menu: Variant = _lz().menu
	_ok("2 apagada: la E no abre nada", not menu.abierta and not menu.cocina.activa)
	var salio: bool = await _fuego_a(en_olla + Vector3(-3.6, 0.0, 0.0), en_olla)
	_ok("2 una flecha de fuego enciende la olla", salio and olla.is_lit, "salió %s" % salio)
	if not olla.is_lit:
		return
	await _mid_en(oeste, 60)
	_ok("2 encendida: la pista ofrece Cocinar", PistaProximidad.accion_actual() == "Cocinar", PistaProximidad.accion_actual())
	_ok("2 la visita no escribe otra pista encima", String(_visita()._pista.text) == "", String(_visita()._pista.text))
	_tecla(KEY_E)
	await _frames(10)
	_ok("2 la E abre la cocina", menu.abierta and menu.cocina.activa)
	if menu.cocina.activa:
		_tecla(KEY_UP)
		var patatas := e.cuenta("patata")
		_tecla(KEY_ENTER)
		_ok("2 con carne y la patata comprada sale un guiso de jabalí", e.cuenta("guiso_jabali") == 1 and e.cuenta("carne_jabali") == 1 and e.cuenta("patata") == patatas - 1,
			String(menu.cocina.aviso))
		menu.cerrar()
	paused = false

	# 3 · Las setas.
	var setas: Array = eco.setas
	var del_grupo := get_nodes_in_group("recolectable").filter(func(n: Node) -> bool: return eco.is_ancestor_of(n))
	_ok("3 hay cuatro setas recogibles", setas.size() == 4 and del_grupo.size() == 4, str(del_grupo.size()))
	var pisable := _andable(en_olla + Vector3(-1.5, 0.0, 0.0))
	for s in setas:
		var c := Terreno3D.celda_de(s.global_position)
		var llega_andando := _se_llega(pisable, s.global_position)
		_ok("3 la seta de %s está en suelo libre y se llega andando" % c, _libre(s.global_position, 0.3) and llega_andando and s.visible_en_mundo(),
			"libre %s, alcanzable %s" % [_libre(s.global_position, 0.3), llega_andando])
	var antes := e.cuenta("seta")
	for i in [0, 2]:
		var s: Recolectable3D = setas[i]
		await _mid_en(s.global_position + Vector3(0.0, 0.0, 0.9), 40)
		_ok("3 junto a la seta %d la pista ofrece Recoger" % i, PistaProximidad.accion_actual() == "Recoger", PistaProximidad.accion_actual())
		_tecla(KEY_E)
		await _frames(150)
	_ok("3 recoger dos da dos setas", e.cuenta("seta") == antes + 2, "%d → %d" % [antes, e.cuenta("seta")])
	await _mid_en(oeste, 60)
	aviso = Cocina.preparar(mid, "sopa_setas", false)
	_ok("3 con ellas sale la sopa", aviso == "" and e.cuenta("sopa_setas") == 1 and e.cuenta("seta") == antes, aviso)

	# 4 · El sitio.
	var puertas: Array = []
	for c in maq.casas():
		var b: Node3D = maq.bisagra(c)
		puertas.append(b.global_position + Vector3(float(b.get_meta("medio_ancho", 0.45)), 0.0, 0.0))
	puertas.append(_visita()._puerta_torre.global_position + Vector3(0.66, 0.0, 0.0))
	var lec: Node = current_scene.get_node("LeccionAguaExterior")
	var otros: Array = puertas.duplicate()
	for l in lec.lumbres:
		otros.append(l.global_position)
	otros.append(lec.abrevadero.global_position)
	for c in [Maqueta.celda(maq.inicio) + Vector2i(0, 1), maq.celda_guardabosques, maq.celda_gondemunde, Maqueta.CELDA_PENA]:
		otros.append(Maqueta.punto(c))
	var minimo := INF
	for p in otros:
		minimo = minf(minimo, _dist(en_olla, p))
	_ok("4 la olla está a 2 casillas o más de puertas, lumbres, abrevadero y salidas", minimo >= Terreno3D.casilla * 2.0, "la más cercana a %.2f u" % minimo)
	var desde_llegada: Dictionary = maq._alcanzables(Terreno3D.celda_de(maq.inicio.global_position))
	_ok("4 no corta las rutas por casillas: de la llegada al camino de Gondemunde", desde_llegada.has(maq.celda_gondemunde))
	var escolta: Array = [maq.guardia.global_position]
	for p in maq.escolta.get_children():
		escolta.append((p as Node3D).global_position)
	_ok("4 Tipi no pasa por la olla", _dist_camino(en_olla, escolta) > 2.0, "%.2f u" % _dist_camino(en_olla, escolta))
	lec._rejilla.clear()
	var desde: Vector3 = lec._en_suelo(lec.PUERTA)
	var lejos_olla := INF
	var lejos_seta := INF
	var llega := true
	var paradas: Array = []
	for paso in LeccionAgua.PASOS:
		paradas.append(lec._en_suelo(lec.PARADAS[paso]))
	paradas.append(desde)
	var origen := desde
	for meta in paradas:
		var ruta: PackedVector3Array = lec._ruta(origen, meta)
		llega = llega and not ruta.is_empty() and _dist(ruta[ruta.size() - 1], meta) < 1.0
		var puntos: Array = [origen]
		puntos.append_array(Array(ruta))
		lejos_olla = minf(lejos_olla, _dist_camino(en_olla, puntos))
		for s in setas:
			lejos_seta = minf(lejos_seta, _dist_camino(s.global_position, puntos))
		origen = meta
	_ok("4 Marimanta sigue llegando a sus tres paradas y vuelve", llega)
	_ok("4 sus caminos no pasan por la olla ni por las setas", lejos_olla > 1.5 and lejos_seta > 1.0, "olla %.2f u, setas %.2f u" % [lejos_olla, lejos_seta])


## Dentro de una casa el suelo no es el del pueblo: se pone tal cual.
func _mid_en_dentro(p: Vector3) -> void:
	var mid: Jugador3D = _visita()._mid
	var q := Vector3(p.x, mid.position.y, p.z)
	mid.pj.position = q
	mid.position = q
	await _frames(20)


# ---- apagada y sin lección --------------------------------------------------------------------------------------------------------

func _apagada() -> void:
	LeccionAgua.activa = true
	await _montar(false)
	_ok("5 apagada: la visita quita la flag", not Flags.i().tiene(EconomiaPrueba.FLAG))
	_ok("5 apagada: no hay olla ni setas", _eco() == null and get_nodes_in_group("olla_cocina").is_empty()
		and current_scene.find_children("SetaSumicio*", "", true, false).is_empty())
	_ok("5 apagada: la tendera vende lo de antes", _ids_oferta() == ["pocion", "baya", "seta", "antidoto"], str(_ids_oferta()))
	_ok("5 apagada: patata y zanahoria se venden al precio de antes", Tiendas.precio_venta("patata") == 2 and Tiendas.precio_venta("zanahoria") == 2,
		"%d %d" % [Tiendas.precio_venta("patata"), Tiendas.precio_venta("zanahoria")])


func _sin_leccion() -> void:
	LeccionAgua.activa = false
	await _montar(true)
	var eco := _eco()
	var olla: Reactivo3D = eco.olla if eco != null else null
	_ok("6 sin la lección hay olla y setas", olla != null and eco.setas.size() == 4)
	if olla == null:
		return
	var salio: bool = await _fuego_a(olla.global_position + Vector3(-3.6, 0.0, 0.0), olla.global_position)
	_ok("6 sin la lección el fuego también llega a la olla", salio and olla.is_lit, "salió %s" % salio)
