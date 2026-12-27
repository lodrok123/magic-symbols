class_name AvisoAnillosVeneno
extends Node3D

## AVISO DE CAÍDA DE LA BOLA DE VENENO (27/12/2026; lámina del druida, viñeta 2): TRES anillos concéntricos lima con resplandor en el suelo y un disco que se llena hasta el impacto.
## Solo dibujo, aparte de `AvisoAtaque3D` (que no se toca): para engancharlo cuando se decida. No tiene ventana de esquiva ni está en el grupo de los avisos.
## API: `AvisoAnillosVeneno.crear(en, pos, radio, segundos)` · `cancelar()`; se borra solo al acabar. Señal `terminada`.

signal terminada

const SH: String = "res://presentacion/vfx/toy/charco_veneno.gdshader"
const Veneno = preload("res://presentacion/vfx/toy/veneno_piezas.gd")
const T_ENTRA: float = 0.15
const T_SALE: float = 0.2              ## destello final
const HILOS: int = 2                   ## volutas verdes por segundo y unidad de radio

var radio: float = 1.0
var segundos: float = 1.0
var _t: float = 0.0
var _mat: ShaderMaterial = null
var _mat_trazo: ShaderMaterial = null
var _trazos: Array = []
var _manchas: NaturalezaManchas = null
var _acum: float = 0.0
var _volutas: MeshInstance3D = null     ## tres hilos de vapor que suben del suelo, como en el dibujo
## [x, z (× radio), alto (× radio), anchura (× radio), desfase]
const VOLUTAS: Array = [[-0.22, -0.55, 0.95, 0.13, 0.0], [0.30, -0.40, 0.70, 0.10, 2.3], [-0.60, 0.05, 0.42, 0.08, 4.1], [0.55, 0.20, 0.38, 0.07, 1.2]]


static func crear(en: Node, pos: Vector3, p_radio: float = 1.0, p_segundos: float = 1.0) -> AvisoAnillosVeneno:
	var a := AvisoAnillosVeneno.new()
	a.name = "AvisoAnillosVeneno"
	a.radio = maxf(p_radio, 0.2)
	a.segundos = maxf(p_segundos, 0.1)
	en.add_child(a)
	if a.is_inside_tree():
		a.global_position = pos
	else:
		a.position = pos
	return a


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(radio * 2.15, radio * 2.15)
	q.orientation = PlaneMesh.FACE_Y
	_mat = ShaderMaterial.new()
	_mat.shader = load(SH) as Shader
	_mat.set_shader_parameter("modo", 3)
	_mat.set_shader_parameter("color", Veneno.LUZ)
	_mat.set_shader_parameter("color_claro", Veneno.CLARO)
	_mat.set_shader_parameter("alfa", 0.0)
	_mat.render_priority = 2
	var mi := MeshInstance3D.new()
	mi.name = "Anillos"
	mi.mesh = q
	mi.material_override = _mat
	mi.position.y = 0.05
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# los anillos a trazo (mallas modeladas, radio 1 = el radio real): grosor vivo, extremos afinados y alguna gota
	_mat_trazo = Veneno.material("suelo", {"modo": 1, "alfa": 0.0})
	_mat_trazo.render_priority = 3
	for n in ["anillo_0", "anillo_1", "anillo_2", "centro"]:
		var a: MeshInstance3D = Veneno.pieza("anillos_aviso", _mat_trazo, n)
		a.name = n
		a.position.y = 0.065
		add_child(a)
		_trazos.append(a)
	_manchas = NaturalezaManchas.new()
	add_child(_manchas)
	_manchas.montar(24, 0.0, 0.8)
	var mw := StandardMaterial3D.new()
	mw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mw.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mw.vertex_color_use_as_albedo = true
	mw.vertex_color_is_srgb = true
	mw.cull_mode = BaseMaterial3D.CULL_DISABLED
	mw.render_priority = 4
	_volutas = MeshInstance3D.new()
	_volutas.name = "Volutas"
	_volutas.material_override = mw
	_volutas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_volutas.extra_cull_margin = 2.0
	add_child(_volutas)


func _dibujar_volutas(alfa: float) -> void:
	if alfa <= 0.01:
		_volutas.mesh = null
		return
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var lado: Vector3 = cam.global_basis.x if cam != null else Vector3.RIGHT
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 14
	for v in VOLUTAS:
		var ant: Array = []
		for i in n + 1:
			var u: float = float(i) / float(n)
			var onda: float = sin(u * 7.0 - _t * 5.0 + float(v[4])) * 0.13 * u * radio
			var c: Vector3 = Vector3(float(v[0]) * radio, 0.06 + float(v[2]) * radio * u, float(v[1]) * radio) + lado * onda
			var w: float = float(v[3]) * radio * sin(PI * clampf(u * 0.9 + 0.05, 0.0, 1.0))
			var col := Color(Veneno.MEDIO.r, Veneno.MEDIO.g, Veneno.MEDIO.b, 0.55 * alfa * (1.0 - smoothstep(0.35, 1.0, u)))
			var nada := Color(col.r, col.g, col.b, 0.0)
			var fila: Array = [[c - lado * w, nada], [c, col], [c + lado * w, nada]]
			if not ant.is_empty():
				for j in 2:
					for q in [ant[j], ant[j + 1], fila[j + 1], ant[j], fila[j + 1], fila[j]]:
						im.surface_set_color(q[1])
						im.surface_add_vertex(q[0])
			ant = fila
	im.surface_end()
	_volutas.mesh = im


func cancelar() -> void:
	_t = maxf(_t, segundos)


func _process(delta: float) -> void:
	_t += delta
	var fin: float = clampf((_t - segundos) / T_SALE, 0.0, 1.0)
	_mat.set_shader_parameter("alfa", clampf(_t / T_ENTRA, 0.0, 1.0) * (1.0 - fin))
	_mat.set_shader_parameter("abre", lerpf(0.75, 1.0, clampf(_t / T_ENTRA, 0.0, 1.0)))
	_mat.set_shader_parameter("tiempo", _t)
	_mat.set_shader_parameter("relleno", clampf(_t / segundos, 0.0, 1.0))
	_mat_trazo.set_shader_parameter("alfa", clampf(_t / T_ENTRA, 0.0, 1.0) * (1.0 - fin))
	var abre: float = lerpf(0.75, 1.0, clampf(_t / T_ENTRA, 0.0, 1.0))
	for i in _trazos.size():
		var a: Node3D = _trazos[i]
		a.scale = Vector3.ONE * radio * abre
		a.rotation.y = _t * (-0.73 if i == 1 else 0.52) + float(i)
	_dibujar_volutas(clampf(_t / 0.35, 0.0, 1.0) * (1.0 - fin))
	if _t < segundos:
		_acum += delta * HILOS * 3.0 * radio
		while _acum >= 1.0:
			_acum -= 1.0
			var a: float = randf() * TAU
			var r: float = radio * (0.93 if randf() < 0.6 else 0.66)
			_manchas.emitir(global_position + Vector3(cos(a) * r, 0.08, sin(a) * r), Vector3(0, randf_range(0.3, 0.6), 0), randf_range(0.35, 0.6), 0.12, 0.03, Veneno.LUZ, Veneno.MEDIO, 0.6)
	if fin >= 1.0 and _manchas.vivas() == 0:
		terminada.emit()
		queue_free()


func estado() -> Dictionary:
	return {"t": _t, "radio": radio, "segundos": segundos, "anillos": 3, "relleno": clampf(_t / segundos, 0.0, 1.0)}
