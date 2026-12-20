extends SkeletonModifier3D
## Poses aditivas sobre la animación original. Los modelos Mixamo tienen escalas distintas.
var actor: Node3D
var cabeza: int
var brazos: Array[Vector3i] = []
var inclinar := 0.0
var giro := 0.0
var derecha := Vector3.ZERO
var izquierda := Vector3.ZERO

func preparar(personaje: Node3D) -> void:
	actor = personaje
	var sk := get_skeleton()
	cabeza = sk.find_bone("mixamorig_Head")
	for lado in ["Right","Left"]:
		var p := "mixamorig_" + str(lado)
		brazos.append(Vector3i(sk.find_bone(p+"Arm"),sk.find_bone(p+"ForeArm"),sk.find_bone(p+"Hand")))

func _orientar(sk: Skeleton3D, hueso: int, hijo: int, destino: Vector3) -> void:
	var pose := sk.get_bone_global_pose(hueso)
	var eje := sk.get_bone_global_pose(hijo).origin - pose.origin
	var hacia := destino - pose.origin
	if eje.length_squared() < 0.0000001 or hacia.length_squared() < 0.0000001:
		return
	pose.basis = Basis(Quaternion(eje.normalized(),hacia.normalized())) * pose.basis
	sk.set_bone_global_pose(hueso,pose)

func _process_modification_with_delta(_delta: float) -> void:
	if not is_instance_valid(actor) or not actor.is_visible_in_tree():
		return
	var sk := get_skeleton()
	var local := sk.global_transform.affine_inverse() * actor.global_transform
	if cabeza >= 0:
		var pose := sk.get_bone_global_pose(cabeza)
		pose.basis = Basis((local.basis * Vector3.UP).normalized(),giro) * Basis((local.basis * Vector3.RIGHT).normalized(),inclinar) * pose.basis
		sk.set_bone_global_pose(cabeza,pose)
	for i in brazos.size():
		var objetivo := derecha if i==0 else izquierda
		var b := brazos[i]
		if objetivo == Vector3.ZERO or b.x<0 or b.y<0 or b.z<0:
			continue
		var hombro := sk.get_bone_global_pose(b.x).origin
		var codo := sk.get_bone_global_pose(b.y).origin
		var a := hombro.distance_to(codo)
		var d := codo.distance_to(sk.get_bone_global_pose(b.z).origin)
		var mano: Vector3 = local * (objetivo * actor.estatura)
		var dir: Vector3 = (mano-hombro).normalized()
		var largo := clampf(hombro.distance_to(mano),absf(a-d)+.00001,(a+d)*.999)
		var avance := (a*a-d*d+largo*largo)/(2*largo)
		var fuera := local.basis * Vector3(-.69 if i==0 else .69,-1,-.28)
		var flexion := fuera.slide(dir).normalized() * sqrt(maxf(0,a*a-avance*avance))
		_orientar(sk,b.x,b.y,hombro+dir*avance+flexion)
		_orientar(sk,b.y,b.z,hombro+dir*largo)

