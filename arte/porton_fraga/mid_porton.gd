extends RefCounted
## Durante la pausa, se aplican los gestos sobre la pose de la jugadora equipada.
var mid: Pj3D
var sk: Skeleton3D
var origen: Transform3D
var pose := {}
var espalda: Array[int] = []
var cabeza: int
var brazos: Array[PackedInt32Array] = []
var t := 0.0

func iniciar(j: Jugador3D, centro: Vector3) -> void:
	mid = j.pj
	origen = mid.transform
	sk = mid._esqueleto()
	mid.global_position = centro + Vector3(0,0,1.04)
	mid.global_rotation = Vector3(0,PI,0)
	if not sk: return
	for nombre in ["Spine","Spine1","Spine2"]:
		var id := _guardar(nombre)
		if id >= 0: espalda.append(id)
	cabeza = _guardar("Head")
	for lado in ["Left","Right"]:
		var ids := PackedInt32Array()
		for parte in ["Arm","ForeArm","Hand"]:
			ids.append(_guardar(lado+parte))
		brazos.append(ids)

func _guardar(nombre: String) -> int:
	var id := Equipo3D._hueso(sk,nombre)
	if id >= 0:
		pose[id] = sk.get_bone_pose_rotation(id)
	return id

func _girar(id: int, x: float, y: float, z: float) -> void:
	if id < 0: return
	var padre := sk.get_bone_global_pose(sk.get_bone_parent(id)).basis.orthonormalized().get_rotation_quaternion()
	var delta := Quaternion.from_euler(Vector3(x,y,z)*PI/180.0)
	sk.set_bone_pose_rotation(id,padre.inverse()*delta*padre*pose[id])

func _brazo(lado: int, peso: float, brazo: Vector3, antebrazo: Vector3) -> void:
	var ids := brazos[lado]
	if ids.has(-1): return
	for i in 2:
		var id := ids[i]
		var padre := sk.get_bone_global_pose(sk.get_bone_parent(id)).basis.orthonormalized()
		var base := sk.get_bone_rest(id).basis.orthonormalized()
		var eje := base * sk.get_bone_rest(ids[i+1]).origin.normalized()
		var destino := brazo if i==0 else antebrazo
		var q := Quaternion(eje.normalized(),(padre.inverse()*destino).normalized())*base.get_rotation_quaternion()
		var inicial: Quaternion = pose[id]
		sk.set_bone_pose_rotation(id,inicial.slerp(q,peso))
	var mano: Quaternion = pose[ids[2]]
	sk.set_bone_pose_rotation(ids[2],mano.slerp(sk.get_bone_rest(ids[2]).basis.orthonormalized().get_rotation_quaternion(),peso))

func _pulso(at: float, ancho: float) -> float:
	return exp(-pow((t-at)/ancho,2.0))

func _entre(a: float,b: float,d: float) -> float:
	return smoothstep(a-d,a+d,t)*(1.0-smoothstep(b-d,b+d,t))

func actuar(voz: String, segundos: float) -> void:
	if not is_instance_valid(sk): return
	t = segundos
	var mirar := 1.0
	var cabeceo := 0.0
	var ladeo := 0.0
	var inclinacion := 0.0
	var izquierda := 0.0
	var derecha := 0.0
	var recibir := 0.0
	match voz:
		"Peaje":
			mirar = -1.0 + 1.2*smoothstep(3.47,4.0,t)
			ladeo = 10*_pulso(.87,.41)-7*_pulso(2.94,.39)
			cabeceo = 13*_pulso(1.59,.18)+9*_pulso(1.94,.15)-5*_pulso(3.19,.28)
			derecha = _entre(1.32,2.65,.42)
			inclinacion = 5*_pulso(1.63,.32)
		"Saco":
			mirar = .2+.8*smoothstep(0,.35,t)
			cabeceo = 11*_pulso(.91,.18)+18*_entre(3.41,5.13,.29)-17*_pulso(4.23,.17)+13*_pulso(4.7,.22)
			ladeo = -9*_pulso(2.65,.58)
			inclinacion = 7*_pulso(4.39,.23)-5*_pulso(4.67,.14)
			recibir = _entre(4.04,5.14,.24)
			izquierda = recibir
			derecha = .94*_entre(4.11,5.07,.23)
		"Mano":
			mirar = 1+.43*_entre(1.24,2.55,.37)
			izquierda = .87*_entre(1.55,2.41,.4)
			cabeceo = 12*_pulso(3.19,.19)
		"Rima":
			mirar = 1-2*_entre(6.23,7.36,.42)
			ladeo = -7*_pulso(1.6,.47)+8*_pulso(6.89,.43)
			cabeceo = 9*_pulso(2.83,.21)+11*_pulso(5.96,.21)+16*_pulso(9.22,.25)
			derecha = .84*_entre(3.66,5.68,.51)
			inclinacion = 7*_pulso(9.25,.25)
		"Puesto":
			mirar = 1-1.91*_entre(.36,1.16,.33)
			ladeo = -9*_pulso(1.58,.4)
			izquierda = .97*_entre(.78,2.18,.37)
			derecha = izquierda
		_:
			mirar = 1.0-smoothstep(0,1.3,t)
			cabeceo = 2*sin(t*2.7)
	for i in espalda:
		_girar(i,(inclinacion+1.1*sin(3.3*t))/espalda.size(),mirar*18/espalda.size(),0)
	_girar(cabeza,-9+10*(1-mirar)+cabeceo,mirar*21,ladeo)
	var amortiguar := _entre(4.62,5.14,.11) if voz=="Saco" else 0.0
	var palma_izq := Vector3(.51,.48,.8).lerp(Vector3(.56,.12,.86),recibir)
	_brazo(0,izquierda,Vector3(.66,-.48,.67),palma_izq.lerp(Vector3(.42,-.22,.81),amortiguar))
	var pensar := voz=="Rima"
	_brazo(1,derecha,Vector3(-.25,-.77,.57),Vector3(.65,.94,-.08) if pensar else Vector3(.49,.65,.79))

func palma() -> Vector3:
	if not sk or brazos[0][2]<0: return mid.global_position+Vector3(-.2,.65,-.16)
	return sk.to_global(sk.get_bone_global_pose(brazos[0][2]).origin + Vector3(.04,.04,.05))

func restaurar() -> void:
	if is_instance_valid(sk):
		for id in pose: sk.set_bone_pose_rotation(id,pose[id])
	if is_instance_valid(mid): mid.transform = origen

