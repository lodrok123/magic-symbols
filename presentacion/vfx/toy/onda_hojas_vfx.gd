class_name OndaHojas
extends Node3D

## ESTELA GIRATORIA DEL SELLO (27/12/2026; lámina del chamán, viñeta 3, «clava el bastón»): tres anillos de arcos largos translúcidos, con cabeza brillante y cola que se apaga, que giran
## despacio alrededor del sello, y unas pocas hojas pequeñas tumbadas que siguen el giro. Sin disco en el suelo. Solo dibujo.
## API: `OndaHojas.crear(en, centro, radio, duracion = DURA)`; se libera solo. Señal `terminada`; `estado()`.
## `RunaSuelo3D.activar()` la cuelga de la runa (interruptor `RunaSuelo3D.HOJAS_AL_ACTIVAR`) con radio = 1,25 × el del sello: los anillos quedan a 1,3 · 1,7 · 2,1 veces el sello.

signal terminada

const DURA: float = 1.18                ## s (27/12/2026): la runa activa vive ~1,25 s
const T_EXPANDE: float = 0.45           ## s en los que los anillos se abren
const N_GRANDES: int = 7                ## hojas (27/12/2026: pocas y pequeñas)
const N_PEQUENAS: int = 0
## [radio (× radio), grosor u, opacidad, giro rad/s, fase, largo del arco rad]
const ANILLOS: Array = [[1.04, 0.034, 0.80, 1.5, 0.3, 3.0], [1.36, 0.028, 0.62, 1.1, 2.2, 2.9], [1.68, 0.022, 0.48, 0.8, 4.3, 2.7]]

var radio: float = 1.6
var dura: float = DURA
var centro: Vector3 = Vector3.ZERO
var _t: float = 0.0
var _hojas: MultiMeshInstance3D = null
var _manchas: NaturalezaManchas = null
var _orb: Array = []                    ## {a, r, y, tam, w}
var _anillos: MeshInstance3D = null
var _acum: float = 0.0


static func crear(en: Node, p_centro: Vector3, p_radio: float = 1.6, p_dura: float = DURA) -> OndaHojas:
	var o := OndaHojas.new()
	o.name = "OndaHojas"
	o.centro = p_centro
	o.radio = maxf(p_radio, 0.4)
	o.dura = maxf(p_dura, 0.5)
	en.add_child(o)
	return o


