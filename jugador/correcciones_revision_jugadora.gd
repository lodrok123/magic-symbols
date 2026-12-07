extends RefCounted
## Correcciones del laboratorio, 6/12. Copias por instancia: nunca altera los GLB
## ni la caché compartida de ClipsFamilia. No cambia duraciones ni marcas de acción.
const VERSION = 2
const TERCERA_PASADA = ["agacharse", "cargar_idle", "CastOneHandFront", "CastOneHandGround"]
const CLIPS = ["agacharse", "cargar_idle", "CastOneHandFront", "CastOneHandGround", "CastOneHandUp", "ChargedGroundSlam", "coger_lanzar", "dejar_objeto", "lanzar_objeto", "Mixamo_CastDosManos"]
static var activo: bool = true

static func version_de(nombre: String) -> int:
	return VERSION if TERCERA_PASADA.has(nombre) else 1

static func aplicar(ap: AnimationPlayer, sk: Skeleton3D) -> void:
	if not activo or sk == null:
		return
	for biblioteca in ap.get_animation_library_list():
		var lib := ap.get_animation_library(biblioteca)
		for nombre in lib.get_animation_list():
			if not CLIPS.has(nombre):
				continue
			var fuente := lib.get_animation(nombre)
			if fuente.get_meta("revision_jugadora", 0) == version_de(nombre):
				continue
			var an := corregir(fuente, nombre, sk)
			lib.remove_animation(nombre)
			lib.add_animation(nombre, an)

