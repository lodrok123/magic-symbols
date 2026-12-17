extends SceneTree
## JUNTA varios clips FBX de Mixamo (solo esqueleto, sin malla: los de la carpeta `animation_motion` del dataset Linzhan/Mixamo-Animations-Characters, o los que
## se bajan de mixamo.com «Without Skin») en UN solo .glb con esqueleto y AnimationPlayer, del mismo tipo que arte/meshy/jugadora_carga_clips.glb: una FUENTE
## más para ClipsFamilia (ver jugador/clips_familia.gd FUENTES) o para `traducir_clip`.
##   tools/Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/mixamo_clips_a_glb.gd -- <glb_salida> <clip1.fbx> [<clip2.fbx> ...] [bucle:<clip> ...]
## 15/12/2026: vale también para los FBX de Kimodo exportados de Unreal (funde su hueso raíz, `_fundir_raiz`) y saca bucles de posturas mantenidas (`bucle:<clip>`, `_bucle`).
## Cada clip se llama como su archivo sin extensión (Two_Hand_Spell_Casting.fbx -> «Two_Hand_Spell_Casting»); Mixamo los llama a todos «mixamo.com».
## El importador de Godot ya convierte los huesos `mixamorig:X` del FBX en `mixamorig_X` (el prefijo del proyecto): no hay que renombrar nada.
## Imprime los huesos del esqueleto y, por clip, duración y pistas. No toca la escala: el FBX de Mixamo viene en cm (cadera ~100) y ClipsFamilia reescala la
## traslación de la cadera por la relación de alturas de cadera, así que da igual la unidad.

const SUFIJO_FBX: String = ".fbx"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		push_error("uso: -- <glb_salida> <clip1.fbx> [<clip2.fbx> ...]")
		quit(2)
		return
	var salida: String = a[0]
	var base: Node = null
	var ruta_sk: String = ""
	var ap_base: AnimationPlayer = null
	var lib := AnimationLibrary.new()
	var n_ok: int = 0
	var bucles: Array = []
	var fundir_base: bool = false
	for k in range(1, a.size()):
		if a[k].begins_with(PREFIJO_BUCLE):
			bucles.append(a[k].substr(PREFIJO_BUCLE.length()))
	for k in range(1, a.size()):
		var ruta: String = a[k]
		if ruta.begins_with(PREFIJO_BUCLE):
			continue
		var esc: Node = _cargar(ruta)
		if esc == null:
			continue
		var sk: Skeleton3D = _esqueleto(esc)
		var ap: AnimationPlayer = _reproductor(esc)
		if sk == null or ap == null:
			push_error("%s: sin esqueleto o sin AnimationPlayer (huesos=%s, clips=%s)" % [ruta, sk != null, ap != null])
			esc.free()
			continue
		var nombre: String = ruta.get_file().trim_suffix(SUFIJO_FBX).trim_suffix(SUFIJO_FBX.to_upper())
		if base == null:
			base = esc
			ruta_sk = str(base.get_path_to(sk))
			ap_base = ap
			print("ESQUELETO huesos=%d ruta=%s cadera_y=%.3f" % [sk.get_bone_count(), ruta_sk, sk.get_bone_rest(sk.find_bone("mixamorig_Hips")).origin.y if sk.find_bone("mixamorig_Hips") >= 0 else -1.0])
			for i in sk.get_bone_count():
				print("  hueso %2d %s" % [i, sk.get_bone_name(i)])
		else:
			if sk.get_bone_count() != _esqueleto(base).get_bone_count():
				push_warning("%s: %d huesos, el primero tiene %d (las pistas de huesos que no existan se pierden al traducir)" % [ruta, sk.get_bone_count(), _esqueleto(base).get_bone_count()])
		var ruta_sk_este: String = str(esc.get_path_to(sk))
		for viejo in ap.get_animation_list():
			var an: Animation = ap.get_animation(viejo).duplicate(true)
			for t in an.get_track_count():
				var p: String = str(an.track_get_path(t))
				if p.begins_with(ruta_sk_este):
					an.track_set_path(t, NodePath(ruta_sk + p.substr(ruta_sk_este.length())))
			var final: String = nombre if ap.get_animation_list().size() == 1 else nombre + "_" + String(viejo).replace(".", "_")
			if _fundir_raiz(sk, an) and esc == base:
				fundir_base = true
			lib.add_animation(final, an)
			if bucles.has(final):
				var bu: Animation = _bucle(an, final)
				if bu != null:
					lib.add_animation(final + SUFIJO_BUCLE, bu)
					n_ok += 1
			print("CLIP %-40s %.2f s  pistas=%d  (era «%s», bucle=%d)" % [final, an.length, an.get_track_count(), viejo, an.loop_mode])
			n_ok += 1
		if esc != base:
			esc.free()
	if base == null or n_ok == 0:
		push_error("ningún clip válido")
		quit(1)
		return
	# Una malla mínima con piel: sin `skins` en el GLB, el importador de Godot no crea el Skeleton3D (deja los huesos como Node3D sueltos) y ClipsFamilia
	# no lo encuentra. Es lo mismo que conserva arte/meshy/solo_clips.py. Un triángulo invisible de 3 vértices pegado a la cadera.
	if fundir_base:
		var sk_b: Skeleton3D = _esqueleto(base)
		var h_b: int = sk_b.find_bone("mixamorig_Hips")
		var r_b: int = sk_b.get_bone_parent(h_b)
		sk_b.set_bone_rest(h_b, sk_b.get_bone_rest(r_b) * sk_b.get_bone_rest(h_b))
		sk_b.set_bone_rest(r_b, Transform3D.IDENTITY)
		sk_b.reset_bone_poses()
		print("RAIZ «%s» fundida en la cadera: cadera_y=%.3f" % [sk_b.get_bone_name(r_b), sk_b.get_bone_rest(h_b).origin.y])
	_malla_minima(_esqueleto(base), base)
	# El AnimationPlayer del primero se sustituye por uno limpio con TODOS los clips.
	var padre: Node = ap_base.get_parent()
	padre.remove_child(ap_base)
	ap_base.free()
	var ap_nuevo := AnimationPlayer.new()
	ap_nuevo.name = "AnimationPlayer"
	base.add_child(ap_nuevo)
	ap_nuevo.owner = base
	ap_nuevo.add_animation_library("", lib)
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	var err: int = doc.append_from_scene(base, estado)
	if err != OK:
		push_error("append_from_scene falló (%d)" % err)
		quit(1)
		return
	err = doc.write_to_filesystem(estado, salida)
	print("EXPORTADO %s  clips=%d (err %d)" % [salida, n_ok, err])
	quit(0 if err == OK else 1)


