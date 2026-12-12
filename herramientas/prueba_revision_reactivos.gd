extends "res://herramientas/escenario_base.gd"
## 12/12/2026 · Prueba de la REVISIÓN JUGABLE DE REACTIVOS (escenas/revision_reactivos.gd): saltar de pieza, veredicto y guardado. Con ventana hace además
## una captura en output/matriz_reactivos/revision_jugable.png.
##   godot [--headless] --fixed-fps 30 --path . --script res://herramientas/prueba_revision_reactivos.gd

const RUTA: String = "user://prueba_revision_reactivos.json"


func _escenario() -> void:
	kit_de_pruebas = true
	if FileAccess.file_exists(RUTA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaMuestrarioReactivos.tscn", true, 3000)
	var rev: Node = maqueta.get_node_or_null("RevisionReactivos")          # sin tipo: la clase es nueva y puede no estar aún en la caché de clases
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
	_tecla(KEY_PAGEDOWN, true)
	await avanzar(2)
	_tecla(KEY_PAGEDOWN, false)
	await avanzar_s(0.6)
	_ok("4 AvPág lleva a la segunda pieza", rev.actual == 1 and Terreno3D.celda_de(jugador.global_position) == rev.sitio_de(1), str(rev.actual))
	_ok("5 el panel dice qué pieza es y lo medido", rev._hud.text.contains(String(rev.piezas[1]["titulo"])) and rev._hud.text.contains("Fuego:"))
	if DisplayServer.get_name() != "headless":
		await avanzar_s(1.0)
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://output/matriz_reactivos/revision_jugable.png"))
	_tecla(KEY_ENTER, true)
	await process_frame
	_tecla(KEY_ENTER, false)
	await process_frame
	_ok("6 Intro abre el veredicto y pausa", rev._abierto and paused)
	rev.elegir("cambiar")
	_ok("7 «A cambiar» sin comentario no guarda", not rev.guardar() and rev._abierto)
	rev.poner_comentario("prueba automática")
	_ok("8 con comentario guarda y reanuda", rev.guardar() and not rev._abierto and not paused)
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
	var id: String = String(rev.piezas[1]["id"])
	_ok("9 queda en puzles_juego del archivo", j is Dictionary and String(((j as Dictionary)["puzles_juego"] as Dictionary)[id]["decision"]) == "cambiar")
	rev.ir_a(0)
	_ok("10 Inicio salta la pieza ya revisada", rev.siguiente_pendiente() and rev.actual == 2, str(rev.actual))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
