extends SkeletonModifier3D

## 28/12/2026 · LAS MANOS DEL GOBLIN DE LA TAPADERA (`goblin_tapadero`, el primero de los goblins con dedos). La derecha va cerrada sobre la espada mientras la lleva;
## la izquierda, cerrada sobre el mango mientras porta la tapadera (lo dice `AgarreEscudo3D` en `cierra_izq`) y relajada cuando no.
## Manda sobre lo que traigan los clips: sus pistas de dedos (las del GLB, y las de UAL al bloquear, con otro reposo) se pisan aquí, en cada fotograma, después de la
## animación. Así no hay que tocar ningún clip. Se preloada (sin `class_name`): no hace falta reimportar para que exista.
##
## Los dedos cierran girando sobre su +X local. Ángulos en grados por falange [1, 2, 3]; 0 = la mano abierta del reposo. FÁCILES DE CAMBIAR.

const CERRADA: Dictionary = {
	"Index": [58.0, 68.0, 50.0], "Middle": [62.0, 70.0, 50.0], "Ring": [66.0, 72.0, 50.0], "Thumb": [18.0, 30.0, 30.0]}
const RELAJADA: Dictionary = {
	"Index": [14.0, 18.0, 14.0], "Middle": [18.0, 22.0, 16.0], "Ring": [22.0, 26.0, 18.0], "Thumb": [6.0, 10.0, 10.0]}
## Puño a medida, hueso -> cuaternio LOCAL absoluto: volcado de `puno_cerrado.json` (el puño que se ajustó sobre la malla, con el pulgar sin atravesar la guarda). Sustituye a CERRADA.
## Depende de la malla: si el modelo definitivo trae otro `puno_cerrado.json`, se vuelve a volcar aquí.
const CERRADA_A_MEDIDA: Dictionary = {
	"LeftHandIndex1": Quaternion(0.335712, 0.844927, -0.239863, 0.340383),
	"LeftHandIndex2": Quaternion(0.434196, 0.027537, -0.134690, 0.890266),
	"LeftHandIndex3": Quaternion(0.531706, -0.010713, -0.126066, 0.837425),
	"LeftHandMiddle1": Quaternion(0.110881, 0.901965, -0.298924, 0.291220),
	"LeftHandMiddle2": Quaternion(0.467704, 0.011601, -0.052610, 0.882242),
	"LeftHandMiddle3": Quaternion(0.559799, 0.002951, 0.022277, 0.828324),
	"LeftHandRing1": Quaternion(-0.070458, 0.830598, -0.500875, 0.232952),
	"LeftHandRing2": Quaternion(0.430046, 0.007062, 0.104416, 0.896720),
	"LeftHandRing3": Quaternion(0.454931, 0.042909, 0.160538, 0.874885),
	"LeftHandThumb1": Quaternion(-0.477625, -0.597510, 0.290936, 0.574641),
	"LeftHandThumb2": Quaternion(-0.253585, -0.326616, -0.529909, 0.740414),
	"LeftHandThumb3": Quaternion(-0.072120, 0.282633, 0.055990, 0.954873),
	"RightHandIndex1": Quaternion(0.313900, -0.839290, 0.265624, 0.355673),
	"RightHandIndex2": Quaternion(0.434196, -0.027537, 0.134690, 0.890266),
	"RightHandIndex3": Quaternion(0.531706, 0.010713, 0.126066, 0.837425),
	"RightHandMiddle1": Quaternion(0.090385, -0.891656, 0.327456, 0.299254),
	"RightHandMiddle2": Quaternion(0.467704, -0.011601, 0.052610, 0.882242),
	"RightHandMiddle3": Quaternion(0.559799, -0.002951, -0.022277, 0.828324),
	"RightHandRing1": Quaternion(-0.087738, -0.811117, 0.527559, 0.236799),
	"RightHandRing2": Quaternion(0.430046, -0.007062, -0.104417, 0.896720),
	"RightHandRing3": Quaternion(0.454931, -0.042909, -0.160538, 0.874885),
	"RightHandThumb1": Quaternion(-0.491236, 0.592724, -0.318163, 0.553298),
	"RightHandThumb2": Quaternion(-0.253585, 0.326616, 0.529909, 0.740414),
	"RightHandThumb3": Quaternion(-0.072120, -0.282633, -0.055990, 0.954873),
}
## Segundos en abrir o cerrar la mano.
const T_MANO: float = 0.12

var cierra_izq: bool = false       ## lo pone AgarreEscudo3D: lleva la tapadera
var peso_izq: float = 0.0
var peso_der: float = 0.0
var _espada: Node3D = null
var _dedos: Array = []             ## [lado (0 izq, 1 der), hueso, abierta, cerrada]


## `p_espada` = la pieza que empuña la derecha (null = no lleva). Devuelve cuántas falanges maneja.
func preparar(sk: Skeleton3D, p_espada: Node3D) -> int:
	_espada = p_espada
	_dedos.clear()
	for lado in 2:
		var nombre_lado: String = "Left" if lado == 0 else "Right"
		for dedo in CERRADA:
			for f in 3:
				var fin: String = "%sHand%s%d" % [nombre_lado, dedo, f + 1]
				var h: int = Equipo3D._hueso(sk, fin)
				if h < 0:
					continue
				var reposo: Quaternion = sk.get_bone_rest(h).basis.get_rotation_quaternion()
				var abierta: Quaternion = reposo * Quaternion(Vector3.RIGHT, deg_to_rad(float(RELAJADA[dedo][f])))
				var cerrada: Quaternion = reposo * Quaternion(Vector3.RIGHT, deg_to_rad(float(CERRADA[dedo][f])))
				if CERRADA_A_MEDIDA.has(fin):
					cerrada = CERRADA_A_MEDIDA[fin]
				_dedos.append([lado, h, abierta, cerrada])
	peso_der = 1.0 if _empuna() else 0.0
	return _dedos.size()


func _empuna() -> bool:
	return _espada != null and is_instance_valid(_espada) and _espada.visible


func _process_modification_with_delta(delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	var paso: float = delta / T_MANO
	peso_izq = move_toward(peso_izq, 1.0 if cierra_izq else 0.0, paso)
	peso_der = move_toward(peso_der, 1.0 if _empuna() else 0.0, paso)
	for d in _dedos:
		var w: float = peso_izq if int(d[0]) == 0 else peso_der
		sk.set_bone_pose_rotation(int(d[1]), (d[2] as Quaternion).slerp(d[3], w))
