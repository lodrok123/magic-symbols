extends RefCounted
## HONDA COLGANTE (28/12/2026). La honda del goblin hondero va dentro de su esqueleto (`honda_mano`, hijo de la mano derecha) y sus clips propios la mueven, pero los
## prestados (ClipsFamilia.extras_para: golpe, morir, quemarse, ahogo…) no traen pistas de esos huesos: la honda seguía rígida a la mano y salía tiesa hacia un lado.
## Aquí se le hornea a cada clip prestado una pista de giro de `honda_mano` que la deja colgando hacia abajo, muestreada a FPS, y apoyada en el suelo si no le cabe.
## OJO: los clips propios NO traen pista de `honda_mano` ya importados (va rígida a la mano y el importador quita las pistas inmóviles, `remove_immutable_tracks`), pero
## sí las del resto de la cuerda, simuladas contando con esa mano: por eso se reconoce un clip propio por tener giro de CUALQUIER hueso `honda_*`, y no se toca.
## Se usa con preload (sin class_name): `colgar(ap, sk)`.

const HUESO: String = "honda_mano"
const PUNTAS: Array = ["honda_bolsa", "honda_piedra"]    ## el punto más bajo de la honda en reposo se mide con estos
const MARGEN: float = 0.05                               ## lo que la malla baja por debajo del hueso más bajo (u del modelo)
const SUELO_MIN: float = 0.03                            ## altura mínima del punto más bajo de la honda
const FPS: float = 30.0
const PIEDRA_ESCONDIDA: float = 0.001                    ## 28/12 (Pablo): la honda va vacía y la piedra solo se saca al atacar
const VUELTA_PLENA: float = PI / 9.0                     ## inclinación a partir de la cual la honda ya está puesta de plano


## Añade la pista a los clips de `ap` que no muevan la honda y completa en TODOS las pistas de la honda que falten con el reposo: con el AnimationPlayer suelto
## (laboratorios, capturas) un hueso sin pista se queda como lo dejó el clip anterior. No toca las que ya hay y llamarlo dos veces no añade nada (caché compartida).
static func colgar(ap: AnimationPlayer, sk: Skeleton3D) -> void:
	if sk.find_bone(HUESO) < 0:
		return
	var raiz: Node = ap.get_node_or_null(ap.root_node)
	if raiz == null:
		return
	var ruta := NodePath(String(raiz.get_path_to(sk)) + ":" + HUESO)
	for nombre in ap.get_animation_list():
		var an: Animation = ap.get_animation(nombre)
		if not _mueve_honda(an):
			_hornear(an, sk, ruta)
		_completar(an, sk, String(raiz.get_path_to(sk)) + ":")


## Para cada hueso `honda_*`, giro y posición con una sola clave igual al reposo (y la piedra escondida), si el clip no trae esa pista.
static func _completar(an: Animation, sk: Skeleton3D, prefijo: String) -> void:
	for b in sk.get_bone_count():
		var nombre: String = sk.get_bone_name(b)
		if not nombre.begins_with("honda_"):
			continue
		var ruta := NodePath(prefijo + nombre)
		var reposo: Transform3D = sk.get_bone_rest(b)
		if an.find_track(ruta, Animation.TYPE_ROTATION_3D) < 0:
			an.rotation_track_insert_key(_pista_nueva(an, Animation.TYPE_ROTATION_3D, ruta), 0.0, ClipsFamilia._Ctx._quat(reposo.basis))
		if an.find_track(ruta, Animation.TYPE_POSITION_3D) < 0:
			an.position_track_insert_key(_pista_nueva(an, Animation.TYPE_POSITION_3D, ruta), 0.0, reposo.origin)
		if nombre == "honda_piedra" and an.find_track(ruta, Animation.TYPE_SCALE_3D) < 0:
			an.scale_track_insert_key(_pista_nueva(an, Animation.TYPE_SCALE_3D, ruta), 0.0, Vector3.ONE * PIEDRA_ESCONDIDA)


static func _pista_nueva(an: Animation, tipo: int, ruta: NodePath) -> int:
	var t: int = an.add_track(tipo)
	an.track_set_path(t, ruta)
	return t


static func _mueve_honda(an: Animation) -> bool:
	for t in an.get_track_count():
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(an.track_get_path(t)).get_slice(":", 1).begins_with("honda_"):
			return true
	return false


