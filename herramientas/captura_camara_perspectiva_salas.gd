extends "res://herramientas/escenario_base.gd"
## CAPTURAS DE LA CÁMARA EN PERSPECTIVA EN SALAS DE PUZLE Y COMBATE (4/12/2026). Pablo: «veo potencial en la cámara A» → probarla donde el análisis
## esperaba problemas. Mismas casillas en ORTO, A4, A1 y B1, con el HUD del juego y los enemigos a la vista.
## NECESITA VENTANA (no --headless); se abre y se cierra sola:
##   Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_camara_perspectiva_salas.gd
## Salida: docs/capturas/camara_perspectiva_2026-12-04/<nivel>_<sitio>_<modo>.png

const DIR: String = "res://docs/capturas/camara_perspectiva_2026-12-04"
## [nivel, escena, [[sitio, casilla (columna, fila), yaw]]]. El yaw 0 mira al norte (fila menor).
const NIVELES: Array = [
	["RuinasCompactas", "res://laboratorios/LabCamaraPerspectivaRuinas3D.tscn",
		[["puzle", Vector2i(8, 7), 0.0], ["guardia", Vector2i(7, 24), 0.0], ["guardia_sur", Vector2i(7, 19), 180.0]]],
	["PtCombate1", "res://laboratorios/LabCamaraPerspectivaCombate3D.tscn",
		[["arqueros", Vector2i(31, 17), 0.0], ["arqueros_borde", Vector2i(31, 21), 0.0], ["guerreros", Vector2i(18, 21), 0.0]]],
	# Terra Fina: pies (nivel 0), pelvis (1) y pecho (2). Abajo mirando a la subida, abajo de espaldas a ella (la terraza queda entre la cámara y
	# la jugadora) y arriba mirando hacia abajo.
	["TerraFina", "res://laboratorios/LabCamaraPerspectivaAlturas3D.tscn",
		[["abajo_mira_subida", Vector2i(9, 11), 0.0], ["abajo_espalda_subida", Vector2i(9, 9), 180.0], ["arriba_mira_abajo", Vector2i(9, 7), 180.0],
		 ["pies_espalda_seto", Vector2i(9, 19), 180.0]]],
	# Sala de escaleras: piso 1 a nivel 3, piso 2 a nivel 6. «detras_piso»: abajo, al norte del piso 1, con la cámara al sur (el piso en medio).
	["LabEscaleras", "res://laboratorios/LabCamaraPerspectivaEscaleras3D.tscn",
		[["pie_escalera", Vector2i(11, 13), 0.0], ["en_escalera", Vector2i(11, 11), 0.0], ["en_escalera_lado", Vector2i(11, 10), 90.0],
		 ["piso1_escalera2", Vector2i(7, 9), 0.0], ["piso2_mira_abajo", Vector2i(8, 4), 180.0], ["detras_piso", Vector2i(14, 5), 0.0]]],
	# Escena de prueba de la cámara A.
	["LabCamaraA", "res://laboratorios/LabCamaraPerspectivaPruebaA3D.tscn",
		[["inicio", Vector2i(6, 19), 0.0], ["recinto", Vector2i(4, 16), 0.0], ["puente", Vector2i(12, 12), 0.0],
		 ["piso_mira_abajo", Vector2i(12, 4), 180.0], ["detras_piso", Vector2i(12, 2), 0.0], ["guerreros", Vector2i(22, 9), 0.0]]]]
## [sufijo, modo, preajuste, revisión de arte del bosque (5/12) encendida]
const FOTOS: Array = [["ORTO", 0, 0, true], ["A4", 1, 3, true], ["A4_antes", 1, 3, false], ["A1", 1, 0, true], ["B1", 2, 0, true]]
const ArteBosque = preload("res://presentacion/arte_bosque.gd")


func _escenario() -> void:
	var dir: String = ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	Engine.set_meta("lab_sin_raton", true)
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nivel="):
			solo = a.substr(6)
	for n in NIVELES:
		if solo != "" and solo != n[0]:
			continue
		Flags.nuevo()
		Estado.nuevo()
		await cargar(n[1], false)
		if maqueta == null:
			print("NO CARGA el nivel ", n[0])
			continue
		root.get_window().size = Vector2i(1600, 900)
		await avanzar(300)          # que se vaya el rótulo del nivel
		for s in n[2]:
			colocar_jugador(s[1])
			await avanzar(30)
			for f in FOTOS:
				if String(maqueta.get("estilo")) == "bosque":
					ArteBosque.encender(maqueta, bool(f[3]))
				maqueta.call("fijar_modo", int(f[1]), int(f[2]))
				maqueta.set("_giro_cam", float(s[2]))
				maqueta.set("_camara_salto", true)
				await avanzar(40)
				var img: Image = root.get_viewport().get_texture().get_image()
				var ruta: String = "%s/%s_%s_%s.png" % [dir, n[0], s[0], f[0]]
				img.save_png(ruta)
				var cam: Camera3D = maqueta.get("_camara") as Camera3D
				var tam: Vector2 = root.get_viewport().get_visible_rect().size
				var p: Vector2 = cam.unproject_position(jugador.position) / tam
				print("captura: %s  casilla %s  fps %d  pies(%.2f,%.2f)  cámara al %.0f %% (terreno o pared)" % [ruta.get_file(), str(s[1]), Engine.get_frames_per_second(), p.x, p.y,
					float(maqueta.get("_fraccion_pared")) * 100.0])
		maqueta.call("fijar_modo", 0, 0)
		maqueta.get_parent().remove_child(maqueta)
		maqueta.queue_free()
		await avanzar(5)
