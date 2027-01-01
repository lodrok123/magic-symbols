extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · PtTapadera, el nivel de prueba de la tapadera de metal: carga sin avisos, seis zonas con sus goblins y materiales, todas se alcanzan andando desde el inicio, el kit
## trae fuego, agua, flecha y haz, `caliente=si` llega al escudo, los de IA no la ven desde la zona anterior ni salen de la suya, Alt+F6 repone la zona (sin nodos sueltos),
## Alt+F2 apaga y enciende el calentarse y al salir queda como estaba. 28/12: la sala enciende el chorro corto y mantenido (Alt+F10 alterna los dos) y al salir los restaura.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_tapadera.gd
## 01/01/2027: en el caso 10 el ratón sigue al goblin cada fotograma (el chorro gira hacia el ratón desde el 31/12). Con `-- raton_quieto` se deja como antes,
## para medir cuánto se va el chorro con el ratón parado (el 01/01, hasta 56° en 5 s, y no suelta la tapadera).

const RUTA: String = "res://escenas/PruebaPtTapadera.tscn"
## Por zona: tapaderas de metal, escudos de madera, sin escudo (guerrero), arqueros, quietos.
const ESPERADO: Array = [[1, 0, 0, 0, 1], [1, 0, 0, 0, 1], [1, 0, 2, 0, 3], [1, 0, 0, 0, 0], [1, 1, 0, 0, 2], [1, 1, 0, 1, 0]]


func _alt(tecla: Key) -> void:
	for pulsada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = tecla
		ev.physical_keycode = tecla
		ev.alt_pressed = true
		ev.pressed = pulsada
		Input.parse_input_event(ev)
	await avanzar(4)


func _vivos() -> Array:
	return get_nodes_in_group("combate3d").filter(func(g: Node) -> bool: return g is Combate3D and not (g as Combate3D).muerto and not g.is_queued_for_deletion())


func _de_zona(zona: Rect2i) -> Array:
	return _vivos().filter(func(g: Combate3D) -> bool: return zona.has_point(Terreno3D.celda_de(g.casa)))


func _cuenta(zona: Rect2i) -> Array:
	var r: Array = [0, 0, 0, 0, 0]
	for g in _de_zona(zona):
		var c: Combate3D = g
		if c.escudo != null:
			r[0 if c.escudo.material == "metal" else 1] += 1
		elif c.arquero:
			r[3] += 1
		else:
			r[2] += 1
		if c.quieto:
			r[4] += 1
	return r


## Casillas pisables alcanzables desde `desde` andando en cruz.
func _alcanzables(desde: Vector2i) -> Dictionary:
	var vistas: Dictionary = {desde: true}
	var cola: Array = [desde]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var s: Vector2i = c + d
			if not vistas.has(s) and Terreno3D.en_mapa(s) and not Terreno3D.bloqueada(s) and Terreno3D.pisable(s, 0, true, 1, false):
				vistas[s] = true
				cola.append(s)
	return vistas


