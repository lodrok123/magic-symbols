class_name GatipedroLengua3D
extends SkeletonModifier3D
## 27/12/2026 · La lengua del modelo (huesos Lengua1…8) llega siempre a su largo de animación y atravesaba a la jugadora. Durante el lengüetazo la
## encoge lo justo para que acabe en el punto de contacto. Corre después de la animación, cada fotograma, y no toca nada si ya cabe.

var gato: Gatopedro3D = null


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or gato == null or not is_instance_valid(gato) or gato.actuacion == null or gato.actuacion.secuencia != "lenguetazo":
		return
	var huesos: Array[int] = []
	var poses: Array[Transform3D] = []
	for i in range(1, 9):
		var h: int = sk.find_bone("Lengua%d" % i)
		if h < 0:
			return
		huesos.append(h)
		poses.append(sk.get_bone_global_pose(h))
	var a_mundo: Transform3D = sk.global_transform
	var tope: float = gato.habilidades.largo_lengua()
	var base: Vector3 = poses[0].origin
	var base_m: Vector3 = a_mundo * base
	var punta_m: Vector3 = a_mundo * poses[7].origin
	var de_base: float = Vector2(base_m.x - gato.position.x, base_m.z - gato.position.z).length()
	var largo: float = Vector2(punta_m.x - base_m.x, punta_m.z - base_m.z).length()
	var cabe: float = maxf(tope - de_base, 0.05)
	if largo <= cabe:
		return
	var k: float = cabe / largo
	for i in range(1, 8):
		var t: Transform3D = poses[i]
		t.origin = base + (t.origin - base) * k
		sk.set_bone_global_pose(huesos[i], t)