extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · PtEscudos, el nivel de prueba del bloqueo con escudo: carga, tiene sus seis goblins (tres de madera y tres de metal, los de metal espadachines) en cuatro zonas, Alt+F5 alterna
## las animaciones de bloqueo y al salir quedan como estaban; y el haz SOSTENIDO de verdad (teclas y ratón) planta la guardia del de metal y la suelta al acabar.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_escudos.gd

const RUTA: String = "res://escenas/PruebaPtEscudos.tscn"


func _alt_f5() -> void:
	for pulsada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_F5
		ev.physical_keycode = KEY_F5
		ev.alt_pressed = true
		ev.pressed = pulsada
		Input.parse_input_event(ev)
	await avanzar(3)


## Apunta con el ratón a `meta`, lanza el haz con la tecla 1 y la vuelve a mantener para sostenerlo, como la jugadora.
func _sostener_haz(elemento: String, meta: Vector3) -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.place_sigil("linea_x")
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	var p: Vector2 = lanzador.camara.unproject_position(Vector3(meta.x, float(jugador.call("y_pies_actual")), meta.z))
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * p
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	await avanzar(2)
	_tecla(KEY_1, true)
	await avanzar(3)
	_tecla(KEY_1, false)
	var n: int = 0
	while lanzador._haz_sost.is_empty() and n < 120:
		await process_frame
		n += 1
	if lanzador._haz_sost.is_empty():
		return false
	_tecla(KEY_1, true)
	await avanzar(2)
	return not lanzador._haz_sost.is_empty() and bool(lanzador._haz_sost["activo"])


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var antes: bool = Escudo3D.BLOQUEO_NUEVO
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("1 el nodo Puzles no avisa de piezas malas", z != null and (z.avisos as Array).is_empty(), str(z.avisos) if z != null else "sin Puzles")
	var nodo: Node = maqueta.get_node_or_null("Escudos")
	_ok("1 está el interruptor del nivel", nodo != null)
	var goblins: Array = []
	for n in get_nodes_in_group("combate3d"):
		var g: Combate3D = n as Combate3D
		if g != null and not g.muerto and g.escudo != null:
			goblins.append(g)
	var madera: Array = goblins.filter(func(g: Combate3D) -> bool: return g.escudo.material == "madera" and g.pj.id == "goblin_warrior_chibi")
	var metal: Array = goblins.filter(func(g: Combate3D) -> bool: return g.escudo.material == "metal" and g.pj.id == "goblin_tapadero")
	_ok("2 tres de madera (guerrero) y tres de metal (el de la tapadera)", goblins.size() == 6 and madera.size() == 3 and metal.size() == 3, "%d · %d · %d" % [goblins.size(), madera.size(), metal.size()])
	_ok("2 todos conocen a la jugadora (sin ella `calentar` no hace nada)", goblins.all(func(g: Combate3D) -> bool: return g.jugador != null))
	var zonas: Array = [Rect2i(3, 34, 13, 13), Rect2i(3, 24, 13, 9), Rect2i(3, 14, 13, 9), Rect2i(3, 2, 13, 11)]
	var esperado: Array = [[1, 0, 1], [0, 1, 1], [1, 1, 2], [1, 1, 0]]
	for i in range(4):
		var en_zona := func(g: Combate3D) -> bool: return (zonas[i] as Rect2i).has_point(Terreno3D.celda_de(g.position))
		var a: int = madera.filter(en_zona).size()
		var b: int = metal.filter(en_zona).size()
		var q: int = goblins.filter(en_zona).filter(func(g: Combate3D) -> bool: return g.quieto).size()
		_ok("2 zona %d: %d madera, %d metal, %d quietos" % [i + 1, a, b, q], a == int(esperado[i][0]) and b == int(esperado[i][1]) and q == int(esperado[i][2]))
	var juntos: Array = goblins.filter(func(g: Combate3D) -> bool: return (zonas[2] as Rect2i).has_point(Terreno3D.celda_de(g.position)))
	_ok("2 los dos de la zona 3, separados al menos 2 casillas", juntos.size() == 2 and Vector2(Terreno3D.celda_de(juntos[0].position)).distance_to(Vector2(Terreno3D.celda_de(juntos[1].position))) >= 2.0)
	_ok("3 dentro del nivel, el bloqueo nuevo", Escudo3D.BLOQUEO_NUEVO)
	# el haz de verdad sobre el de metal quieto (zona 2), desde una casilla por delante
	var m2: Array = metal.filter(func(g: Combate3D) -> bool: return Terreno3D.celda_de(g.position) == Vector2i(9, 27))
	if m2.size() == 1:
		var g: Combate3D = m2[0]
		colocar_jugador(Vector2i(9, 29))
		await avanzar_s(1.0)
		var sostiene: bool = await _sostener_haz("fuego", g.position)
		_ok("3 el haz de fuego se sostiene (kit demo)", sostiene)
		var visto: bool = false
		for _i in range(40):
			await process_frame
			visto = visto or g.pj.animacion_actual == Escudo3D.ESTADO_AGUANTA
		_ok("3 con el haz sostenido de frente el goblin de metal aguanta con su bucle", visto, "%s · aguanta %s · receptores %s" % [g.pj.animacion_actual, g.escudo.esta_aguantando(), str((lanzador._haz_sost.get("receptores_calor", {}) as Dictionary).size())])
		_tecla(KEY_1, false)
		await avanzar_s(1.0)
		_ok("3 al soltar el haz deja la guardia", not g.escudo.esta_aguantando() and g.pj.animacion_actual != Escudo3D.ESTADO_AGUANTA and g.escudo.estado == "entero", "%s · %s" % [g.pj.animacion_actual, g.escudo.estado])
	await _alt_f5()
	_ok("4 Alt+F5: el bloqueo de antes", not Escudo3D.BLOQUEO_NUEVO and String((nodo.get("_rotulo") as Label).text).contains("DE ANTES"))
	await _alt_f5()
	_ok("4 Alt+F5 otra vez: el nuevo", Escudo3D.BLOQUEO_NUEVO and String((nodo.get("_rotulo") as Label).text).contains("NUEVO"))
	await _alt_f5()
	maqueta.queue_free()
	await avanzar(5)
	_ok("5 al salir del nivel queda como estaba", Escudo3D.BLOQUEO_NUEVO == antes)