func _ready() -> void:
	global_position = centro
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = N_GRANDES + N_PEQUENAS
	var mh := ShaderMaterial.new()
	mh.shader = load("res://presentacion/vfx/toy/hoja_burbuja.gdshader") as Shader
	mh.render_priority = 3
	_hojas = MultiMeshInstance3D.new()
	_hojas.name = "Hojas"
	_hojas.multimesh = mm
	_hojas.material_override = mh
	_hojas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hojas.extra_cull_margin = 4.0
	add_child(_hojas)
	_manchas = NaturalezaManchas.new()
	add_child(_manchas)
	_manchas.montar(32, 0.4, 0.4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 27122026
	for i in N_GRANDES + N_PEQUENAS:
		var anillo: Array = ANILLOS[i % ANILLOS.size()]
		_orb.append({"a": float(i) * TAU / float(N_GRANDES + N_PEQUENAS) + rng.randf_range(-0.3, 0.3), "r": float(anillo[0]) * rng.randf_range(0.90, 1.08), "w": float(anillo[3]),
			"y": rng.randf_range(0.05, 0.28), "tam": rng.randf_range(0.19, 0.27)})
	_anillos = MeshInstance3D.new()
	_anillos.name = "Anillos"
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	_anillos.material_override = m
	_anillos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anillos.position.y = 0.07
	add_child(_anillos)
	_pintar()


func _expansion() -> float:
	return 1.0 - pow(1.0 - clampf(_t / T_EXPANDE, 0.0, 1.0), 2.0)


func _process(delta: float) -> void:
	_t += delta
	if _t >= dura:
		terminada.emit()
		queue_free()
		return
	_acum += delta * 10.0
	while _acum >= 1.0 and _t < dura - 0.4:
		_acum -= 1.0
		var a: float = randf() * TAU
		var r: float = radio * _expansion() * randf_range(0.8, 1.7)
		_manchas.emitir(centro + Vector3(cos(a) * r, randf_range(0.05, 0.25), sin(a) * r), Vector3(0, randf_range(0.1, 0.35), 0), randf_range(0.25, 0.4), 0.035, 0.015,
			Color(0.75, 1.0, 0.55), RunaSuelo3D.VERDE, 0.9)
	_pintar()


func _pintar() -> void:
	var e: float = _expansion()
	var fin: float = 1.0 - smoothstep(dura - 0.45, dura, _t)
	var mm: MultiMesh = _hojas.multimesh
	for i in _orb.size():
		var d: Dictionary = _orb[i]
		var a: float = float(d["a"]) + float(d["w"]) * _t
		var r: float = radio * float(d["r"]) * lerpf(0.55, 1.0, e)
		var pos := Vector3(cos(a) * r, float(d["y"]), sin(a) * r)
		var eje := Vector3(-sin(a), 0.12, cos(a)).normalized()          # la punta, hacia donde gira
		var lado: Vector3 = Vector3.UP.cross(eje).normalized()
		var tam: float = float(d["tam"]) * e
		mm.set_instance_transform(i, Transform3D(Basis(lado * tam * 0.6, eje * tam, lado.cross(eje).normalized() * tam), pos))
		var col: Color = Color(0.30, 0.82, 0.10).lerp(Color(0.48, 0.90, 0.14), float(i % 2))
		col.a = fin
		mm.set_instance_color(i, col.srgb_to_linear())
	_dibujar_anillos(e, fin)


func _dibujar_anillos(e: float, fin: float) -> void:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 48
	var verde: Color = RunaSuelo3D.VERDE
	for k in ANILLOS:
		var r: float = radio * float(k[0]) * lerpf(0.55, 1.0, e)
		var g: float = float(k[1])
		for arco in 2:                                   # dos arcos largos enfrentados por anillo
			var cabeza: float = float(k[4]) + PI * float(arco) + float(k[3]) * _t
			var h: Array = []
			for i in n + 1:
				var u: float = float(i) / float(n)       # 0 = punta de la cola · 1 = cabeza
				var a: float = cabeza - (1.0 - u) * float(k[5])
				var d := Vector3(cos(a), 0, sin(a))
				var fuerza: float = pow(u, 1.6) * (1.0 - smoothstep(0.97, 1.0, u) * 0.7)
				var w: float = g * (0.15 + 0.85 * u) * (1.0 - smoothstep(0.96, 1.0, u) * 0.6)
				var al: float = float(k[2]) * fin * fuerza
				var claro: Color = verde.lerp(Color(0.92, 1.0, 0.80), smoothstep(0.75, 0.98, u) * 0.8)
				h.append([[d * (r - w * 3.6), Color(verde.r, verde.g, verde.b, 0.0)], [d * (r - w * 0.5), Color(verde.r, verde.g, verde.b, al * 0.42)], [d * r, Color(claro.r, claro.g, claro.b, al)],
					[d * (r + w * 0.5), Color(verde.r, verde.g, verde.b, al * 0.42)], [d * (r + w * 3.6), Color(verde.r, verde.g, verde.b, 0.0)]])
			for i in n:
				for j in 4:
					for v in [h[i][j], h[i][j + 1], h[i + 1][j + 1], h[i][j], h[i + 1][j + 1], h[i + 1][j]]:
						im.surface_set_color(v[1])
						im.surface_add_vertex(v[0])
	im.surface_end()
	_anillos.mesh = im


func estado() -> Dictionary:
	return {"t": _t, "radio": radio, "dura": dura, "hojas": _orb.size(), "expansion": _expansion()}
