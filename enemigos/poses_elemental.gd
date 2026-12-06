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


## Un clip SIN bucle que pasa por las poses clave `claves` ([[s, pose], …], en orden) con interpolación cúbica: los intermedios («between») los pone la curva, sin tirones
## en las claves de en medio. Empieza y acaba exactamente en la primera y la última pose.
static func clip_de_claves(sk: Skeleton3D, claves: Array) -> Animation:
	var an := Animation.new()
	an.length = float((claves[claves.size() - 1] as Array)[0])
	an.loop_mode = Animation.LOOP_NONE
	var base: String = String(((claves[0] as Array)[1] as Dictionary)["base"])
	for b in sk.get_bone_count():
		var tr: int = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(tr, NodePath(base + sk.get_bone_name(b)))
		an.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
		var antes: Quaternion = Quaternion.IDENTITY
		for k in claves.size():
			var q: Quaternion = (((claves[k] as Array)[1] as Dictionary)["rot"] as Dictionary)[b] as Quaternion
			if k > 0 and antes.dot(q) < 0.0:
				q = -q                              # mismo hemisferio que la clave anterior: la curva va por el camino corto
			an.rotation_track_insert_key(tr, float((claves[k] as Array)[0]), q)
			antes = q
	var tc: int = an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(tc, NodePath(base + CADERA))
	an.track_set_interpolation_type(tc, Animation.INTERPOLATION_CUBIC)
	for c in claves:
		an.position_track_insert_key(tc, float((c as Array)[0]), ((c as Array)[1] as Dictionary)["cadera"] as Vector3)
	return an
