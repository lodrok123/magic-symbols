extends CapaMuelles3D

## Dos cintas de Rojo teja. El nudo conserva los pesos de Spine2.
## Cada tramo conserva la longitud de reposo y persigue la dirección del anterior.
const TRAMOS := 5
var _direcciones: Array[Vector3] = []
var _impulsos: Array[Vector3] = []
var _anterior := Vector3.ZERO
var _marcha := 0.0
var _prev_pecho := Basis.IDENTITY
var _fase := 0.0

func preparar(sk: Skeleton3D) -> void:
	_cadenas.clear()
	for lado in 2:
		var ids := PackedInt32Array()
		for j in TRAMOS + 1:
			var idx := sk.find_bone("capa_teja_%d_%d" % [lado, j])
			if idx < 0:
				push_error("Rojo teja: falta el hueso %d de la cinta %d" % [j, lado])
				return
			ids.append(idx)
		_cadenas.append(ids)
	# Dar holgura a la cinta larga junto al hombro, en el espacio del pecho.
	var raiz := sk.find_bone("capa_teja_0_0")
	var base := sk.get_bone_global_rest(sk.get_bone_parent(raiz)).basis
	sk.set_bone_pose_position(raiz, sk.get_bone_rest(raiz).origin + base.inverse() * Vector3.FORWARD * 0.008)
	_direcciones.resize(2 * TRAMOS)
	_impulsos.resize(2 * TRAMOS)
	_listo = true
	reset()


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if not _listo or sk == null or delta <= 0.0:
		return
	var dt := minf(delta, 0.05)
	var mundo := sk.global_transform
	var rot := mundo.basis.orthonormalized()
	var inv := rot.transposed()
	var avance := mundo.origin - _anterior
	_anterior = mundo.origin
	# Tras aparecer, cambiar de mapa o teletransportarse, no arrastrar la inercia anterior.
	if avance.length() > 0.55 or delta > 0.15:
		_reiniciar = true
	var rapidez := Vector2(avance.x, avance.z).length() / delta
	if _reiniciar:
		_marcha = 0.0
		_impulsos.fill(Vector3.ZERO)
	_marcha = lerpf(_marcha, clampf(rapidez / 3.0, 0.0, 1.0), 1.0 - exp(-10.0 * dt))
	_fase = fmod(_fase + dt * (6.6 + 5.2 * _marcha), TAU)
	# Mantener la referencia de la espalda incluso al rodar boca abajo.
	var id := sk.get_bone_parent(_cadenas[0][0])
	var pecho := rot * (sk.get_bone_global_pose(id).basis * sk.get_bone_global_rest(id).basis.inverse()).orthonormalized()
	var vuelta := 1.0 - smoothstep(0.44,0.94,pecho.y.y)
	var transporte := Basis.IDENTITY.slerp(pecho * _prev_pecho.transposed(), vuelta)
	_prev_pecho = pecho
	var atras := -pecho.z
	var descenso := 0.0 if _reiniciar else clampf(-avance.y/(7.0*delta),-1.0,1.0)
	var pasos := ceili(dt * 100.0)
	var h := dt / pasos
	for lado in 2:
		var ids: PackedInt32Array = _cadenas[lado]
		var padre := sk.get_bone_global_pose(sk.get_bone_parent(ids[0]))
		var reposo := padre
		var signo := 1.0 if lado == 0 else -1.0
		for j in TRAMOS:
			var i := lado * TRAMOS + j
			var local := sk.get_bone_rest(ids[j])
			reposo = reposo * local
			var eje := sk.get_bone_rest(ids[j+1]).origin.normalized()
			var caida := (rot * reposo.basis * eje).normalized()
			var parte := float(j+1) / TRAMOS
			var fase := _fase - parte * 3.9 + lado * 1.55
			var aire := _marcha * (0.65 + 0.35 * parte)
			# La cola corta tiene menos superficie y recupera su postura antes.
			var objetivo := caida + Vector3.DOWN * 0.18
			objetivo += atras * aire * (1.05 - lado * 0.24)
			objetivo += Vector3.UP * aire * (0.74 - 0.18 * lado + 0.52 * sin(fase))
			objetivo += rot.x * (signo * 0.06 + aire * 0.32 * cos(fase))
			objetivo += atras * (0.42 * maxf(0.0,descenso)) + Vector3.UP * (0.62 * descenso)
			objetivo = objetivo.normalized().lerp(-pecho.y + atras*0.38 + pecho.x*signo*0.18, vuelta).normalized()
			if j > 0:
				objetivo = objetivo.slerp(_direcciones[i-1], 0.15)
			var d := objetivo if _reiniciar else transporte * _direcciones[i]
			var v := transporte * _impulsos[i]
			var omega := 19.0 + lado * 3.0 - 8.5 * parte
			for paso in pasos:
				v += ((objetivo - d) * omega * omega - v * (1.28 * omega)) * h
				d = (d + v * h).normalized()
				# Mantener la cinta detrás del cuerpo, incluso en giros rápidos.
				var lateral := clampf(d.dot(pecho.x), -0.56, 0.56)
				d = (atras * maxf(0.30, d.dot(atras)) + pecho.x * lateral + pecho.y * minf(d.dot(pecho.y), 0.14)).normalized()
				v = v.slide(d)
			_direcciones[i] = d
			_impulsos[i] = v
			# Transporte desde el reposo sin acumular torsión en los extremos.
			var giro := Basis(Quaternion(caida, d))
			var orientacion := inv * giro * rot * reposo.basis.orthonormalized()
			var relativa := padre.basis.orthonormalized().transposed() * orientacion
			sk.set_bone_pose_rotation(ids[j], relativa.get_rotation_quaternion())
			padre.basis = orientacion
	_reiniciar = false
