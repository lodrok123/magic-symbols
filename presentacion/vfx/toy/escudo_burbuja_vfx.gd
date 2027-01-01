class_name EscudoBurbujaVfx
extends Node3D

## ESCUDO DE NATURALEZA: BURBUJA CON ZARCILLOS Y HOJAS (27/12/2026; lámina del chamán, viñeta 4 derecha): burbuja fina que envuelve al goblin entero, dos zarcillos que
## trepan desde la base abrazándola, uno rastrero a sus pies, 6 hojas grandes modeladas en su sitio (se mecen) y un resplandor en el suelo. Misma API que usa
## `EscudoNaturaleza3D`: montar(alto) · poner_vida(k) · golpe() · romper("golpes" | "fuego") · terminada()   (+ `estado`, `estado_vfx()`)
## Con fuego los zarcillos y las hojas se queman en rojo-naranja; con golpe final revienta y caen las hojas. No se libera sola (lo hace el escudo).

const SH: String = "res://presentacion/vfx/toy/escudo_burbuja.gdshader"
const Mallas := preload("res://presentacion/vfx/toy/natura_mallas.gd")
const Paleta := preload("res://presentacion/vfx/toy/natura_paleta.gd")
const Sueltas := preload("res://presentacion/vfx/toy/natura_sueltas.gd")
const N_HOJAS: int = 6                 ## (27/12/2026)
const T_NACE: float = 0.35
const T_TREPA: float = 0.75            ## s que tardan los zarcillos en subir
const T_FIN: float = 0.9
const T_GOLPE: float = 0.3
## En el plano de la cámara, como en la lámina (27/12/2026): [ángulo en la pantalla (grados desde la derecha), distancia (× radio), ángulo del eje de la hoja, largo (× radio)]
const SITIOS: Array = [[84.0, 1.08, 12.0, 0.48], [142.0, 0.95, 50.0, 0.56], [34.0, 0.97, -44.0, 0.54], [196.0, 0.95, -64.0, 0.58], [340.0, 0.97, 60.0, 0.54], [268.0, 0.66, 8.0, 0.50]]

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
var _mat_tallos: ShaderMaterial = null
var _mat_base: ShaderMaterial = null
var _tallos: Array = []                ## los dos zarcillos que abrazan la burbuja y el rastrero del pie
var _hojas: MultiMeshInstance3D = null
var _sueltas: Node3D = null
var _quedan: int = N_HOJAS


func montar(p_alto: float) -> void:
	alto = maxf(p_alto, 0.6)
	radio = alto * 0.66
	var esf := SphereMesh.new()
	esf.radius = radio
	esf.height = radio * 2.0
	esf.radial_segments = 48
	esf.rings = 24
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
	_mat_suelo = Paleta.material("resplandor", {"color": Paleta.RESPLANDOR})
	var q := QuadMesh.new()
	q.size = Vector2(radio * 3.0, radio * 3.0)
	q.orientation = PlaneMesh.FACE_Y
	var s := MeshInstance3D.new()
	s.name = "Resplandor"
	s.mesh = q
	s.material_override = _mat_suelo
	s.position.y = 0.04
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	_mat_tallos = Paleta.material("pieza", {"crece": 0.0})
	_mat_base = Paleta.material("pieza", {"crece": 0.0})
	for nombre in ["zarcillo_a", "zarcillo_b", "zarcillo_rastrero"]:
		var z: MeshInstance3D = Mallas.instancia(nombre, _mat_base if nombre == "zarcillo_rastrero" else _mat_tallos)
		add_child(z)
		_tallos.append(z)
	_hojas = Mallas.multi("hoja_a", N_HOJAS, Paleta.material("pieza", {"por_instancia": true}))
	_hojas.name = "HojasBurbuja"
	add_child(_hojas)
	_sueltas = Sueltas.new()
	_sueltas.name = "Sueltas"
	add_child(_sueltas)
	_sueltas.montar(40)
	_pintar()


func _mira() -> Basis:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	return (global_basis.inverse() * cam.global_basis).orthonormalized() if cam != null else Basis.IDENTITY


## Base (pecíolo), orientación y largo de la hoja `i` (local).
func _hoja(i: int) -> Array:
	var s: Array = SITIOS[i]
	var mira: Basis = _mira()
	var a: float = deg_to_rad(float(s[0]))
	var eje: float = deg_to_rad(float(s[2])) + 0.09 * sin(_t * 1.9 + float(i) * 1.7)
	var r: float = radio * float(s[1]) * _esfera.scale.x
	var centro: Vector3 = _esfera.position + (mira.x * cos(a) + mira.y * sin(a)) * r + mira.z * radio * 0.45
	var y: Vector3 = mira.x * cos(eje) + mira.y * sin(eje)
	var x: Vector3 = y.cross(mira.z).normalized()
	# un poco ladeada sobre su nervio, para que se le vea el relieve
	var b := Basis(x, y, mira.z) * Basis(Vector3.UP, 0.45 * (1.0 if i % 2 == 0 else -1.0))
	var largo: float = float(s[3]) * radio
	return [centro - y * largo * 0.5, b, largo]


