class_name GatipedroEfectos3D
extends RefCounted
## Los dibujos sueltos de las travesuras del Gatipedro (27/12/2026), hechos por código: la gota azul del cuerno, el aro fino del radio,
## ondas y la neblina violeta del goteo, la lengua y el humo. El chorro del estornudo y la magia de la pesadilla están en `gatipedro_cintas_3d.gd`. Sin reglas.

const AZUL_GOTA: Color = Color(0.35, 0.75, 1.0)
const VIOLETA: Color = Color(0.62, 0.45, 0.95)


static func _luz_propia(color: Color, alfa: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r, color.g, color.b, alfa)
	if alfa < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = color
	return m


static func _malla(padre: Node, m: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	mi.position = pos
	return mi


const VFX := preload("res://presentacion/vfx_puzle_3d.gd")     ## el agua, el humo blando y la salpicadura que el juego ya usa
const AGUA_CLARA: Color = Color(0.70, 0.90, 1.0)
const NIEBLA_AZUL: Color = Color(0.72, 0.85, 1.0, 0.22)


## La gota del cuerno: pequeña, azul agua y brillante.
static func gota(padre: Node, pos: Vector3) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 0.045
	s.height = 0.12
	s.radial_segments = 12
	s.rings = 6
	var m: StandardMaterial3D = _luz_propia(AZUL_GOTA)
	m.emission_energy_multiplier = 1.8
	return _malla(padre, s, m, pos)


## Aro tumbado y FINO de radio `radio` (sin relleno).
static func anillo(padre: Node, pos: Vector3, radio: float, color: Color = AGUA_CLARA, alfa: float = 0.12) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = maxf(radio - 0.025, 0.01)
	t.outer_radius = radio
	t.rings = 96
	t.ring_segments = 3
	var mi: MeshInstance3D = _malla(padre, t, _luz_propia(color, alfa), pos + Vector3(0, 0.04, 0))
	mi.scale.y = 0.15
	return mi


## La gota toca el suelo: salpicadura pequeña, UNA onda fina que se abre hasta `radio` en 0,6 s y unas volutas azul pálido a ras de suelo.
static func impacto(padre: Node3D, pos: Vector3, radio: float) -> void:
	VFX.salpicadura(padre, pos, 0.35)
	var onda: MeshInstance3D = anillo(padre, pos, radio, AGUA_CLARA, 0.4)
	onda.scale = Vector3(0.06, 0.15, 0.06)
	if onda.is_inside_tree():
		var mat: StandardMaterial3D = onda.material_override as StandardMaterial3D
		var tw := onda.create_tween().set_parallel(true)
		tw.tween_property(onda, "scale", Vector3(1.0, 0.15, 1.0), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(onda.queue_free)
	humo(padre, pos + Vector3(0, 0.08, 0), NIEBLA_AZUL)


## Una sola onda fina que se abre hasta `radio` (donde cae el chorro del estornudo sin llama).
static func onda(padre: Node3D, pos: Vector3, radio: float) -> void:
	var aro: MeshInstance3D = anillo(padre, pos, radio, AGUA_CLARA, 0.45)
	aro.scale = Vector3(0.1, 0.15, 0.1)
	if aro.is_inside_tree():
		var mat: StandardMaterial3D = aro.material_override as StandardMaterial3D
		var tw := aro.create_tween().set_parallel(true)
		tw.tween_property(aro, "scale", Vector3(1.0, 0.15, 1.0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.5).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(aro.queue_free)


## Unas volutas blandas (la misma textura de humo del juego), bajas y casi transparentes.
static func humo(padre: Node, pos: Vector3, color: Color) -> void:
	VFX._emisor(padre as Node3D, pos, "humo", 7, 1.3, 0.55, 0.35,
		{"color": Color(color.r, color.g, color.b, minf(color.a, 0.25) * 0.65), "gravedad": 0.0, "abanico": 85.0, "direccion": Vector3(0.0, 0.2, 0.0),
		"crece": true, "radio_emision": 0.75, "amortigua": 0.4})


## La lengua como una cinta rosa de `desde` a `hasta` (mientras no haya clip con lengua de verdad).
static func lengua(padre: Node, desde: Vector3, hasta: Vector3) -> MeshInstance3D:
	var d: Vector3 = hasta - desde
	var b := BoxMesh.new()
	b.size = Vector3(0.16, 0.035, maxf(d.length(), 0.05))
	var mi: MeshInstance3D = _malla(padre, b, _luz_propia(Color(0.95, 0.5, 0.58)), (desde + hasta) * 0.5)
	if d.length() > 0.01:
		mi.basis = Basis.looking_at(d.normalized(), Vector3.UP)
	return mi
