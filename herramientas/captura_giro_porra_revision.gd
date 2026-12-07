extends SceneTree
func _initialize() -> void:
	call_deferred("_capturar")
func _capturar() -> void:
	root.size = Vector2i(1400, 800)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.8
	cam.position = Vector3(0, 2.5, 5)
	root.add_child(cam)
	cam.look_at(Vector3(0, 1, 0))
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-45,-20,0)
	root.add_child(luz)
	var etiqueta := Label.new()
	etiqueta.position = Vector2(30, 25)
	etiqueta.add_theme_font_size_override("font_size", 26)
	root.add_child(etiqueta)
	var pjs: Array[Pj3D] = []
	for i in range(2):
		var pj := Pj3D.new()
		root.add_child(pj)
		pj.cargar("goblin_warrior_chibi")
		pj.position.x = -0.75 if i == 0 else 0.75
		pj.set_process(false)
		pj.arbol().active = false
		pj.arbol().set_process(false)
		pj._ap.active = true
		pj._ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		pj._ap.play("Idle002")
		pj._ap.seek(4.94, true)
		pj._ap.pause()
		pjs.append(pj)
	var arma: Node3D
	for pieza in pjs[1]._equipo:
		if pieza.get_meta("equipo_id", "") == "garrote":
			arma = pieza
	var original := arma.basis
	var ejes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD]
	for i in ejes.size():
		arma.basis = Basis(Quaternion(ejes[i], PI/2)) * original
		etiqueta.text = "ORIGINAL                                        VARIANTE " + str(i)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://output/revision_goblin_r2/porra_" + str(i) + ".png")
	quit()
