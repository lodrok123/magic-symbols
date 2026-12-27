class_name EscudoBurbujaVfx
extends Node3D

## VARIANTE DEL ESCUDO DE NATURALEZA: BURBUJA CON HOJAS (27/12/2026; lámina del chamán, viñeta 4 derecha): esfera translúcida verde que envuelve al goblin entero, de canto marcado,
## con 6 hojas grandes pegadas a su superficie que giran despacio y un resplandor en el suelo. Misma API que usa `EscudoNaturaleza3D` con `NaturalezaBarreraToy`, para poder cambiarla:
##   montar(alto) · poner_vida(k) · golpe() · romper("golpes" | "fuego") · terminada()   (+ `estado`, `estado_vfx()`)
## NO está enganchada: `NaturalezaBarreraToy` sigue siendo la del juego. No se libera sola (como la otra: lo hace el escudo).

const SH: String = "res://presentacion/vfx/toy/escudo_burbuja.gdshader"
const N_HOJAS: int = 6                 ## (27/12/2026)
const T_NACE: float = 0.35
const T_FIN: float = 0.9
const T_GOLPE: float = 0.3
## En el plano de la cámara, como en la lámina (27/12/2026): [ángulo en la pantalla (grados desde la derecha), distancia (× radio), ángulo del eje de la hoja, largo (× radio)]
const SITIOS: Array = [[84.0, 1.02, 20.0, 0.32], [134.0, 0.84, 52.0, 0.37], [30.0, 0.86, -46.0, 0.37], [192.0, 0.84, -62.0, 0.39], [338.0, 0.85, 62.0, 0.37], [252.0, 0.72, 12.0, 0.40]]
const GIRO: float = 0.35               ## rad/s a los que las hojas dan la vuelta a la burbuja (27/12/2026)
const COLOR_HOJA: Color = Color(0.28, 0.66, 0.11)

var alto: float = 0.9
var radio: float = 0.6
var estado: String = "activo"          ## activo · roto · quemado
var frac_vida: float = 1.0
var _t: float = 0.0
var _t_fin: float = 0.0
var _t_golpe: float = 1.0
var _golpes: int = 0
var _esfera: MeshInstance3D = null
var _mat: ShaderMaterial = null
var _mat_suelo: ShaderMaterial = null
var _hojas: MultiMeshInstance3D = null
var _sueltas: NaturalezaHojas = null
var _quedan: int = N_HOJAS


func montar(p_alto: float) -> void:
	alto = maxf(p_alto, 0.6)
	radio = alto * 0.66
	var esf := SphereMesh.new()
	esf.radius = radio
	esf.height = radio * 2.0
	esf.radial_segments = 40
	esf.rings = 20
	_mat = ShaderMaterial.new()
	_mat.shader = load(SH) as Shader
	_mat.render_priority = 1
	_esfera = MeshInstance3D.new()
	_esfera.name = "Burbuja"
	_esfera.mesh = esf
	_esfera.material_override = _mat
	_esfera.position.y = alto * 0.52
	_esfera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_esfera)
	_mat_suelo = ShaderMaterial.new()
	_mat_suelo.shader = load("res://presentacion/vfx/toy/charco_veneno.gdshader") as Shader
	_mat_suelo.set_shader_parameter("modo", 1)
	_mat_suelo.set_shader_parameter("color", EscudoNaturaleza3D.COLOR)
	_mat_suelo.set_shader_parameter("color_claro", Color(0.45, 0.95, 0.45))
	var q := QuadMesh.new()
	q.size = Vector2(radio * 2.7, radio * 2.7)
	q.orientation = PlaneMesh.FACE_Y
	var s := MeshInstance3D.new()
	s.name = "Resplandor"
	s.mesh = q
	s.material_override = _mat_suelo
	s.position.y = 0.04
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var carta := QuadMesh.new()
	carta.size = Vector2(1, 1)
	mm.mesh = carta
	mm.instance_count = N_HOJAS
	var mh := ShaderMaterial.new()
	mh.shader = load("res://presentacion/vfx/toy/hoja_burbuja.gdshader") as Shader
	mh.render_priority = 3
	_hojas = MultiMeshInstance3D.new()
	_hojas.name = "HojasBurbuja"
	_hojas.multimesh = mm
	_hojas.material_override = mh
	_hojas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hojas.extra_cull_margin = 2.0
	add_child(_hojas)
	_sueltas = NaturalezaHojas.new()
	_sueltas.name = "Sueltas"
	add_child(_sueltas)
	_sueltas.montar(40)
	_pintar()


## Sitio, orientación y largo de la hoja `i` (local).
func _hoja(i: int) -> Array:
	var s: Array = SITIOS[i]
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var mira: Basis = (global_basis.inverse() * cam.global_basis).orthonormalized() if cam != null else Basis.IDENTITY
	var giro: float = (_t - 1.0) * GIRO
	var a: float = deg_to_rad(float(s[0])) + giro
	var eje: float = deg_to_rad(float(s[2])) + giro + 0.10 * sin(_t * 1.9 + float(i))
	var r: float = radio * float(s[1]) * _esfera.scale.x
	var pos: Vector3 = _esfera.position + (mira.x * cos(a) + mira.y * sin(a)) * r + mira.z * radio * 0.80
	var y: Vector3 = mira.x * cos(eje) + mira.y * sin(eje)
	return [pos, Basis(y.cross(mira.z).normalized(), y, mira.z), float(s[3]) * radio]


