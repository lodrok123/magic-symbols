extends SkeletonModifier3D

## Bajo de las dos túnicas de jugadora_intermedia. Cada sector es hijo de la
## cadera y gira desde la costura, en ejes paralelos al modelo en reposo.
const N := 16
var _huesos := PackedInt32Array()
var _muslos := PackedInt32Array()
var _reposo: Array[Quaternion] = []
var _angulos := PackedFloat32Array()
var _vel := PackedFloat32Array()
var _cadera: int
var _prev := Vector3.ZERO
var _iniciar := true
var _marcha := 0.0

func preparar(sk: Skeleton3D) -> void:
	_cadera = sk.find_bone("mixamorig_Hips")
	_muslos = PackedInt32Array([sk.find_bone("mixamorig_LeftUpLeg"),sk.find_bone("mixamorig_RightUpLeg")])
	for i in N:
		var b := sk.find_bone("capa_bajo_%d" % i)
		if b < 0 or _cadera < 0 or _muslos.has(-1):
			active = false
			push_warning("Faltan controles del bajo de la túnica.")
			return
		_huesos.append(b)
		_reposo.append(sk.get_bone_rest(b).basis.get_rotation_quaternion())
	_angulos.resize(N)
	_vel.resize(N)

func _rodilla(sk: Skeleton3D, lado: int, local: Transform3D) -> Vector3:
	var b := _muslos[lado]
	var pose := local * sk.get_bone_global_pose(b) * sk.get_bone_global_rest(b).affine_inverse()
	return pose * Vector3(0.116 if lado==0 else -0.116, 0.493, -0.007)

func _flexion(rodilla: Vector3) -> float:
	return clampf(atan2(rodilla.z - 0.019, 0.841 - rodilla.y), -1.05, 2.45)

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _huesos.size() != N:
		return
	var local := sk.get_bone_global_rest(_cadera) * sk.get_bone_global_pose(_cadera).affine_inverse()
	var ri := _rodilla(sk,0,local)
	var rd := _rodilla(sk,1,local)
	var izq := _flexion(ri)
	var der := _flexion(rd)
	# Al encogerse, la cintura acompaña la flexión alrededor del eje de los muslos.
	# Conservar las poses globales del tronco y las piernas, incluidas manos y pies.
	var pliegue := maxf(0.0,maxf(izq,der)-1.4)
	if pliegue > 0.0:
		var ancla := Vector3(0,0.8415,0.0187)
		var giro := Basis(Vector3.RIGHT,-pliegue)
		var hijos := sk.get_bone_children(_cadera)
		var poses: Array[Transform3D] = []
		for hijo in hijos:
			poses.append(sk.get_bone_global_pose(hijo))
		sk.set_bone_global_pose(_cadera,local.affine_inverse()*Transform3D(giro,ancla-giro*ancla)*sk.get_bone_global_rest(_cadera))
		for k in hijos.size():
			if not _huesos.has(hijos[k]):
				sk.set_bone_global_pose(hijos[k],poses[k])
		izq -= pliegue
		der -= pliegue
	var avance := sk.global_position - _prev
	_prev = sk.global_position
	var dt := clampf(delta,0.0,0.05)
	if avance.length() > 0.55 or delta > 0.15:
		_iniciar = true
	var rapidez := Vector2(avance.x, avance.z).length() / maxf(delta,0.001)
	_marcha = 0.0 if _iniciar else lerpf(_marcha, minf(1.0,rapidez/3.0),1.0-exp(-10.0*dt))
	var pasos := maxi(1,ceili(120.0*dt))
	var h := dt/pasos
	for i in N:
		var fase := TAU*i/N
		var lado := sin(fase)
		var frente := cos(fase)
		var mezcla := smoothstep(-0.55,0.55,frente)
		# La parte delantera deja salir la rodilla. La trasera sigue la pierna que retrocede.
		var pierna := izq if lado > 0 else der
		var delantera := lerpf(maxf(izq,der),pierna,smoothstep(0.0,0.65,absf(lado)))
		var trasera := lerpf(minf(izq,der),pierna,smoothstep(0.0,0.65,absf(lado)))
		var limite := lerpf(minf(0.0,trasera+0.22),maxf(0.0,delantera-0.128),mezcla)
		var a := limite if _iniciar else _angulos[i]
		var v := 0.0 if _iniciar else _vel[i]
		var objetivo := limite - _marcha*0.072*(1.0-mezcla)
		# La tela cede de inmediato al contacto y vuelve con inercia.
		for k in pasos:
			v += ((objetivo-a)*625.0-38.0*v)*h
			a += v*h
		if (frente > 0.1 and a < limite) or (frente < -0.1 and a > limite):
			a = limite
			v = 0.0
		a = clampf(a, limite-0.12, limite+0.11)
		_angulos[i]=a
		_vel[i]=v
		# Suavizar las zancadas normales sin perder la holgura al levantar mucho la rodilla.
		var margen := clampf((a-0.08)*0.22,0.0,0.15) * (1.0-smoothstep(0.98,1.23,a))
		var balanceo := 0.028*_marcha*lado*(1.0 + 0.45*(izq-der)*lado)
		var apertura := ri.x if lado > 0 else -rd.x
		var ancho := clampf((apertura-0.135)*0.54,0.0,0.075)
		var alto := maxf(0.0,pierna-1.13)*0.11
		var holgura := Vector3(lado*(ancho+alto*0.48+pliegue*0.046),alto*maxf(0.0,frente+0.15),(alto*0.3+pliegue*0.065)*maxf(0.0,frente))
		sk.set_bone_pose_position(_huesos[i],sk.get_bone_rest(_huesos[i]).origin + _reposo[i]*holgura)
		sk.set_bone_pose_rotation(_huesos[i],_reposo[i]*Quaternion(Vector3.RIGHT,margen-a)*Quaternion(Vector3.BACK,balanceo))
	_iniciar = false
