extends Node3D
## 25/12/2026 · EL CANOURO ACTOR: el cuerpo del combate (mandíbula y gestos) sin IA, sin colisión y sin vida, para escenas.
## Una postura = un instante de un gesto del combate + giros a mano por hueso, en ejes del ANIMAL (x = su izquierda, y = arriba, z = delante). `colocar` clava un hueso en un punto.
## Son las mismas posturas que `herramientas/blender/canouro_cabana` (las láminas); aquí se mueven.
const CUERPO = preload("res://presentacion/canouro_mandibula.res")
const LIB = preload("res://presentacion/canouro_acciones.res")
const PIEL = preload("res://presentacion/canouro_cabana.gdshader")
const MODELO: String = "canouro_jefe"
const Tamano = preload("res://presentacion/canouro_tamano.gd")
static var ALTO: float:                                           ## u de alto: el tamaño del combate
	get:
		return 1.07 * Tamano.JEFE
const OJOS: Array = [Vector3(-0.055, 0.375, 0.499), Vector3(-0.014, 0.375, 0.518)]   ## en la malla en reposo (la cabeza va girada)
const RADIO_OJO: float = 0.017

var tamano: float = Tamano.JEFE                                   ## × el modelo. Una escena con planos medidos a otro tamaño lo pone antes de montar()
var pj: Pj3D = null
var sk: Skeleton3D = null
var ap: AnimationPlayer = null
var piel := ShaderMaterial.new()
var _clips: Dictionary = {}                                       # "C13" → nombre entero
var _ejes := Basis.IDENTITY                                       # del animal al esqueleto


static func se_puede() -> bool:
	return ResourceLoader.exists("res://arte/modelos/%s.glb" % MODELO)


func montar() -> void:
	pj = Pj3D.new()
	add_child(pj)
	pj.cargar(MODELO)
	pj.set_alto(1.07 * tamano)
	pj.apagar_sombra()
	pj.set_process(false)
	if pj.arbol() != null:
		pj.arbol().active = false
	if pj._ap != null:
		pj._ap.stop()
	sk = pj._esqueleto()
	var quijada: int = sk.add_bone("Jaw")
	sk.set_bone_parent(quijada, sk.find_bone("Head"))
	sk.set_bone_rest(quijada, CUERPO.get_meta("articulacion"))
	sk.reset_bone_pose(quijada)
	var pieza: MeshInstance3D = null
	for n in sk.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).skin != null:
			pieza = n
			break
	var base: Material = pieza.get_active_material(0)
	piel.shader = PIEL
	piel.set_shader_parameter("piel", base.get_shader_parameter("piel") if base is ShaderMaterial and (base as ShaderMaterial).get_shader_parameter("piel") != null else _textura(base))
	piel.set_shader_parameter("radio_ojo", RADIO_OJO * pj.scale.x)
	pieza.mesh = CUERPO
	pieza.skin = CUERPO.get_meta("enlace")
	pieza.material_override = piel
	pieza.material_overlay = null
	var boca := MeshInstance3D.new()
	boca.name = "Denticion"
	boca.mesh = CUERPO.get_meta("denticion")
	boca.skin = CUERPO.get_meta("dental")
	pieza.add_child(boca)
	boca.skeleton = boca.get_path_to(sk)
	for i in boca.mesh.get_surface_count():                       # la boca recibe luz y va más oscura que en el combate: aquí se ve de cerca
		boca.set_surface_override_material(i, _boca_oscura(boca.mesh.surface_get_material(i)))
	for m in pj.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).extra_cull_margin = 6.0
	ap = AnimationPlayer.new()
	sk.add_child(ap)
	ap.root_node = NodePath("..")
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.add_animation_library("", LIB)
	for c in LIB.get_animation_list():
		_clips[String(c).substr(0, 3)] = c
	_ejes = (pj.global_transform.affine_inverse() * sk.global_transform).basis.orthonormalized().inverse()


static func _textura(m: Material) -> Texture2D:
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).albedo_texture
	for q in (m as ShaderMaterial).shader.get_shader_uniform_list():
		var v: Variant = (m as ShaderMaterial).get_shader_parameter(q["name"])
		if v is Texture2D and not String(q["name"]).contains("norm"):
			return v
	return null


static func _boca_oscura(m: Material) -> Material:
	if not m is BaseMaterial3D:
		return m
	var n := m.duplicate() as BaseMaterial3D
	n.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	n.emission_enabled = false
	n.albedo_color = Color(0.62, 0.55, 0.52)
	n.roughness = 0.35                                            # mojada
	n.metallic_specular = 0.6
	return n


## Un instante (0..1) de un gesto del combate y encima los giros [[hueso, eje, grados], …], en orden (primero los padres). `k` los gradúa.
func postura(clip: String, frac: float, giros: Array = [], k: float = 1.0) -> void:
	var nombre: StringName = _clips[clip]
	sk.reset_bone_poses()                                         # si no, los giros a mano se suman de un fotograma a otro en los huesos que el gesto no toca
	ap.stop(true)
	ap.play(nombre)
	ap.seek(fposmod(frac, 1.0) * ap.get_animation(nombre).length, true)
	girar(giros, k)


func girar(giros: Array, k: float = 1.0) -> void:
	for g in giros:
		var i: int = sk.find_bone(g[0])
		if i < 0:
			push_warning("CanouroActor: no hay hueso %s" % g[0])
			continue
		var b: Basis = Basis((_ejes * (g[1] as Vector3)).normalized(), deg_to_rad(float(g[2]) * k)) * sk.get_bone_global_pose(i).basis
		var padre: int = sk.get_bone_parent(i)
		if padre >= 0:
			b = sk.get_bone_global_pose(padre).basis.inverse() * b
		sk.set_bone_pose_rotation(i, b.get_rotation_quaternion())


## Orienta el animal (yaw: hacia dónde mira; cabeceo: + = morro abajo; ladeo) y clava `hueso` en `punto` (local del padre de este nodo).
func colocar(hueso: String, punto: Vector3, yaw: float, cabeceo: float = 0.0, ladeo: float = 0.0) -> void:
	transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(cabeceo)) * Basis(Vector3.BACK, deg_to_rad(ladeo)), Vector3.ZERO)
	position = punto - punto_de(hueso)
	_mirar_ojos()


## Dónde está un hueso, en local del padre de este nodo.
func punto_de(hueso: String) -> Vector3:
	return get_parent_node_3d().to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone(hueso)).origin))


func _mirar_ojos() -> void:
	var c: int = sk.find_bone("Head")
	var m: Transform3D = sk.get_bone_global_pose(c) * sk.get_bone_global_rest(c).affine_inverse()
	piel.set_shader_parameter("ojo_a", sk.to_global(m * (OJOS[0] as Vector3)))
	piel.set_shader_parameter("ojo_b", sk.to_global(m * (OJOS[1] as Vector3)))


## Cuánto se le ve el cuerpo con la misma luz (0,42 = bien; 0,05 = solo los ojos).
func claridad(k: float) -> void:
	piel.set_shader_parameter("claridad", k)


## 0 = cerrados, 1 = encendidos.
func ojos(k: float) -> void:
	piel.set_shader_parameter("ojos", k)