func poner_vida(frac: float) -> void:
	frac_vida = clampf(frac, 0.0, 1.0)
	if estado != "activo":
		return
	var quedan: int = int(ceil(float(N_HOJAS) * frac_vida - 0.001))
	while _quedan > quedan:
		_quedan -= 1
		_soltar(_quedan, NaturalezaHojas.color_aleatorio(), NaturalezaHojas.FINAL_VERDE)


func _soltar(i: int, col: Color, fin: Color) -> void:
	var h: Array = _hoja(i)
	var p: Vector3 = global_transform * (h[0] as Vector3) if is_inside_tree() else h[0]
	var fuera: Vector3 = ((h[0] as Vector3) - _esfera.position).normalized()
	_sueltas.emitir(p, fuera * randf_range(0.7, 1.4) + Vector3(0, 0.5, 0), randf_range(0.9, 1.3), float(h[2]) * 0.8, col, fin)


func golpe() -> void:
	if estado != "activo":
		return
	_golpes += 1
	_t_golpe = 0.0


func romper(causa: String) -> void:
	if estado != "activo":
		return
	var fuego: bool = causa == "fuego"
	estado = "quemado" if fuego else "roto"
	_t_fin = 0.0
	for i in _quedan:
		_soltar(i, NaturalezaHojas.NARANJA_FUEGO if fuego else NaturalezaHojas.color_aleatorio(), NaturalezaHojas.NEGRO_CENIZA if fuego else NaturalezaHojas.FINAL_VERDE)
	_quedan = 0
	for i in 14:
		var a: float = randf() * TAU
		var y: float = randf_range(-0.8, 0.9)
		var n := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var p: Vector3 = (_esfera.global_position if is_inside_tree() else _esfera.position) + n * radio
		_sueltas.emitir(p, n * randf_range(0.6, 1.5), randf_range(0.6, 1.1), randf_range(0.08, 0.15),
			NaturalezaHojas.NARANJA_FUEGO if fuego else EscudoNaturaleza3D.COLOR, NaturalezaHojas.NEGRO_CENIZA if fuego else NaturalezaHojas.FINAL_VERDE)


func terminada() -> bool:
	return estado != "activo" and _t_fin >= T_FIN and _sueltas.vivas() == 0


func golpes_recibidos() -> int:
	return _golpes


func _process(delta: float) -> void:
	if _esfera == null:
		return
	_t += delta
	if estado == "activo":
		_t_golpe = minf(_t_golpe + delta, 1.0)
	else:
		_t_fin += delta
	_sueltas.suelo_y = global_position.y
	_pintar()


func _pintar() -> void:
	var nace: float = clampf(_t / T_NACE, 0.0, 1.0)
	var gk: float = 1.0 - clampf(_t_golpe / T_GOLPE, 0.0, 1.0)
	var fin: float = clampf(_t_fin / 0.3, 0.0, 1.0) if estado != "activo" else 0.0
	var esc: float = (0.55 + 0.45 * nace + 0.12 * sin(nace * PI)) * (1.0 - 0.07 * gk + 0.25 * fin)
	_esfera.scale = Vector3.ONE * esc * (1.0 + 0.012 * sin(_t * 3.0))
	_mat.set_shader_parameter("alfa", nace * (1.0 - fin) * (0.55 + 0.45 * frac_vida))
	_mat.set_shader_parameter("destello", gk * gk)
	if estado == "quemado":
		_mat.set_shader_parameter("color", NaturalezaHojas.NARANJA_FUEGO)
		_mat.set_shader_parameter("color_hondo", Color(0.55, 0.12, 0.04))
		_mat.set_shader_parameter("color_claro", Color(1.0, 0.6, 0.3))
	_mat_suelo.set_shader_parameter("alfa", 0.24 * nace * (1.0 - fin))
	var mm: MultiMesh = _hojas.multimesh
	for i in N_HOJAS:
		if i >= _quedan:
			NaturalezaManchas.ocultar(mm, i)
			continue
		var h: Array = _hoja(i)
		var largo: float = maxf(float(h[2]) * nace, 0.001)
		mm.set_instance_transform(i, Transform3D((h[1] as Basis) * Basis.from_scale(Vector3(largo * 0.60, largo, largo)), h[0]))
		var col: Color = COLOR_HOJA.lerp(Color(0.44, 0.80, 0.14), 0.5 * float(i % 2))
		col.a = 1.0 - fin
		mm.set_instance_color(i, col.srgb_to_linear())


func estado_vfx() -> Dictionary:
	return {"estado": estado, "hojas": _quedan, "sueltas": _sueltas.vivas() if _sueltas != null else 0, "alfa": float(_mat.get_shader_parameter("alfa")) if _mat != null else 0.0, "radio": radio}
