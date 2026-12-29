extends "res://herramientas/escenario_base.gd"
## CAPTURAS del editor visual de salas de enemigos (29/12/2026), a 1600×900, en `output/editor_salas/`: el editor con la sala del hondero, el mismo con un aviso y
## con «Ver en el mapa», y esa sala abierta en el juego. Necesita ventana; borra el nivel temporal.
## Con `-- lamina`: los diálogos y el botón «Hacer lámina» entero, con una sala temporal (zz_captura_lamina) que guarda y borra.
##   godot --path . --script res://herramientas/captura_editor_salas.gd

const Paleta = preload("res://herramientas/generador_mapas/paleta_salas.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const NIVEL: String = "TmpSalasCaptura"
const DIR: String = "res://output/editor_salas/"


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	var ui: Control = (load("res://herramientas/generador_mapas/GeneradorMapas.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	await avanzar(5)
	ui.call("abrir_salas")
	await avanzar(20)
	if OS.get_cmdline_user_args().has("lamina"):
		await _lamina(ui)
		return
	await _foto("1_editor_hondero")
	var ed: Variant = ui.get("_editor_pl")
	var s: Variant = ed.salas
	# Un puesto de más, sin cobertura y con un goblin: para ver los avisos en llano.
	s.elegir("puesto")
	s.pulsar(Vector2i(8, 4))
	s.soltar(Vector2i(8, 4))
	s.elegir("guerrero")
	s.pulsar(Vector2i(5, 5))
	s.soltar(Vector2i(5, 5))
	await avanzar(10)
	await _foto("2_editor_con_avisos")
	s.deshacer()
	s.deshacer()
	s._cb_mapa.button_pressed = true
	await avanzar(20)
	await _foto("3_ver_en_el_mapa")
	s._cb_mapa.button_pressed = false
	var texto: String = ed.codigo.text
	ui.queue_free()
	await avanzar(5)
	await _juego(texto)


func _lamina(ui: Control) -> void:
	const TMP: String = "zz_captura_lamina"
	var ed: Variant = ui.get("_editor_pl")
	var s: Variant = ed.salas
	s.pedir_abrir()
	await avanzar(5)
	_ok("«Abrir sala…» se abre con salas de combate", s._dlg_abrir.visible and s._lista_abrir.item_count > 5, str(s._lista_abrir.item_count))
	s._dlg_abrir.hide()
	s.pedir_nueva()
	await avanzar(5)
	_ok("«Nueva sala…» se abre con un nombre libre", s._dlg_nueva.visible and s._le_nueva.text != "", s._le_nueva.text)
	s._op_base.select(1)
	s._le_nueva.text = TMP
	s._dlg_nueva.confirmed.emit()
	s._dlg_nueva.hide()
	await avanzar(5)
	_ok("la crea", ed.id == TMP and ed.nueva)
	s.elegir("guerrero")
	s.pulsar(Vector2i(8, 6))
	s.soltar(Vector2i(8, 6))
	await avanzar(10)
	await _foto("5_botones")
	ed.abrir_lamina = false
	ed.lamina_de_sala()
	_ok("guarda y lanza la lámina", ed._lamina_de == TMP and not ed.hay_cambios())
	var t0: int = Time.get_ticks_msec()
	while ed._lamina_de != "" and Time.get_ticks_msec() - t0 < 100000:
		await process_frame
	var r: String = ed.Lamina.lamina_si_existe(TMP)
	_ok("la lámina sale", r != "" and ed._lamina_de == "", "%.0f s" % ((Time.get_ticks_msec() - t0) * 0.001))
	if r != "":
		DirAccess.copy_absolute(ProjectSettings.globalize_path(r), ProjectSettings.globalize_path(DIR + "6_lamina.png"))
	for f in [ed.Catalogo.carpeta + TMP + ".txt", ed.Lamina.DIR + TMP + ".png", ed.Lamina.DIR + TMP + "_juego.png"]:
		for g in [f, String(f) + ".import"]:
			if FileAccess.file_exists(g):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(g))


func _juego(texto: String) -> void:
	Flags.nuevo()
	Estado.nuevo()
	var m: Dictionary = Generador.new().mapa_de_plantilla("tmp_hondero", {"texto": texto, "estilo": "bosque"})
	var sitio := Vector2i.ZERO
	for o in m["objetos"]:
		if String(o["tipo"]) == "hondero":
			sitio = (o["c"] as Vector2i) - Vector2i(3, 1)
	var par: Dictionary = (m["parametros"] as Dictionary).duplicate(true)
	par["nombre"] = NIVEL
	par["camara_a"] = true
	m["parametros"] = par
	_ok("la sala se exporta", bool(Exportador.exportar(m)["ok"]))
	await cargar(Exportador.ruta_escena(NIVEL), true)
	if lanzador != null:
		colocar_jugador(sitio + Vector2i(5, 5))
		for k in 90:
			jugador.vida = 100.0
			await process_frame
		await _foto("4_en_el_juego")
	for ruta in [Exportador.ruta_mapa(NIVEL), Exportador.ruta_escena(NIVEL)]:
		for f in [ruta, ruta + ".uid"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	_ok("captura %s" % nombre, img.save_png(DIR + nombre + ".png") == OK, "%dx%d" % [img.get_width(), img.get_height()])
