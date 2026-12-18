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
	var guion: GDScript = load("res://escenas/revision_reactivos.gd")
	guion.set("ruta_de_prueba", RUTA)          # antes de cargar: la lista se filtra al leer (las aceptadas de verdad no cuentan aquí)
	await cargar("res://escenas/PruebaMuestrarioReactivos.tscn", true, 3000)
	var rev: Node = maqueta.get_node_or_null("RevisionReactivos")          # sin tipo: el script no declara clase global
	_ok("1 la escena lleva la revisión jugable", rev != null)
	if rev == null:
		return
	_ok("1b la prueba usa su propio archivo de revisión", String(rev.ruta_revision) == RUTA, String(rev.ruta_revision))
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
	# RF01: el inspector en el panel. La primera pieza (l_seta) tiene código propio; se busca un sello que sí sea un Reactivo3D.
	var con_papeles: int = -1
	for k in range(rev.piezas.size()):
		if rev.reactivo_de(k) != null:
			con_papeles = k
			break
	_ok("3c hay al menos un sello que es un Reactivo3D", con_papeles >= 0, str(con_papeles))
	if con_papeles >= 0:
		var ti: String = rev.texto_inspector(con_papeles)
		_ok("3d el inspector dice sus papeles, su material y qué pasa con fuego, agua y tierra",
			ti.contains("de serie:") and ti.contains("material:") and ti.contains("con fuego:") and ti.contains("con agua:") and ti.contains("con tierra:"), ti.replace("\n", " | "))
	await _pulsar(KEY_INSERT)
	_ok("3e Insert enseña el inspector en el panel", bool(rev.inspector_activo) and String(rev._hud.text).contains("INSPECTOR"))
	await _pulsar(KEY_INSERT)
	_ok("3f y otra vez lo quita", not bool(rev.inspector_activo) and not String(rev._hud.text).contains("INSPECTOR"))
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
	# Escribir de verdad, tecla a tecla, con las letras que el juego usa para otras cosas (E usar, B bolsa, H libro, M mapa, espacio, 1-3 páginas…).
	var texto_tecleado: String = "ebhm qrfc 123 wasd"
	for ch in texto_tecleado:
		var tecla_ch: Key = KEY_SPACE if ch == " " else OS.find_keycode_from_string(ch.to_upper())
		for pulsada in [true, false]:
			var evk := InputEventKey.new()
			evk.keycode = tecla_ch
			evk.physical_keycode = tecla_ch
			evk.unicode = ch.unicode_at(0) if pulsada else 0
			evk.pressed = pulsada
			Input.parse_input_event(evk)
			await process_frame
	await process_frame
	_ok("13b en el comentario se escriben todas las letras", String(rev._caja.text) == texto_tecleado, "«%s»" % String(rev._caja.text))
	await _pulsar(KEY_BACKSPACE)
	await _pulsar(KEY_ENTER)
	_ok("13b2 retroceso borra e Intro salta de línea sin guardar", String(rev._caja.text) == texto_tecleado.left(-1) + "\n" and rev._abierto, "«%s»" % String(rev._caja.text))
	_ok("13c y el juego sigue en pausa con el panel abierto", rev._abierto and paused)
	rev.poner_comentario("prueba automática")
	await _pulsar(KEY_TAB)
	_ok("14 Tab sale del comentario", not rev._caja.has_focus())
	await _pulsar(KEY_ENTER, true)
	_ok("15 Ctrl+Intro guarda y reanuda", not rev._abierto and not paused)
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA)) if FileAccess.file_exists(RUTA) else null
	var id: String = String(rev.piezas[1]["id"])
	_ok("16 queda en puzles_juego del archivo", j is Dictionary and String(((j as Dictionary)["puzles_juego"] as Dictionary).get(id, {}).get("decision", "")) == "cambiar")
	await _pulsar(KEY_PAGEDOWN)
	var id_tercera: String = String(rev.piezas[2]["id"])
	var id_cuarta: String = String(rev.piezas[3]["id"])
	var total_antes: int = rev.piezas.size()
	await _pulsar(KEY_ENTER)
	await _pulsar(KEY_1)
	await _pulsar(KEY_ENTER)
	_ok("17 1 e Intro: aceptada la tercera", not rev._abierto and rev.decision_de(id_tercera) == "aceptado")
	_ok("17b la aceptada sale de la lista y se pasa a la siguiente", rev.piezas.size() == total_antes - 1 and int(rev.aceptadas) == 1
		and String(rev.piezas[rev.actual]["id"]) == id_cuarta and Terreno3D.celda_de(jugador.global_position) == rev.sitio_de(rev.actual),
		"%d piezas, actual %s" % [rev.piezas.size(), String(rev.piezas[rev.actual]["id"])])
	await _pulsar(KEY_PAGEUP)
	await _pulsar(KEY_PAGEUP)
	await _pulsar(KEY_HOME)
	_ok("18 Inicio salta la que tiene veredicto", String(rev.piezas[rev.actual]["id"]) == id_cuarta, String(rev.piezas[rev.actual]["id"]))
	# --- demostración automática: al llegar, la pieza recibe sola su estímulo y reacciona ---
	var puzles: Node = maqueta.get_node_or_null("Puzles")
	var casos: Dictionary = {"seto": ["fuego", "is_lit"], "cofre": ["E", "es_abierto"], "pulsador_agua": ["agua", "activo"]}
	for id_caso in casos:
		var idx: int = -1
		for i in rev.piezas.size():
			if String(rev.piezas[i]["id"]) == id_caso:
				idx = i
		var nodo: Node = puzles.call("nodo", id_caso) if puzles != null else null
		var antes_demo: Variant = nodo.get(casos[id_caso][1]) if nodo != null else null
		rev.ir_a(idx)
		await avanzar_s(4.0)
		var ahora_demo: Variant = nodo.get(casos[id_caso][1]) if nodo != null and is_instance_valid(nodo) else "consumida"
		_ok("18b demostración sola en `%s`: se lanza %s y la pieza reacciona" % [id_caso, casos[id_caso][0]],
			idx >= 0 and String(rev.demo_ultima) == String(casos[id_caso][0]) and antes_demo == false and ahora_demo != false,
			"lanzado=%s %s: %s → %s" % [rev.demo_ultima, casos[id_caso][1], str(antes_demo), str(ahora_demo)])
	# --- 13/12: demostración PROPIA del sello (varios pasos: empujar, toque de agua…), libro propio y la línea «Qué probar» ---
	var propias: Dictionary = {"colgante_balanza": ["bajada", 5.0], "puente_zarcillos": ["tendido", 6.0], "bancal_surco": ["germinado", 5.0]}
	for id_caso in propias:
		var idx2: int = -1
		for i in rev.piezas.size():
			if String(rev.piezas[i]["id"]) == id_caso:
				idx2 = i
		var nodo2: Node = puzles.call("nodo", id_caso) if puzles != null else null
		var antes2: Variant = nodo2.get(propias[id_caso][0]) if nodo2 != null else null
		rev.ir_a(idx2)
		await avanzar_s(float(propias[id_caso][1]))
		var ahora2: Variant = nodo2.get(propias[id_caso][0]) if nodo2 != null else null
		_ok("18d demostración propia en `%s`: hace sus pasos y la pieza reacciona" % id_caso,
			idx2 >= 0 and not (rev.demo_propia(idx2) as Array).is_empty() and (rev.demo_pasos_hechos as Array).size() == (rev.demo_propia(idx2) as Array).size()
			and float(antes2) < 0.5 and float(ahora2) > 0.5, "pasos=%s %s: %s → %s" % [str(rev.demo_pasos_hechos), propias[id_caso][0], str(antes2), str(ahora2)])
		_ok("18e el panel de `%s` dice «Qué probar»" % id_caso, String(rev._hud.text).contains("Qué probar:"))
		if id_caso == "puente_zarcillos" or id_caso == "bancal_surco":
			_ok("18f `%s` trae el agua SIN glifo en la página 2 y el panel lo dice" % id_caso, String(rev._hud.text).contains("SIN GLIFO"))
	rev.ir_a(0)
	await avanzar_s(0.5)
	_ok("18g al salir, el libro vuelve a las tres flechas", not String(rev._hud.text).contains("SIN GLIFO"))
	if DisplayServer.get_name() != "headless":
		rev.ir_a(50)
		await avanzar_s(1.6)
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://output/matriz_reactivos/revision_demo.png"))
	await _pulsar(KEY_DELETE)
	var hechas: int = int(rev.demos_hechas)
	rev.ir_a(3)
	await avanzar_s(2.5)
	_ok("18c Supr apaga la demostración", not rev.demo_activa and int(rev.demos_hechas) == hechas and rev.actual == 3, str(rev.demos_hechas))
	await _pulsar(KEY_DELETE)
	# --- F5: recarga y vuelve a la misma pieza ---
	var id_antes_f5: String = String(rev.piezas[rev.actual]["id"])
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
		_ok("20 y vuelve a la misma pieza", String(rev2.piezas[rev2.actual]["id"]) == id_antes_f5, String(rev2.piezas[rev2.actual]["id"]))
		_ok("20b al volver a abrir, la aceptada ya no está", int(rev2.aceptadas) == 1 and rev2.piezas.size() == total_antes - 1, "%d aceptadas, %d piezas" % [rev2.aceptadas, rev2.piezas.size()])
		var i_f5: int = int(rev2.actual)
		await _pulsar(KEY_PAGEDOWN)
		_ok("21 las teclas siguen yendo tras recargar", int(rev2.actual) == i_f5 + 1, str(rev2.actual))
	guion.set("ruta_de_prueba", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
