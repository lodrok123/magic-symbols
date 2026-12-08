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


## La pose `p` como clip en bucle de `periodo` s, HORNEADO a 12 claves por segundo. `respira`: grados que cabecea el pecho (mixamorig_Spine1) en cada respiración (0 = estatua).
## `o` (opcional): "cadera": u que sube y baja la cadera con la respiración; "fijas": contactos que NO se mueven aunque el cuerpo respire (mismas claves que las fijaciones
## de `clip_de_claves`, sin tiempos), con "vaiven": Vector3 (cuánto oscila el punto: unos puños vivos en la guardia) y "fase" (rad). Sin fijar, los brazos cuelgan del pecho
## como péndulos y los puños «apoyados» se ven flotando.
static func animacion(sk: Skeleton3D, p: Dictionary, periodo: float = 3.0, respira: float = 1.5, o: Dictionary = {}) -> Animation:
	var an := Animation.new()
	an.length = periodo
	an.loop_mode = Animation.LOOP_LINEAR
	var base: String = String(p["base"])
	var pecho: int = sk.find_bone("mixamorig_Spine1")
	var nb: int = sk.get_bone_count()
	var n: int = maxi(int(round(periodo * 12.0)), 2)
	var pistas: Array = []
	for b in nb:
		var tr: int = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(tr, NodePath(base + sk.get_bone_name(b)))
		pistas.append(tr)
	var tc: int = an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(tc, NodePath(base + CADERA))
	var antes: Dictionary = {}
	for f in n + 1:
		var fase: float = TAU * float(f % n) / float(n)
		var w: float = (1.0 - cos(fase)) * 0.5
		var q: Dictionary = copia(p)
		if pecho >= 0 and respira > 0.0:
			q["rot"][pecho] = (p["rot"][pecho] as Quaternion) * Quaternion(Vector3.RIGHT, deg_to_rad(-respira * w))
		q["cadera"] = (p["cadera"] as Vector3) + Vector3(0.0, float(o.get("cadera", 0.0)) * w, 0.0)
		for fj in o.get("fijas", []):
			var fd: Dictionary = fj
			var obj: Vector3 = (fd["objetivo"] as Vector3) + (fd.get("vaiven", Vector3.ZERO) as Vector3) * sin(fase + float(fd.get("fase", 0.0)))
			ik(sk, q, String(fd["raiz"]), String(fd["medio"]), String(fd["punta"]), obj, fd["polo"] as Vector3, bool(fd.get("conservar", false)))
			if fd.has("hijo"):
				apuntar(sk, q, String(fd["punta"]), String(fd["hijo"]), fd["dir"] as Vector3)
		var tt: float = periodo * float(f) / float(n)
		for b in nb:
			var r: Quaternion = q["rot"][b] as Quaternion
			if antes.has(b) and (antes[b] as Quaternion).dot(r) < 0.0:
				r = -r
			antes[b] = r
			an.rotation_track_insert_key(int(pistas[b]), tt, r)
		an.position_track_insert_key(tc, tt, q["cadera"] as Vector3)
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


## Dónde está `hueso` (su origen) en el espacio del esqueleto con la pose `p`.
static func posicion(sk: Skeleton3D, p: Dictionary, hueso: String) -> Vector3:
	return (_globales(sk, p)[sk.find_bone(hueso)] as Transform3D).origin


