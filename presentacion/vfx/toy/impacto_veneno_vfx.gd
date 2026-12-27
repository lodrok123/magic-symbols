class_name ImpactoVeneno
extends Node3D

## IMPACTO DE VENENO (27/12/2026; lámina del druida, viñeta 3, y brote de la seta, viñeta 1): charco lima de borde irregular que se abre hasta `radio`, corona de lenguas de líquido,
## gotas que saltan y caen, burbujas y, si se pide, una bocanada densa de bultos (cúmulo) que nace y se aclara en ~1,3 s. Se suma a `NaturalezaProyectilToy.estallar`, no lo sustituye.
## Solo dibujo. API: `ImpactoVeneno.crear(en, pos, radio, con_nube = true, dura = DURA)`; señal `terminada`; `estado()` para las pruebas. Se libera solo.

signal terminada

const SH_CHARCO: String = "res://presentacion/vfx/toy/charco_veneno.gdshader"

const DURA: float = 2.2                 ## s que vive (27/12/2026)
const N_GOTAS: int = 22                 ## gotas que saltan (27/12/2026)
const N_LENGUAS: int = 9                ## lenguas de la corona (27/12/2026)
const N_BURBUJAS: int = 16              ## burbujas y gotas brillantes que flotan (27/12/2026)
const LIMA: Color = Color(0.66, 0.95, 0.14)          ## el lima del líquido de la lámina (motas de la seta, 27/12/2026)
const LIMA_CLARO: Color = Color(0.90, 1.0, 0.52)
const LIMA_HONDO: Color = Color(0.30, 0.56, 0.06)
const SH_CUMULO: String = "res://presentacion/vfx/toy/cumulo_gas.gdshader"
const SH_BURBUJA: String = "res://presentacion/vfx/toy/burbuja_veneno.gdshader"
const T_ABRE: float = 0.18
const T_CORONA: float = 0.7
## El cúmulo, en radios del impacto: [x, y sobre el suelo, radio]. 27/12/2026, cuarta vuelta: ocho masas grandes y redondas (0,25–0,33) con bocanadas pequeñas pegadas a su contorno, que son las
## únicas deshilachadas; dos masas bajas a los lados y por delante del charco. El orden es el de pintado: las pequeñas primero y las grandes, de abajo arriba, encima (así la sombra de cada una se recorta sobre la de debajo).
const CUMULO_DETRAS: Array = [[-0.98, 0.66, 0.23], [-0.71, 0.89, 0.28], [-0.55, 1.07, 0.26], [-0.25, 1.06, 0.31], [0.04, 1.21, 0.28], [0.22, 1.09, 0.30], [0.48, 1.04, 0.31], [0.73, 1.01, 0.24], [1.04, 0.71, 0.23]]
const CUMULO: Array = [[-1.15, 0.54, 0.12], [-1.19, 0.28, 0.13], [-0.68, 1.05, 0.12], [-0.92, 0.76, 0.11], [-0.04, 1.28, 0.13], [-0.28, 1.26, 0.12], [0.65, 1.10, 0.12], [0.36, 1.26, 0.11], [1.10, 0.54, 0.11], [1.01, 0.86, 0.13], [1.24, 0.16, 0.13], [1.26, 0.39, 0.13], [1.02, 0.29, 0.29], [-0.50, 0.30, 0.29], [0.50, 0.33, 0.29], [-0.90, 0.36, 0.34], [0.20, 0.52, 0.32], [-0.24, 0.58, 0.33], [0.79, 0.62, 0.36], [-0.60, 0.74, 0.36], [0.36, 0.92, 0.38], [-0.14, 1.00, 0.33]]
const CUMULO_DELANTE: Array = [[-1.20, 0.12, 0.12], [-0.62, 0.07, 0.13], [0.64, 0.09, 0.13], [1.22, 0.14, 0.11], [-0.92, 0.17, 0.24], [0.90, 0.19, 0.25], [-0.22, 0.00, 0.11], [0.24, 0.01, 0.12]]
const MEDIO: Vector2 = Vector2(1.45, 0.95)           ## media anchura y altura del cartel, en radios
const ALFA_BULTO: float = 0.86          ## pico del cúmulo: dura menos de medio segundo (27/12/2026)

