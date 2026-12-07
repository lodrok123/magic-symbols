extends "res://herramientas/escenario_base.gd"
## BLOQUE 5 DE LA TANDA LARGA (7/12/2026): capturas de la revisión del vídeo en la cámara A (MS-310 a MS-324), en el lab de prueba de la cámara A
## (laboratorios/LabCamaraPerspectivaPruebaA3D.tscn, mapa LabCamaraA). En cada punto, la foto con el arte de antes y con el nuevo (Mayús+Ins del lab).
## NECESITA VENTANA:
##   Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_revision_bosque_a.gd [-- solo=rio]
## Salida: docs/capturas/revision_bosque_a_2026-12-07/<punto>_antes.png y <punto>_nuevo.png (y combate_*.png: el encuadre de combate).

const ArteBosque = preload("res://presentacion/arte_bosque.gd")
const DIR: String = "res://docs/capturas/revision_bosque_a_2026-12-07/"
const ESCENA: String = "res://laboratorios/LabCamaraPerspectivaPruebaA3D.tscn"
## [nombre, casilla, giro de la cámara (°; 0 = mira al norte)]
const PUNTOS: Array = [
	["rio", Vector2i(8, 14), 0.0],
	["inicio", Vector2i(6, 19), 20.0],
	["fondo", Vector2i(22, 3), 0.0],
	["fondo_este", Vector2i(25, 13), 270.0],
	["hierba_alta", Vector2i(20, 19), 30.0],
	["brasero", Vector2i(12, 18), 0.0],
]


func _escenario() -> void:
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.substr(5)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var gi: FileAccess = FileAccess.open(DIR + ".gdignore", FileAccess.WRITE)
	if gi != null:
		gi.close()
	Engine.set_meta("lab_sin_raton", true)
	root.get_window().size = Vector2i(1600, 900)
	if solo == "hierba_v":
		await _hierba_v()
		return
	await cargar(ESCENA, false)
	if maqueta == null:
		return
	_congelar_enemigos(true)
	maqueta.set("_hud_oculto", true)
	for p in PUNTOS:
		if solo != "" and solo != String(p[0]):
			continue
		for nuevo in [false, true]:
			ArteBosque.encender(maqueta, nuevo)
			colocar_jugador(p[1])
			maqueta.set("_giro_cam", float(p[2]))
			maqueta.set("_camara_salto", true)
			await avanzar_s(1.2)
			await _foto("%s_%s" % [p[0], "nuevo" if nuevo else "antes"])
	if solo == "" or solo == "combate":
		# Encuadre de combate (MS-310): la jugadora cerca de los guerreros del este, sin y con combate.
		ArteBosque.encender(maqueta, true)
		colocar_jugador(Vector2i(20, 8))
		maqueta.set("_giro_cam", 0.0)
		maqueta.set("_camara_salto", true)
		await avanzar_s(1.0)
		await _foto("combate_0_quieta")
		_congelar_enemigos(false)
		var t0: float = reloj.t
		while reloj.t - t0 < 6.0 and Sensacion3D.enemigos_en_combate(jugador).is_empty():
			await process_frame
		colocar_jugador(Vector2i(20, 8))
		await avanzar_s(1.5)
		print("combate_k = %.2f" % float(maqueta.get("_combate_k")))
		await _foto("combate_1_en_combate")


## MS-317: la hierba alta (casillas `v`) del bosque del lab (BosqueGen01): la jugadora a 2 casillas al sur de la mancha de `v` más tupida, mirando al norte.
func _hierba_v() -> void:
	await cargar("res://laboratorios/LabCamaraPerspectiva3D.tscn", false)
	if maqueta == null:
		return
	maqueta.call("fijar_modo", 1, 3)
	_congelar_enemigos(true)
	maqueta.set("_hud_oculto", true)
	var mapa: PackedStringArray = maqueta.get("_mapa")
	var mejor := Vector2i(-1, -1)
	var mejor_n: int = -1
	for y in range(2, mapa.size() - 4):
		for x in range(2, mapa[y].length() - 2):
			if mapa[y][x] != "v" or mapa[y + 2][x] == "#" or not Terreno3D.pisable(Vector2i(x, y + 2), 0, true, 1, false):
				continue
			var n: int = 0
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					if mapa[y + dy].length() > x + dx and mapa[y + dy][x + dx] == "v":
						n += 1
			if n > mejor_n:
				mejor_n = n
				mejor = Vector2i(x, y)
	print("mancha de hierba alta en ", mejor, " (", mejor_n, " casillas v alrededor)")
	for nuevo in [false, true]:
		ArteBosque.encender(maqueta, nuevo)
		colocar_jugador(mejor + Vector2i(0, 2))
		maqueta.set("_giro_cam", 0.0)
		maqueta.set("_camara_salto", true)
		await avanzar_s(1.2)
		await _foto("hierba_v_%s" % ("nuevo" if nuevo else "antes"))
		colocar_jugador(mejor)
		await avanzar_s(0.8)
		await _foto("hierba_v_dentro_%s" % ("nuevo" if nuevo else "antes"))


func _congelar_enemigos(si: bool) -> void:
	for n in root.get_tree().get_nodes_in_group("combate3d"):
		(n as Node).process_mode = Node.PROCESS_MODE_DISABLED if si else Node.PROCESS_MODE_INHERIT


func _foto(nombre: String) -> void:
	await avanzar(2)
	var im: Image = root.get_viewport().get_texture().get_image()
	im.save_png(ProjectSettings.globalize_path(DIR + nombre + ".png"))
	print("captura ", nombre)
