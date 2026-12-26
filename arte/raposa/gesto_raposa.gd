extends SkeletonModifier3D
## Capa aditiva sobre la animación real. No sustituye el modelo ni bloquea movimiento.
var reloj: AnimationPlayer
var pan := false
var brazos: Array[PackedInt32Array] = []
var torso := PackedInt32Array()
var cabeza := -1
var jugadora: Jugador3D

func iniciar(j: Jugador3D, fx: Node3D, revive: bool) -> void:
	jugadora = j
	pan = revive
	var sk := get_skeleton()
	reloj = fx.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	for hueso in ["Spine","Spine1","Spine2"]:
		var id := Equipo3D._hueso(sk,hueso)
		if id >= 0:
			torso.append(id)
	cabeza = Equipo3D._hueso(sk,"Head")
	for lado in ["Left","Right"]:
		var indices := PackedInt32Array()
		for parte in ["Arm","ForeArm","Hand"]:
			var id := Equipo3D._hueso(sk,lado+parte)
			if id < 0:
				queue_free()
				return
			indices.append(id)
		brazos.append(indices)
	fx.tree_exiting.connect(queue_free,CONNECT_ONE_SHOT)

func _inclinar(sk: Skeleton3D, i: int, angulo: float) -> void:
	if i < 0:
		return
	var eje := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized().inverse() * Vector3.RIGHT
	sk.set_bone_pose_rotation(i,Quaternion(eje,deg_to_rad(angulo))*sk.get_bone_pose_rotation(i))

func _process_modification_with_delta(_dt: float) -> void:
	if not is_instance_valid(reloj) or not reloj.is_playing() or brazos.size()!=2:
		return
	var sk := get_skeleton()
	var t := reloj.current_animation_position
	var peso := smoothstep(0.0,0.27,t)*(1.0-smoothstep(0.82,1.19,t))
	var giro := 14.0
	var cuello := 21.0
	var brazo := Vector3(0.14,-0.77,0.61)
	var ante := Vector3(-0.74,0.63,0.25)
	if pan:
		peso = smoothstep(0.0,0.23,t)*(1.0-smoothstep(1.48,1.79,t))
		var abre := smoothstep(1.07,1.44,t)
		giro = lerpf(23.0,-13.0,abre)
		cuello = lerpf(24.0,-14.0,abre)
		brazo = Vector3(0.08,-0.94,0.31).slerp(Vector3(0.94,-0.29,0.16),abre)
		ante = Vector3(-0.27,-0.85,0.45).slerp(Vector3(0.81,-0.18,0.53),abre)
	if jugadora.muerto or jugadora.en_gesto() or jugadora.lleva_carga() or jugadora._lanzando or jugadora._t_roll>0.0 or jugadora._t_pegar>0.0:
		active = false
		return
	for i in torso:
		_inclinar(sk,i,giro*peso/torso.size())
	_inclinar(sk,cabeza,cuello*peso)
	for lado in 2:
		var ids := brazos[lado]
		for k in 2:
			var dir := brazo if k==0 else ante
			if lado==1:
				dir.x *= -1.0
			var i := ids[k]
			var padre := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized()
			var reposo := sk.get_bone_rest(i).basis.orthonormalized()
			var eje := reposo * sk.get_bone_rest(ids[k+1]).origin.normalized()
			var rot := Quaternion(eje.normalized(),(padre.inverse()*dir).normalized())*reposo.get_rotation_quaternion()
			sk.set_bone_pose_rotation(i,sk.get_bone_pose_rotation(i).slerp(rot,peso))
		var mano := ids[2]
		sk.set_bone_pose_rotation(mano,sk.get_bone_pose_rotation(mano).slerp(sk.get_bone_rest(mano).basis.orthonormalized().get_rotation_quaternion(),peso))