## IK de dos huesos: lleva `punta` (mano o pie) al punto `objetivo` del espacio del esqueleto doblando `raiz` (brazo o muslo) y `medio` (antebrazo o pierna). `polo`: hacia dónde
## apunta la articulación de en medio (codo o rodilla). `conservar`: la punta mantiene la orientación que tenía (un pie que sigue plano en el suelo).
## Es lo que FIJA un contacto: orientar huesos a ojo no garantiza que el puño toque el suelo ni que se quede quieto mientras el cuerpo se mueve.
static func ik(sk: Skeleton3D, p: Dictionary, raiz: String, medio: String, punta: String, objetivo: Vector3, polo: Vector3, conservar: bool = false) -> void:
	var br: int = sk.find_bone(raiz)
	var bm: int = sk.find_bone(medio)
	var bp: int = sk.find_bone(punta)
	if br < 0 or bm < 0 or bp < 0:
		return
	var g: Array = _globales(sk, p)
	var a: Vector3 = (g[br] as Transform3D).origin
	var l1: float = ((g[bm] as Transform3D).origin - a).length()
	var l2: float = ((g[bp] as Transform3D).origin - (g[bm] as Transform3D).origin).length()
	var base_punta: Basis = (g[bp] as Transform3D).basis.orthonormalized()
	var hacia: Vector3 = objetivo - a
	var d: float = clampf(hacia.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var n: Vector3 = hacia.normalized()
	var x: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h: float = sqrt(maxf(l1 * l1 - x * x, 0.0))
	var pd: Vector3 = polo - n * polo.dot(n)
	pd = pd.normalized() if pd.length() > 0.001 else n.cross(Vector3.RIGHT).normalized()
	var codo: Vector3 = a + n * x + pd * h
	apuntar(sk, p, raiz, medio, codo - a)
	apuntar(sk, p, medio, punta, a + n * d - codo)
	if conservar:
		g = _globales(sk, p)
		p["rot"][bp] = ((g[bm] as Transform3D).basis.orthonormalized().inverse() * base_punta).get_rotation_quaternion()


## Peso (0-1) de una fijación en el instante `t`: sube de 0 a 1 entre t0 y t0+entra, aguanta, y baja entre t1-sale y t1.
static func _peso(f: Dictionary, t: float) -> float:
	var t0: float = float(f["t0"])
	var t1: float = float(f["t1"])
	if t <= t0 or t >= t1:
		return 0.0
	var w: float = minf((t - t0) / maxf(float(f.get("entra", 0.25)), 0.001), (t1 - t) / maxf(float(f.get("sale", 0.25)), 0.001))
	w = clampf(w, 0.0, 1.0)
	return w * w * (3.0 - 2.0 * w)


## Un clip SIN bucle que va por las poses clave `claves` ([[s, pose, curva opcional], …], en orden). Los intermedios («between») se HORNEAN a `FPS`: de clave a clave por el camino corto
## y después un suavizado de `suavizado` s que redondea el paso por las claves de en medio (sin los rebotes de una curva cúbica, que estiraban la malla). Arranca y frena
## con suavidad, y empieza y acaba EXACTAMENTE en la primera y la última pose.
## `fijaciones`: contactos que se mantienen FOTOGRAMA A FOTOGRAMA con IK mientras el cuerpo se mueve. Cada una: {"raiz", "medio", "punta", "objetivo": Vector3, "polo": Vector3,
## "t0", "t1", "entra", "sale" (s), y opcionales "hijo" + "dir" (orientar la punta: su hueso hijo mira a `dir`) o "conservar": true}.
## Una clave [s, pose, curva, true] es MARCADA: el suavizado no le quita amplitud (ver `CONSERVA_ANCHO`).
const FPS: float = 30.0
static var CONSERVA_ANCHO: float = 0.14            ## s a cada lado de una clave marcada en que el suavizado va cediendo
static func clip_de_claves(sk: Skeleton3D, claves: Array, suavizado: float = 0.16, fijaciones: Array = []) -> Animation:
	var an := Animation.new()
	var dur: float = float((claves[claves.size() - 1] as Array)[0])
	an.length = dur
	an.loop_mode = Animation.LOOP_NONE
	var base: String = String(((claves[0] as Array)[1] as Dictionary)["base"])
	var n: int = int(round(dur * FPS)) + 1
	var nb: int = sk.get_bone_count()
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
		if (claves[k + 1] as Array).size() > 2:
			u = pow(u, float((claves[k + 1] as Array)[2]))      # curva del tramo que LLEGA a esa clave: >1 acelera hacia ella (golpe), <1 frena
		if k == 0:
			u = pow(u, 1.7)
		if k == claves.size() - 2:
			u = 1.0 - pow(1.0 - u, 1.7)
		tramo.append(k)
		avance.append(u)
	var pasadas: int = int(round(2.0 * pow(suavizado * FPS, 2.0)))
	# 7/12 (revisión de Pablo, punto 4: «el suavizado borra la anticipación y el golpe»): las claves MARCADAS (4.º elemento true: hundirse antes de empujar, lo más alto, el
	# pisotón, los puños que se plantan) conservan su amplitud: cerca de ellas el fotograma vuelve a la curva sin suavizar (peso 1 en la clave, 0 a `CONSERVA_ANCHO` s).
	var conserva: PackedFloat32Array = PackedFloat32Array()
	conserva.resize(n)
	for c in claves:
		var ca: Array = c
		if ca.size() > 3 and bool(ca[3]):
			for f in n:
				var w: float = clampf(1.0 - absf(float(f) / FPS - float(ca[0])) / CONSERVA_ANCHO, 0.0, 1.0)
				conserva[f] = maxf(conserva[f], w * w * (3.0 - 2.0 * w))
	var todo: Array = []                           # todo[hueso][fotograma] = Quaternion
	for b in nb:
		var qs: Array = []
		for f in n:
			var qa: Quaternion = (((claves[tramo[f]] as Array)[1] as Dictionary)["rot"] as Dictionary)[b] as Quaternion
			var qb: Quaternion = (((claves[tramo[f] + 1] as Array)[1] as Dictionary)["rot"] as Dictionary)[b] as Quaternion
			var q: Quaternion = qa.slerp(qb, avance[f])
			if f > 0 and (qs[f - 1] as Quaternion).dot(q) < 0.0:
				q = -q
			qs.append(q)
		var crudo: Array = qs.duplicate()
		for p in pasadas:
			var nuevo: Array = qs.duplicate()
			for f in range(1, n - 1):
				var a0: Quaternion = qs[f - 1] as Quaternion
				var a1: Quaternion = qs[f] as Quaternion
				var a2: Quaternion = qs[f + 1] as Quaternion
				nuevo[f] = Quaternion(a0.x + 2.0 * a1.x + a2.x, a0.y + 2.0 * a1.y + a2.y, a0.z + 2.0 * a1.z + a2.z, a0.w + 2.0 * a1.w + a2.w).normalized()
			qs = nuevo
		for f in n:
			if conserva[f] > 0.0:
				qs[f] = (qs[f] as Quaternion).slerp(crudo[f] as Quaternion, conserva[f])
		todo.append(qs)
	var ps: Array = []
	for f in n:
		var pa: Vector3 = ((claves[tramo[f]] as Array)[1] as Dictionary)["cadera"] as Vector3
		var pb: Vector3 = ((claves[tramo[f] + 1] as Array)[1] as Dictionary)["cadera"] as Vector3
		ps.append(pa.lerp(pb, avance[f]))
	var ps_crudo: Array = ps.duplicate()
	for p in pasadas:
		var nuevo_p: Array = ps.duplicate()
		for f in range(1, n - 1):
			nuevo_p[f] = ((ps[f - 1] as Vector3) + 2.0 * (ps[f] as Vector3) + (ps[f + 1] as Vector3)) * 0.25
		ps = nuevo_p
	for f in n:
		if conserva[f] > 0.0:
			ps[f] = (ps[f] as Vector3).lerp(ps_crudo[f] as Vector3, conserva[f])
	# Contactos fijos: IK en cada fotograma en que la fijación pesa
	for fj in fijaciones:
		var fd: Dictionary = fj
		var huesos: Array = [sk.find_bone(String(fd["raiz"])), sk.find_bone(String(fd["medio"])), sk.find_bone(String(fd["punta"]))]
		for f in range(1, n - 1):
			var w: float = _peso(fd, float(f) / FPS)
			if w <= 0.0:
				continue
			var rot: Dictionary = {}
			for b in nb:
				rot[b] = (todo[b] as Array)[f]
			var pose: Dictionary = {"rot": rot, "cadera": ps[f], "base": base}
			ik(sk, pose, String(fd["raiz"]), String(fd["medio"]), String(fd["punta"]), fd["objetivo"] as Vector3, fd["polo"] as Vector3, bool(fd.get("conservar", false)))
			if fd.has("hijo"):
				apuntar(sk, pose, String(fd["punta"]), String(fd["hijo"]), fd["dir"] as Vector3)
			for b in huesos:
				var antes: Quaternion = (todo[int(b)] as Array)[f] as Quaternion
				var q2: Quaternion = rot[int(b)] as Quaternion
				if antes.dot(q2) < 0.0:
					q2 = -q2
				(todo[int(b)] as Array)[f] = antes.slerp(q2, w)
	for b in nb:
		var tr: int = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(tr, NodePath(base + sk.get_bone_name(b)))
		for f in n:
			an.rotation_track_insert_key(tr, minf(float(f) / FPS, dur), (todo[b] as Array)[f] as Quaternion)
	var tc: int = an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(tc, NodePath(base + CADERA))
	for f in n:
		an.position_track_insert_key(tc, minf(float(f) / FPS, dur), ps[f] as Vector3)
	return an