var radio: float = 1.0
var dura: float = DURA
var con_nube: bool = true
var _t: float = 0.0
var _charco: MeshInstance3D = null
var _mat_charco: ShaderMaterial = null
var _gotas: MultiMeshInstance3D = null
var _g: Array = []
var _lenguas: MultiMeshInstance3D = null
var _l: Array = []
var _bur: MultiMeshInstance3D = null
var _nubes: Array = []                  ## ShaderMaterial de cada cartel del cúmulo: [detrás, medio, delante]
var _n_bultos: int = 0
var _alfa_bulto: float = 0.0
static var _malla_lengua: ArrayMesh = null
static var _copa: ArrayMesh = null


static func crear(en: Node, pos: Vector3, p_radio: float = 1.0, p_con_nube: bool = true, p_dura: float = DURA) -> ImpactoVeneno:
	var e := ImpactoVeneno.new()
	e.name = "ImpactoVeneno"
	e.radio = maxf(p_radio, 0.15)
	e.con_nube = p_con_nube
	e.dura = maxf(p_dura, 0.5)
	en.add_child(e)
	if e.is_inside_tree():
		e.global_position = pos
	else:
		e.position = pos
	return e


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var q := QuadMesh.new()
	q.size = Vector2(radio * 2.2, radio * 2.2)
	q.orientation = PlaneMesh.FACE_Y
	_mat_charco = ShaderMaterial.new()
	_mat_charco.shader = load(SH_CHARCO) as Shader
	_mat_charco.set_shader_parameter("color", LIMA_HONDO.darkened(0.28))
	_mat_charco.set_shader_parameter("color_borde", LIMA_HONDO.lerp(LIMA, 0.35))
	_mat_charco.set_shader_parameter("color_claro", LIMA_CLARO if con_nube else Color(0.70, 0.93, 0.16))
	if not con_nube:          # el brote: lima amarillento y viscoso, con el borde más oscuro
		_mat_charco.set_shader_parameter("color", Color(0.22, 0.37, 0.015))
		_mat_charco.set_shader_parameter("color_borde", Color(0.40, 0.60, 0.03))
	_mat_charco.set_shader_parameter("semilla", rng.randf() * 20.0)
	_charco = MeshInstance3D.new()
	_charco.name = "Charco"
	_charco.mesh = q
	_charco.material_override = _mat_charco
	_charco.position.y = 0.035
	_charco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_charco)
	# corona de lenguas
	var liquido: StandardMaterial3D = _mat_liquido()
	if not con_nube:
		liquido.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		liquido.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	_lenguas = _multi("Corona", malla_lengua() if con_nube else _malla_copa(), N_LENGUAS, liquido)
	for i in N_LENGUAS:
		var a: float = float(i) / float(N_LENGUAS) * TAU + 0.5 + rng.randf_range(-0.14, 0.14)
		_l.append({"a": a, "r": rng.randf_range(0.52, 0.66), "h": rng.randf_range(0.50, 0.85) if i % 2 == 0 else rng.randf_range(0.25, 0.45), "an": rng.randf_range(0.95, 1.35), "inc": rng.randf_range(0.30, 0.60), "ladea": 0.0})
		if not con_nube:          # el brote es una CORONA: lenguas en alto, poco tumbadas, cada una vencida a un lado
			_l[i]["h"] = rng.randf_range(0.55, 0.70) if i % 2 == 0 else rng.randf_range(0.36, 0.48)
			_l[i]["r"] = rng.randf_range(0.70, 0.82)
			_l[i]["inc"] = rng.randf_range(0.06, 0.20)
			_l[i]["an"] = rng.randf_range(0.90, 1.10)
			_l[i]["ladea"] = rng.randf_range(0.04, 0.16) * (1.0 if i % 2 == 0 else -1.0)
	# gotas
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 12
	esf.rings = 6
	var mat_burbuja := ShaderMaterial.new()
	mat_burbuja.shader = load(SH_BURBUJA) as Shader
	mat_burbuja.render_priority = 3
	var n_gotas: int = N_GOTAS if con_nube else N_GOTAS / 2
	_gotas = _multi("Gotas", esf, n_gotas, mat_burbuja)
	for i in n_gotas:
		var a: float = rng.randf() * TAU
		var fuera: float = rng.randf_range(0.8, 1.7) * sqrt(radio)
		_g.append({"v": Vector3(cos(a) * fuera, rng.randf_range(1.5, 3.3) * sqrt(radio), sin(a) * fuera), "p": Vector3(cos(a), 0.0, sin(a)) * radio * 0.36 + Vector3(0, 0.08, 0),
			"tam": rng.randf_range(0.035, 0.085) * clampf(radio, 0.6, 1.3), "toca": -1.0})
	_bur = _multi("Burbujas", esf, N_BURBUJAS, mat_burbuja)
	if con_nube:
		# [bultos, z (radios), opacidad relativa, color de luz, medio, sombra, orden de pintado]
		for capa in [[CUMULO_DETRAS, -0.60, 0.34, Color(0.36, 0.17, 0.40), Color(0.25, 0.11, 0.30), Color(0.14, 0.07, 0.19), 0],
				[CUMULO, -0.34, 0.95, Color(0.68, 0.82, 0.10), Color(0.31, 0.43, 0.03), Color(0.085, 0.13, 0.020), 1],
				[CUMULO_DELANTE, 0.64, 0.85, Color(0.68, 0.82, 0.10), Color(0.31, 0.43, 0.03), Color(0.10, 0.155, 0.020), 2]]:
			var m := ShaderMaterial.new()
			m.shader = load(SH_CUMULO) as Shader
			var lista := PackedVector3Array()
			for d in capa[0]:
				lista.append(Vector3(float(d[0]) * radio, (float(d[1]) - MEDIO.y * 0.82) * radio, float(d[2]) * radio))
			m.set_shader_parameter("bultos", lista)
			m.set_shader_parameter("n", lista.size())
			m.set_shader_parameter("medio", MEDIO * radio)
			m.set_shader_parameter("color_luz", capa[3])
			m.set_shader_parameter("color_medio", capa[4])
			m.set_shader_parameter("color_sombra", capa[5])
			m.set_shader_parameter("difuso", (0.20 if int(capa[6]) == 0 else 0.055) * radio)
			m.render_priority = int(capa[6])
			m.set_meta("parte", float(capa[2]))
			var carta := QuadMesh.new()
			carta.size = MEDIO * 2.0 * radio
			var mi := MeshInstance3D.new()
			mi.name = "Cumulo%d" % _nubes.size()
			mi.mesh = carta
			mi.material_override = m
			mi.position = Vector3(0, MEDIO.y * 0.82 * radio, float(capa[1]) * radio)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 3.0
			add_child(mi)
			_nubes.append(m)
			_n_bultos += lista.size()
	_avanzar(0.0)


