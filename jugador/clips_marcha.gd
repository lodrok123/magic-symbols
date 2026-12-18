extends RefCounted
## 15/12/2026 · CLIPS DE MARCHA CON AVANCE PROPIO (frenadas, medias vueltas, arranques y paso lateral de Mixamo; Pablo: «revisados los clips, aprobados»).
##
## Los clips de Mixamo traen el avance y el giro metidos en la cadera («root motion»). En el juego el cuerpo lo mueve y lo gira `Jugador3D`, así que aquí se
## saca una copia EN EL SITIO de cada clip:
##   · se quita lo que la cadera se desplaza en horizontal (se queda la altura: el bote del paso y el agacharse de la frenada);
##   · si se pide, se quita también lo que la cadera gira sobre la vertical, y ese giro se devuelve como curva para que lo haga el nodo del personaje
##     (así la media vuelta acaba con la pose mirando al frente y no hay que deshacer 180° en el fundido con el clip siguiente).
## No toca el clip original (lo comparten las copias del modelo). Sin dependencias del juego: se puede medir sin escena.

const FPS: float = 30.0


## Devuelve {"anim": Animation en el sitio, "giro": PackedFloat32Array con los radianes girados sobre la vertical cada 1/FPS s (acumulados, empieza en 0),
## "avance": PackedVector2Array con lo recorrido en el suelo (x, z en el espacio del esqueleto, unidades del esqueleto) cada 1/FPS s}.
## `quitar_giro`: 0 = deja el giro en la cadera · 1 = lo quita entero (curva real: medias vueltas) · 2 = quita solo una rampa lineal hasta el giro final
## (frenadas que acaban ladeadas: se conserva el contoneo de la cadera y la pose final mira al frente).
static func en_sitio(an: Animation, sk: Skeleton3D, quitar_giro: int = 0) -> Dictionary:
	var r: Animation = an.duplicate(true) as Animation
	var t_pos: int = -1
	var t_rot: int = -1
	for i in r.get_track_count():
		if String(r.track_get_path(i).get_concatenated_subnames()) != "mixamorig_Hips":
			continue
		if r.track_get_type(i) == Animation.TYPE_POSITION_3D:
			t_pos = i
		elif r.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			t_rot = i
	var n: int = int(round(an.length * FPS))
	var giro := PackedFloat32Array()
	var avance := PackedVector2Array()
	giro.resize(n + 1)
	avance.resize(n + 1)
	if t_pos < 0 or t_rot < 0 or n < 1:
		return {"anim": r, "giro": giro, "avance": avance}
	# La vertical y dos ejes del suelo en el espacio del esqueleto (el modelo puede traerlo girado).
	var arriba: Vector3 = (sk.global_transform.basis.inverse() * Vector3.UP).normalized()
	var eje_x: Vector3 = (sk.global_transform.basis.inverse() * sk.global_transform.basis.x.slide(Vector3.UP)).slide(arriba).normalized()
	var eje_z: Vector3 = eje_x.cross(arriba).normalized()
	var p0: Vector3 = an.position_track_interpolate(t_pos, 0.0)
	var reposo: Vector3 = sk.get_bone_rest(sk.find_bone("mixamorig_Hips")).origin
	var centro: Vector3 = reposo - arriba * reposo.dot(arriba)
	var q0: Quaternion = an.rotation_track_interpolate(t_rot, 0.0)
	var frente0: Vector3 = (q0 * eje_z).slide(arriba).normalized()
	var pos: Array = []
	var rot: Array = []
	var ant: float = 0.0
	var acum: float = 0.0
	for f in n + 1:
		var t: float = minf(float(f) / FPS, an.length)
		var p: Vector3 = an.position_track_interpolate(t_pos, t)
		var q: Quaternion = an.rotation_track_interpolate(t_rot, t)
		var d: Vector3 = p - p0
		avance[f] = Vector2(d.dot(eje_x), d.dot(eje_z))
		# En horizontal, la cadera en su sitio de reposo (los clips de Mixamo la traen además desviada del centro: Idle_To_Running empieza a 1,5 u); la altura, la del clip.
		pos.append(centro + arriba * p.dot(arriba))
		var frente: Vector3 = (q * eje_z).slide(arriba).normalized()
		var ang: float = frente0.signed_angle_to(frente, arriba) if frente != Vector3.ZERO else ant
		acum += angle_difference(ant, ang)
		ant = ang
		giro[f] = acum
		rot.append(q)
	var total: float = giro[n]
	for f in n + 1:
		var quita: float = 0.0
		if quitar_giro == 1:
			quita = giro[f]
		elif quitar_giro == 2:
			quita = total * float(f) / float(n)
		if quita != 0.0:
			rot[f] = Quaternion(arriba, -quita) * (rot[f] as Quaternion)
		if quitar_giro != 1:
			giro[f] = 0.0
	for tr in [t_pos, t_rot]:
		while r.track_get_key_count(tr) > 0:
			r.track_remove_key(tr, 0)
	for f in n + 1:
		var t: float = minf(float(f) / FPS, an.length)
		r.position_track_insert_key(t_pos, t, pos[f])
		r.rotation_track_insert_key(t_rot, t, rot[f])
	return {"anim": r, "giro": giro, "avance": avance}


