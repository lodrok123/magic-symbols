class_name GuardiaBrazo3D
extends SkeletonModifier3D

## POSE DE GUARDIA (10/12, decisión de Pablo: opción A de «Brazal del Resguardo: la manga de campana lo tapa entero»). Al alzar la guardia, el brazo IZQUIERDO
## (el del Brazal del Resguardo) sale adelante con el antebrazo levantado y la PALMA ABIERTA hacia delante, como en la lámina «En guardia»; de la piedra de su muñeca
## sale la cúpula. Como BrazosCarga3D, apunta el brazo y el antebrazo a DIRECCIONES fijas (espacio del esqueleto: +X la izquierda de ella, +Y arriba, +Z delante),
## así no depende del reposo del rig; además gira el antebrazo sobre su eje para que la palma mire hacia delante (PALMA_HACIA). La mano sigue al antebrazo con su reposo.
## `influence` lo sube y lo baja Guardia (0 = nada; 1 = el brazo clavado en la pose). Va DESPUÉS de la animación (hijo del Skeleton3D, el último en añadirse).

## 10/12 (1ª captura): con (0,30, −0,30, 0,90) y (0,02, 0,72, 0,69) la mano quedaba ante la barbilla, pegada a la cara; ahora el brazo sale más afuera y la mano
## queda a la altura del hombro, por delante y a su izquierda, como en la lámina.
static var DIR_BRAZO: Vector3 = Vector3(0.50, -0.20, 0.84)       ## del hombro al codo: adelante, afuera y algo abajo
static var DIR_ANTEBRAZO: Vector3 = Vector3(0.12, 0.80, 0.59)    ## del codo a la muñeca: arriba y adelante
static var PALMA_HACIA: Vector3 = Vector3(0.0, 0.0, 1.0)         ## hacia dónde mira la palma (adelante)

var preparado: bool = false
var llamadas: int = 0
var _brazo: int = -1
var _antebrazo: int = -1
var _mano: int = -1
var _palma_local: Vector3 = Vector3.RIGHT                         ## la normal de la palma en el espacio del hueso de la mano (medida en el reposo)
var _dedos: PackedInt32Array = PackedInt32Array()                  ## los huesos de los dedos (todos los que cuelgan de la mano)


func preparar() -> bool:
	var sk: Skeleton3D = get_parent() as Skeleton3D
	preparado = false
	if sk == null:
		return false
	_brazo = Equipo3D._hueso(sk, "LeftArm")
	_antebrazo = Equipo3D._hueso(sk, "LeftForeArm")
	_mano = Equipo3D._hueso(sk, "LeftHand")
	if _brazo < 0 or _antebrazo < 0 or _mano < 0:
		return false
	# La palma: en el reposo (brazos caídos en A) la palma izquierda mira al cuerpo, hacia −X. Se pasa al espacio de la mano y se quita la parte a lo largo del hueso.
	# 10/12 (2ª captura: con «la palma mira al cuerpo en el reposo» salía el DORSO hacia delante): la palma se mide con los dedos. En la mano izquierda,
	# con a = muñeca → nudillo del medio y s = meñique → índice (hacia el pulgar), la normal de la palma es a × s.
	var gm: Basis = sk.get_bone_global_rest(_mano).basis.orthonormalized()
	var om: Vector3 = sk.get_bone_global_rest(_mano).origin
	var medio: int = Equipo3D._hueso(sk, "LeftHandMiddle1")
	var indice: int = Equipo3D._hueso(sk, "LeftHandIndex1")
	var menique: int = Equipo3D._hueso(sk, "LeftHandPinky1")
	var p: Vector3 = Vector3.ZERO
	if medio >= 0 and indice >= 0 and menique >= 0:
		var a: Vector3 = (sk.get_bone_global_rest(medio).origin - om).normalized()
		var s: Vector3 = (sk.get_bone_global_rest(indice).origin - sk.get_bone_global_rest(menique).origin).normalized()
		p = gm.inverse() * a.cross(s)
	var eje: Vector3 = Vector3.UP                                   # Mixamo: +Y del hueso hacia los dedos
	p = p - eje * p.dot(eje)
	_palma_local = p.normalized() if p.length() > 0.2 else Vector3.RIGHT
	# Los dedos (todo lo que cuelga de la mano) vuelven a su reposo: la MANO ABIERTA. El idle los trae cerrados en puño.
	_dedos = PackedInt32Array()
	for i in range(sk.get_bone_count()):
		var p2: int = sk.get_bone_parent(i)
		while p2 >= 0 and p2 != _mano:
			p2 = sk.get_bone_parent(p2)
		if p2 == _mano:
			_dedos.append(i)
	influence = 0.0
	preparado = true
	return true


func _process_modification_with_delta(_delta: float) -> void:
	_aplicar()


func _aplicar() -> void:
	llamadas += 1
	if not preparado or influence <= 0.0:
		return
	var sk: Skeleton3D = get_parent() as Skeleton3D
	if sk == null:
		return
	var P: Basis = sk.get_bone_global_pose(sk.get_bone_parent(_brazo)).basis.orthonormalized()
	var cadena: Array = [[_brazo, _antebrazo, DIR_BRAZO], [_antebrazo, _mano, DIR_ANTEBRAZO]]
	for c in cadena:
		var hueso: int = c[0]
		var hijo: int = c[1]
		var reposo: Basis = sk.get_bone_rest(hueso).basis.orthonormalized()
		var hacia_hijo: Vector3 = sk.get_bone_rest(hijo).origin.normalized()
		var G: Basis = P * reposo
		var ahora: Vector3 = (G * hacia_hijo).normalized()
		var dir: Vector3 = (c[2] as Vector3).normalized()
		var G2: Basis = Basis(BrazosCarga3D._arco(ahora, dir)) * G
		if hueso == _antebrazo:
			# Girar el antebrazo sobre su eje hasta que la palma mire a PALMA_HACIA.
			var mano_rep: Basis = sk.get_bone_rest(_mano).basis.orthonormalized()
			var palma: Vector3 = (G2 * mano_rep * _palma_local).normalized()
			var quiero: Vector3 = PALMA_HACIA - dir * PALMA_HACIA.dot(dir)
			palma = palma - dir * palma.dot(dir)
			if quiero.length() > 0.01 and palma.length() > 0.01:
				var ang: float = palma.normalized().signed_angle_to(quiero.normalized(), dir)
				G2 = Basis(dir, ang) * G2
		sk.set_bone_pose_rotation(hueso, (P.inverse() * G2).get_rotation_quaternion())
		P = G2
	sk.set_bone_pose_rotation(_mano, sk.get_bone_rest(_mano).basis.orthonormalized().get_rotation_quaternion())
	for d in _dedos:
		sk.set_bone_pose_rotation(d, sk.get_bone_rest(d).basis.orthonormalized().get_rotation_quaternion())
