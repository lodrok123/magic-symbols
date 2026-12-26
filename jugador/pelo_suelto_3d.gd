extends SkeletonModifier3D

## Las tres zonas se mueven en el espacio de la cabeza. No se toca la pose de Head.
const NOMBRES := ["pelo_elfa_izq", "pelo_elfa_nuca", "pelo_elfa_der"]
var _ids := PackedInt32Array()
var _angulos: Array[Vector2] = []
var _vel: Array[Vector2] = []
var _prev := Vector3.ZERO
var _centro := Vector3.ZERO
var _anterior := Vector3.ZERO
var _rapidez := 0.0
var _conjurando: Callable
var _nuevo := true

func preparar(sk: Skeleton3D, conjurando := Callable()) -> void:
	_conjurando = conjurando
	for nombre in NOMBRES:
		var idx := sk.find_bone(nombre)
		if idx < 0:
			return
		_ids.append(idx)
		_angulos.append(Vector2.ZERO)
		_vel.append(Vector2.ZERO)
	activar(false)

func activar(suelto: bool) -> void:
	active = suelto and _ids.size() == 3
	_nuevo = true

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or delta <= 0.0 or _ids.size() != 3:
		return
	var xf := sk.global_transform
	var cabeza := sk.get_bone_global_pose(sk.get_bone_parent(_ids[0]))
	var centro := cabeza * Vector3(0,0.12,0)
	var frente := xf.basis.z.normalized()
	var avance := xf.origin - _prev
	_prev = xf.origin
	if _nuevo or avance.length() > 0.5 or delta > 0.15:
		_nuevo = false
		_angulos.fill(Vector2.ZERO)
		_vel.fill(Vector2.ZERO)
		_anterior = frente
		_centro = centro
		_rapidez = 0.0
		return
	var dt := minf(delta,0.05)
	var velocidad := Vector2(avance.x,avance.z).length() / delta
	_rapidez = lerpf(_rapidez, clampf(velocidad / 3.0,0.0,1.0),1.0-exp(-12.0*dt))
	# Los impulsos proceden de la animación real de cada paso y del giro del personaje.
	var paso := (centro - _centro) / delta
	_centro = centro
	var giro := _anterior.signed_angle_to(frente,Vector3.UP) / delta
	_anterior = frente
	var apoyo := clampf(-paso.y * 1.7,-1.0,1.0)
	var vaiven := clampf(-paso.x * 2.4 + giro * 0.13,-1.0,1.0)
	var subida := clampf(avance.y / (7.0 * delta), -1.0, 1.0)
	# Con los pies quietos, la inercia procede del gesto de la cabeza.
	var gesto := Vector2.ZERO
	if _conjurando.is_valid() and _conjurando.call():
		gesto = Vector2(paso.z - 0.45*paso.y, -paso.x).limit_length(0.55)*0.088
	var pasos := ceili(dt*120.0)
	var h := dt/pasos
	for i in 3:
		var lado := float(1-i)
		var empuje := (0.117 if i == 1 else 0.084) + 0.079 * apoyo - 0.025 * lado * vaiven
		var balanceo := 0.076 * vaiven + lado * (0.036 + 0.047 * apoyo)
		var objetivo := Vector2(empuje,balanceo).limit_length(0.20) * _rapidez
		objetivo += gesto * (1.0 - 0.35*_rapidez)
		objetivo = (objetivo - Vector2(0.073, lado*0.055)*subida).limit_length(0.22)
		var frecuencia := 21.0 + lado * 1.7 if i != 1 else 17.5
		var a := _angulos[i]
		var v := _vel[i]
		for k in pasos:
			v += ((objetivo-a)*frecuencia*frecuencia - v*1.36*frecuencia)*h
			a += v*h
		_angulos[i] = a
		_vel[i] = v
		var reposo := sk.get_bone_rest(_ids[i]).basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(_ids[i],reposo * Quaternion(Vector3.RIGHT,a.x) * Quaternion(Vector3.BACK,a.y))
