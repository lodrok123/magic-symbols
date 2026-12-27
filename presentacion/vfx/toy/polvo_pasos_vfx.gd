class_name PolvoPasos
extends Node3D

## POLVO DE PASOS DE ENEMIGO (27/12/2026; láminas del druida 5-6 y del chamán 6): por zancada, tres bocanadas blandas y cada vez menores que salen del talón hacia atrás,
## crecen, suben un poco y se deshacen antes de un segundo. Son carteles con las hojas de humo renderizadas como volumen (las del veneno, solo leídas) y colores de tierra.
## API: `PolvoPasos.soltar(en, pos, dir)` una vez por zancada (`pos` = el pie en el mundo, `dir` = hacia dónde corre). Un solo nodo por `en`; se libera solo. Solo dibujo.

const Mallas := preload("res://presentacion/vfx/toy/natura_mallas.gd")
const Paleta := preload("res://presentacion/vfx/toy/natura_paleta.gd")
const HUMO: Shader = preload("res://presentacion/vfx/toy/veneno_humo_hoja.gdshader")
const HOJAS: Array = [preload("res://presentacion/vfx/toy/mallas/veneno/humo_hoja_a.png"), preload("res://presentacion/vfx/toy/mallas/veneno/humo_hoja_b.png"),
	preload("res://presentacion/vfx/toy/mallas/veneno/humo_hoja_c.png"), preload("res://presentacion/vfx/toy/mallas/veneno/humo_hoja_rastrera.png")]
const GRANO: Texture2D = preload("res://assets/vfx/lelu_noise/T_CloudNoise_Tiled.png")
const Veneno := preload("res://presentacion/vfx/toy/veneno_piezas.gd")      ## de ahí, el encuadre de las hojas
const N_BOCANADAS: int = 3             ## por zancada (27/12/2026)
const CAPACIDAD: int = 18              ## tope de bocanadas vivas a la vez
const VIDA: float = 0.6                ## s
const TAM: Vector2 = Vector2(0.95, 1.10)      ## × el tamaño de cada bocanada, al nacer y al morir
## [atrás (u), de lado (u), alto (u), tamaño (escala del cartel; la masa mide ≈ 1,6 veces), retraso s, opacidad]: la primera, junto al talón, mayor y más densa
const RACIMO: Array = [[0.13, 0.00, 0.000, 0.155, 0.00, 0.70], [0.35, 0.04, 0.040, 0.100, 0.03, 0.50], [0.52, -0.03, 0.085, 0.068, 0.06, 0.38]]
const ESPERA_FIN: float = 1.0          ## s sin zancadas antes de liberarse
var zancadas: int = 0
var _quieto: float = 0.0
var _mm: MultiMesh = null              ## los carteles (se rellenan de detrás adelante)
var _s: Array = []
var _cursor: int = 0


static func color_polvo() -> Color:
	return Paleta.POLVO


static func soltar(en: Node, pos: Vector3, dir: Vector3) -> PolvoPasos:
	var p: PolvoPasos = en.get_node_or_null("PolvoPasos") as PolvoPasos
	if p == null or p.is_queued_for_deletion():
		p = PolvoPasos.new()
		p.name = "PolvoPasos"
		en.add_child(p)
	p._zancada(pos, dir)
	return p


func _ready() -> void:
	_montar()


func _montar() -> void:
	if _mm != null:
		return
	var m := ShaderMaterial.new()
	m.shader = HUMO
	var colores: Dictionary = {"luz": Paleta.POLVO_LUZ, "medio": Paleta.POLVO, "sombra": Paleta.POLVO_SOMBRA, "hondo": Paleta.POLVO_SOMBRA, "claro": Paleta.POLVO_CLARO}
	for k in colores:
		m.set_shader_parameter(k, colores[k])
	for i in 4:
		m.set_shader_parameter(["hoja_a", "hoja_b", "hoja_c", "hoja_r"][i], HOJAS[i])
	m.set_shader_parameter("grano", GRANO)
	m.set_shader_parameter("polvo", 1.0)        # tierra: relieve suave y sombra parda, no los pliegues del veneno
	m.set_shader_parameter("suave", 0.05)        # son pequeñas: con el fundido del veneno (0,16) el suelo se las comía
	var cartel := QuadMesh.new()
	cartel.size = Vector2(Veneno.ORTO_HOJA, Veneno.ORTO_HOJA)
	cartel.center_offset = Vector3(0.0, Veneno.SUBE_HOJA, 0.0)      # el punto de apoyo de la masa, en el origen
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = cartel
	_mm.instance_count = CAPACIDAD
	var mi := MultiMeshInstance3D.new()
	mi.name = "Polvo"
	mi.multimesh = _mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2.0
	mi.top_level = true
	add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	for i in CAPACIDAD:
		_s.append({"vivo": false})
		Mallas.ocultar(_mm, i)