## Sustituye en `an` los brazos (hombro, brazo, antebrazo, mano y dedos de los dos lados) por los del clip `de` (el andar o el correr al que da paso):
## los clips de arranque de Mixamo llevan los puños recogidos delante del pecho y en la jugadora parecía que mirase un reloj (Pablo, 15/12). El segundo `desde`
## de `an` toma el segundo 0 de `de`, y a partir de ahí `de` corre a `ritmo` veces el tiempo de `an` (en bucle). Las pistas han de tener la misma ruta.
const HUESOS_BRAZO: PackedStringArray = ["Shoulder", "Arm", "Hand"]
## 15/12 (Pablo, vídeo: «mira el movimiento de cabeza»): el arranque de Mixamo echa el tronco y la cabeza hacia delante y de lado, y con la capucha se ve
## como un cabeceo que se endereza de golpe al entrar el andar. Con `tronco` también la columna, el cuello y la cabeza salen del bucle: del clip de arranque
## quedan la cadera y las piernas.
## La cadera tambien (solo su giro; la altura sigue siendo la del clip): la del arranque va torcida hasta 30 grados y arrastraba tronco y cabeza.
const HUESOS_TRONCO: PackedStringArray = ["Spine", "Neck", "Head", "Hips"]

static func poner_brazos(an: Animation, de: Animation, desde: float, ritmo: float, tronco: bool = false) -> void:
	if de == null or de.length <= 0.0:
		return
	var origen: Dictionary = {}
	for i in de.get_track_count():
		if de.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			origen[String(de.track_get_path(i))] = i
	var n: int = int(round(an.length * FPS))
	for i in an.get_track_count():
		if an.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var hueso: String = String(an.track_get_path(i).get_concatenated_subnames())
		var es_brazo: bool = false
		for h in HUESOS_BRAZO:
			if hueso.contains(h):
				es_brazo = true
		if tronco:
			for h in HUESOS_TRONCO:
				if hueso.contains(h):
					es_brazo = true
		if not es_brazo or not origen.has(String(an.track_get_path(i))):
			continue
		var j: int = origen[String(an.track_get_path(i))]
		while an.track_get_key_count(i) > 0:
			an.track_remove_key(i, 0)
		for f in n + 1:
			var t: float = minf(float(f) / FPS, an.length)
			an.rotation_track_insert_key(i, t, de.rotation_track_interpolate(j, fposmod((t - desde) * ritmo, de.length)))


## ESPEJA `an` de izquierda a derecha (15/12: el giro en parado de Mixamo, Quick_180_Turn, solo gira hacia un lado): cada hueso toma la pista de su gemelo
## (Left <-> Right; los del centro, la suya) reflejada en el plano que parte el cuerpo en dos (giro (x, y, z, w) -> (x, -y, -z, w); posición x -> -x). Vale para
## esqueletos cuyo reposo es simétrico, como el de Mixamo. Devuelve una copia.
static func espejar(an: Animation) -> Animation:
	var r: Animation = an.duplicate(true) as Animation
	var por_ruta: Dictionary = {}
	for i in an.get_track_count():
		por_ruta["%d|%s" % [an.track_get_type(i), String(an.track_get_path(i))]] = i
	for i in r.get_track_count():
		var tipo: int = r.track_get_type(i)
		if tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_POSITION_3D:
			continue
		var ruta: String = String(r.track_get_path(i))
		var gemela: String = ruta
		if ruta.contains("Left"):
			gemela = ruta.replace("Left", "Right")
		elif ruta.contains("Right"):
			gemela = ruta.replace("Right", "Left")
		var j: int = int(por_ruta.get("%d|%s" % [tipo, gemela], -1))
		if j < 0:
			continue
		while r.track_get_key_count(i) > 0:
			r.track_remove_key(i, 0)
		for k in an.track_get_key_count(j):
			var t: float = an.track_get_key_time(j, k)
			if tipo == Animation.TYPE_ROTATION_3D:
				var q: Quaternion = an.track_get_key_value(j, k)
				r.rotation_track_insert_key(i, t, Quaternion(q.x, -q.y, -q.z, q.w))
			else:
				var p: Vector3 = an.track_get_key_value(j, k)
				r.position_track_insert_key(i, t, Vector3(-p.x, p.y, p.z))
	return r


## El valor de una curva de `en_sitio` en el segundo `t` del clip (interpolado).
static func muestra(curva: PackedFloat32Array, t: float) -> float:
	if curva.is_empty():
		return 0.0
	var x: float = clampf(t * FPS, 0.0, float(curva.size() - 1))
	var i: int = int(floor(x))
	var j: int = mini(i + 1, curva.size() - 1)
	return lerpf(curva[i], curva[j], x - float(i))
