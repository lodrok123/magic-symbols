extends "res://herramientas/escenario_base.gd"
## Capturas reales con renderizado, sin abrir el editor ni cambiar sus preferencias.
## Godot --path . --script res://herramientas/captura_puzles_concepto.gd
func _escenario() -> void:
	kit_de_pruebas = false
	root.size = Vector2i(1280, 850)
	DirAccess.make_dir_recursive_absolute("res://output/puzles_concepto/capturas")
	var seleccion: Array = [1, 2, 7, 17, 20]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--solo="): seleccion = [int(a.trim_prefix("--solo="))]
	for n in seleccion:
		await cargar("res://escenas/PruebaPtConcepto%02d.tscn" % n, false)
		var camara := Camera3D.new()
		maqueta.add_child(camara)
		camara.projection = Camera3D.PROJECTION_ORTHOGONAL
		camara.size = 50
		var centro: Vector3 = Terreno3D.centro_de(Vector2i(10,9))
		camara.position = centro + Vector3(0, 55, 30)
		camara.look_at(centro)
		camara.current = true
		await avanzar_s(1.0)
		await RenderingServer.frame_post_draw
		var imagen: Image = root.get_texture().get_image()
		var ruta: String = "res://output/puzles_concepto/capturas/concepto_%02d.png" % n
		_ok("captura %02d" % n, imagen.save_png(ruta) == OK)
		maqueta.get_parent().remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
		await avanzar(8)
