extends SceneTree
## EXPORTA EL PRIMER FOTOGRAMA DEL IDLE DE LA JUGADORA (9/12, piloto Empuje Blender): para que el clip hecho en Blender (herramientas/blender/clip_empuje_piloto.py) empiece desde la MISMA pose
## que el idle del juego. Escribe output/clip_empuje_piloto/idle_<id>.json: por hueso, la rotación GLOBAL de reposo y de idle (espacio del esqueleto de Godot, [x,y,z,w]), el origen global
## de reposo y de idle, y la posición local de la cadera. Sin ventana:  godot --headless --path . --script res://herramientas/exportar_idle_jugadora.gd [-- jugadora_base]

const SALIDA: String = "res://output/clip_empuje_piloto/"


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var ids: Array = [args[0]] if args.size() > 0 else ["jugadora_base", "jugadora_intermedia"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	for id in ids:
		var pj := Pj3D.new()
		root.add_child(pj)
		pj.cargar(String(id))
		for i in 3:
			await process_frame
		var sk: Skeleton3D = pj.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var clip: String = pj.clip_de("idle")
		var an: Animation = pj._ap.get_animation(clip)
		var rot: Dictionary = {}
		var pos_cad: Vector3 = Vector3.ZERO
		for t in range(an.get_track_count()):
			var b: int = sk.find_bone(String(an.track_get_path(t)).get_slice(":", 1))
			if b < 0 or an.track_get_key_count(t) == 0:
				continue
			if an.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				rot[b] = an.rotation_track_interpolate(t, 0.0)
			elif an.track_get_type(t) == Animation.TYPE_POSITION_3D:
				pos_cad = an.position_track_interpolate(t, 0.0)
		var g_rest: Array = []
		var g_anim: Array = []
		var res: Dictionary = {"id": id, "clip": clip, "huesos": {}, "escala_nodo_esqueleto": sk.global_transform.basis.get_scale()}
		for i in range(sk.get_bone_count()):
			var p: int = sk.get_bone_parent(i)
			var r: Transform3D = sk.get_bone_rest(i)
			var loc := Transform3D(Basis(rot[i]) if rot.has(i) else r.basis, pos_cad if sk.get_bone_name(i) == "mixamorig_Hips" else r.origin)
			g_rest.append(r if p < 0 else (g_rest[p] as Transform3D) * r)
			g_anim.append(loc if p < 0 else (g_anim[p] as Transform3D) * loc)
			var qr: Quaternion = (g_rest[i] as Transform3D).basis.orthonormalized().get_rotation_quaternion()
			var qa: Quaternion = (g_anim[i] as Transform3D).basis.orthonormalized().get_rotation_quaternion()
			res["huesos"][sk.get_bone_name(i)] = {"padre": sk.get_bone_name(p) if p >= 0 else "", "q_reposo": [qr.x, qr.y, qr.z, qr.w], "q_idle": [qa.x, qa.y, qa.z, qa.w],
				"o_reposo": _v((g_rest[i] as Transform3D).origin), "o_idle": _v((g_anim[i] as Transform3D).origin), "local_reposo": _v(r.origin), "local_idle": _v(loc.origin)}
		var f := FileAccess.open(SALIDA + "idle_%s.json" % id, FileAccess.WRITE)
		f.store_string(JSON.stringify(res, "\t"))
		f.close()
		print("OK idle_%s.json (%s, %d huesos, nodo esqueleto escala %s)" % [id, clip, sk.get_bone_count(), sk.global_transform.basis.get_scale()])
		pj.queue_free()
	quit()


static func _v(v: Vector3) -> Array:
	return [v.x, v.y, v.z]
