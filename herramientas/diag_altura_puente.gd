extends "res://herramientas/escenario_base.gd"
## 10/12/2026: ¿a qué altura pisa la jugadora el puente y a qué altura está lo que se ve (tablero del puente y superficie del agua)?
## godot --path . --fixed-fps 60 -s res://herramientas/diag_altura_puente.gd -- [v8|v9]

const SALIDA := "res://output/diag_puente/"

func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	var v: String = "v9" if OS.get_cmdline_user_args().has("v9") else "v8"
	var packed := load("res://laboratorios/piloto_%s/PilotoArte%s.tscn" % [v, v.to_upper()]) as PackedScene
	maqueta = packed.instantiate()
	maqueta.set("precalentar_al_inicio", false)
	root.add_child(maqueta)
	await avanzar(15)
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador if lanzador != null else null
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	await avanzar(120)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	print("alto_suelo=%.3f alto_agua=%.3f" % [Terreno3D.alto_suelo, Terreno3D.alto_agua])
	var espacio := root.get_world_3d().direct_space_state
	for c in [Vector2i(17, 19), Vector2i(17, 20), Vector2i(17, 21), Vector2i(34, 18), Vector2i(17, 22), Vector2i(17, 18)]:
		var ctr: Vector3 = Terreno3D.centro_de(c)
		# Mallas visibles cuyo AABB cubre el centro de la casilla: la más alta por debajo de 2 u es la cara que se ve.
		var tapas: Array = []
		for n in maqueta.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			var ab: AABB = mi.global_transform * mi.get_aabb()
			if ab.size.x > 30.0 or ab.size.z > 30.0:
				continue
			if ctr.x >= ab.position.x and ctr.x <= ab.end.x and ctr.z >= ab.position.z and ctr.z <= ab.end.z and ab.end.y < 2.5 and ab.end.y > 0.3:
				tapas.append("%s↑%.2f" % [String(mi.name).left(24), ab.end.y])
		var choque := ""
		var q := PhysicsRayQueryParameters3D.create(ctr + Vector3(0, 5, 0), ctr + Vector3(0, -2, 0))
		var r: Dictionary = espacio.intersect_ray(q)
		if not r.is_empty():
			choque = "%.2f (%s)" % [(r["position"] as Vector3).y, r["collider"]]
		var sup: float = Terreno3D.agua_sim.superficie_en(ctr) if Terreno3D.agua_sim != null else -1.0
		print("%s letra=%s y_pies=%.3f agua_sup=%.3f prof=%.2f rayo=%s mallas=%s" % [c, Terreno3D.letra_de(c), Terreno3D.y_pies(c), sup,
			Terreno3D.agua_sim.profundidad_en(ctr) if Terreno3D.agua_sim != null else 0.0, choque, tapas])
	# Foto de la jugadora en mitad del puente, de lado y de arriba.
	colocar_jugador(Vector2i(17, 20))
	await avanzar(30)
	print("jugadora y=%.3f" % jugador.global_position.y)
	var img := root.get_viewport().get_texture().get_image()
	img.save_jpg(ProjectSettings.globalize_path(SALIDA + "puente_%s.jpg" % v), 0.9)
	maqueta.set("_giro_cam", 90.0)
	await avanzar(40)
	root.get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path(SALIDA + "puente_%s_lado.jpg" % v), 0.9)
