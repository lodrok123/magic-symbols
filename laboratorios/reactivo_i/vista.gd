extends "res://herramientas/escenario_base.gd"
func _escenario():
	for i in [1,6]:
		await cargar("res://laboratorios/reactivo_i/Sala%d.tscn"%i)
		await avanzar(65)
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		_ok("foto",im.save_png("user://vista%d.png"%i)==OK)
		maqueta.queue_free()
		await avanzar(5)