func _multi(nombre: String, malla: Mesh, n: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malla
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.name = nombre
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	add_child(mi)
	for i in n:
		NaturalezaManchas.ocultar(mm, i)
	return mi


static func _mat_liquido() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## La lengua de líquido: 1 u de alto, ancha en la base, cuello fino y gota en la punta, curvada hacia +Z.
static func malla_lengua() -> ArrayMesh:
	if _malla_lengua != null:
		return _malla_lengua
	_malla_lengua = _tornear([Vector2(0.17, 0.0), Vector2(0.10, 0.14), Vector2(0.056, 0.30), Vector2(0.038, 0.46), Vector2(0.030, 0.60), Vector2(0.030, 0.72), Vector2(0.046, 0.80), Vector2(0.092, 0.87), Vector2(0.098, 0.92), Vector2(0.070, 0.975), Vector2(0.0, 1.0)], 0.85, 0.34)
	return _malla_lengua


## La lengua del brote: corta y de base ancha, que junto a las vecinas forma una copa alrededor de la seta.
static func _malla_copa() -> ArrayMesh:
	if _copa == null:
		_copa = _tornear([Vector2(0.27, 0.0), Vector2(0.17, 0.16), Vector2(0.105, 0.36), Vector2(0.072, 0.56), Vector2(0.062, 0.72), Vector2(0.075, 0.80), Vector2(0.125, 0.87), Vector2(0.122, 0.93), Vector2(0.080, 0.98), Vector2(0.0, 1.0)], 0.48, 0.16)
	return _copa


## Sólido de revolución de `perfil` (radio, altura 0..1) que se curva hacia +Z (`curva`) y cuya punta cae (`caida`).
static func _tornear(perfil: Array, curva: float, caida: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 12
	for k in perfil.size() - 1:
		for i in n:
			var vs: Array = []
			for c in [[k, i], [k, i + 1], [k + 1, i + 1], [k, i], [k + 1, i + 1], [k + 1, i]]:
				var p: Vector2 = perfil[c[0]]
				var a: float = float(c[1]) / float(n) * TAU
				# se curva hacia fuera y la punta, con su gota, vuelve a caer
				vs.append([Vector3(cos(a) * p.x, p.y - caida * p.y * p.y * p.y, sin(a) * p.x + p.y * p.y * curva), p.y])
			for v in vs:
				# sombra abajo y por un lado, brillo arriba: líquido y no cartulina
				var pt: Vector3 = v[0]
				var lado: float = clampf((pt.x * -0.7 + (pt.z - float(v[1]) * float(v[1]) * curva) * 0.7) / 0.1 * 0.5 + 0.5, 0.0, 1.0)
				var tono: float = clampf(0.30 + 0.45 * float(v[1]) + 0.45 * lado, 0.0, 1.0)
				var col: Color = Color(0.45, 0.45, 0.45).lerp(Color(1.0, 1.0, 1.0), tono) if curva > 0.6 else Color(0.20, 0.22, 0.20).lerp(Color(1.0, 1.0, 1.0), tono)
				if lado > 0.82:
					col = Color(1.6, 1.4, 2.2)
				st.set_color(col.srgb_to_linear() if col.r <= 1.0 else col)
				st.add_vertex(v[0])
	return st.commit()


func _process(delta: float) -> void:
	_t += delta
	if _t >= dura:
		terminada.emit()
		queue_free()
		return
	_avanzar(delta)


func _avanzar(delta: float) -> void:
	var k: float = 1.0 - pow(1.0 - clampf(_t / T_ABRE, 0.0, 1.0), 3.0)
	var fin: float = 1.0 - smoothstep(dura - 0.7, dura, _t)
	_mat_charco.set_shader_parameter("abre", maxf(k, 0.05))
	_mat_charco.set_shader_parameter("alfa", fin)
	_mat_charco.set_shader_parameter("tiempo", _t)
	var u: float = _t / T_CORONA
	var mml: MultiMesh = _lenguas.multimesh
	for i in _l.size():
		var l: Dictionary = _l[i]
		if u >= 1.0:
			NaturalezaManchas.ocultar(mml, i)
			continue
		var a: float = l["a"]
		var alto: float = float(l["h"]) * radio * sin(PI * clampf(u * 0.78 + 0.16, 0.0, 1.0))
		var an: float = float(l["an"]) * radio * (1.0 - 0.45 * u)
		var fuera := Vector3(cos(a), 0.0, sin(a))
		var bas := Basis(Vector3.UP, atan2(fuera.x, fuera.z)) * Basis(Vector3.RIGHT, float(l["inc"]) * (0.5 + u)) * Basis(Vector3.BACK, float(l["ladea"]))
		var pos: Vector3 = fuera * radio * float(l["r"]) * (0.55 + 0.6 * u) + Vector3(0, 0.02, 0)
		mml.set_instance_transform(i, Transform3D(bas * Basis.from_scale(Vector3(an * 0.8, maxf(alto, 0.01), an * 0.8)), pos))
		var cl: Color = LIMA_HONDO.lerp(LIMA, 0.55) if con_nube else Color(0.54, 0.74, 0.03, 0.74)
		mml.set_instance_color(i, cl.srgb_to_linear())
	var mmg: MultiMesh = _gotas.multimesh
	for i in _g.size():
		var g: Dictionary = _g[i]
		var v: Vector3 = g["v"]
		var p: Vector3 = g["p"]
		v.y -= 9.0 * delta
		p += v * delta
		if p.y <= 0.03:
			p.y = 0.03
			v = Vector3.ZERO
		g["v"] = v
		g["p"] = p
		if p.y <= 0.031 and float(g["toca"]) < 0.0:
			g["toca"] = _t
		var tam: float = float(g["tam"]) * (1.0 - smoothstep(0.7, 1.2, _t))
		if float(g["toca"]) >= 0.0:
			tam *= 1.0 - smoothstep(0.15, 0.55, _t - float(g["toca"]))
		if tam <= 0.001:
			NaturalezaManchas.ocultar(mmg, i)
			continue
		var estira: float = 1.0 + clampf(v.length() * 0.30, 0.0, 1.1)
		var dir: Vector3 = v.normalized() if v.length() > 0.05 else Vector3.UP
		var bas := Basis(Quaternion(Vector3.UP, dir))
		if p.y <= 0.031:
			mmg.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(tam * 1.5, tam * 0.5, tam * 1.5)), p))
		else:
			mmg.set_instance_transform(i, Transform3D(bas * Basis.from_scale(Vector3(tam, tam * estira, tam)), p))
		var cg: Color = LIMA if i % 4 == 0 else LIMA_HONDO.lerp(LIMA, 0.6)
		cg.a = 1.0
		mmg.set_instance_color(i, cg.srgb_to_linear())
	# burbujas que flotan alrededor del cúmulo
	var mb: MultiMesh = _bur.multimesh
	for i in N_BURBUJAS:
		var nace: float = 0.05 + fposmod(float(i) * 0.137, 0.35)
		var ub: float = (_t - nace) / (1.45 if con_nube else 0.7)
		if ub <= 0.0 or ub >= 1.0:
			NaturalezaManchas.ocultar(mb, i)
			continue
		var a: float = float(i) * 2.399963
		var lejos: float = radio * (0.55 + 0.95 * fposmod(float(i) * 0.618, 1.0)) * (0.55 + 0.45 * smoothstep(0.0, 0.25, ub))
		var sube: float = radio * (0.15 + (1.45 if con_nube else 0.6) * fposmod(float(i) * 0.41, 1.0)) * smoothstep(0.0, 0.3, ub) + 0.22 * ub * radio
		var grande: float = 0.155 if i % 5 == 0 else (0.085 if i % 2 == 0 else 0.052)
		var tam: float = grande * clampf(radio, 0.5, 1.3) * smoothstep(0.0, 0.1, ub) * (1.0 - smoothstep(0.85, 1.0, ub))
		mb.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(tam, 0.001)), Vector3(cos(a) * lejos, sube, sin(a) * lejos * 0.55)))
		var c: Color = LIMA_HONDO.lerp(LIMA, 0.55)
		c.a = fin
		mb.set_instance_color(i, c.srgb_to_linear())
	if not _nubes.is_empty():
		var sale: float = 1.0 - pow(1.0 - clampf(_t / 0.3, 0.0, 1.0), 2.0)
		_alfa_bulto = ALFA_BULTO * smoothstep(0.0, 0.1, _t) * (1.0 - 0.45 * smoothstep(0.45, 0.8, _t)) * (1.0 - smoothstep(0.8, 1.35, _t))
		for m in _nubes:
			var sm: ShaderMaterial = m
			sm.set_shader_parameter("alfa", _alfa_bulto * float(sm.get_meta("parte")))
			sm.set_shader_parameter("abre", 0.40 + 0.60 * sale + 0.10 * _t)
			sm.set_shader_parameter("sube", 0.12 * _t * _t * radio)
			sm.set_shader_parameter("tiempo", _t)


func estado() -> Dictionary:
	return {"t": _t, "radio": radio, "dura": dura, "gotas": _g.size(), "lenguas": _l.size(), "bultos": _n_bultos, "alfa_bulto": _alfa_bulto, "corona": _t < T_CORONA}
