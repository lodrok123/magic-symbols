extends RefCounted
## Las comprobaciones de un nivel `sin_hechizos` (la ciudad), comunes a prueba_terrafina_plaza y prueba_terrafina_casa_mid. No se lanza solo.
## Pulsa de verdad las entradas de lanzar, como haría la jugadora: `t` es la prueba (un escenario_base).


static func comprobar(t: SceneTree) -> void:
	var lz: Lanzador3D = t.get("lanzador")
	# Una página que en otro nivel saldría: si aquí no sale nada, no es porque estuviera vacía.
	lz.select_page(0)
	lz.clear_sequence()
	lz.place_element("agua")
	lz.place_sigil("suelo")
	lz.cooldown_left[0] = 0.0
	lz.tinta.actual = lz.tinta.maxima
	await t.call("avanzar", 10)
	var estados := _estados()
	var visto := {"apuntando": false, "tinta": lz.tinta.maxima, "recarga": 0.0}

	# Hueco 1 mantenido y apuntando con el ratón, clic para disparar, soltar; luego los huecos 2 y 3 (toque corto).
	for tecla: Key in [KEY_1, KEY_1, KEY_2, KEY_3]:
		t.call("_tecla", tecla, true)
		for i in 15:
			await t.process_frame
			_mirar(t, lz, visto)
		for pulsado: bool in [true, false]:
			var clic := InputEventMouseButton.new()
			clic.button_index = MOUSE_BUTTON_LEFT
			clic.position = Vector2(760.0, 300.0)
			clic.pressed = pulsado
			Input.parse_input_event(clic)
			await t.process_frame
			_mirar(t, lz, visto)
		t.call("_tecla", tecla, false)
		for i in 10:
			await t.process_frame
			_mirar(t, lz, visto)
	t.call("_ok", "6 con las teclas de hechizo no se apunta", not bool(visto["apuntando"]))
	t.call("_ok", "6 no sale ningún hechizo: no corre ninguna recarga", float(visto["recarga"]) == 0.0, str(visto))
	t.call("_ok", "6 la tinta no baja", float(visto["tinta"]) >= lz.tinta.maxima - 0.01, "%.1f de %.1f" % [visto["tinta"], lz.tinta.maxima])
	t.call("_ok", "6 no cambia ninguna casilla de estado", _estados() == estados, "%s → %s" % [estados, _estados()])

	var tira: Object = lz.get("_page_hud")
	t.call("_ok", "6 la tira de hechizos no está: ni huecos ni nombre", (tira.get("nombres_pintados") as Array).is_empty() and String(tira.get("ultimo_nombre")) == "",
		"%s «%s»" % [tira.get("nombres_pintados"), tira.get("ultimo_nombre")])
	var hud: Object = t.get_first_node_in_group("hud_eow")
	t.call("_ok", "6 sin tinta en pantalla; la vida y el círculo de consumibles (Q/R) se quedan", hud != null and not hud.get("_tinta").visible and hud.get("_circulo").visible and hud.get("_vida").visible)

	# Los objetos de la rueda (G) tampoco se lanzan, y no se gastan. El fruto chispa es un lanzable de verdad: en otro nivel saldría.
	var e: Estado = Estado.i()
	var tenia: int = e.cuenta("fruto_chispa")
	var rueda_antes: Array = e.rueda.duplicate()
	var elegido_antes: int = e.rueda_elegido
	e.agregar("fruto_chispa", 1)
	e.poner_en_rueda("fruto_chispa", 0)
	e.elegir_hueco(0)
	var jug: Jugador3D = t.get("jugador") as Jugador3D
	t.call("_ok", "6 el objeto de prueba se podría lanzar: no es la rueda vacía lo que lo impide", Lanzables.motivo_no("fruto_chispa") == "", Lanzables.motivo_no("fruto_chispa"))
	await _pulsar(t, KEY_G)
	var en_vuelo: int = 0
	for n: Node in jug.mundo.get_children():
		if n is Lanzable3D:
			en_vuelo += 1
	t.call("_ok", "6 la G no lanza el objeto de la rueda", en_vuelo == 0, "%d en vuelo" % en_vuelo)
	t.call("_ok", "6 por código tampoco sale", jug.lanzar_objeto(jug.position + Vector3(3.0, 0.0, 0.0)) == null)
	t.call("_ok", "6 el objeto no se gasta", e.cuenta("fruto_chispa") == tenia + 1, "%d, tenía %d" % [e.cuenta("fruto_chispa"), tenia])
	e.quitar("fruto_chispa")
	e.rueda = rueda_antes
	e.rueda_elegido = elegido_antes
	await t.call("avanzar", 30)

	# El libro de hechizos (T) no se abre; las páginas de anotaciones y la bolsa, sí.
	await _pulsar(t, KEY_T)
	t.call("_ok", "6 el libro de hechizos no se abre", not lz.libro_abierto() and not lz.libro_nuevo_abierto() and not t.paused)
	await _pulsar(t, KEY_ESCAPE if lz.libro_abierto() or lz.libro_nuevo_abierto() else KEY_NONE)
	var menu: MenuPestanas = lz.menu
	for par: Array in [["misiones", KEY_J], ["mapa", KEY_M], ["bolsa", KEY_I]]:
		await _pulsar(t, par[1])
		var abierta: bool = menu.abierta
		if par[0] == "misiones":
			t.call("_ok", "6 la cinta Glifos no abre nada ni cierra las páginas", not menu.ir_a_glifos() and menu.abierta and not lz.libro_nuevo_abierto())
		menu.cerrar()
		await t.call("avanzar", 30)
		t.call("_ok", "6 %s se abre en la ciudad" % par[0], abierta)


static func _pulsar(t: SceneTree, tecla: Key) -> void:
	if tecla == KEY_NONE:
		return
	t.call("_tecla", tecla, true)
	await t.process_frame
	t.call("_tecla", tecla, false)
	for i in 10:
		await t.process_frame


static func _mirar(t: SceneTree, lz: Lanzador3D, visto: Dictionary) -> void:
	visto["apuntando"] = bool(visto["apuntando"]) or lz.modo_lanzar or lz.conjurando
	visto["tinta"] = minf(float(visto["tinta"]), lz.tinta.actual)
	visto["recarga"] = maxf(float(visto["recarga"]), float(lz.cooldown_left[0]))


static func _estados() -> Array:
	return [Terreno3D.estados.cuantas(EstadosSuelo3D.MOJADA), Terreno3D.estados.cuantas(EstadosSuelo3D.QUEMADA)]
