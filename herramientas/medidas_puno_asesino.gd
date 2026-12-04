extends SceneTree
## MEDIDA del puño del goblin asesino: en reposo de clip (idle y en los cortes del ataque) cuánto se cierran los dedos (ángulo entre el
## nudillo→punta del índice y la muñeca→nudillo) y si los clips traen pistas de dedos que pisen Pj3D.MANO_RELAJADA.
##   godot --headless --path . --script res://herramientas/medidas_puno_asesino.gd

func _initialize() -> void:
	Estado.nuevo()
	await process_frame
	var mundo := Node3D.new()
	root.add_child(mundo)
	var p := Pj3D.new()
	mundo.add_child(p)
	p.cargar("goblin_asesino")
	p.set_alto(0.85)
	await process_frame
	var sk: Skeleton3D = p.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ap: AnimationPlayer = p._ap
	for nombre in ap.get_animation_list():
		var an: Animation = ap.get_animation(nombre)
		var dedos: int = 0
		for t in an.get_track_count():
			var ruta: String = str(an.track_get_path(t))
			if ruta.contains("Index") or ruta.contains("Middle") or ruta.contains("Thumb") or ruta.contains("Pinky") or ruta.contains("Ring"):
				dedos += 1
		print("clip %-14s pistas de dedos: %d" % [nombre, dedos])
	for rol in ["idle", "attack", "walk"]:
		var an: Animation = ap.get_animation(p.clip_de(rol))
		if p._arbol != null:
			p._arbol.active = false
		ap.active = true
		ap.play(ap.find_animation(an))
		ap.seek(an.length * 0.36, true)
		ap.pause()
		sk.force_update_all_bone_transforms()
		for lado in ["Left", "Right"]:
			var m: Vector3 = sk.get_bone_global_pose(sk.find_bone("mixamorig_%sHand" % lado)).origin
			var n1: Vector3 = sk.get_bone_global_pose(sk.find_bone("mixamorig_%sHandIndex1" % lado)).origin
			var n4: Vector3 = sk.get_bone_global_pose(sk.find_bone("mixamorig_%sHandIndex4" % lado)).origin
			var ang: float = rad_to_deg((n1 - m).angle_to(n4 - n1))
			print("%s %s: índice doblado %.0f° (0 = recto, ~180 = puño cerrado sobre la palma); punta a la muñeca %.3f" % [rol, lado, ang, n4.distance_to(m)])
	quit(0)
