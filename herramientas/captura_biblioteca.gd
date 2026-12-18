extends SceneTree
func _initialize() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/biblioteca"))
	var escena := (load("res://laboratorios/PilotoBiblioteca.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	var cam: Camera3D = escena.get_node("Camara")
	for vista in ["sala","mesa"]:
		if vista == "mesa":
			cam.position = Vector3(0,2.7,2.25)
			cam.look_at(Vector3(0,0.88,-3.55))
			cam.fov = 39
		for version in ["antes","despues"]:
			escena.call("comparar",version == "despues")
			for i in 5:
				await process_frame
			await RenderingServer.frame_post_draw
			var ruta: String = "res://output/biblioteca/"+vista+"_"+version+".png"
			print(ruta," ",root.get_texture().get_image().save_png(ruta))
	quit()
