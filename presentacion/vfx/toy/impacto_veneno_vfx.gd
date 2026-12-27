class_name ImpactoVeneno
extends Node3D

## IMPACTO DE VENENO (27/12/2026; lámina del druida, viñeta 3, y brote de la seta, viñeta 1): charco de borde en relieve que se abre hasta `radio`, corona de líquido modelada (cuatro fases
## que se relevan), gotas estiradas que saltan y caen, burbujas y, si se pide, un cúmulo de masas de humo modeladas (bajas a los lados, altas detrás) que se deshace por erosión en ~1,3 s.
## Se suma a `NaturalezaProyectilToy.estallar`, no lo sustituye. Las mallas, de `herramientas/blender/vfx_veneno/`.
## Solo dibujo. API: `ImpactoVeneno.crear(en, pos, radio, con_nube = true, dura = DURA)`; señal `terminada`; `estado()` para las pruebas. Se libera solo.

signal terminada

const Veneno = preload("res://presentacion/vfx/toy/veneno_piezas.gd")

const DURA: float = 2.2                 ## s que vive (27/12/2026)
const N_GOTAS: int = 11                 ## gotas que saltan (27/12/2026)
const N_LENGUAS: int = 5                ## lenguas de la corona modelada (27/12/2026)
const N_BURBUJAS: int = 9               ## burbujas que flotan (27/12/2026)
const LIMA: Color = Color(0.71, 0.91, 0.12)          ## = Veneno.LUZ
const LIMA_CLARO: Color = Color(0.89, 0.98, 0.42)    ## = Veneno.CLARO
const LIMA_HONDO: Color = Color(0.37, 0.51, 0.07)    ## = Veneno.MEDIO
const SH_BURBUJA: String = "res://presentacion/vfx/toy/burbuja_veneno.gdshader"
const T_ABRE: float = 0.18
const T_CORONA: float = 0.7
const T_FASES: Array = [0.0, 0.11, 0.33, 0.52]      ## fracción de T_CORONA en que entra cada fase (a los 0,25 s ya está cayendo)
## El cúmulo como en la viñeta 3, en radios del impacto: [x, altura de apoyo, z, tamaño, tinte ciruela, variante, opacidad, retraso, espejo].
## UNA masa que rodea por detrás (tres bocanadas grandes que se solapan, la de la derecha más alta), dos bocanadas menores que abrazan el charco por los lados
## y dos jirones ciruela fuera y detrás. Delante de quien está dentro, nada. Pocos carteles: el sobredibujado cuenta.
const CUMULO: Array = [
	[-1.80, 0.45, -1.20, 0.66, 1.0, 1, 0.42, 0.08, 0], [1.85, 0.70, -1.20, 0.64, 1.0, 0, 0.40, 0.10, 1],
	[0.02, 0.00, -0.84, 0.72, 0.0, 1, 0.84, 0.04, 0], [-0.90, 0.00, -0.68, 0.90, 0.0, 0, 0.92, 0.0, 0], [0.96, 0.05, -0.64, 1.06, 0.0, 2, 0.92, 0.02, 0],
	[-0.94, 0.00, -0.06, 0.80, 0.0, 1, 0.82, 0.05, 1], [1.20, 0.00, -0.14, 0.80, 0.0, 0, 0.82, 0.06, 1]]
const ALFA_BULTO: float = 0.86          ## pico del cúmulo: dura menos de medio segundo (27/12/2026)

