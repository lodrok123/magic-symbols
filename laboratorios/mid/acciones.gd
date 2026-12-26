extends RefCounted

## `solo`: nombres de las acciones que se montan (las que pide el juego); vacío = todas (el laboratorio).
static func montar(ap: AnimationPlayer, sk: Skeleton3D, solo: Array = []) -> void:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://laboratorios/mid/defensa.json"))
	if solo.is_empty() or solo.any(func(n: String) -> bool: return not datos.has(n)):
		datos.merge(JSON.parse_string(FileAccess.get_file_as_string("res://laboratorios/mid/acciones.json")))
	var ruta := str(ap.get_node(ap.root_node).get_path_to(sk)) + ":"
	if not ap.has_animation_library(""):
		ap.add_animation_library("",AnimationLibrary.new())
	var lib := ap.get_animation_library("")
	for nombre: String in datos:
		if not solo.is_empty() and nombre not in solo:
			continue
		var a := Animation.new()
		a.length = float(datos[nombre].end)/60.0
		a.step = 1.0/60
		a.set_meta("eventos",datos[nombre].events)
		var tracks: Dictionary = datos[nombre].tracks
		for k: String in tracks:
			var pos := k=="y"
			var bn := "mixamorig_"+("Hips" if pos else k)
			var i := sk.find_bone(bn)
			if i < 0:
				push_error("Mid · falta "+bn)
				return
			var idx := a.add_track(Animation.TYPE_POSITION_3D if pos else Animation.TYPE_ROTATION_3D)
			a.track_set_path(idx,NodePath(ruta+bn))
			var rest := sk.get_bone_rest(i)
			var base := sk.get_bone_global_rest(i).basis.get_rotation_quaternion()
			for j in range(tracks[k].size()):
				if pos:
					a.position_track_insert_key(idx,j/60.0,rest.origin+Vector3.UP*float(tracks[k][j]))
				else:
					var v: Array = tracks[k][j]
					var q := Quaternion(v[0],v[1],v[2],v[3]).normalized()
					a.rotation_track_insert_key(idx,j/60.0,(rest.basis.get_rotation_quaternion()*base.inverse()*q*base).normalized())
		lib.add_animation("Mid_"+nombre,a)

static func libro() -> Node3D:
	var raiz := Node3D.new()
	for lado in [-1,1]:
		var mitad := Node3D.new()
		raiz.add_child(mitad)
		mitad.rotation.z = lado*0.17
		for i in 3:
			var m := MeshInstance3D.new()
			var caja := BoxMesh.new()
			caja.size = [Vector3(.145,.012,.195),Vector3(.138,.024,.185),Vector3(.115,.002,.003)][i]
			m.mesh = caja
			var mat := StandardMaterial3D.new()
			mat.albedo_color = [Color("354539"),Color("ffe4a3"),Color("a2763b")][i]
			m.material_override = mat
			m.position = Vector3(lado*.071,[0,.018,.031][i],0)
			mitad.add_child(m)
	return raiz

static func actualizar(lib: Node3D,sk: Skeleton3D,clip: String,t: float,d: float) -> void:
	lib.visible = clip.begins_with("Mid_") and not clip.begins_with("Mid_03") and not clip.contains("respiracion")
	if not lib.visible: return
	var mano := sk.get_bone_global_pose(sk.find_bone("mixamorig_LeftHand")).origin
	var codo := sk.get_bone_global_pose(sk.find_bone("mixamorig_LeftForeArm")).origin
	var f := 1.0
	if clip.contains("abrir") or clip.contains("triple") or clip.contains("carga_y"):
		f = smoothstep(0.0,0.24,t)
	if clip.contains("cancelar") or clip.contains("recuperar") or clip.contains("triple") or clip.contains("carga_y"):
		f *= smoothstep(0.0,0.23,d-t)
	lib.scale = Vector3.ONE*maxf(0.001,f)
	lib.position = mano + (mano-codo).normalized()*.055 + Vector3(.032,.036,.022)
	lib.rotation = Vector3(-.25,0,.03)
	# Durante el empujón las dos manos guían el centro de la cubierta.
	var inicio := 70.0 if clip.ends_with("defensa_encadenada") else 0.0
	if clip.ends_with("empujon_grimorio") or inicio > 0.0:
		var frame := t*60.0-inicio
		var peso := smoothstep(0.0,12.0,frame)*(1.0-smoothstep(24.0,40.0,frame))
		var otra := sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHand")).origin
		lib.position = lib.position.lerp((mano+otra)*0.5+Vector3(0,0.015,0.064),peso)
		lib.rotation.x = lerpf(-0.25,-1.34,peso)
