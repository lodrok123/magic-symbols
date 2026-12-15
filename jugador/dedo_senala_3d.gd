extends SkeletonModifier3D
## MANO QUE SEÑALA (9/12, concepto de casteo con el libro: el índice moja la página y señala). Índice recto; corazón, anular y meñique doblados hacia la palma; pulgar
## un poco recogido. Va DESPUÉS de la animación (hijo del Skeleton3D) y su peso es `influence` (0 = la mano del clip, 1 = señalando): el esqueleto mezcla él solo.
## Cómo dobla sin conocer los ejes del rig: el giro de cada falange es alrededor del eje que cruza la palma (del índice al meñique) y el SENTIDO se mide una vez en la
## pose de partida: el que acerca la punta del corazón a la palma (la dirección en la que el clip ya lo tenía algo doblado).

const DOBLA: Array = [1.35, 1.5, 1.1]            ## rad por falange (1, 2, 3) de corazón, anular y meñique
const DOBLA_PULGAR: Array = [0.0, 0.55, 0.6]     ## rad por falange del pulgar (1 no se toca)
var lado: String = "Right"                       ## "Right" | "Left"

var _ok: bool = false
var _signo: float = 1.0
var _indice: PackedInt32Array = []
var _dedos: Array = []                           ## [[f1, f2, f3], …] corazón, anular, meñique
var _pulgar: PackedInt32Array = []
var _mano: int = -1
var pagina := Vector3.ZERO
var peso_pagina := 0.0
var _punta := -1
var _idx1: int = -1
var _men1: int = -1


func _preparar(sk: Skeleton3D) -> void:
	var pre: String = "mixamorig_%sHand" % lado
	_mano = sk.find_bone(pre)
	_punta = sk.find_bone(pre + "Index4")
	_idx1 = sk.find_bone(pre + "Index1")
	_men1 = sk.find_bone(pre + "Pinky1")
	if _mano < 0 or _idx1 < 0 or _men1 < 0:
		return
	_indice = PackedInt32Array([_idx1, sk.find_bone(pre + "Index2"), sk.find_bone(pre + "Index3")])
	for d in ["Middle", "Ring", "Pinky"]:
		_dedos.append([sk.find_bone(pre + d + "1"), sk.find_bone(pre + d + "2"), sk.find_bone(pre + d + "3")])
	_pulgar = PackedInt32Array([sk.find_bone(pre + "Thumb1"), sk.find_bone(pre + "Thumb2"), sk.find_bone(pre + "Thumb3")])
	# Sentido del doblez: en la pose actual, ¿hacia qué lado de la línea mano → nudillo se sale la punta del corazón? Ese es «hacia la palma».
	var m1: int = int(_dedos[0][0])
	var m4: int = sk.find_bone(pre + "Middle4")
	if m1 < 0 or m4 < 0:
		return
	var pm: Vector3 = sk.get_bone_global_pose(_mano).origin
	var p1: Vector3 = sk.get_bone_global_pose(m1).origin
	var p4: Vector3 = sk.get_bone_global_pose(m4).origin
	var eje: Vector3 = (p1 - pm).normalized()
	var flex: Vector3 = (p4 - p1) - eje * (p4 - p1).dot(eje)
	var lado_palma: Vector3 = _lado_palma(sk)
	# Prueba: girar +0,5 rad alrededor del eje de la palma; si la punta va hacia `flex`, el signo es +.
	var prueba: Vector3 = Quaternion(lado_palma, 0.5) * (p4 - p1)
	_signo = 1.0 if (prueba - (p4 - p1)).dot(flex) >= 0.0 else -1.0
	if flex.length() < 1e-5:
		_signo = 1.0
	_ok = true


func _lado_palma(sk: Skeleton3D) -> Vector3:
	var v: Vector3 = sk.get_bone_global_pose(_men1).origin - sk.get_bone_global_pose(_idx1).origin
	return v.normalized() if v.length() > 1e-6 else Vector3.RIGHT


func _process_modification_with_delta(_delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	if not _ok:
		_preparar(sk)
		if not _ok:
			return
	# El índice, recto: cada falange en su reposo (en el rig de Mixamo el reposo es el dedo estirado).
	for b in _indice:
		if b >= 0:
			sk.set_bone_pose_rotation(b, sk.get_bone_rest(b).basis.get_rotation_quaternion())
	# El IK extiende el antebrazo por su eje. La punta real del índice no
	# es colineal. Solo durante la lectura en marcha, cerrar el ángulo residual.
	if peso_pagina > 0.0 and _punta >= 0:
		var mano := sk.get_bone_global_pose(_mano)
		var eje := sk.get_bone_global_pose(_punta).origin - mano.origin
		var destino := sk.to_local(pagina) - mano.origin
		if eje.length_squared() > 0.000001 and destino.length_squared() > 0.000001:
			var q := Quaternion(eje.normalized(), destino.normalized())
			var k := minf(1.0, deg_to_rad(38.0) / maxf(q.get_angle(), 0.001)) * peso_pagina
			var padre := sk.get_bone_global_pose(sk.get_bone_parent(_mano)).basis.orthonormalized()
			var rot := Basis(Quaternion.IDENTITY.slerp(q, k)) * mano.basis.orthonormalized()
			sk.set_bone_pose_rotation(_mano, (padre.inverse() * rot).get_rotation_quaternion())
	var eje_g: Vector3 = _lado_palma(sk)
	for cadena in _dedos:
		_doblar(sk, cadena, DOBLA, eje_g)
	_doblar(sk, _pulgar, DOBLA_PULGAR, eje_g)


## Dobla una cadena de falanges: cada una gira `angulos[k]` alrededor del eje de la palma, expresado en su propio espacio (girar en local tras la pose = girar en global
## alrededor de ese eje, y los hijos lo heredan, así que el doblez se acumula como en un dedo de verdad).
func _doblar(sk: Skeleton3D, cadena: Variant, angulos: Array, eje_g: Vector3) -> void:
	for k in range(mini((cadena as Array).size() if cadena is Array else (cadena as PackedInt32Array).size(), angulos.size())):
		var b: int = int(cadena[k])
		var ang: float = float(angulos[k]) * _signo
		if b < 0 or absf(ang) < 1e-4:
			continue
		var g: Basis = sk.get_bone_global_pose(b).basis.orthonormalized()
		var eje_l: Vector3 = (g.inverse() * eje_g).normalized()
		var q: Quaternion = sk.get_bone_pose_rotation(b) * Quaternion(eje_l, ang)
		sk.set_bone_pose_rotation(b, q.normalized())