var radio: float = 1.0
var dura: float = DURA
var con_nube: bool = true
var _t: float = 0.0
var _charco: MeshInstance3D = null
var _mat_charco: ShaderMaterial = null
var _corona: MeshInstance3D = null
var _mat_corona: ShaderMaterial = null
var _fase: int = 0
var _gotas: MultiMeshInstance3D = null
var _g: Array = []
var _bur: MultiMeshInstance3D = null
var _humo: MultiMeshInstance3D = null   ## los carteles del cúmulo
var _masas: Array = []
var _n_bultos: int = 0
var _alfa_bulto: float = 0.0
var _giro: float = 0.0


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
	_giro = rng.randf() * TAU
	_mat_charco = Veneno.material("liquido", {"es_charco": 1.0, "viscoso": 0.0 if con_nube else 1.0})
	_mat_charco.render_priority = -1
	_charco = Veneno.pieza("charco", _mat_charco)
	_charco.name = "Charco"
	_charco.position.y = 0.02
	_charco.rotation.y = _giro
	add_child(_charco)
	_mat_corona = Veneno.material("liquido", {"viscoso": 0.0 if con_nube else 0.6})
	_corona = Veneno.pieza("corona_1", _mat_corona)
	_corona.name = "Corona"
	_corona.rotation.y = rng.randf_range(-0.5, 0.5)
	add_child(_corona)
	# gotas
	var n_gotas: int = N_GOTAS if con_nube else N_GOTAS / 2
	_gotas = Veneno.multi("Gotas", Veneno.malla("gota_b"), n_gotas, Veneno.material("liquido"))
	add_child(_gotas)
	for i in n_gotas:
		var a: float = rng.randf() * TAU
		var fuera: float = rng.randf_range(0.8, 1.7) * sqrt(radio)
		_g.append({"v": Vector3(cos(a) * fuera, rng.randf_range(1.5, 3.3) * sqrt(radio), sin(a) * fuera), "p": Vector3(cos(a), 0.0, sin(a)) * radio * 0.36 + Vector3(0, 0.08, 0),
			"tam": rng.randf_range(0.06, 0.12) * clampf(radio, 0.6, 1.3), "toca": -1.0})
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 14
	esf.rings = 7
	var mat_burbuja := ShaderMaterial.new()
	mat_burbuja.shader = load(SH_BURBUJA) as Shader
	mat_burbuja.set_shader_parameter("canto", Veneno.LUZ)
	mat_burbuja.set_shader_parameter("punto_col", Veneno.CLARO)
	mat_burbuja.render_priority = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = esf
	mm.instance_count = N_BURBUJAS
	_bur = MultiMeshInstance3D.new()
	_bur.name = "Burbujas"
	_bur.multimesh = mm
	_bur.material_override = mat_burbuja
	_bur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bur.extra_cull_margin = 4.0
	add_child(_bur)
	for i in N_BURBUJAS:
		NaturalezaManchas.ocultar(mm, i)
	if con_nube:
		_montar_cumulo(rng)
	_un_solo_charco.call_deferred()
	_avanzar(0.0)


## Sin segundo disco en el suelo: cuando el impacto grande y el brote de la seta caen en el mismo sitio, solo se ve el charco grande.
func _un_solo_charco() -> void:
	if not is_inside_tree():
		return
	add_to_group("charco_veneno")
	for o in get_tree().get_nodes_in_group("charco_veneno"):
		var otro: ImpactoVeneno = o as ImpactoVeneno
		if otro == null or otro == self or otro.con_nube == con_nube:
			continue
		var grande: ImpactoVeneno = self if con_nube else otro
		var chico: ImpactoVeneno = otro if con_nube else self
		if grande.global_position.distance_to(chico.global_position) < grande.radio and chico._charco != null:
			chico._charco.visible = false