func _censo() -> Array:
	return [_vivos().size(), get_nodes_in_group("combate3d").size(), (maqueta.get("_goblins") as Array).size(),
		maqueta.get_children().filter(func(n: Node) -> bool: return n is Pj3D and not n.is_queued_for_deletion()).size(),
		maqueta.get_children().filter(func(n: Node) -> bool: return n is Combate3D and not n.is_queued_for_deletion()).size()]


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var antes: Variant = (Escudo3D as Script).get(&"METAL_SE_CALIENTA")
	var haz_antes: Array = [Hechizo.HAZ_CORTO, Hechizo.HAZ_MANTENIDO]
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return
	_ok("1 la sala enciende el chorro corto y mantenido", Hechizo.HAZ_CORTO and Hechizo.HAZ_MANTENIDO and haz_antes == [true, true], str(haz_antes))      # 30/12: los dos vienen encendidos de serie
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("1 el nodo Puzles no avisa de piezas malas", z != null and (z.avisos as Array).is_empty(), str(z.avisos) if z != null else "sin Puzles")
	var nodo: Node = maqueta.get_node_or_null("Tapadera")
	var atajos: AtajosPlaytest = maqueta.get_node_or_null("AtajosPlaytest") as AtajosPlaytest
	_ok("1 están los mandos del nivel y las seis zonas", nodo != null and atajos != null and atajos.salas.size() == 6, str(atajos.salas.size()) if atajos != null else "")
	if nodo == null or atajos == null or atajos.salas.size() != 6:
		return
	var zonas: Array = atajos.salas.map(func(s: Dictionary) -> Rect2i: return s["rect"])
	for i in range(6):
		var r: Array = _cuenta(zonas[i])
		_ok("2 zona %d: metal, madera, sin escudo, arqueros, quietos = %s" % [i + 1, str(r)], r == ESPERADO[i], "esperado %s" % str(ESPERADO[i]))
	var inicio: Vector2i = celda_jugador()
	var vistas: Dictionary = _alcanzables(inicio)
	for i in range(6):
		var e: Vector2i = AtajosPlaytest.entrada(zonas[i])
		_ok("3 la zona %d se alcanza andando desde el inicio" % [i + 1], e.x >= 0 and vistas.has(e), "%s -> %s" % [inicio, e])
	_ok("4 el kit trae fuego, agua, flecha y haz", Repertoire.element_active("fuego") and Repertoire.element_active("agua") and Repertoire.sigil_active("flecha") and Repertoire.sigil_active("haz"),
		"%s · %s" % [Repertoire.active_elements(), Repertoire.active_sigils()])

	# `caliente=si`
	var vapor: Array = _de_zona(zonas[1])
	var calientes: Array = _vivos().filter(func(g: Combate3D) -> bool: return g.escudo != null and g.escudo.get("mantener_caliente") == true)
	_ok("5 `caliente=si` llega al escudo de la zona 2, y solo a ese", vapor.size() == 1 and calientes == vapor, "%d calientes" % calientes.size())
	await avanzar_s(1.0)
	if vapor.size() == 1 and vapor[0].escudo.get("calor") != null:
		_ok("5 la de la zona 2 está al rojo", float(vapor[0].escudo.get("calor")) >= 0.7, str(vapor[0].escudo.get("calor")))
	else:
		_aviso("5 Escudo3D aún no tiene `calor`")

	# desde la zona anterior, los de IA no la ven (ella al pie del muro que separa, junto al paso)
	for i in [3, 5]:
		var zona: Rect2i = zonas[i]
		var borde: int = zona.end.y + 1
		var paso: int = -1
		for x in range(zona.position.x, zona.end.x):
			if not Terreno3D.bloqueada(Vector2i(x, zona.end.y)):
				paso = x
				break
		colocar_jugador(Vector2i(paso, borde))
		await avanzar_s(2.0)
		var la_ven: Array = _de_zona(zona).filter(func(g: Combate3D) -> bool: return g.objetivo != null)
		_ok("6 zona %d: desde la anterior no la ven" % [i + 1], paso >= 0 and la_ven.is_empty(), "paso x=%d · %d la ven" % [paso, la_ven.size()])

	# no salen de su zona
	var ia: Array = _de_zona(zonas[3])
	if ia.size() == 1:
		var g: Combate3D = ia[0]
		var dentro: Vector3 = g.position
		g.position = Terreno3D.centro_de(Vector2i(9, zonas[3].end.y + 2), g.position.y)
		await avanzar(3)
		_ok("6 un goblin con IA que se sale de su zona vuelve dentro", (zonas[3] as Rect2i).has_point(Terreno3D.celda_de(g.position)), "%s -> %s" % [Terreno3D.celda_de(dentro), Terreno3D.celda_de(g.position)])

	await _probar_soltar(nodo, zonas[0])

	# reponer
	for i in [2, 5]:
		await _probar_reponer(nodo, zonas[i], i)

	# el interruptor
	if antes == null:
		_aviso("7 Escudo3D aún no tiene METAL_SE_CALIENTA")
		_ok("7 Escudo3D tiene METAL_SE_CALIENTA", false)
	else:
		await _alt(KEY_F2)
		_ok("7 Alt+F2 apaga el calentarse", (Escudo3D as Script).get(&"METAL_SE_CALIENTA") != antes and String((nodo.get("_titulo") as Label).text).contains(": NO"))
		await _alt(KEY_F2)
		_ok("7 Alt+F2 otra vez lo enciende", (Escudo3D as Script).get(&"METAL_SE_CALIENTA") == antes)
		await _alt(KEY_F2)
	var titulo: Label = nodo.get("_titulo") as Label
	_ok("7 el panel pide mantener la tecla y dice Alt+F10: SÍ", titulo.text.contains("Mantén la tecla del chorro para calentar") and titulo.text.contains("Alt+F10 chorro corto y mantenido: SÍ"), titulo.text)
	await _alt(KEY_F10)
	_ok("7 Alt+F10 apaga los dos", not Hechizo.HAZ_CORTO and not Hechizo.HAZ_MANTENIDO and titulo.text.contains("mantenido: NO"))
	await _alt(KEY_F10)
	_ok("7 Alt+F10 otra vez los enciende", Hechizo.HAZ_CORTO and Hechizo.HAZ_MANTENIDO)
	maqueta.queue_free()
	await avanzar(5)
	_ok("8 al salir del nivel queda como estaba", (Escudo3D as Script).get(&"METAL_SE_CALIENTA") == antes)
	_ok("8 y el chorro corto y mantenido también", [Hechizo.HAZ_CORTO, Hechizo.HAZ_MANTENIDO] == haz_antes, str([Hechizo.HAZ_CORTO, Hechizo.HAZ_MANTENIDO]))