## HUESO RAÍZ (15/12/2026, clips de Kimodo exportados de Unreal): si la cadera cuelga de un hueso raíz (Unreal: «root», girado a Z arriba y con el avance), ClipsFamilia
## no lo entiende: lee la traslación de la cadera en el espacio del esqueleto. Aquí se funde la raíz en la cadera (giro y posición de la cadera pasan al espacio del
## esqueleto, con el avance incluido) y se quitan las pistas de la raíz. Devuelve true si había raíz. Los clips de Mixamo no la tienen y no cambian.
func _fundir_raiz(sk: Skeleton3D, an: Animation) -> bool:
	var h: int = sk.find_bone("mixamorig_Hips")
	var r: int = sk.get_bone_parent(h) if h >= 0 else -1
	if r < 0:
		return false
	var rest_r: Transform3D = sk.get_bone_rest(r)
	var tr_p: int = -1
	var tr_q: int = -1
	var th_p: int = -1
	var th_q: int = -1
	for t in an.get_track_count():
		var hueso: String = str(an.track_get_path(t)).get_slice(":", 1)
		var tipo: int = an.track_get_type(t)
		if hueso == sk.get_bone_name(r):
			if tipo == Animation.TYPE_POSITION_3D: tr_p = t
			elif tipo == Animation.TYPE_ROTATION_3D: tr_q = t
		elif hueso == "mixamorig_Hips":
			if tipo == Animation.TYPE_POSITION_3D: th_p = t
			elif tipo == Animation.TYPE_ROTATION_3D: th_q = t
	var raiz_en := func(tiempo: float) -> Transform3D:
		var q: Quaternion = an.rotation_track_interpolate(tr_q, tiempo) if tr_q >= 0 else rest_r.basis.get_rotation_quaternion()
		var p: Vector3 = an.position_track_interpolate(tr_p, tiempo) if tr_p >= 0 else rest_r.origin
		return Transform3D(Basis(q), p)
	if th_q >= 0:
		for k in an.track_get_key_count(th_q):
			var tq: Transform3D = raiz_en.call(an.track_get_key_time(th_q, k))
			an.track_set_key_value(th_q, k, (tq.basis.get_rotation_quaternion() * (an.track_get_key_value(th_q, k) as Quaternion)).normalized())
	if th_p >= 0:
		for k in an.track_get_key_count(th_p):
			var tp: Transform3D = raiz_en.call(an.track_get_key_time(th_p, k))
			an.track_set_key_value(th_p, k, tp * (an.track_get_key_value(th_p, k) as Vector3))
	for t in range(an.get_track_count() - 1, -1, -1):
		if str(an.track_get_path(t)).get_slice(":", 1) == sk.get_bone_name(r):
			an.remove_track(t)
	return true


## BUCLE (15/12/2026): `bucle:<clip>` en la línea de órdenes añade «<clip>_bucle»: el tramo estable del clip (se busca en su segunda mitad el par de fotogramas más
## parecidos separados al menos BUCLE_MIN s) con el final fundido hacia el principio, para que empalme. Para posturas mantenidas (sentada, tumbada, llorando).
const PREFIJO_BUCLE: String = "bucle:"
const SUFIJO_BUCLE: String = "_bucle"
const BUCLE_FPS: float = 30.0
const BUCLE_MIN: float = 2.0          ## duración mínima del bucle (s)
const BUCLE_DESDE: float = 0.4        ## el bucle no empieza antes de esta fracción del clip (antes está la entrada a la postura)
const BUCLE_FUNDIDO: int = 9          ## fotogramas del final que se funden hacia los anteriores al principio


