extends "res://herramientas/escenario_base.gd"
## 12/12/2026 · Prueba de la REVISIÓN JUGABLE DE REACTIVOS (escenas/revision_reactivos.gd). TODAS las teclas se mandan como eventos de teclado de
## verdad (Input.parse_input_event), con la escena real y su libro, HUD y menús delante: así se prueba que ninguno se las queda. Con ventana hace
## además una captura en output/matriz_reactivos/revision_jugable.png.
##   godot [--headless] --fixed-fps 30 --path . --script res://herramientas/prueba_revision_reactivos.gd

const RUTA: String = "user://prueba_revision_reactivos.json"


func _pulsar(tecla: Key, ctrl: bool = false, alt: bool = false) -> void:
	for pulsada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = tecla
		ev.physical_keycode = tecla
		ev.pressed = pulsada
		ev.ctrl_pressed = ctrl
		ev.alt_pressed = alt
		Input.parse_input_event(ev)
		await process_frame
		await process_frame
	await avanzar_s(0.5) if not paused else await process_frame


func _rev() -> Node:
	var escena: Node = current_scene if current_scene != null else maqueta
	return escena.get_node_or_null("RevisionReactivos") if escena != null else null


func _escenario() -> void:
	# sin kit_de_pruebas: la escena tiene que traer lo suyo, como cuando la abre Pablo
	if FileAccess.file_exists(RUTA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaMuestrarioReactivos.tscn", true, 3000)
	var rev: Node = maqueta.get_node_or_null("RevisionReactivos")          # sin tipo: el script no declara clase global
	_ok("1 la escena lleva la revisión jugable", rev != null)
	if rev == null:
		return
	rev.ruta_revision = RUTA
	rev.revision = {}
	var n: int = 0
	while not rev._listo and n < 3000:
		await process_frame
		n += 1
	await avanzar_s(1.0)
	_ok("2 hay una pieza por sello", rev.piezas.size() >= 130, str(rev.piezas.size()))
	_ok("3 empieza en la primera pieza, con la jugadora en su casilla", rev.actual == 0 and Terreno3D.celda_de(jugador.global_position) == rev.sitio_de(0),
		"%s en %s" % [str(rev.actual), str(Terreno3D.celda_de(jugador.global_position))])
	# El libro viene escrito: páginas 1, 2 y 3 = flecha de fuego, agua y tierra. Sin `kit_de_pruebas` del armazón no vale: lo comprueba el paso 22.
	print("      paginas: ", Repertoire.paginas if "paginas" in Repertoire else "?")
	var salen: Array = []
	for i in 3:
		lanzador.cooldown_left[i] = 0.0
		if lanzador.tinta != null:
			lanzador.tinta.actual = lanzador.tinta.maxima
		salen.append(lanzador.lanzar_pagina_ya(i, jugador.position, Vector3(1, 0, 0)))
		await avanzar_s(0.8)
	_ok("3b las páginas 1, 2 y 3 lanzan sin escribir nada", salen == [true, true, true], str(salen))
	var lanzados: Array = []
	for e in eventos("hechizo"):
		lanzados.append(String((e as Dictionary).get("elemento", (e as Dictionary).get("rune", ""))))
	print("      hechizos lanzados: ", lanzados)
	await _pulsar(KEY_PAGEDOWN)
	_ok("4 AvPág lleva a la segunda pieza", rev.actual == 1 and Terreno3D.celda_de(jugador.global_position) == rev.sitio_de(1), str(rev.actual))
	_ok("5 el panel dice qué pieza es y lo medido", rev._hud.text.contains(String(rev.piezas[1]["titulo"])) and rev._hud.text.contains("Fuego:"))
	await _pulsar(KEY_PAGEDOWN)
	await _pulsar(KEY_PAGEUP)
	_ok("6 AvPág y RePág: vuelve a la segunda", rev.actual == 1, str(rev.actual))
	await _pulsar(KEY_RIGHT, false, true)
	_ok("7 Alt+→ avanza", rev.actual == 2, str(rev.actual))
	await _pulsar(KEY_LEFT, false, true)
	_ok("8 Alt+← retrocede", rev.actual == 1, str(rev.actual))
	if DisplayServer.get_name() != "headless":
		await avanzar_s(1.0)
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://output/matriz_reactivos/revision_jugable.png"))
	# --- veredicto, todo con teclas ---
	await _pulsar(KEY_ENTER)
	_ok("9 Intro abre el veredicto y pausa", rev._abierto and paused)
	await _pulsar(KEY_ESCAPE)
	_ok("10 Esc lo cierra, reanuda y no abre el menú de pausa", not rev._abierto and not paused)
	await _pulsar(KEY_ENTER)
	await _pulsar(KEY_2)
	_ok("11 la tecla 2 elige «A cambiar»", rev._abierto and rev._decision == "cambiar", rev._decision)
	await _pulsar(KEY_ENTER, true)
	_ok("12 Ctrl+Intro sin comentario no guarda", rev._abierto and rev._mensaje.text != "")
	await _pulsar(KEY_TAB)
	_ok("13 Tab lleva al comentario", rev._caja.has_focus())
	rev.poner_comentario("prueba automática")
	await _pulsar(KEY_TAB)
	_ok("14 Tab sale del comentario", not rev._caja.has_focus())
	await _pulsar(KEY_ENTER, true)
	_ok("15 Ctrl+Intro guarda y reanuda", not rev._abierto and not paused)
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA)) if FileAccess.file_exists(RUTA) else null
	var id: String = String(rev.piezas[1]["id"])
	_ok("16 queda en puzles_juego del archivo", j is Dictionary and String(((j as Dictionary)["puzles_juego"] as Dictionary).get(id, {}).get("decision", "")) == "cambiar")
	await _pulsar(KEY_PAGEDOWN)
	await _pulsar(KEY_ENTER)
	await _pulsar(KEY_1)
	await _pulsar(KEY_ENTER)
	_ok("17 1 e Intro: aceptada la tercera", not rev._abierto and rev.decision_de(String(rev.piezas[2]["id"])) == "aceptado")
	await _pulsar(KEY_PAGEUP)
	await _pulsar(KEY_PAGEUP)
	await _pulsar(KEY_HOME)
	_ok("18 Inicio salta las dos ya revisadas", rev.actual == 3, str(rev.actual))
	# --- F5: recarga y vuelve a la misma pieza ---
	current_scene = maqueta          # el armazón cuelga la escena de la raíz a mano; en el juego es la escena actual, y F5 recarga «la escena actual»
	var antes: int = rev.get_instance_id()
	await _pulsar(KEY_F5)
	n = 0
	while n < 3000:
		await process_frame
		n += 1
		var r2: Node = _rev()
		if r2 != null and r2.get_instance_id() != antes and bool(r2.get("_listo")):
			break
	var rev2: Node = _rev()
	_ok("19 F5 recarga el nivel", rev2 != null and rev2.get_instance_id() != antes)
	if rev2 != null and rev2.get_instance_id() != antes:
		await avanzar_s(1.0)
		_ok("20 y vuelve a la misma pieza", int(rev2.actual) == 3, str(rev2.actual))
		await _pulsar(KEY_PAGEDOWN)
		_ok("21 las teclas siguen yendo tras recargar", int(rev2.actual) == 4, str(rev2.actual))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
