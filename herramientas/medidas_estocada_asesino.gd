extends SceneTree
## MEDIDA de las estocadas del goblin asesino (clips de Mixamo vía ClipsFamilia): fotograma a fotograma, cuánto adelanta cada mano (z, en alturas
## del modelo, respecto a la guardia del inicio) y hacia dónde apunta la hoja de cada daga (su +Y en el mundo: z = hacia delante, y = arriba).
##   godot --headless --path . --script res://herramientas/medidas_estocada_asesino.gd -- [clip]

func _initialize() -> void:
	Estado.nuevo()
	await process_frame
	var a := OS.get_cmdline_user_args()
	var rol: String = a[0] if a.size() > 0 else "estocada"
	var mundo := Node3D.new()
	root.add_child(mundo)
	var p := Pj3D.new()
	mundo.add_child(p)
	preload("res://herramientas/modelo_asesino_prueba.gd").poner()
	p.cargar("goblin_asesino")
	p.set_alto(0.85)
	await process_frame
	var sk: Skeleton3D = p.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ap: AnimationPlayer = p._ap
	var an: Animation = ap.get_animation(p.clip_de(rol))
	var dagas: Dictionary = {}
	for h in sk.get_children():
		if h is BoneAttachment3D:
			for c in h.get_children():
				if String(c.get_meta("equipo_id", "")).begins_with("daga_asesino"):
					dagas[String((h as BoneAttachment3D).bone_name).trim_prefix("mixamorig_")] = c
	print("clip %s (%s) %.2f s" % [rol, p.clip_de(rol), an.length])
	var z0: Dictionary = {}
	for k in range(0, 51):
		var t: float = an.length * k / 50.0
		if p._arbol != null:
			p._arbol.active = false
		ap.active = true
		ap.play(ap.find_animation(an))
		ap.seek(t, true)
		ap.pause()
		sk.force_update_all_bone_transforms()
		await process_frame
		var linea: String = "%5.2f s (%.2f) " % [t, t / an.length]
		var cad: Vector3 = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_Hips"))).origin
		linea += " cadera z %+.2f y %.2f |" % [cad.z / 0.85, cad.y / 0.85]
		for pie in ["RightFoot", "LeftFoot"]:
			var pp: Vector3 = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + pie))).origin
			linea += " %s z %+.2f y %.2f |" % [pie.left(1) + "pie", pp.z / 0.85, pp.y / 0.85]
		for lado in ["RightHand", "LeftHand"]:
			var m: Vector3 = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + lado))).origin
			if not z0.has(lado):
				z0[lado] = m.z
			var hoja: Vector3 = ((dagas[lado] as Node3D).global_transform.basis * Vector3.UP).normalized() if dagas.has(lado) else Vector3.ZERO
			linea += "  %s z %+.2f y %.2f hoja(%+.2f,%+.2f,%+.2f)" % [lado.left(1), (m.z - float(z0[lado])) / 0.85, m.y / 0.85, hoja.x, hoja.y, hoja.z]
		print(linea)
	quit(0)
