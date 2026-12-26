extends SceneTree
## 19/12/2026: con la cámara A en TerrafinaC, ¿se ve al Xigantón en su presentación y en combate? Imprime, cada segundo, si el jefe y la
## jugadora están dentro del encuadre. Ventana:  godot --path . --fixed-fps 30 --script res://herramientas/medir_camara_xiganton.gd
func _initialize() -> void:
	change_scene_to_file("res://escenas/TerrafinaC.tscn")
	for i in 90:
		await process_frame
	var m: Node = current_scene
	var l: Node = get_first_node_in_group("spellcaster")
	var jug: Node3D = l.get("jugador") as Node3D
	var jefe: Node3D = null
	for e in get_nodes_in_group("combate3d"):
		if e.get("_jefe_elem") != null:
			jefe = e
	print("MODO ", m.get("cp_modo"), " elev ", m.get("cp_elev"), " dist ", m.get("cp_dist"), " fov ", m.get("cp_fov"))
	var p: Vector3 = Terreno3D.centro_de(Vector2i(73, 9), Terreno3D.y_pies(Vector2i(73, 9)))
	jug.get("pj").position = p
	jug.position = p
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	for t in 12:
		for i in 30:
			await process_frame
		print("T=%d guion %s jefe_en_pantalla %s jugadora_en_pantalla %s" % [t, m.get("_guion_activo"), cam.is_position_in_frustum(jefe.global_position + Vector3.UP), cam.is_position_in_frustum(jug.global_position + Vector3.UP)])
	quit()