static func corregir(fuente: Animation, nombre: String, sk: Skeleton3D) -> Animation:
	var an: Animation = fuente.duplicate(true)
	# Todas las cuentas se hacen sobre una pose completa para resolver los brazos
	# en espacio de esqueleto, sin suponer los ejes locales de un donante.
	var n: int = maxi(1, int(ceil(fuente.length * (60.0 if nombre == "coger_lanzar" else 30.0))))
	var pistas: Dictionary = {}
	var pista_cadera: int = -1
	for t in fuente.get_track_count():
		if fuente.track_get_type(t) == Animation.TYPE_POSITION_3D and String(fuente.track_get_path(t)).ends_with(":mixamorig_Hips"):
			pista_cadera = t
		if fuente.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			var b := sk.find_bone(String(fuente.track_get_path(t)).get_slice(":", 1))
			if b >= 0:
				pistas[b] = t
	var tocar: Array = ["LeftHand", "RightHand"]
	if nombre in ["CastOneHandFront", "CastOneHandGround"]:
		tocar += ["RightArm", "RightForeArm"]
		tocar += ["LeftArm", "LeftForeArm"]
	if nombre == "cargar_idle":
		tocar += ["LeftArm", "LeftForeArm", "RightArm", "RightForeArm"]
	if nombre == "CastOneHandUp":
		tocar += ["LeftArm", "LeftForeArm"]
	if nombre == "lanzar_objeto":
		tocar += ["LeftArm", "LeftForeArm", "RightArm", "RightForeArm"]
	if nombre == "coger_lanzar":
		tocar = ["Spine", "Spine1", "Spine2", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]
	var posiciones_cadera: Array[Vector3] = []
	var modificados: Dictionary = {}
	for sufijo in tocar:
		var b := sk.find_bone("mixamorig_" + sufijo)
		if pistas.has(b):
			modificados[b] = []
	for k in range(n + 1):
		var tiempo := fuente.length * float(k) / n
		var q: Array[Quaternion] = []
		for b in sk.get_bone_count():
			var reposo := sk.get_bone_rest(b).basis.get_rotation_quaternion()
			q.append(fuente.rotation_track_interpolate(pistas[b], tiempo) if pistas.has(b) else reposo)
			if not modificados.has(b):
				continue
			var hueso := sk.get_bone_name(b)
			if nombre == "CastOneHandFront" and hueso.contains("Right"):
				# Ventana de 467 ms para eliminar la aceleración brusca aún visible
				# tras la primera corrección. Solo afecta a brazos y manos.
				var media := fuente.rotation_track_interpolate(pistas[b], clampf(tiempo - 7.0 / 30.0, 0, fuente.length))
				for j in range(1, 15):
					var muestra := fuente.rotation_track_interpolate(pistas[b], clampf(tiempo - 7.0 / 30.0 + j / 30.0, 0, fuente.length))
					media = media.slerp(muestra, 1.0 / (j + 1))
				q[b] = media
			var d := reposo.inverse() * q[b]
			if hueso.ends_with("Hand"):
				# Invertir el movimiento RELATIVO al reposo, no el quaternion absoluto.
				if nombre == "cargar_idle":
					d = d.inverse()
				var limite: float = 65.0 if nombre == "ChargedGroundSlam" else 55.0
				if nombre == "agacharse":
					limite = 40.0
					# Gesto de levantar una tapa: girar las palmas de forma progresiva
					# sobre el eje de los dedos, en sentidos opuestos por lado.
					var lado := "Left" if hueso.contains("Left") else "Right"
					var dedo := sk.find_bone("mixamorig_" + lado + "HandMiddle1")
					var eje := sk.get_bone_rest(dedo).origin.normalized()
					var signo := 1.0 if lado == "Left" else -1.0
					var peso := smoothstep(0.15, 0.6, tiempo) * (1.0 - smoothstep(fuente.length - 0.5, fuente.length, tiempo))
					d = Quaternion.IDENTITY.slerp(d, 0.2) * Quaternion(eje, signo * deg_to_rad(30.0) * peso)
				elif nombre == "CastOneHandFront" and hueso.contains("Right"):
					d = Quaternion.IDENTITY.slerp(d, 0.3)
				var angulo := Quaternion.IDENTITY.angle_to(d)
				if angulo > deg_to_rad(limite):
					d = Quaternion.IDENTITY.slerp(d, deg_to_rad(limite) / angulo)
				q[b] = reposo * d
			elif nombre == "coger_lanzar" and hueso.contains("Spine"):
				q[b] = reposo.slerp(q[b], 0.88)
			elif nombre == "CastOneHandFront" and hueso.contains("Right"):
				q[b] = reposo.slerp(q[b], 0.9)
				if hueso.ends_with("ForeArm"):
					var mano := sk.find_bone("mixamorig_RightHand")
					var eje := sk.get_bone_rest(mano).origin.normalized()
					var relativo := reposo.inverse() * q[b]
					var vector := Vector3(relativo.x, relativo.y, relativo.z)
					var proyeccion := eje * vector.dot(eje)
					var torsion := Quaternion(proyeccion.x, proyeccion.y, proyeccion.z, relativo.w).normalized()
					q[b] = reposo * (relativo * torsion.inverse()) * Quaternion.IDENTITY.slerp(torsion, 0.4)
			elif nombre == "CastOneHandGround" and hueso.contains("Right"):
				q[b] = reposo.slerp(q[b], 0.85 if hueso.ends_with("ForeArm") else 0.95)
		var g := _fk(sk, fuente, tiempo, q)
		if nombre == "coger_lanzar" and pista_cadera >= 0:
			var pos := fuente.position_track_interpolate(pista_cadera, tiempo)
			var pie_inicial: float = fuente.position_track_interpolate(pista_cadera, 0).y
			var subida := minf(0.035, maxf(0.0, pie_inicial - pos.y) * 0.1)
			pos.y += subida
			posiciones_cadera.append(pos)
			# Menos sentadilla conservando el lugar y la orientación de ambos pies.
			for lado in ["Left", "Right"]:
				var a := sk.find_bone("mixamorig_" + lado + "UpLeg")
				var b := sk.find_bone("mixamorig_" + lado + "Leg")
				var c := sk.find_bone("mixamorig_" + lado + "Foot")
				var objetivo: Vector3 = g[c].origin
				var doblado: Vector3 = g[b].origin - g[a].origin
				var elevado: Array[Transform3D] = g.duplicate()
				for h in elevado.size():
					elevado[h].origin.y += subida
				var global_b := _cadena(sk, q, elevado, a, b, c, objetivo, doblado)
				q[c] = global_b.inverse() * g[c].basis.get_rotation_quaternion()
		elif nombre in ["CastOneHandFront", "CastOneHandGround", "cargar_idle"]:
			var lados: Array = ["Left"] if nombre == "CastOneHandGround" else ["Left", "Right"]
			for lado in lados:
				var mano := sk.find_bone("mixamorig_" + lado + "Hand")
				var hombro := sk.find_bone("mixamorig_" + lado + "Arm")
				var signo := signf(sk.get_bone_global_rest(hombro).origin.x)
				var separacion: float = 0.14 if nombre == "cargar_idle" else 0.12
				var objetivo: Vector3 = g[mano].origin + Vector3(signo * separacion, 0.0, 0.0)
				var codo := sk.find_bone("mixamorig_" + lado + "ForeArm")
				var polo := Vector3(signo, 0.0, 0.3) if nombre == "cargar_idle" else g[codo].origin - g[hombro].origin + Vector3(signo * 0.08, 0, 0)
				_brazo(sk, q, g, lado, objetivo, polo)
		elif nombre == "CastOneHandUp":
			var mano := sk.find_bone("mixamorig_LeftHand")
			var hombro := sk.find_bone("mixamorig_LeftArm")
			var signo := signf(sk.get_bone_global_rest(hombro).origin.x)
			_brazo(sk, q, g, "Left", g[mano].origin + Vector3(signo * 0.12, 0.0, 0.02), Vector3(signo, 0.0, 0.2))
		elif nombre == "lanzar_objeto":
			# Anticipación abierta sobre la cabeza; devuelve el gesto al original
			# suavemente tras la suelta de 0,41 s. El instante no se cambia.
			var peso := 1.0 - smoothstep(0.35, 0.85, tiempo)
			var cabeza := sk.find_bone("mixamorig_Head")
			for lado in ["Left", "Right"]:
				var mano := sk.find_bone("mixamorig_" + lado + "Hand")
				var hombro := sk.find_bone("mixamorig_" + lado + "Arm")
				var signo := signf(sk.get_bone_global_rest(hombro).origin.x)
				var objetivo: Vector3 = g[cabeza].origin + Vector3(signo * 0.23, 0.17, 0.04)
				_brazo(sk, q, g, lado, g[mano].origin.lerp(objetivo, peso), Vector3(signo, 0.0, 0.3))
		for b in modificados:
			modificados[b].append(q[b])
	for b in modificados:
		var t: int = pistas[b]
		while an.track_get_key_count(t) > 0:
			an.track_remove_key(t, an.track_get_key_count(t) - 1)
		an.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
		for k in range(n + 1):
			an.rotation_track_insert_key(t, fuente.length * float(k) / n, modificados[b][k])
	an.set_meta("revision_jugadora", version_de(nombre))
	if not posiciones_cadera.is_empty():
		an.track_set_interpolation_type(pista_cadera, Animation.INTERPOLATION_LINEAR)
		while an.track_get_key_count(pista_cadera) > 0:
			an.track_remove_key(pista_cadera, an.track_get_key_count(pista_cadera) - 1)
		for k in range(n + 1):
			an.position_track_insert_key(pista_cadera, fuente.length * float(k) / n, posiciones_cadera[k])
	return an

