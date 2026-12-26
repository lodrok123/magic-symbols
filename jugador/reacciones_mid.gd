extends RefCounted
## 26/12/2026 · LAS ACCIONES DE MID QUE USA EL JUEGO, además del empujón del golpe F (docs/PLAN_PULIDO_ANIMACIONES_2026-12-26.md, fase 2). Solo son imagen: ni daño, ni
## tiempos, ni control cambian; moverse, rodar o lanzar las corta. Los clips salen de laboratorios/mid (`MidAcciones`), exagerados con `amplia` porque a la distancia de la
## cámara no se leían, y con los pies otra vez en el suelo (`_asentar`).
##   bloqueo    la guardia para un golpe (`Guardia._efecto_parada`)          perfecta   guardia perfecta: devuelve con la derecha (`Guardia._efecto_perfecta`)
##   encaja     un golpe normal con el libro abierto: se tambalea sin soltarlo (no corta el conjuro)
##   cae_corre  toca suelo corriendo: enlaza con la zancada (antes se agachaba del todo y salía corriendo de golpe)
## Probado y descartado: «03_06_aterrizaje_fuerte» se agacha mucho menos que el aterrizaje de siempre (UAL).
## Interruptor: `Pj3D.REACCIONES_MID = false` y todo vuelve a ser como antes.

const MidAcciones = preload("res://laboratorios/mid/acciones.gd")
## `desde`/`hasta`: s del clip. `ya`: corta en seco una mezcla a medias (el golpe ya ha llegado).
const TABLA: Dictionary = {
	"bloqueo": {"accion": "11_02_bloqueo", "estado": "guardia_bloqueo", "desde": 0.05, "hasta": 0.52, "amplia": 2.4, "mezcla": 0.05},
	"perfecta": {"accion": "11_03_contrahechizo", "estado": "guardia_perfecta", "desde": 0.27, "hasta": 0.78, "amplia": 1.5, "mezcla": 0.06},
	"encaja": {"accion": "12_02_conjuro_interrumpido", "estado": "golpeado", "desde": 0.10, "hasta": 0.62, "amplia": 1.7, "mezcla": 0.05},
	"cae_corre": {"accion": "03_07_aterrizaje_carrera", "estado": "salto_caer", "desde": 0.0, "hasta": 0.23, "amplia": 1.0, "mezcla": 0.05},
}


static func clip(cual: String) -> String:
	return "Mid_" + String(TABLA[cual]["accion"])


static func duracion(cual: String) -> float:
	return float(TABLA[cual]["hasta"]) - float(TABLA[cual]["desde"])


## Monta los clips en el reproductor. false si falta alguno.
static func preparar(ap: AnimationPlayer, sk: Skeleton3D) -> bool:
	if ap == null or sk == null:
		return false
	var acciones: Array = []
	for c: String in TABLA:
		acciones.append(TABLA[c]["accion"])
	MidAcciones.montar(ap, sk, acciones)
	for c: String in TABLA:
		if not ap.has_animation(clip(c)):
			return false
		if float(TABLA[c]["amplia"]) != 1.0:
			_exagerar(ap.get_animation(clip(c)), sk, float(TABLA[c]["amplia"]))
	return true


## Cada hueso se aparta `k` veces más de la pose con que empieza el clip (las piernas también: la cadera baja lo que pidan los pies).
static func _exagerar(a: Animation, sk: Skeleton3D, k: float) -> void:
	var suelo: Array = []
	for f in _claves(a):
		suelo.append(_pie_mas_bajo(a, sk, f))
	for i in a.get_track_count():
		if a.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var q0: Quaternion = a.track_get_key_value(i, 0)
		for f in a.track_get_key_count(i):
			var d: Quaternion = (q0.inverse() * (a.track_get_key_value(i, f) as Quaternion)).normalized()
			if d.w < 0.0:
				d = -d
			var ang: float = d.get_angle()
			if ang > 0.0001:
				a.track_set_key_value(i, f, (q0 * Quaternion(d.get_axis().normalized(), ang * k)).normalized())
	_asentar(a, sk, suelo)


## Sube o baja la cadera en cada clave para que el pie más bajo quede donde estaba antes de exagerar.
static func _asentar(a: Animation, sk: Skeleton3D, suelo: Array) -> void:
	var y: int = _pista(a, "mixamorig_Hips", Animation.TYPE_POSITION_3D)
	if y < 0:
		return
	var padre: int = sk.get_bone_parent(sk.find_bone("mixamorig_Hips"))
	var arriba: Vector3 = Vector3.UP if padre < 0 else sk.get_bone_global_rest(padre).affine_inverse().basis * Vector3.UP
	for f in suelo.size():
		a.track_set_key_value(y, f, (a.track_get_key_value(y, f) as Vector3) + arriba * (float(suelo[f]) - _pie_mas_bajo(a, sk, f)))


static func _claves(a: Animation) -> int:
	var y: int = _pista(a, "mixamorig_Hips", Animation.TYPE_POSITION_3D)
	return a.track_get_key_count(y) if y >= 0 else 0


static func _pista(a: Animation, hueso: String, tipo: int) -> int:
	for i in a.get_track_count():
		if a.track_get_type(i) == tipo and String(a.track_get_path(i).get_concatenated_subnames()) == hueso:
			return i
	return -1


## Altura del punto más bajo de los dos pies en la clave `f` (espacio del esqueleto).
static func _pie_mas_bajo(a: Animation, sk: Skeleton3D, f: int) -> float:
	var y: float = INF
	for h in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
		var b: int = sk.find_bone("mixamorig_" + h)
		var t := Transform3D.IDENTITY
		while b >= 0:
			var l: Transform3D = sk.get_bone_rest(b)
			var nombre: String = sk.get_bone_name(b)
			var r: int = _pista(a, nombre, Animation.TYPE_ROTATION_3D)
			var p: int = _pista(a, nombre, Animation.TYPE_POSITION_3D)
			if r >= 0:
				l.basis = Basis(a.track_get_key_value(r, mini(f, a.track_get_key_count(r) - 1)) as Quaternion).scaled(l.basis.get_scale())
			if p >= 0:
				l.origin = a.track_get_key_value(p, f)
			t = l * t
			b = sk.get_bone_parent(b)
		y = minf(y, t.origin.y)
	return y
