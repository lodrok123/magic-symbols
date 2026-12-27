class_name CuraVfx
extends Node3D

## CURA DEL CHAMÁN SOBRE UN ALIADO (27/12/2026; lámina del chamán, viñeta 4 izquierda): cruces «+» menta con volumen que suben (lo principal), columnas finas de luz
## desiguales que salen del suelo, motas y hojitas que suben, brotes curvos a los pies y resplandor. El «+20» lo pone el juego (flotante). Solo dibujo.
## API: `CuraVfx.crear(en, objetivo, alto)`; sigue al objetivo; se libera a los DURA s. Señal `terminada`; `estado()`.

signal terminada

const Mallas := preload("res://presentacion/vfx/toy/natura_mallas.gd")
const Paleta := preload("res://presentacion/vfx/toy/natura_paleta.gd")
const Brotes := preload("res://presentacion/vfx/toy/natura_brotes_vfx.gd")
const DURA: float = 1.25                ## s (27/12/2026)
const N_CRUCES: int = 5                 ## (27/12/2026)
const N_RAYAS: int = 13                 ## columnas de luz
const N_HOJITAS: int = 8
## [x, z, y inicial (× alto), tamaño (× alto), retraso s]
const CRUCES: Array = [[-0.60, 0.15, 0.36, 0.22, 0.08], [-0.36, -0.1, 1.00, 0.32, 0.0], [0.56, 0.1, 0.86, 0.26, 0.04], [0.40, 0.3, 0.30, 0.15, 0.22], [-0.04, -0.3, 1.34, 0.16, 0.18]]
## Columnas: [ángulo (0 = cámara), distancia (× alto), alto (× alto), ancho (× alto), retraso s]. Las altas (por encima de la cabeza), detrás y a los lados; delante, más bajas.
const COLUMNAS: Array = [[3.14, 0.34, 2.10, 0.085, 0.00], [2.55, 0.46, 1.55, 0.045, 0.05], [-2.70, 0.40, 1.85, 0.070, 0.02], [1.95, 0.42, 1.90, 0.050, 0.08], [-2.05, 0.52, 1.40, 0.090, 0.00],
	[1.45, 0.54, 1.25, 0.075, 0.04], [-1.50, 0.46, 1.70, 0.035, 0.10], [2.95, 0.22, 1.65, 0.030, 0.12], [-1.05, 0.52, 1.00, 0.065, 0.06], [0.95, 0.50, 0.85, 0.050, 0.09], [-3.05, 0.58, 1.20, 0.040, 0.14],
	[0.35, 0.44, 0.55, 0.060, 0.03], [-0.50, 0.42, 0.65, 0.035, 0.11]]
var alto: float = 1.0
var objetivo: Node3D = null
var _t: float = 0.0
var _cruces: MultiMeshInstance3D = null
var _columnas: MultiMeshInstance3D = null
var _halos: MultiMeshInstance3D = null
var _hojitas: MultiMeshInstance3D = null
var _mat_suelo: ShaderMaterial = null
var _manchas: NaturalezaManchas = null
var _acum: float = 0.0


static func crear(en: Node, p_objetivo: Node3D, p_alto: float = 1.0) -> CuraVfx:
	var c := CuraVfx.new()
	c.name = "CuraVfx"
	c.objetivo = p_objetivo
	c.alto = maxf(p_alto, 0.4)
	en.add_child(c)
	c._seguir()
	return c


func _ready() -> void:
	var mc: ShaderMaterial = Paleta.material("pieza", {"por_instancia": true, "brillo": 0.04}, 3)
	_cruces = Mallas.multi("cruz", N_CRUCES, mc)
	_cruces.name = "Cruces"
	add_child(_cruces)
	var velo := QuadMesh.new()
	velo.size = Vector2.ONE
	_halos = _multi_quad("Halos", velo, N_CRUCES, Paleta.material("halo", {}, 2))
	var tira := QuadMesh.new()
	tira.size = Vector2.ONE
	tira.center_offset = Vector3(0, 0.5, 0)        # el pie en el origen
	tira.subdivide_depth = 20
	_columnas = _multi_quad("Columnas", tira, N_RAYAS, Paleta.material("columna", {}, 1))
	_hojitas = Mallas.multi("hoja_b", N_HOJITAS, Paleta.material("pieza", {"por_instancia": true}))
	_hojitas.name = "Hojitas"
	add_child(_hojitas)
	_mat_suelo = Paleta.material("resplandor", {"color": Paleta.RESPLANDOR})
	var q := QuadMesh.new()
	q.size = Vector2(alto * 2.0, alto * 2.0)
	q.orientation = PlaneMesh.FACE_Y
	var s := MeshInstance3D.new()
	s.name = "Resplandor"
	s.mesh = q
	s.material_override = _mat_suelo
	s.position.y = 0.04
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	Brotes.pies(self, alto)
	_manchas = NaturalezaManchas.new()
	add_child(_manchas)
	_manchas.montar(48, 0.5, 0.35)
	_pintar()