func _zancada(pos: Vector3, dir: Vector3) -> void:
	_montar()
	zancadas += 1
	_quieto = 0.0
	var atras := Vector3(-dir.x, 0.0, -dir.z)
	atras = atras.normalized() if atras.length() > 0.01 else Vector3(0, 0, -1)
	var lado := Vector3(-atras.z, 0, atras.x)
	for i in N_BOCANADAS:
		var r: Array = RACIMO[i % RACIMO.size()]
		var p: Vector3 = pos + atras * float(r[0]) + lado * (float(r[1]) + randf_range(-0.015, 0.015)) + Vector3(0, float(r[2]), 0)
		var v: Vector3 = atras * randf_range(0.10, 0.22) + Vector3(0, randf_range(0.07, 0.11) + 0.05 * float(i), 0)
		for k in CAPACIDAD:
			var j: int = (_cursor + k) % CAPACIDAD
			if bool((_s[j] as Dictionary)["vivo"]):
				continue
			_cursor = (j + 1) % CAPACIDAD
			_s[j] = {"vivo": true, "pos": p, "vel": v, "edad": -float(r[4]), "vida": VIDA * randf_range(0.9, 1.1), "esc": float(r[3]), "alfa": float(r[5]),
				"var": (i + zancadas) % 3, "semilla": randf()}
			break
	_pintar()


## Las que ya han salido, de detrás adelante; el resto de instancias, escondidas.
func _pintar() -> void:
	var lista: Array = []
	for d in _s:
		if bool(d["vivo"]) and float(d["edad"]) >= 0.0:
			lista.append(d)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector3).z < (b["pos"] as Vector3).z)
	for i in CAPACIDAD:
		if i >= lista.size():
			Mallas.ocultar(_mm, i)
			_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
			continue
		var d: Dictionary = lista[i]
		var u: float = float(d["edad"]) / float(d["vida"])
		var tam: float = float(d["esc"]) * lerpf(TAM.x, TAM.y, 1.0 - (1.0 - u) * (1.0 - u))      # solo crece: al morir se deshace
		var alfa: float = float(d["alfa"]) * smoothstep(0.0, 0.10, u + 0.04) * (1.0 - smoothstep(0.22, 1.0, u))
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * tam), d["pos"]))
		# custom del shader: opacidad, fotograma 5..15 (los primeros de la hoja son mucho menores: la recién salida parecía la pequeña), tinte (0), variante + semilla
		_mm.set_instance_custom_data(i, Color(alfa, 5.0 + 10.0 * pow(u, 1.4), 0.0, float(d["var"]) + clampf(float(d["semilla"]), 0.0, 0.99)))

func _vivas() -> int:
	var k: int = 0
	for d in _s:
		if bool(d["vivo"]):
			k += 1
	return k


func _process(delta: float) -> void:
	_quieto += delta
	for i in _s.size():
		var d: Dictionary = _s[i]
		if not bool(d["vivo"]):
			continue
		d["edad"] = float(d["edad"]) + delta
		if float(d["edad"]) >= float(d["vida"]):
			d["vivo"] = false
			continue
		if float(d["edad"]) > 0.0:
			d["pos"] = (d["pos"] as Vector3) + (d["vel"] as Vector3) * delta
	_pintar()
	if _quieto >= ESPERA_FIN and _vivas() == 0:
		queue_free()


func estado() -> Dictionary:
	return {"zancadas": zancadas, "vivas": _vivas()}