static func _fk(sk: Skeleton3D, an: Animation, tiempo: float, q: Array[Quaternion]) -> Array[Transform3D]:
	var g: Array[Transform3D] = []
	for b in sk.get_bone_count():
		var local := Transform3D(Basis(q[b]), sk.get_bone_rest(b).origin)
		for t in an.get_track_count():
			if an.track_get_type(t) == Animation.TYPE_POSITION_3D and String(an.track_get_path(t)).get_slice(":", 1) == sk.get_bone_name(b):
				local.origin = an.position_track_interpolate(t, tiempo)
		var p := sk.get_bone_parent(b)
		g.append(local if p < 0 else g[p] * local)
	return g

static func _brazo(sk: Skeleton3D, q: Array[Quaternion], g: Array[Transform3D], lado: String, objetivo: Vector3, polo: Vector3) -> void:
	var a := sk.find_bone("mixamorig_" + lado + "Arm")
	var b := sk.find_bone("mixamorig_" + lado + "ForeArm")
	var c := sk.find_bone("mixamorig_" + lado + "Hand")
	_cadena(sk, q, g, a, b, c, objetivo, polo)

static func _cadena(sk: Skeleton3D, q: Array[Quaternion], g: Array[Transform3D], a: int, b: int, c: int, objetivo: Vector3, polo: Vector3) -> Quaternion:
	var origen := g[a].origin
	var l1 := origen.distance_to(g[b].origin)
	var l2 := g[b].origin.distance_to(g[c].origin)
	var dir := (objetivo - origen).normalized()
	var distancia := clampf(origen.distance_to(objetivo), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var x := (l1 * l1 - l2 * l2 + distancia * distancia) / (2.0 * distancia)
	var perpendicular := (polo - dir * polo.dot(dir)).normalized()
	var codo := origen + dir * x + perpendicular * sqrt(maxf(l1 * l1 - x * x, 0))
	var rot := Quaternion((g[b].origin - origen).normalized(), (codo - origen).normalized())
	var global_a := rot * g[a].basis.get_rotation_quaternion()
	q[a] = g[sk.get_bone_parent(a)].basis.get_rotation_quaternion().inverse() * global_a
	var global_b := rot * g[b].basis.get_rotation_quaternion()
	var mano := codo + rot * (g[c].origin - g[b].origin)
	var doblar := Quaternion((mano - codo).normalized(), (origen + dir * distancia - codo).normalized())
	q[b] = global_a.inverse() * doblar * global_b
	return doblar * global_b