## Cuánto cuelga la honda por debajo de `honda_mano` en el reposo (con el margen de la malla).
static func largo(sk: Skeleton3D) -> float:
	var y_mano: float = sk.get_bone_global_rest(sk.find_bone(HUESO)).origin.y
	var bajo: float = 0.0
	for n in PUNTAS:
		var b: int = sk.find_bone(String(n))
		if b >= 0:
			bajo = maxf(bajo, y_mano - sk.get_bone_global_rest(b).origin.y)
	return bajo + MARGEN


static func _hornear(an: Animation, sk: Skeleton3D, ruta: NodePath) -> void:
	var honda: int = sk.find_bone(HUESO)
	var mano: int = sk.get_bone_parent(honda)
	var cadera: int = sk.find_bone("mixamorig_Hips")
	# Las pistas del clip por hueso y tipo (el nombre del hueso va detrás de «:», como en ClipsFamilia).
	var rot: Dictionary = {}
	var pos: Dictionary = {}
	var esc: Dictionary = {}
	for t in an.get_track_count():
		var b: int = sk.find_bone(String(an.track_get_path(t)).get_slice(":", 1))
		if b < 0 or an.track_get_key_count(t) == 0:
			continue
		match an.track_get_type(t):
			Animation.TYPE_ROTATION_3D: rot[b] = t
			Animation.TYPE_POSITION_3D: pos[b] = t
			Animation.TYPE_SCALE_3D: esc[b] = t
	var cadena: Array = []
	var i: int = mano
	while i >= 0:
		cadena.push_front(i)
		i = sk.get_bone_parent(i)
	var q_reposo: Quaternion = ClipsFamilia._Ctx._quat(sk.get_bone_global_rest(honda).basis)
	var l: float = largo(sk)
	var pista: int = an.add_track(Animation.TYPE_ROTATION_3D)
	an.track_set_path(pista, ruta)
	var anterior := Quaternion.IDENTITY
	var pasos: int = maxi(int(ceil(an.length * FPS)), 1)
	var vuelta: float = 0.0                    # giro sobre la vertical con el que se posa (se recuerda para no dar la vuelta entre muestras)
	for k in pasos + 1:
		var tiempo: float = minf(float(k) / FPS, an.length)
		var g := Transform3D.IDENTITY          # pose global de la mano (espacio del esqueleto)
		var p_cadera := Vector3.ZERO
		for b in cadena:
			g = g * _local(an, sk, b, tiempo, rot, pos, esc)
			if b == cadera:
				p_cadera = g.origin
		var p_honda: Vector3 = g * _local(an, sk, honda, tiempo, rot, pos, esc).origin
		var giro := Quaternion.IDENTITY        # lo que se aparta de la vertical, en el espacio del esqueleto
		if p_honda.y - l < SUELO_MIN:
			var inclina: float = acos(clampf((p_honda.y - SUELO_MIN) / l, 0.0, 1.0))
			var fuera := Vector3(p_honda.x - p_cadera.x, 0.0, p_honda.z - p_cadera.z)
			fuera = fuera.normalized() if fuera.length() > 0.02 else Vector3.LEFT
			var eje: Vector3 = Vector3.DOWN.cross(fuera).normalized()
			# La honda es plana (su ancho va en el z del reposo): al tumbarla se pone ese ancho a lo ancho del giro; si no, un canto se clava en el suelo.
			var meta: float = Vector3.BACK.signed_angle_to(eje, Vector3.UP)
			meta -= PI * roundf((meta - vuelta) / PI)
			vuelta = meta
			giro = Quaternion(eje, inclina) * Quaternion(Vector3.UP, vuelta * clampf(inclina / VUELTA_PLENA, 0.0, 1.0))
		var q: Quaternion = (ClipsFamilia._Ctx._quat(g.basis).inverse() * giro * q_reposo).normalized()
		if k > 0 and q.dot(anterior) < 0.0:
			q = -q                             # por el camino corto
		anterior = q
		an.rotation_track_insert_key(pista, tiempo, q)


## Transformación local del hueso `b` en el instante `t`: lo que traiga el clip y, lo que no, el reposo.
static func _local(an: Animation, sk: Skeleton3D, b: int, t: float, rot: Dictionary, pos: Dictionary, esc: Dictionary) -> Transform3D:
	var reposo: Transform3D = sk.get_bone_rest(b)
	var q: Quaternion = an.rotation_track_interpolate(rot[b], t) if rot.has(b) else ClipsFamilia._Ctx._quat(reposo.basis)
	var p: Vector3 = an.position_track_interpolate(pos[b], t) if pos.has(b) else reposo.origin
	var s: Vector3 = an.scale_track_interpolate(esc[b], t) if esc.has(b) else reposo.basis.get_scale()
	return Transform3D(Basis(q) * Basis.from_scale(s), p)