func _montar_cumulo(rng: RandomNumberGenerator) -> void:
	_humo = Veneno.humo("Cumulo", CUMULO.size())
	_humo.material_override.render_priority = 1
	for u in [["velo", 0.30], ["espejo", 1.0]]:
		(_humo.material_override as ShaderMaterial).set_shader_parameter(u[0], u[1])
	add_child(_humo)
	for d in CUMULO:
		_masas.append({"d": d, "fase": rng.randf() * 0.49 + 0.5 * float(d[8])})
		_n_bultos += 1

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
	_charco.scale = Vector3.ONE * radio * (0.92 if con_nube else 1.20) * maxf(k, 0.08)
	_mat_charco.set_shader_parameter("alfa", smoothstep(0.0, 1.0, fin))
	_charco.scale *= 0.80 + 0.20 * fin      # se recoge y se apaga entero: sin recortes sueltos
	var u: float = _t / T_CORONA
	_corona.visible = u < 1.0
	if u < 1.0:
		var fase: int = 0
		for i in T_FASES.size():
			if u >= float(T_FASES[i]):
				fase = i
		if fase != _fase:
			_fase = fase
			_corona.mesh = Veneno.malla("corona_%d" % (fase + 1))
		_corona.scale = Vector3.ONE * radio * (0.66 + 0.22 * sqrt(u))
		_mat_corona.set_shader_parameter("seco", smoothstep(0.70, 1.0, u) * 0.5)
		_mat_corona.set_shader_parameter("alfa", (1.0 - smoothstep(0.62, 1.0, u)) * 0.95)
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
			Veneno.esconder(mmg, i)
			continue
		var bas := Basis.IDENTITY
		if v.length() > 0.05:
			bas = Basis(Quaternion(Vector3.UP, v.normalized()))
		mmg.set_instance_transform(i, Transform3D(bas * Basis.from_scale(Vector3.ONE * tam * (1.0 if v.length() > 0.05 else 0.7)), p))
	# burbujas que flotan alrededor del cúmulo
	var mb: MultiMesh = _bur.multimesh
	for i in N_BURBUJAS:
		var nace: float = 0.05 + fposmod(float(i) * 0.137, 0.35)
		var ub: float = (_t - nace) / (1.45 if con_nube else 0.7)
		if ub <= 0.0 or ub >= 1.0:
			NaturalezaManchas.ocultar(mb, i)
			continue
		var a: float = float(i) * 2.399963
		var lejos: float = radio * (0.55 + 0.85 * fposmod(float(i) * 0.618, 1.0)) * (0.55 + 0.45 * smoothstep(0.0, 0.25, ub))
		var sube: float = radio * (0.15 + (1.35 if con_nube else 0.6) * fposmod(float(i) * 0.41, 1.0)) * smoothstep(0.0, 0.3, ub) + 0.22 * ub * radio
		var grande: float = 0.13 if i % 5 == 0 else (0.075 if i % 2 == 0 else 0.048)
		var tam: float = grande * clampf(radio, 0.5, 1.3) * smoothstep(0.0, 0.1, ub) * (1.0 - smoothstep(0.85, 1.0, ub))
		mb.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(tam, 0.001)), Vector3(cos(a) * lejos, sube, sin(a) * lejos * 0.55)))
		var c: Color = Veneno.MEDIO.lerp(Veneno.LUZ, 0.55)
		c.a = fin
		mb.set_instance_color(i, c.srgb_to_linear())
	if not _masas.is_empty():
		var sale: float = 1.0 - pow(1.0 - clampf(_t / 0.3, 0.0, 1.0), 2.0)
		_alfa_bulto = ALFA_BULTO * smoothstep(0.0, 0.1, _t) * (1.0 - 0.45 * smoothstep(0.45, 0.8, _t)) * (1.0 - smoothstep(0.8, 1.35, _t))
		var lista: Array = []
		for m in _masas:
			var d: Array = m["d"]
			var abre: float = 0.55 + 0.45 * sale + 0.08 * _t
			var u_h: float = clampf((_t - float(d[7])) / 1.35, 0.0, 1.0)
			lista.append({"p": Vector3(float(d[0]) * abre, float(d[1]) * (0.6 + 0.4 * sale) + 0.10 * _t * _t, float(d[2]) * abre) * radio,
				"tam": float(d[3]) * radio * (0.62 + 0.38 * sale + 0.10 * _t), "f": 2.0 + 13.0 * pow(u_h, 1.7),
				# el cúmulo se despeja en los mismos tiempos de siempre: la opacidad la manda `alfa_bulto`
				"alfa": float(d[6]) * minf(_alfa_bulto / ALFA_BULTO * 1.6, 1.0) if _alfa_bulto > 0.005 else 0.0,
				"tinte": float(d[4]), "var": int(d[5]), "semilla": float(m["fase"])})
		Veneno.pinta_humo(_humo, lista)

func estado() -> Dictionary:
	return {"t": _t, "radio": radio, "dura": dura, "gotas": _g.size(), "lenguas": N_LENGUAS, "bultos": _n_bultos, "alfa_bulto": _alfa_bulto, "corona": _t < T_CORONA}
