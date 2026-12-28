extends SkeletonModifier3D
## Poses aditivas sobre la animación original. Los modelos Mixamo tienen escalas distintas.
var actor: Node3D
var cabeza: int
var brazos: Array[Vector3i] = []
var inclinar := 0.0
var giro := 0.0
var derecha := Vector3.ZERO
var izquierda := Vector3.ZERO
## 26/12/2026 · Cuerpo entero para los oficios. A cero no cambia nada (las rutinas de la torre no lo usan).
var torso := Vector3.ZERO          ## rad: x adelante, y giro, z ladeo; repartido por la espalda
var cadera := Vector3.ZERO         ## desplazamiento en estaturas; los pies se quedan donde los pone el clip
var estira := 1.0                  ## cuánto puede alargarse el brazo si la mano no llega (1 = nada)
var espalda: Array[int] = []
var hueso_cadera := -1
var piernas: Array[Vector3i] = []

func preparar(personaje: Node3D) -> void:
	actor = personaje
	var sk := get_skeleton()
	cabeza = sk.find_bone("mixamorig_Head")
	for lado in ["Right","Left"]:
		var p := "mixamorig_" + str(lado)
		brazos.append(Vector3i(sk.find_bone(p+"Arm"),sk.find_bone(p+"ForeArm"),sk.find_bone(p+"Hand")))
		piernas.append(Vector3i(sk.find_bone(p+"UpLeg"),sk.find_bone(p+"Leg"),sk.find_bone(p+"Foot")))
	hueso_cadera = sk.find_bone("mixamorig_Hips")
	for n in ["Spine","Spine1","Spine2"]:
		var h := sk.find_bone("mixamorig_"+str(n))
		if h>=0: espalda.append(h)

func _orientar(sk: Skeleton3D, hueso: int, hijo: int, destino: Vector3) -> void:
	var pose := sk.get_bone_global_pose(hueso)
	var eje := sk.get_bone_global_pose(hijo).origin - pose.origin
	var hacia := destino - pose.origin
	if eje.length_squared() < 0.0000001 or hacia.length_squared() < 0.0000001:
		return
	pose.basis = Basis(Quaternion(eje.normalized(),hacia.normalized())) * pose.basis
	sk.set_bone_global_pose(hueso,pose)

func _cuerpo(sk: Skeleton3D, local: Transform3D) -> void:
	if torso != Vector3.ZERO and not espalda.is_empty():
		var parte := torso / espalda.size()
		var b := Basis((local.basis * Vector3.UP).normalized(),parte.y) * Basis((local.basis * Vector3.BACK).normalized(),parte.z) * Basis((local.basis * Vector3.RIGHT).normalized(),parte.x)
		for h in espalda:
			var pose := sk.get_bone_global_pose(h)
			pose.basis = b * pose.basis
			sk.set_bone_global_pose(h,pose)
	if hueso_cadera < 0:
		return
	var mueve: Vector3 = local.basis * (cadera * actor.estatura)
	if estira > 1.0:
		mueve += _falta(sk,local)
	if mueve == Vector3.ZERO:
		return
	var pies: Array[Transform3D] = []
	for p in piernas:
		pies.append(sk.get_bone_global_pose(p.z) if p.z>=0 else Transform3D.IDENTITY)
	var pose := sk.get_bone_global_pose(hueso_cadera)
	pose.origin += mueve
	sk.set_bone_global_pose(hueso_cadera,pose)
	for i in piernas.size():
		var p := piernas[i]
		if p.x<0 or p.y<0 or p.z<0: continue
		_dos_huesos(sk,p,pies[i].origin,local.basis * Vector3(-.22 if i==0 else .22,0,1),1.0)
		var pie := sk.get_bone_global_pose(p.z)
		pie.basis = pies[i].basis
		sk.set_bone_global_pose(p.z,pie)

## Lo que le falta a la mano que peor llega, con el brazo ya estirado del todo: el cuerpo se echa hacia ella (hasta `ACERCA` estaturas) sin mover los pies.
const ACERCA := .15
func _falta(sk: Skeleton3D, local: Transform3D) -> Vector3:
	var peor := Vector3.ZERO
	for i in brazos.size():
		var objetivo := derecha if i==0 else izquierda
		var b := brazos[i]
		if objetivo == Vector3.ZERO or b.x<0 or b.y<0 or b.z<0: continue
		var hombro := sk.get_bone_global_pose(b.x).origin
		var codo := sk.get_bone_global_pose(b.y).origin
		var alcance := (hombro.distance_to(codo)+codo.distance_to(sk.get_bone_global_pose(b.z).origin))*estira*.985
		var hacia: Vector3 = local * (objetivo * actor.estatura) - hombro
		var resta: float = hacia.length() - alcance
		if resta > peor.length(): peor = hacia.normalized() * resta
	return peor.limit_length((local.basis * Vector3.UP).length() * actor.estatura * ACERCA)

## Lleva el tercer hueso de la cadena a `mano`; `fuera` dice hacia dónde dobla. Con `alargar` > 1 la cadena puede crecer hasta ese factor.
func _dos_huesos(sk: Skeleton3D, b: Vector3i, mano: Vector3, fuera: Vector3, alargar: float) -> void:
	var hombro := sk.get_bone_global_pose(b.x).origin
	var a := hombro.distance_to(sk.get_bone_global_pose(b.y).origin)
	var d := sk.get_bone_global_pose(b.y).origin.distance_to(sk.get_bone_global_pose(b.z).origin)
	var lejos := hombro.distance_to(mano)
	var k := clampf(lejos/((a+d)*.985),1.0,alargar)
	if k>1.0:
		for h in [b.y,b.z]:
			sk.set_bone_pose_position(h,sk.get_bone_pose_position(h)*k)
		a *= k
		d *= k
	var dir := (mano-hombro).normalized()
	var largo := clampf(lejos,absf(a-d)+.00001,(a+d)*.999)
	var avance := (a*a-d*d+largo*largo)/(2*largo)
	var flexion := fuera.slide(dir).normalized() * sqrt(maxf(0,a*a-avance*avance))
	_orientar(sk,b.x,b.y,hombro+dir*avance+flexion)
	_orientar(sk,b.y,b.z,hombro+dir*largo)

func _process_modification_with_delta(_delta: float) -> void:
	if not is_instance_valid(actor) or not actor.is_visible_in_tree():
		return
	var sk := get_skeleton()
	var local := sk.global_transform.affine_inverse() * actor.global_transform
	_cuerpo(sk,local)
	if cabeza >= 0:
		var pose := sk.get_bone_global_pose(cabeza)
		pose.basis = Basis((local.basis * Vector3.UP).normalized(),giro) * Basis((local.basis * Vector3.RIGHT).normalized(),inclinar) * pose.basis
		sk.set_bone_global_pose(cabeza,pose)
	for i in brazos.size():
		var objetivo := derecha if i==0 else izquierda
		var b := brazos[i]
		if objetivo == Vector3.ZERO or b.x<0 or b.y<0 or b.z<0:
			continue
		_dos_huesos(sk,b,local * (objetivo * actor.estatura),local.basis * Vector3(-.69 if i==0 else .69,-1,-.28),estira)
