extends Node
## LAS PIEDRAS DEL HONDERO (28/12/2026, Pablo: «integra las piedras para todo el recorrido»). Tres piedras (arte/equipo/piedras_honda.glb) con el material de su honda:
## asoman en el zurrón, una pasa a la mano y a la honda, y `soltar` la echa a volar (objetos/piedra_honda_3d.gd). Cuelga del Skeleton3D, una por personaje.
##  · La piedra de la mano va colgada del hueso `honda_piedra` y hereda su escala: los clips la esconden (0,001) y la sacan (1). Sustituye a la malla «PiedraHonda» del GLB.
##  · Se guía SOLO por esa escala (ni árbol, ni reproductor, ni nombre de clip): cada vez que aparece es la siguiente (1→2→3→1), que falta del zurrón; la anterior vuelve a él
##    (la mano tapa el zurrón en ese momento).
## Sin class_name: se usa con preload. `poner(sk)`, `de(nodo)`, `soltar(padre, hasta)`.

const Vuelo = preload("res://objetos/piedra_honda_3d.gd")
const RUTA: String = "res://arte/equipo/piedras_honda.glb"
const NOMBRE: String = "PiedrasHondero"
const HUESO_PIEDRA: String = "honda_piedra"
const HUESO_ZURRON: String = "Bone_011"
const ESCONDIDA: float = 0.001          ## = honda_colgante_3d.PIEDRA_ESCONDIDA
const A_LA_VISTA: float = 0.5           ## escala del hueso a partir de la cual la piedra está fuera
## Sitio de las tres en el zurrón, en reposo, en coordenadas de Blender del modelo (Z arriba, mira a −Y): [posición, giro Euler XYZ en grados].
const ZURRON: Array = [
	[Vector3(-0.194, -0.079, 0.520), Vector3(10.0, 25.0, 70.0)],
	[Vector3(-0.146, -0.082, 0.524), Vector3(0.0, -20.0, 95.0)],
	[Vector3(-0.173, -0.130, 0.507), Vector3(25.0, 0.0, 5.0)]]

static var _mallas: Array[Mesh] = []

var sk: Skeleton3D = null
var material: Material = null
var variante: int = -1                  ## la que está (o estuvo la última vez) fuera del zurrón; -1 = aún ninguna
var en_mano: MeshInstance3D = null
var en_zurron: Array[MeshInstance3D] = []
var _hueso: int = -1
var _fuera: bool = false


static func mallas() -> Array[Mesh]:
	if _mallas.is_empty() and ResourceLoader.exists(RUTA):
		var escena: Node = (load(RUTA) as PackedScene).instantiate()
		for i in 3:
			var mi := escena.find_child("PiedraHonda%d" % (i + 1), true, false) as MeshInstance3D
			if mi != null:
				_mallas.append(mi.mesh)
		escena.free()
	return _mallas


## Monta las piedras en `sk` (una vez). Sin el hueso, la malla del GLB o el archivo de piedras, no hace nada.
static func poner(esqueleto: Skeleton3D) -> void:
	if esqueleto.has_node(NOMBRE) or esqueleto.find_bone(HUESO_PIEDRA) < 0 or mallas().size() < 3:
		return
	var vieja := esqueleto.get_parent().find_child("PiedraHonda", true, false) as MeshInstance3D
	if vieja == null:
		return
	var p: Node = (load("res://jugador/piedras_hondero_3d.gd") as GDScript).new()
	p.name = NOMBRE
	esqueleto.add_child(p)
	p.call("_montar", esqueleto, vieja)


## La de este personaje (cualquier nodo por encima de su esqueleto), o null si no es un hondero.
static func de(nodo: Node) -> Node:
	if nodo == null:
		return null
	var v: Array[Node] = nodo.find_children(NOMBRE, "Node", true, false)
	return v[0] if not v.is_empty() else null