func _bucle(an: Animation, nombre: String) -> Animation:
	var n: int = int(floor(an.length * BUCLE_FPS))
	var minimo: int = int(BUCLE_MIN * BUCLE_FPS)
	var a0: int = maxi(int(n * BUCLE_DESDE), BUCLE_FUNDIDO)
	if n - a0 < minimo:
		a0 = maxi(n - minimo, BUCLE_FUNDIDO)
	if n - a0 < BUCLE_FUNDIDO * 2:
		push_warning("%s: demasiado corto para sacar un bucle" % nombre)
		return null
	minimo = mini(minimo, n - a0)
	var muestra := func(f: int) -> Array:
		var v: Array = []
		for t in an.get_track_count():
			var tipo: int = an.track_get_type(t)
			if tipo == Animation.TYPE_ROTATION_3D:
				v.append(an.rotation_track_interpolate(t, f / BUCLE_FPS))
			elif tipo == Animation.TYPE_POSITION_3D:
				v.append(an.position_track_interpolate(t, f / BUCLE_FPS))
			else:
				v.append(null)
		return v
	var poses: Array = []
	for f in range(n + 1):
		poses.append(muestra.call(f))
	var mejor: float = INF
	var ma: int = a0
	var mb: int = n
	for fa in range(a0, n - minimo + 1):
		for fb in range(fa + minimo, n + 1):
			var d: float = 0.0
			for t in an.get_track_count():
				if poses[fa][t] is Quaternion:
					d += (poses[fa][t] as Quaternion).angle_to(poses[fb][t] as Quaternion)
				elif poses[fa][t] is Vector3:
					d += (poses[fa][t] as Vector3).distance_to(poses[fb][t] as Vector3) * 10.0
			if d < mejor:
				mejor = d
				ma = fa
				mb = fb
	var res := Animation.new()
	res.length = (mb - ma) / BUCLE_FPS
	res.loop_mode = Animation.LOOP_LINEAR
	for t in an.get_track_count():
		var tipo: int = an.track_get_type(t)
		if tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_POSITION_3D:
			continue
		var tn: int = res.add_track(tipo)
		res.track_set_path(tn, an.track_get_path(t))
		for f in range(ma, mb + 1):
			var w: float = clampf(float(f - (mb - BUCLE_FUNDIDO)) / float(BUCLE_FUNDIDO), 0.0, 1.0)
			var previo: int = ma - (mb - f)          # el fotograma equivalente antes del principio del bucle
			if tipo == Animation.TYPE_ROTATION_3D:
				var q: Quaternion = poses[f][t]
				if w > 0.0:
					q = q.slerp(poses[previo][t] as Quaternion, w)
				res.rotation_track_insert_key(tn, (f - ma) / BUCLE_FPS, q)
			else:
				var p: Vector3 = poses[f][t]
				if w > 0.0:
					p = p.lerp(poses[previo][t] as Vector3, w)
				res.position_track_insert_key(tn, (f - ma) / BUCLE_FPS, p)
	print("BUCLE %-39s %.2f s  (de %.2f a %.2f s del clip; diferencia entre extremos %.3f)" % [nombre + SUFIJO_BUCLE, res.length, ma / BUCLE_FPS, mb / BUCLE_FPS, mejor])
	return res


func _malla_minima(sk: Skeleton3D, raiz: Node) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(0.001, 0, 0), Vector3(0, 0.001, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_BONES] = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array([1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "PielMinima"
	mi.mesh = m
	var piel: Skin = sk.create_skin_from_rest_transforms()
	for b in piel.get_bind_count():
		piel.set_bind_name(b, sk.get_bone_name(piel.get_bind_bone(b)))
	mi.skin = piel
	sk.add_child(mi)
	mi.owner = raiz
	mi.skeleton = mi.get_path_to(sk)


func _cargar(ruta: String) -> Node:
	var doc := FBXDocument.new()
	var estado := FBXState.new()
	var err: int = doc.append_from_file(ruta, estado)
	if err != OK:
		push_error("no se pudo leer %s (%d)" % [ruta, err])
		return null
	return doc.generate_scene(estado)


func _esqueleto(n: Node) -> Skeleton3D:
	var l: Array[Node] = n.find_children("*", "Skeleton3D", true, false)
	return l[0] as Skeleton3D if not l.is_empty() else null


func _reproductor(n: Node) -> AnimationPlayer:
	var l: Array[Node] = n.find_children("*", "AnimationPlayer", true, false)
	return l[0] as AnimationPlayer if not l.is_empty() else null
