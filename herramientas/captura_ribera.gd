extends "res://herramientas/captura_revision_bosque_a.gd"

func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/ribera"))
	await cargar("res://laboratorios/PilotoBosque.tscn", false)
	_congelar_enemigos(true)
	ArteBosque.encender(maqueta, true)
	colocar_jugador(Vector2i(9, 12))
	var ribera := maqueta.get_node("Ribera") as Node3D
	_ok("decorado", ribera.get_child_count() > 100)
	for giro in [0,90,180,270]:
		maqueta.set("_giro_cam", float(giro))
		maqueta.set("_camara_salto", true)
		await avanzar_s(0.45)
		paused = true
		for variante in ["antes", "despues"]:
			ribera.visible = variante == "despues"
			await avanzar(2)
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			var ruta := "res://output/ribera/%s_%d.png" % [variante,giro]
			_ok(ruta, im.save_png(ruta) == OK)
		paused = false
