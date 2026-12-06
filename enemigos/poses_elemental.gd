class_name PosesElemental
extends RefCounted
## 6/12 (Pablo, despertar del jefe elemental según el vídeo de referencia; DIARIO 6/12, MS-207): POSES PROPIAS del elemental que no existen en ninguna librería de clips.
## Una pose se saca de un fotograma de un clip que ya tiene el modelo (`muestrear`), se retoca hueso a hueso en el espacio del esqueleto (`apuntar` un hueso hacia una
## dirección, `girar` un hueso sobre un eje) y se guarda como un clip en bucle con una respiración leve (`animacion`). El árbol de animación mezcla de un estado a otro,
## así que basta la pose: el movimiento de entrada lo pone la mezcla cruzada.
## Ejes del esqueleto del elemental: mira a +Z, su izquierda es +X, arriba +Y.

const CADERA: String = "mixamorig_Hips"


## La pose del clip `an` (de ESTE esqueleto) en el instante `t`: {"rot": {hueso(int): Quaternion}, "cadera": Vector3, "base": ruta de las pistas hasta «:»}.
static func muestrear(sk: Skeleton3D, an: Animation, t: float) -> Dictionary:
	var rot: Dictionary = {}
	var cadera: Vector3 = sk.get_bone_rest(maxi(sk.find_bone(CADERA), 0)).origin
	var base: String = ""
	for i in an.get_track_count():
		var ruta: String = String(an.track_get_path(i))
		var b: int = sk.find_bone(ruta.get_slice(":", 1))
		if b < 0 or an.track_get_key_count(i) == 0:
			continue
		base = ruta.get_slice(":", 0) + ":"
		if an.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			rot[b] = an.rotation_track_interpolate(i, t)
		elif an.track_get_type(i) == Animation.TYPE_POSITION_3D and sk.get_bone_name(b) == CADERA:
			cadera = an.position_track_interpolate(i, t)
	for b in sk.get_bone_count():
		if not rot.has(b):
			rot[b] = sk.get_bone_rest(b).basis.get_rotation_quaternion()
	return {"rot": rot, "cadera": cadera, "base": base}


## Transformaciones de cada hueso en el espacio del esqueleto con la pose `p` (los padres van antes que los hijos en este esqueleto).
static func _globales(sk: Skeleton3D, p: Dictionary) -> Array:
	var g: Array = []
	g.resize(sk.get_bone_count())
	var cad: int = sk.find_bone(CADERA)
	for i in sk.get_bone_count():
		var loc := Transform3D(Basis(p["rot"][i] as Quaternion), (p["cadera"] as Vector3) if i == cad else sk.get_bone_rest(i).origin)
		var padre: int = sk.get_bone_parent(i)
		g[i] = loc if padre < 0 else (g[padre] as Transform3D) * loc
	return g


## Gira `hueso` en el espacio del esqueleto con `q` (lo de debajo lo sigue).
static func _girar_global(sk: Skeleton3D, p: Dictionary, b: int, q: Quaternion) -> void:
	var g: Array = _globales(sk, p)
	var padre: int = sk.get_bone_parent(b)
	var base_padre: Basis = Basis.IDENTITY if padre < 0 else (g[padre] as Transform3D).basis.orthonormalized()
	var nueva: Basis = Basis(q) * (g[b] as Transform3D).basis.orthonormalized()
	p["rot"][b] = (base_padre.inverse() * nueva).get_rotation_quaternion()


## Orienta `hueso` para que su hijo `hijo` quede en la dirección `dir` (espacio del esqueleto: +Z delante, +X su izquierda, +Y arriba).
static func apuntar(sk: Skeleton3D, p: Dictionary, hueso: String, hijo: String, dir: Vector3) -> void:
	var b: int = sk.find_bone(hueso)
	var h: int = sk.find_bone(hijo)
	if b < 0 or h < 0 or dir.length() < 0.001:
		return
	var g: Array = _globales(sk, p)
	var ahora: Vector3 = ((g[h] as Transform3D).origin - (g[b] as Transform3D).origin).normalized()
	_girar_global(sk, p, b, Quaternion(ahora, dir.normalized()))


## Gira `hueso` `grados` sobre el eje `eje` del esqueleto (+X: positivo = agachar la cabeza hacia delante).
static func girar(sk: Skeleton3D, p: Dictionary, hueso: String, eje: Vector3, grados: float) -> void:
	var b: int = sk.find_bone(hueso)
	if b >= 0 and absf(grados) > 0.001:
		_girar_global(sk, p, b, Quaternion(eje.normalized(), deg_to_rad(grados)))


## Sube o baja la cadera `dy` (unidades del esqueleto).
static func subir_cadera(p: Dictionary, dy: float) -> void:
	p["cadera"] = (p["cadera"] as Vector3) + Vector3(0.0, dy, 0.0)


## La pose `p` como clip en bucle de `periodo` s. `respira`: grados que cabecea el pecho (mixamorig_Spine1) en cada respiración (0 = estatua).
static func animacion(sk: Skeleton3D, p: Dictionary, periodo: float = 3.0, respira: float = 1.5) -> Animation:
	var an := Animation.new()
	an.length = periodo
	an.loop_mode = Animation.LOOP_LINEAR
	var base: String = String(p["base"])
	var pecho: int = sk.find_bone("mixamorig_Spine1")
	for b in sk.get_bone_count():
		var t: int = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(t, NodePath(base + sk.get_bone_name(b)))
		var q: Quaternion = p["rot"][b] as Quaternion
		if b == pecho and respira > 0.0:
			var q2: Quaternion = q * Quaternion(Vector3.RIGHT, deg_to_rad(-respira))
			an.rotation_track_insert_key(t, 0.0, q)
			an.rotation_track_insert_key(t, periodo * 0.5, q2)
			an.rotation_track_insert_key(t, periodo, q)
			an.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
		else:
			an.rotation_track_insert_key(t, 0.0, q)
	var tc: int = an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(tc, NodePath(base + CADERA))
	an.position_track_insert_key(tc, 0.0, p["cadera"] as Vector3)
	return an