func _multi_quad(nombre: String, malla: Mesh, n: int, material: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malla
	mm.instance_count = n
	for i in n:
		Mallas.ocultar(mm, i)
	var mi := MultiMeshInstance3D.new()
	mi.name = nombre
	mi.multimesh = mm
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3.0
	add_child(mi)
	return mi


func _seguir() -> void:
	if objetivo != null and is_instance_valid(objetivo) and objetivo.is_inside_tree() and is_inside_tree():
		global_position = objetivo.global_position


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURA:
		terminada.emit()
		queue_free()
		return
	_seguir()
	_acum += delta * 30.0
	while _acum >= 1.0 and _t < DURA - 0.4:
		_acum -= 1.0
		var a: float = randf() * TAU
		var r: float = alto * randf_range(0.25, 0.55)
		_manchas.emitir(global_position + Vector3(cos(a) * r, randf_range(0.0, 0.5) * alto, sin(a) * r), Vector3(0, randf_range(0.4, 0.9), 0), randf_range(0.35, 0.65), randf_range(0.030, 0.060) * alto, 0.012,
			Paleta.MENTA_LUZ, Paleta.MENTA_SOMBRA, 0.95)
	_pintar()


func _pintar() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var mira: Basis = cam.global_basis.orthonormalized() if cam != null else Basis.IDENTITY
	var mm: MultiMesh = _cruces.multimesh
	var mh: MultiMesh = _halos.multimesh
	for i in N_CRUCES:
		var c: Array = CRUCES[i]
		var t: float = _t - float(c[4])
		if t <= 0.0:
			Mallas.ocultar(mm, i)
			Mallas.ocultar(mh, i)
			continue
		var pop: float = clampf(t / 0.18, 0.0, 1.0)
		var tam: float = float(c[3]) * alto * (pop + 0.30 * sin(pop * PI))
		var pos := Vector3(float(c[0]) * alto, (float(c[2]) + 0.34 * t) * alto, float(c[1]) * alto)
		# de frente a la cámara, con un balanceo sobre su eje que enseña el canto
		var vaiven := Basis(Vector3.UP, 0.42 * sin(t * 5.0 + float(i) * 1.9))
		var apaga: float = smoothstep(0.72, 1.05, t)
		mm.set_instance_transform(i, Transform3D(mira * vaiven * Basis.from_scale(Vector3.ONE * maxf(tam, 0.001)), pos))
		mm.set_instance_custom_data(i, Color(1.0, 0.0, apaga, 0.0))
		mh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(tam * 2.3, 0.001)), pos - mira.z * tam * 0.2))
		mh.set_instance_custom_data(i, Color(0.0, 0.0, apaga, 0.0))
	var fin: float = 1.0 - smoothstep(DURA - 0.4, DURA, _t)
	var mc: MultiMesh = _columnas.multimesh
	for i in N_RAYAS:
		var v: Array = COLUMNAS[i]
		var t2: float = _t - float(v[4])
		if t2 <= 0.0:
			Mallas.ocultar(mc, i)
			continue
		var a: float = float(v[0])
		var h: float = float(v[2]) * alto * (0.85 + 0.20 * clampf(t2 / 0.9, 0.0, 1.0))
		var pos := Vector3(sin(a) * float(v[1]) * alto, 0.02, cos(a) * float(v[1]) * alto)
		mc.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(float(v[3]) * alto * 1.20, h, 1.0)), pos))
		# x fase · y brillo (con parpadeo) · z cuánto ha subido · w apagado
		var brillo: float = 0.82 + 0.18 * sin(_t * 13.0 + float(i) * 2.7)
		mc.set_instance_custom_data(i, Color(fposmod(float(i) * 0.618, 1.0), brillo, clampf(t2 / 0.16, 0.0, 1.0) * 1.2, smoothstep(0.62, 1.05, _t)))
	var mo: MultiMesh = _hojitas.multimesh
	for i in N_HOJITAS:
		var t3: float = _t - 0.07 * float(i)
		if t3 <= 0.0 or t3 >= 0.85:
			Mallas.ocultar(mo, i)
			continue
		var a3: float = float(i) * 2.399963 + t3 * 2.0
		var r3: float = (0.34 + 0.20 * fposmod(float(i) * 0.37, 1.0)) * alto
		var pos3 := Vector3(sin(a3) * r3, (0.05 + 0.20 * fposmod(float(i) * 0.71, 1.0) + 0.95 * t3) * alto, cos(a3) * r3)
		var tam3: float = (0.085 + 0.045 * fposmod(float(i) * 0.53, 1.0)) * alto * clampf(t3 / 0.12, 0.0, 1.0) * (1.0 - smoothstep(0.55, 0.85, t3))
		var rot3 := Basis(Vector3.UP, t3 * 6.0 + float(i)) * Basis(Vector3.FORWARD, 0.7 * sin(t3 * 8.0 + float(i)))
		mo.set_instance_transform(i, Transform3D(rot3 * Basis.from_scale(Vector3.ONE * maxf(tam3, 0.001)), pos3))
		mo.set_instance_custom_data(i, Color(1.0, 0.0, 0.0, 0.0))
	_mat_suelo.set_shader_parameter("alfa", 0.60 * smoothstep(0.0, 0.15, _t) * fin)

func estado() -> Dictionary:
	return {"t": _t, "cruces": N_CRUCES, "rayas": N_RAYAS, "pos": global_position if is_inside_tree() else position}
