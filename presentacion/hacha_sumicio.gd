extends RefCounted
## 26/12/2026: el hacha del leñador de Monte Sumicio. Talaba (`chop`) con las manos vacías y parecía una reverencia. Hecha por código, como el resto del atrezo de la
## aldea: mango y cabeza con filo, colgada de la mano derecha en el mismo punto del puño que la porra del goblin (`Equipo3D.GARROTE_POS`).

const LARGO: float = 0.62                ## de la punta del mango al ojo, en unidades del goblin (mide 1,7)
const GIRO: Vector3 = Vector3(15.16, 129.36, 39.85)     ## grados; sacado de la pose del hachazo (2,4 s de `chop`): el mango hacia delante y el filo abajo
const ALTO_GOBLIN: float = 1.7


static func poner(actor: Node3D) -> Node3D:
	var sks: Array[Node] = actor.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk: Skeleton3D = sks[0]
	var mano: int = Equipo3D._hueso(sk, "RightHand")
	var cima: int = Equipo3D._hueso(sk, "HeadTop_End")
	if mano < 0 or cima < 0:
		return null
	var agarre := BoneAttachment3D.new()
	agarre.name = "Hacha"
	agarre.bone_name = sk.get_bone_name(mano)
	sk.add_child(agarre)
	var h: Node3D = pieza()
	agarre.add_child(h)
	var k: float = sk.get_bone_global_rest(cima).origin.y / ALTO_GOBLIN
	h.transform = Transform3D(Basis.from_euler(GIRO * PI / 180.0).scaled(Vector3.ONE * k), Equipo3D.GARROTE_POS * k)
	return h


## Mango hacia +Y con el agarre en el origen; el filo mira a +X.
static func pieza() -> Node3D:
	var r := Node3D.new()
	var mango := CylinderMesh.new()
	mango.top_radius = 0.021
	mango.bottom_radius = 0.027
	mango.height = LARGO
	mango.radial_segments = 8
	_malla(r, mango, Color("8a5a34")).position.y = LARGO * 0.5 - 0.12
	var y: float = LARGO - 0.18
	var ojo := BoxMesh.new()
	ojo.size = Vector3(0.10, 0.10, 0.065)
	_malla(r, ojo, Color("4a4448")).position = Vector3(-0.01, y, 0.0)
	# La hoja: se abre en alto y se afila hacia el corte.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var a: Array[Vector3] = [Vector3(0.03, y - 0.05, 0.03), Vector3(0.03, y + 0.05, 0.03), Vector3(0.19, y + 0.085, 0.0), Vector3(0.21, y - 0.02, 0.0), Vector3(0.17, y - 0.13, 0.0)]
	for z in [1.0, -1.0]:
		for i in range(1, a.size() - 1):
			var t: Array = [a[0], a[i], a[i + 1]]
			if z > 0.0:
				t.reverse()
			for p: Vector3 in t:
				st.add_vertex(p * Vector3(1, 1, z))
	st.generate_normals()
	_malla(r, st.commit(), Color("a9adb0"))
	return r


static func _malla(padre: Node3D, forma: Mesh, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = forma
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	padre.add_child(m)
	return m