## Copia suelta de una pose (para retocarla sin tocar la original).
static func copia(p: Dictionary) -> Dictionary:
	return {"rot": (p["rot"] as Dictionary).duplicate(), "cadera": p["cadera"], "base": p["base"]}


## Copia en `dest` los huesos de hombros, brazos y manos de `orig`. Para que dos poses compartan la TORSIÓN de los brazos: si cada una se apunta desde un fotograma
## distinto, entre ellas el antebrazo se retuerce y la malla se estira.
static func copiar_brazos(sk: Skeleton3D, dest: Dictionary, orig: Dictionary) -> void:
	for b in sk.get_bone_count():
		var n: String = sk.get_bone_name(b)
		if n.contains("Shoulder") or n.contains("Arm") or n.contains("Hand"):
			dest["rot"][b] = orig["rot"][b]


## Un clip SIN bucle que va por las poses clave `claves` ([[s, pose], …], en orden). Los intermedios («between») se HORNEAN a `FPS`: de clave a clave por el camino corto
## y después un suavizado de `suavizado` s que redondea el paso por las claves de en medio (sin los rebotes de una curva cúbica, que estiraban la malla). Arranca y frena
## con suavidad, y empieza y acaba EXACTAMENTE en la primera y la última pose.
const FPS: float = 30.0
static func clip_de_claves(sk: Skeleton3D, claves: Array, suavizado: float = 0.16) -> Animation:
	var an := Animation.new()
	var dur: float = float((claves[claves.size() - 1] as Array)[0])
	an.length = dur
	an.loop_mode = Animation.LOOP_NONE
	var base: String = String(((claves[0] as Array)[1] as Dictionary)["base"])
	var n: int = int(round(dur * FPS)) + 1
	# Para cada fotograma: tramo y avance (con arranque y frenada suaves en el primer y el último tramo)
	var tramo: PackedInt32Array = PackedInt32Array()
	var avance: PackedFloat32Array = PackedFloat32Array()
	var k: int = 0
	for f in n:
		var tt: float = minf(float(f) / FPS, dur)
		while k < claves.size() - 2 and tt >= float((claves[k + 1] as Array)[0]):
			k += 1
		var t0: float = float((claves[k] as Array)[0])
		var t1: float = float((claves[k + 1] as Array)[0])
		var u: float = clampf((tt - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
		if k == 0:
			u = pow(u, 1.7)
		if k == claves.size() - 2:
			u = 1.0 - pow(1.0 - u, 1.7)
		tramo.append(k)
		avance.append(u)
	var pasadas: int = int(round(2.0 * pow(suavizado * FPS, 2.0)))
	for b in sk.get_bone_count():
		var qs: Array = []
		for f in n:
			var qa: Quaternion = (((claves[tramo[f]] as Array)[1] as Dictionary)["rot"] as Dictionary)[b] as Quaternion
			var qb: Quaternion = (((claves[tramo[f] + 1] as Array)[1] as Dictionary)["rot"] as Dictionary)[b] as Quaternion
			var q: Quaternion = qa.slerp(qb, avance[f])
			if f > 0 and (qs[f - 1] as Quaternion).dot(q) < 0.0:
				q = -q
			qs.append(q)
		for p in pasadas:
			var nuevo: Array = qs.duplicate()
			for f in range(1, n - 1):
				var a0: Quaternion = qs[f - 1] as Quaternion
				var a1: Quaternion = qs[f] as Quaternion
				var a2: Quaternion = qs[f + 1] as Quaternion
				nuevo[f] = Quaternion(a0.x + 2.0 * a1.x + a2.x, a0.y + 2.0 * a1.y + a2.y, a0.z + 2.0 * a1.z + a2.z, a0.w + 2.0 * a1.w + a2.w).normalized()
			qs = nuevo
		var tr: int = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(tr, NodePath(base + sk.get_bone_name(b)))
		for f in n:
			an.rotation_track_insert_key(tr, minf(float(f) / FPS, dur), qs[f] as Quaternion)
	var ps: Array = []
	for f in n:
		var pa: Vector3 = ((claves[tramo[f]] as Array)[1] as Dictionary)["cadera"] as Vector3
		var pb: Vector3 = ((claves[tramo[f] + 1] as Array)[1] as Dictionary)["cadera"] as Vector3
		ps.append(pa.lerp(pb, avance[f]))
	for p in pasadas:
		var nuevo_p: Array = ps.duplicate()
		for f in range(1, n - 1):
			nuevo_p[f] = ((ps[f - 1] as Vector3) + 2.0 * (ps[f] as Vector3) + (ps[f + 1] as Vector3)) * 0.25
		ps = nuevo_p
	var tc: int = an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(tc, NodePath(base + CADERA))
	for f in n:
		an.position_track_insert_key(tc, minf(float(f) / FPS, dur), ps[f] as Vector3)
	return an