func poner_vida(frac: float) -> void:
	frac_vida = clampf(frac, 0.0, 1.0)
	if estado != "activo":
		return
	var quedan: int = int(ceil(float(N_HOJAS) * frac_vida - 0.001))
	while _quedan > quedan:
		_quedan -= 1
		_soltar(_quedan, false)


func _soltar(i: int, quemada: bool) -> void:
	var h: Array = _hoja(i)
	var local: Vector3 = (h[0] as Vector3) + (h[1] as Basis).y * float(h[2]) * 0.5
	var p: Vector3 = global_transform * local if is_inside_tree() else local
	var fuera: Vector3 = (local - _esfera.position).normalized()
	_sueltas.emitir(p, fuera * randf_range(0.7, 1.4) + Vector3(0, 0.5, 0), randf_range(0.9, 1.3), float(h[2]) * 0.85, quemada)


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
		_soltar(i, fuego)
	_quedan = 0
	for i in 14:
		var a: float = randf() * TAU
		var y: float = randf_range(-0.8, 0.9)
		var n := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var p: Vector3 = (_esfera.global_position if is_inside_tree() else _esfera.position) + n * radio
		_sueltas.emitir(p, n * randf_range(0.6, 1.5), randf_range(0.6, 1.1), randf_range(0.09, 0.17), fuego)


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
		_mat.set_shader_parameter("color", Paleta.BRASA)
		_mat.set_shader_parameter("color_hondo", Paleta.FUEGO)
		_mat.set_shader_parameter("color_claro", Paleta.BRASA.lerp(Paleta.CREMA, 0.3))
		_mat.set_shader_parameter("color_brillo", Paleta.BRASA.lerp(Paleta.CREMA, 0.3))
		_mat_suelo.set_shader_parameter("color", Paleta.FUEGO)
	_mat_suelo.set_shader_parameter("alfa", 0.34 * nace * (1.0 - fin))
	_pintar_tallos(gk)
	var mm: MultiMesh = _hojas.multimesh
	for i in N_HOJAS:
		if i >= _quedan:
			Mallas.ocultar(mm, i)
			continue
		var h: Array = _hoja(i)
		# cada hoja brota cuando el zarcillo llega por allí (las de abajo antes)
		var brota: float = clampf((_t - 0.12 - 0.30 * (sin(deg_to_rad(float(SITIOS[i][0]))) * 0.5 + 0.5)) / 0.28, 0.0, 1.0)
		var largo: float = maxf(float(h[2]) * (brota + 0.14 * sin(brota * PI)), 0.001)
		mm.set_instance_transform(i, Transform3D((h[1] as Basis) * Basis.from_scale(Vector3.ONE * largo), h[0]))
		mm.set_instance_custom_data(i, Color(1.0, 0.0, 0.0, 0.0))


func _pintar_tallos(gk: float) -> void:
	var trepa: float = 1.0 - pow(1.0 - clampf(_t / T_TREPA, 0.0, 1.0), 1.8)
	var roto: float = clampf(_t_fin / 0.7, 0.0, 1.0) if estado == "roto" else 0.0
	var quema: float = clampf(_t_fin / 0.85, 0.0, 1.0) if estado == "quemado" else 0.0
	# a menos vida, los zarcillos se retiran un poco desde la punta
	var largo: float = trepa * (0.55 + 0.45 * frac_vida)
	for m in [_mat_tallos, _mat_base]:
		m.set_shader_parameter("crece", largo if estado == "activo" else float(m.get_shader_parameter("crece")))
		m.set_shader_parameter("marchito", 0.0)
		m.set_shader_parameter("erosion", roto)
		m.set_shader_parameter("quema", quema)
	var r: float = radio * _esfera.scale.x * (1.0 - 0.03 * gk)
	for i in 2:
		var z: MeshInstance3D = _tallos[i]
		z.transform = Transform3D(Basis.from_scale(Vector3.ONE * r), _esfera.position)
	var pie: MeshInstance3D = _tallos[2]
	pie.transform = Transform3D(Basis(Vector3.UP, -0.55) * Basis.from_scale(Vector3.ONE * radio * 0.88), Vector3(0, 0.02, 0))


func estado_vfx() -> Dictionary:
	return {"estado": estado, "hojas": _quedan, "sueltas": _sueltas.vivas() if _sueltas != null else 0, "alfa": float(_mat.get_shader_parameter("alfa")) if _mat != null else 0.0, "radio": radio}
