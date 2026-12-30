extends "res://herramientas/escenario_base.gd"
## Fotos de la plaza de la Mourindade (escenas/PrototipoTerraFinaPlaza.tscn) con la cámara A, en docs/capturas/terrafina_plaza_2026-12-30/.
## Necesita ventana:
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_terrafina_plaza -Ventana
## No escribe en la partida de Pablo: la carpeta de guardado se desvía.

const ESCENA := "res://escenas/PrototipoTerraFinaPlaza.tscn"
const DIR := "res://docs/capturas/terrafina_plaza_2026-12-30/"


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Engine.set_meta("lab_sin_raton", true)
	Partida.carpeta = "user://captura_terrafina_plaza/"
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1280, 720)
	await cargar(ESCENA)
	jugador.vida = 9999.0
	for hijo in maqueta.get_children():
		if hijo is Node3D:
			print("  hijo: ", hijo.name, " (", hijo.get_class(), ") visible=", (hijo as Node3D).visible)
	await _ir(Vector2(-11.45, -9.4))
	await _foto("1_inicio_casa_de_mid")
	var fondo := maqueta.find_child("MourindadeFondo", true, false) as Node3D
	_ok("la escena del fondo está colgada", fondo != null)
	if fondo != null:
		fondo.visible = false
		await avanzar_s(0.2)
		await _foto("6_inicio_sin_fondo")
		fondo.visible = true
	await _ir(Vector2(-12.0, -3.4))
	await _foto("2_circulo_oeste")
	await _ir(Vector2(0.0, -5.0))
	await _foto("3_puente")
	await _ir(Vector2(12.0, -3.4))
	await _foto("4_plaza_este")

	# Tres charcos con el glifo Suelo (bajo sus pies) y un Haz de agua, delante del círculo oeste.
	var antes := Terreno3D.estados.cuantas(EstadosSuelo3D.MOJADA)
	for x: float in [-13.8, -10.0, -6.2]:
		await _ir(Vector2(x, -6.0))
		_lanzar_a_tierra("agua", ["suelo"], Vector3(0.0, 0.0, -1.0))
		await avanzar_s(0.5)
	await _ir(Vector2(-12.0, -2.4))
	_lanzar_a_tierra("agua", ["linea_x"], Vector3(0.6, 0.0, -1.0))
	await avanzar_s(3.0)
	var mojadas := Terreno3D.estados.cuantas(EstadosSuelo3D.MOJADA) - antes
	_ok("el agua moja el suelo de la plaza", mojadas > 0, "%d casillas" % mojadas)
	await _foto("5_suelo_mojado")
	lanzador.tinta.actual = lanzador.tinta.maxima
	_lanzar_a_tierra("fuego", ["linea_z"], Vector3(1.0, 0.0, -0.4))
	await avanzar_s(0.6)
	await _foto("5b_fuego")

	# Lo que queda en el suelo un rato después del muro de fuego.
	await avanzar_s(8.0)
	print("  quemadas=", Terreno3D.estados.cuantas(EstadosSuelo3D.QUEMADA), " escombro=", Terreno3D.estados.cuantas(EstadosSuelo3D.ESCOMBRO))
	await _foto("5c_despues_del_fuego")

	# La Casa de Mid: se entra andando por la puerta.
	await _ir(Vector2(-11.45, -9.4))
	await _viajar(KEY_W, "TerraFinaCasaMid")
	await _foto("7_casa_mid_entrada")
	await _ir(Vector2(0.2, -2.2))
	await _foto("8_casa_mid_fondo")
	await _ir(Vector2(-2.0, -1.4))
	await _foto("10_casa_mid_cama")
	await _ir(Vector2(0.0, 2.8))
	await _viajar(KEY_S, "TerraFinaPlaza")
	await _foto("9_plaza_al_salir")


## Lanzamiento desde la jugadora con la gravedad de verdad (el `lanzar` del armazón la quita).
func _lanzar_a_tierra(elemento: String, glifos: Array, dir: Vector3) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	_ok("sale el hechizo de " + elemento, lanzador.lanzar_pagina_ya(0, jugador.position, dir.normalized()))


func _ir(p: Vector2) -> void:
	var punto: Vector3 = maqueta.call("punto_maqueta", p.x, p.y)
	var pj := jugador.get("pj") as Node3D
	if pj != null:
		pj.position = punto
	jugador.position = punto
	maqueta.set("_camara_salto", true)
	await avanzar_s(0.8)


## Mantiene la tecla hasta que empieza el viaje y coge la escena nueva.
func _viajar(tecla: Key, nivel: String) -> void:
	var t := Time.get_ticks_msec()
	_tecla(tecla, true)
	while not Niveles.en_curso and Time.get_ticks_msec() - t < 8000:
		await process_frame
	_tecla(tecla, false)
	while Niveles.en_curso and Time.get_ticks_msec() - t < 90000:
		await process_frame
	var llegado := false
	for hijo in root.get_children():
		if not hijo.is_queued_for_deletion() and "nivel" in hijo and String(hijo.get("nivel")) == nivel:
			maqueta = hijo
			lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
			jugador = lanzador.jugador
			llegado = true
	_ok("viaje a " + nivel, llegado)
	await avanzar_s(1.5)


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var ok := root.get_texture().get_image().save_png(DIR + nombre + ".png") == OK
	_ok("foto " + nombre, ok)
