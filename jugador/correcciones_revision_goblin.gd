extends RefCounted
## Primera corrección visual del guerrero: recursos propios, sin modificar otros goblins.
const VERSION = 1
const CLIPS = ["Idle002", "LeftSlash", "ManoQuemada"] # Idle002: revisión del agarre de Equipo3D, no de las curvas.
static var activo: bool = true

static func version_de(_nombre: String) -> int:
	return VERSION

static func aplicar(ap: AnimationPlayer, sk: Skeleton3D) -> void:
	if not activo or sk == null:
		return
	for biblioteca in ap.get_animation_library_list():
		var original := ap.get_animation_library(biblioteca)
		if not original.has_animation("LeftSlash"):
			continue
		if original.get_animation("LeftSlash").get_meta("revision_goblin", 0) == VERSION:
			continue
		# Las bibliotecas importadas sí pueden compartirse con el espadachín.
		var lib: AnimationLibrary = original.duplicate()
		ap.remove_animation_library(biblioteca)
		ap.add_animation_library(biblioteca, lib)
		var golpe := _golpe(lib.get_animation("LeftSlash"), ap.get_animation("Idle"), sk)
		lib.remove_animation("LeftSlash")
		lib.add_animation("LeftSlash", golpe)
		var quemada := _sacudir(ap.get_animation("Idle002"), ap.get_animation("ManoQuemada").length)
		lib.remove_animation("ManoQuemada")
		lib.add_animation("ManoQuemada", quemada)

static func _sacudir(base: Animation, duracion: float) -> Animation:
	var an: Animation = base.duplicate(true)
	an.length = duracion
	an.loop_mode = Animation.LOOP_NONE
	var movimientos := {"mixamorig_LeftArm": [Vector3.BACK, 8.0, 6.0], "mixamorig_LeftForeArm": [Vector3.RIGHT, -12.0, 10.0], "mixamorig_LeftHand": [Vector3.BACK, 0.0, 12.0], "mixamorig_Spine1": [Vector3.RIGHT, -5.0, 0.0]}
	for t in an.get_track_count():
		var tipo := an.track_get_type(t)
		if tipo not in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D]:
			continue
		var hueso := String(an.track_get_path(t)).get_slice(":", 1)
		while an.track_get_key_count(t) > 0:
			an.track_remove_key(t, an.track_get_key_count(t) - 1)
		an.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
		for i in range(73):
			var u := i / 72.0
			var tiempo := duracion * u
			if tipo == Animation.TYPE_ROTATION_3D:
				var q := base.rotation_track_interpolate(t, 0)
				if movimientos.has(hueso):
					var d: Array = movimientos[hueso]
					var e := smoothstep(0, 0.15, u) * (1 - smoothstep(0.75, 1, u))
					var sacudida := sin(TAU * 3.0 * tiempo) * (1 - 0.3 * u)
					q *= Quaternion(d[0], deg_to_rad((d[1] + d[2] * sacudida) * e))
				an.rotation_track_insert_key(t, tiempo, q)
			else:
				an.position_track_insert_key(t, tiempo, base.position_track_interpolate(t, 0))
	an.set_meta("revision_goblin", VERSION)
	return an

static func _golpe(base: Animation, idle: Animation, sk: Skeleton3D) -> Animation:
	var an: Animation = base.duplicate(true)
	var cadera := -1
	for t in an.get_track_count():
		var hueso := String(an.track_get_path(t)).get_slice(":", 1)
		if an.track_get_type(t) == Animation.TYPE_POSITION_3D and hueso.ends_with("_Hips"):
			cadera = t
		if an.track_get_type(t) != Animation.TYPE_ROTATION_3D or hueso not in ["mixamorig_RightHand", "mixamorig_RightForeArm"]:
			continue
		var reposo := sk.get_bone_rest(sk.find_bone(hueso)).basis.get_rotation_quaternion()
		for i in an.track_get_key_count(t):
			var q: Quaternion = an.track_get_key_value(t, i)
			if hueso.ends_with("Hand"):
				var d := reposo.inverse() * q
				var angulo := Quaternion.IDENTITY.angle_to(d)
				if angulo > deg_to_rad(60):
					q = reposo * Quaternion.IDENTITY.slerp(d, deg_to_rad(60) / angulo)
			else:
				q = reposo.slerp(q, 0.8)
			an.track_set_key_value(t, i, q)
	var suelo := INF
	var pies: Array[int] = []
	for nombre in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
		var idx := sk.find_bone("mixamorig_" + nombre)
		if idx >= 0:
			pies.append(idx)
	var reposo := _pose(sk, idle, 0)
	for b in pies:
		suelo = minf(suelo, reposo[b].origin.y)
	if cadera >= 0:
		var n := maxi(2, int(ceil(an.length * 60)))
		var alturas: Array[Vector3] = []
		for i in range(n + 1):
			var tiempo := an.length * i / n
			var g := _pose(sk, an, tiempo)
			var bajo := INF
			for b in pies:
				bajo = minf(bajo, g[b].origin.y)
			var pos := base.position_track_interpolate(cadera, tiempo)
			pos.y += maxf(0, suelo - bajo)
			alturas.append(pos)
		while an.track_get_key_count(cadera) > 0:
			an.track_remove_key(cadera, an.track_get_key_count(cadera) - 1)
		an.track_set_interpolation_type(cadera, Animation.INTERPOLATION_LINEAR)
		for i in range(n + 1):
			an.position_track_insert_key(cadera, an.length * i / n, alturas[i])
	an.set_meta("revision_goblin", VERSION)
	return an

static func _pose(sk: Skeleton3D, an: Animation, tiempo: float) -> Array[Transform3D]:
	var locales: Array[Transform3D] = []
	for b in sk.get_bone_count():
		locales.append(sk.get_bone_rest(b))
	for t in an.get_track_count():
		var b := sk.find_bone(String(an.track_get_path(t)).get_slice(":", 1))
		if b < 0:
			continue
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			locales[b].basis = Basis(an.rotation_track_interpolate(t, tiempo))
		elif an.track_get_type(t) == Animation.TYPE_POSITION_3D:
			locales[b].origin = an.position_track_interpolate(t, tiempo)
	var g: Array[Transform3D] = []
	for b in sk.get_bone_count():
		var p := sk.get_bone_parent(b)
		g.append(locales[b] if p < 0 else g[p] * locales[b])
	return g