func _montar(esqueleto: Skeleton3D, vieja: MeshInstance3D) -> void:
	sk = esqueleto
	_hueso = sk.find_bone(HUESO_PIEDRA)
	material = vieja.get_active_material(0)     # el de la honda, el mismo objeto: recibe el tinte del cuerpo
	vieja.visible = false

	# En la mano: donde estaba el centro de la malla del GLB, con el largo (X) sobre la Y del hueso.
	var a_hueso: Transform3D = _enlace(vieja, _hueso)
	var k: float = a_hueso.basis.get_scale().x
	en_mano = _piedra(_colgar(HUESO_PIEDRA), "EnMano", 0)
	en_mano.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled(Vector3.ONE * k), a_hueso * vieja.get_aabb().get_center())

	var zurron: int = sk.find_bone(HUESO_ZURRON)
	if zurron >= 0:
		var saco: BoneAttachment3D = _colgar(HUESO_ZURRON)
		var modelo_a_hueso: Transform3D = _enlace(vieja, zurron)
		var c := Basis(Vector3.RIGHT, -PI * 0.5)        # de Blender (Z arriba) a Godot
		for i in 3:
			var pos: Vector3 = ZURRON[i][0]
			var g: Vector3 = ZURRON[i][1] * (PI / 180.0)
			var giro := Basis(Vector3.BACK, g.z) * Basis(Vector3.UP, g.y) * Basis(Vector3.RIGHT, g.x)
			var mi: MeshInstance3D = _piedra(saco, "Zurron%d" % (i + 1), i)
			mi.transform = modelo_a_hueso * Transform3D(c * giro * c.inverse(), c * pos)
			en_zurron.append(mi)

	sk.set_bone_pose_scale(_hueso, Vector3.ONE * ESCONDIDA)     # de reposo vale 1: sin esto contaría como sacada antes del primer clip
	sk.skeleton_updated.connect(_mirar)


## De coordenadas del modelo (las de la malla en reposo) a las del hueso.
func _enlace(mi: MeshInstance3D, hueso: int) -> Transform3D:
	var piel: Skin = mi.skin
	if piel != null:
		for i in piel.get_bind_count():
			if piel.get_bind_bone(i) == hueso or String(piel.get_bind_name(i)) == sk.get_bone_name(hueso):
				return piel.get_bind_pose(i)
	return sk.get_bone_global_rest(hueso).affine_inverse()


func _colgar(hueso: String) -> BoneAttachment3D:
	var b := BoneAttachment3D.new()
	b.name = "En_" + hueso
	sk.add_child(b)
	b.bone_name = hueso
	return b


func _piedra(padre: Node3D, nombre: String, i: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = mallas()[i]
	mi.material_override = material
	padre.add_child(mi)
	return mi


func _mirar() -> void:
	var fuera: bool = sk.get_bone_pose_scale(_hueso).x > A_LA_VISTA
	if fuera == _fuera:
		return
	_fuera = fuera
	if not fuera:
		return
	variante = (variante + 1) % 3
	en_mano.mesh = mallas()[variante]
	for i in en_zurron.size():
		en_zurron[i].visible = i != variante


## Echa a volar la piedra de la mano hasta `hasta` (global, en el suelo), colgada de `padre`. Sale del hueso aunque el clip ya la haya escondido (solo se usa su origen).
func soltar(padre: Node3D, hasta: Vector3, dura: float = -1.0, alto: float = -1.0) -> Node3D:
	var v: int = maxi(variante, 0)
	var hueso: Transform3D = sk.global_transform * sk.get_bone_global_pose(_hueso)
	# El centro de la piedra respecto al hueso, con la base del hueso sin escala (la de la pose puede ser ya 0,001).
	var giro := Basis(sk.get_bone_global_pose(_hueso).basis.get_rotation_quaternion())
	var desde: Vector3 = hueso.origin + sk.global_transform.basis * (giro * en_mano.position)
	var escala: float = sk.global_transform.basis.get_scale().x * en_mano.transform.basis.get_scale().x
	return Vuelo.lanzar(padre, desde, hasta, mallas()[v], material, escala, alto, dura)