func _probar_reponer(nodo: Node, zona: Rect2i, i: int) -> void:
	colocar_jugador(AtajosPlaytest.entrada(zona))
	await avanzar(10)
	var censo: Array = _censo()
	var cuenta: Array = _cuenta(zona)
	var viejos: Array = _de_zona(zona)
	(viejos[0] as Combate3D).receive_damage(9999.0)
	await avanzar_s(1.0)
	_ok("9 zona %d: matado uno" % [i + 1], _de_zona(zona).size() == viejos.size() - 1, "%d de %d" % [_de_zona(zona).size(), viejos.size()])
	jugador.set("vida", 10.0)
	await _alt(KEY_F6)
	await avanzar_s(1.0)
	_ok("9 zona %d: Alt+F6 repone los mismos" % [i + 1], _cuenta(zona) == cuenta and _censo() == censo, "%s %s · antes %s %s" % [_cuenta(zona), _censo(), cuenta, censo])
	_ok("9 zona %d: y devuelve la vida" % [i + 1], is_equal_approx(float(jugador.get("vida")), Estado.i().vida_max))
	await _alt(KEY_F6)
	await _alt(KEY_F6)
	await avanzar_s(1.0)
	_ok("9 zona %d: dos veces seguidas, sin nodos de más" % [i + 1], _cuenta(zona) == cuenta and _censo() == censo, "%s %s" % [_cuenta(zona), _censo()])
	var nombres: Array = _de_zona(zona).map(func(g: Combate3D) -> String: return String(g.name))
	_ok("9 zona %d: los nuevos se llaman como su pieza" % [i + 1], nombres.all(func(n: String) -> bool: return not n.contains("@") and not n.ends_with("_fuera")), str(nombres))


## Pone el ratón encima del goblin (el punto de pantalla donde cae ahora mismo con la cámara que hay).
func _raton_sobre(g: Node3D) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * lanzador.camara.unproject_position(Vector3(g.position.x, float(jugador.call("y_pies_actual")), g.position.z))
	ev.global_position = ev.position
	Input.parse_input_event(ev)


## De punta a punta: el haz de fuego sostenido de verdad sobre la de la zona 1 la suelta, el panel lo dice y Alt+F6 quita la tapadera del suelo.
func _probar_soltar(nodo: Node, zona: Rect2i) -> void:
	var g: Combate3D = _de_zona(zona)[0]
	colocar_jugador(Terreno3D.celda_de(g.position) + Vector2i(0, 2))
	await avanzar_s(1.0)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("linea_x")
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	_raton_sobre(g)
	await avanzar(2)
	_tecla(KEY_1, true)
	await avanzar(3)
	_tecla(KEY_1, false)
	var n: int = 0
	while lanzador._haz_sost.is_empty() and n < 120:
		await process_frame
		n += 1
	_tecla(KEY_1, true)
	n = 0
	var desvio_max: float = 0.0
	while g.escudo.estado != "suelto" and n < 150:
		# 01/01/2027: desde el 31/12 el chorro sostenido gira hacia el ratón (`Hechizo.HAZ_GIRA`). La cámara se mueve un poco al lanzar, así que un punto de
		# pantalla puesto una sola vez deja de caer sobre el goblin y el chorro se iba girando fuera de él: el ratón se lleva encima del goblin cada fotograma,
		# como hace quien apunta (igual que prueba_haz_giro).
		if not OS.get_cmdline_user_args().has("raton_quieto"):
			_raton_sobre(g)
		await process_frame
		n += 1
		if not lanzador._haz_sost.is_empty():
			var hacia: Vector3 = g.position - (lanzador._haz_sost["origen"] as Vector3)
			hacia.y = 0.0
			desvio_max = maxf(desvio_max, rad_to_deg((lanzador._haz_sost["dir"] as Vector3).angle_to(hacia)))
	_tecla(KEY_1, false)
	_ok("10 el haz de fuego sostenido suelta la tapadera de la zona 1", g.escudo.estado == "suelto", "%s · %.1f s · desvío máximo del chorro respecto al goblin %.0f°" % [g.escudo.estado, n / 30.0, desvio_max])
	await avanzar_s(1.0)
	var caidas: Array = nodo.call("tapaderas_caidas")
	var texto: String = (nodo.get("_estado") as Label).text
	_ok("10 la tapadera está en el suelo y el panel dice que quema", caidas.size() == 1 and texto.contains("en el suelo, quema"), "%d · %s" % [caidas.size(), texto])
	await _alt(KEY_F6)
	await avanzar_s(1.0)
	var nueva: Array = _de_zona(zona)
	_ok("10 Alt+F6: otra vez con la tapadera en el brazo y ninguna en el suelo", nueva.size() == 1 and nueva[0].escudo.estado == "entero" and (nodo.call("tapaderas_caidas") as Array).is_empty()
		and (nodo.get("_estado") as Label).text.contains("en el brazo"), (nodo.get("_estado") as Label).text)