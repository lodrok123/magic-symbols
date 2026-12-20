extends SkeletonModifier3D
## Anclajes del fuego para el esqueleto animado desde Blender.
var marcha: MarchaCuadrupedo3D
var prepara := 0.0
var agotado := 0.0
var lomo := PackedVector3Array()
var vuelo := 0.0
var alerta := 0.0
var _h := {}

func montar(m: MarchaCuadrupedo3D) -> void:
	marcha = m
	var sk := m.get_parent() as Skeleton3D
	for id in ["Tail1","Back","Torso","Torso3","Neck1"]:
		var i := sk.find_bone(id)
		if i >= 0:
			_h[id] = i
	sk.add_child(self)

func _process_modification() -> void:
	# La pose ya viene horneada en Blender. Aquí solo se leen los anclajes del fuego.
	if not is_instance_valid(marcha):
		return
	lomo.clear()
	var sk:=get_skeleton()
	for id in ["Tail1","Back","Torso","Torso3","Neck1"]:
		if _h.has(id):lomo.append(sk.to_global(sk.get_bone_global_pose(_h[id]).origin))
	marcha._llevar_ataduras()
