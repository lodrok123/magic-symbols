extends SceneTree
## Prueba del asesino nuevo SIN tocar arte/ ni el juego: carga output/asesino/juego/asesino.glb, comprueba el esqueleto contra el del asesino actual y le aplica los
## clips del juego por el mismo camino que ClipsFamilia (FUENTES["goblin_asesino"] + PunaladaDoble). Láminas en output/asesino/capturas/rig_godot_*.png.
##   tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_asesino_nuevo.gd --log-file <ruta>   (necesita ventana)
## Variantes: «nuevo» (retarget tal cual hoy), «alineado» (como si el juego tuviera ALINEAR_REPOSO["goblin_asesino"] = Arm, ForeArm, Hand) y «actual» (el modelo de hoy).

const NUEVO: String = "res://output/asesino/juego/asesino.glb"
const ACTUAL: String = "res://arte/modelos/goblin_asesino.glb"
const SALIDA: String = "res://output/asesino/capturas/"
const ROLES: Array = [["idle", "idle"], ["walk", "walk"], ["run", "run"], ["attack", "PunaladaDoble"], ["hit", "kim_golpe"], ["death", "kim_morir"]]
const INSTANTES: Array = [0.02, 0.25, 0.45, 0.65, 0.95]
const PUNO: Array = [55.0, 30.0]          # Pj3D.MANO_RELAJADA["goblin_asesino"]
const CELDA := Vector2i(360, 400)

var _vp: SubViewport
var _cam: Camera3D


func _initialize() -> void:
	_correr.call_deferred()


func _cargar_gltf(ruta: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err: int = doc.append_from_file(ProjectSettings.globalize_path(ruta), st)
	if err != OK:
		print("FALLO append_from_file %s: %d" % [ruta, err])
		return null
	return doc.generate_scene(st) as Node3D


func _esqueleto(m: Node3D) -> Skeleton3D:
	return m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func _huesos(sk: Skeleton3D) -> Dictionary:
	var d: Dictionary = {}
	for i in sk.get_bone_count():
		var p: int = sk.get_bone_parent(i)
		d[sk.get_bone_name(i)] = "" if p < 0 else sk.get_bone_name(p)
	return d


func _cerrar_puno(sk: Skeleton3D) -> int:
	var n: int = 0
	for lado in ["Left", "Right"]:
		for dedo in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
			for f in ([2, 3] if dedo == "Thumb" else [1, 2, 3]):
				var i: int = sk.find_bone("mixamorig_%sHand%s%d" % [lado, dedo, f])
				if i < 0:
					continue
				var t: Transform3D = sk.get_bone_rest(i)
				t.basis = t.basis * Basis(Quaternion(Vector3.RIGHT, deg_to_rad(PUNO[1] if dedo == "Thumb" else PUNO[0])))
				sk.set_bone_rest(i, t)
				sk.reset_bone_pose(i)
				n += 1
	return n


func _correr() -> void:
	var nuevo: Node3D = _cargar_gltf(NUEVO)
	var actual: Node3D = (load(ACTUAL) as PackedScene).instantiate() as Node3D
	if nuevo == null:
		quit(1)
		return
	var h_n: Dictionary = _huesos(_esqueleto(nuevo))
	var h_a: Dictionary = _huesos(_esqueleto(actual))
	var faltan: Array = h_a.keys().filter(func(k): return not h_n.has(k))
	var sobran: Array = h_n.keys().filter(func(k): return not h_a.has(k))
	var padres: Array = h_a.keys().filter(func(k): return h_n.has(k) and h_n[k] != h_a[k])
	print("ESQUELETO nuevo=%d actual=%d faltan=%s sobran=%s padres_distintos=%s" % [h_n.size(), h_a.size(), faltan, sobran, padres])
	for mi in nuevo.find_children("*", "MeshInstance3D", true, false):
		var tris: int = 0
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(s)
			tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		print("MALLA %s: %d superficies, %d triángulos, alto %.3f" % [mi.name, mesh.get_surface_count(), tris, mesh.get_aabb().end.y])
	nuevo.free()

	_montar_vista()
	await _variante("nuevo", _cargar_gltf(NUEVO), [])
	await _variante("alineado", _cargar_gltf(NUEVO), ["Arm", "ForeArm", "Hand"])
	await _variante("actual", actual, [])
	print("FIN")
	quit()


## La malla provisional lleva el color por vértice (la definitiva, texturas): se enciende para verlo.
func _ver_color(modelo: Node3D) -> void:
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var m: BaseMaterial3D = mesh.surface_get_material(s) as BaseMaterial3D
			if m != null and mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR] != null and m.albedo_texture == null:
				m.vertex_color_use_as_albedo = true
				m.albedo_color = Color.WHITE


func _montar_vista() -> void:
	_vp = SubViewport.new()
	_vp.size = CELDA
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.57, 0.60)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.76, 0.8)
	env.environment.ambient_light_energy = 0.7
	_vp.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 35, 0)
	sol.light_energy = 1.1
	_vp.add_child(sol)
	var suelo := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(2.4, 2.4)
	suelo.mesh = pl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.40, 0.36)
	suelo.material_override = mat
	_vp.add_child(suelo)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 1.30
	_vp.add_child(_cam)


func _mirar(az: float, el: float) -> void:
	var a: float = deg_to_rad(az)
	var e: float = deg_to_rad(el)
	var centro := Vector3(0.0, 0.50, 0.0)
	_cam.position = centro + Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)) * 4.0
	_cam.look_at(centro, Vector3.UP)


## Alturas en kim_morir: para saber si lo que se hunde son solo los dedos o la muñeca entera.
func _alturas(nombre: String, sk: Skeleton3D, t: float) -> void:
	var y := func(h: String) -> float:
		var i: int = sk.find_bone("mixamorig_" + h)
		return snappedf(sk.get_bone_global_pose(i).origin.y, 0.001) if i >= 0 else NAN
	for lado in ["Left", "Right"]:
		var w: int = sk.find_bone("mixamorig_%sHand" % lado)
		var p: int = sk.find_bone("mixamorig_%sHandMiddle4" % lado)
		var largo: float = (sk.get_bone_global_rest(p).origin - sk.get_bone_global_rest(w).origin).length()
		print("ALTURA %s t=%.2f %s: cadera %.3f cabeza %.3f codo %.3f muñeca %.3f nudillo %.3f punta %.3f | mano muñeca-punta en reposo %.3f" % [nombre, t, lado,
			y.call("Hips"), y.call("Head"), y.call(lado + "ForeArm"), y.call(lado + "Hand"), y.call(lado + "HandMiddle1"), y.call(lado + "HandMiddle4"), largo])


func _variante(nombre: String, modelo: Node3D, alinear: Array) -> void:
	_vp.add_child(modelo)
	_ver_color(modelo)
	var sk: Skeleton3D = _esqueleto(modelo)
	var falanges: int = _cerrar_puno(sk)
	var clips: Dictionary = {}
	for f in (ClipsFamilia.FUENTES["goblin_asesino"] as Array):
		ClipsFamilia._traer_de(f as Dictionary, modelo, sk, clips, alinear)
	var base: String = String(modelo.get_path_to(sk)) + ":"
	clips["PunaladaDoble"] = PunaladaDoble.construir(sk, clips["idle"], base)
	print("VARIANTE %s: %d falanges cerradas, %d clips" % [nombre, falanges, clips.size()])
	var ap := AnimationPlayer.new()
	modelo.add_child(ap)
	ap.root_node = NodePath("..")
	var lib := AnimationLibrary.new()
	for n in clips.keys():
		lib.add_animation(n, clips[n] as Animation)
	ap.add_animation_library("", lib)
	var cadera: int = sk.find_bone("mixamorig_Hips")
	var hojas: Array = [[35.0, "34"], [90.0, "lado"]]
	var imagenes: Array = []
	for h in hojas:
		imagenes.append(Image.create(CELDA.x * INSTANTES.size(), CELDA.y * ROLES.size(), false, Image.FORMAT_RGBA8))
	for r in ROLES.size():
		var clip: String = ROLES[r][1]
		if not clips.has(clip):
			print("FALLO no está el clip %s (rol %s)" % [clip, ROLES[r][0]])
			continue
		var an: Animation = clips[clip]
		var suelo: float = INF
		var bajo: String = ""
		for c in INSTANTES.size():
			ap.play(clip)
			ap.seek(an.length * float(INSTANTES[c]), true)
			ap.pause()
			# andar y correr avanzan: el juego anula ese avance (Pj3D._anular_raiz), aquí igual
			if ROLES[r][0] in ["walk", "run"]:
				var p: Vector3 = sk.get_bone_pose_position(cadera)
				var rp: Vector3 = sk.get_bone_rest(cadera).origin
				sk.set_bone_pose_position(cadera, Vector3(rp.x, p.y, rp.z))
			sk.force_update_all_bone_transforms()
			if ROLES[r][0] == "death" and float(INSTANTES[c]) >= 0.6:
				_alturas(nombre, sk, float(INSTANTES[c]))
			for i in sk.get_bone_count():
				if sk.get_bone_global_pose(i).origin.y < suelo:
					suelo = sk.get_bone_global_pose(i).origin.y
					bajo = sk.get_bone_name(i).trim_prefix("mixamorig_")
			for k in hojas.size():
				_mirar(float(hojas[k][0]), 12.0)
				await process_frame
				await RenderingServer.frame_post_draw
				var img: Image = _vp.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				(imagenes[k] as Image).blit_rect(img, Rect2i(Vector2i.ZERO, CELDA), Vector2i(c * CELDA.x, r * CELDA.y))
		var mano_i: Vector3 = sk.get_bone_global_pose(sk.find_bone("mixamorig_LeftHand")).origin
		var mano_d: Vector3 = sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHand")).origin
		print("CLIP %s %s %.2f s, hueso más bajo %.3f (%s), manos al final I%s D%s" % [nombre, clip, an.length, suelo, bajo, mano_i.snapped(Vector3.ONE * 0.01), mano_d.snapped(Vector3.ONE * 0.01)])
	for k in hojas.size():
		(imagenes[k] as Image).save_png(ProjectSettings.globalize_path(SALIDA + "rig_godot_%s_%s.png" % [nombre, hojas[k][1]]))
	_vp.remove_child(modelo)
	modelo.free()
