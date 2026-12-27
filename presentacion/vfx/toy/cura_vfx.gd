class_name CuraVfx
extends Node3D

## CURA DEL CHAMÁN SOBRE UN ALIADO (27/12/2026; lámina del chamán, viñeta 4 izquierda): cruces «+» verdes de varios tamaños que suben, rayas de luz verticales alrededor del cuerpo,
## resplandor y anillo en el suelo y motas. El «+20» lo pone el juego (flotante). Solo dibujo.
## API: `CuraVfx.crear(en, objetivo, alto)`; sigue al objetivo; se libera a los DURA s. Señal `terminada`; `estado()`.

signal terminada

const SH: String = "res://presentacion/vfx/toy/cura_vfx.gdshader"
const DURA: float = 1.25                ## s (27/12/2026)
const N_CRUCES: int = 5                 ## (27/12/2026)
const N_RAYAS: int = 22
## [x, z, y inicial (× alto), tamaño (× alto), retraso s]
const CRUCES: Array = [[-0.60, 0.15, 0.30, 0.15, 0.08], [-0.36, -0.1, 0.92, 0.22, 0.0], [0.54, 0.1, 0.82, 0.18, 0.04], [0.34, 0.3, 0.30, 0.09, 0.22], [-0.08, -0.3, 1.20, 0.10, 0.18]]

var alto: float = 1.0
var objetivo: Node3D = null
var color: Color = EscudoNaturaleza3D.COLOR
var _t: float = 0.0
var _cruces: MultiMeshInstance3D = null
var _rayas: MultiMeshInstance3D = null
var _r: Array = []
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
	_cruces = _multi("Cruces", N_CRUCES, 0, 3)
	_rayas = _multi("Rayas", N_RAYAS, 1, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 271226
	for i in N_RAYAS:
		var a: float = float(i) * 2.399963
		_r.append({"a": a, "r": rng.randf_range(0.22, 0.52), "h": rng.randf_range(0.40, 1.15), "an": rng.randf_range(0.022, 0.075), "f": rng.randf()})
	_mat_suelo = ShaderMaterial.new()
	_mat_suelo.shader = load("res://presentacion/vfx/toy/charco_veneno.gdshader") as Shader
	_mat_suelo.set_shader_parameter("modo", 1)
	_mat_suelo.set_shader_parameter("color", color)
	_mat_suelo.set_shader_parameter("color_claro", Color(0.40, 1.0, 0.25))
	_mat_suelo.set_shader_parameter("dureza", 2.4)
	var q := QuadMesh.new()
	q.size = Vector2(alto * 1.9, alto * 1.9)
	q.orientation = PlaneMesh.FACE_Y
	var s := MeshInstance3D.new()
	s.name = "Resplandor"
	s.mesh = q
	s.material_override = _mat_suelo
	s.position.y = 0.04
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	_manchas = NaturalezaManchas.new()
	add_child(_manchas)
	_manchas.montar(40, 0.4, 0.4)
	_pintar()


func _multi(nombre: String, n: int, forma: int, prioridad: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = n
	var m := ShaderMaterial.new()
	m.shader = load(SH) as Shader
	m.set_shader_parameter("forma", forma)
	m.render_priority = prioridad
	var mi := MultiMeshInstance3D.new()
	mi.name = nombre
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3.0
	add_child(mi)
	for i in n:
		NaturalezaManchas.ocultar(mm, i)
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
	_acum += delta * 24.0
	while _acum >= 1.0 and _t < DURA - 0.4:
		_acum -= 1.0
		var a: float = randf() * TAU
		var r: float = alto * randf_range(0.2, 0.55)
		_manchas.emitir(global_position + Vector3(cos(a) * r, randf_range(0.0, 0.5) * alto, sin(a) * r), Vector3(0, randf_range(0.4, 1.0), 0), randf_range(0.35, 0.6), 0.05 * alto, 0.02,
			Color(0.75, 1.0, 0.70), color, 0.9)
	_pintar()


func _pintar() -> void:
	var fin: float = 1.0 - smoothstep(DURA - 0.4, DURA, _t)
	var mm: MultiMesh = _cruces.multimesh
	for i in N_CRUCES:
		var c: Array = CRUCES[i]
		var t: float = _t - float(c[4])
		if t <= 0.0:
			NaturalezaManchas.ocultar(mm, i)
			continue
		var pop: float = clampf(t / 0.15, 0.0, 1.0)
		var tam: float = float(c[3]) * alto * (pop + 0.25 * sin(pop * PI))
		var pos := Vector3(float(c[0]) * alto, (float(c[2]) + 0.38 * t) * alto, float(c[1]) * alto)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * tam), pos))
		var col: Color = Color(0.22, 0.92, 0.12)
		col.a = fin * (1.0 - smoothstep(0.75, 1.1, t))
		mm.set_instance_color(i, col.srgb_to_linear())
	var mr: MultiMesh = _rayas.multimesh
	for i in N_RAYAS:
		var r: Dictionary = _r[i]
		var f: float = fposmod(_t * 1.1 + float(r["f"]), 1.0)
		var a: float = r["a"]
		var h: float = float(r["h"]) * alto
		var pos := Vector3(cos(a) * float(r["r"]) * alto, h * 0.45 + f * 0.40 * alto, (sin(a) * 0.6 - 0.35) * float(r["r"]) * alto)
		mr.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(float(r["an"]) * alto, h, 1.0)), pos))
		var col: Color = Color(0.20, 0.90, 0.10)
		col.a = 0.58 * sin(PI * f) * fin * smoothstep(0.0, 0.15, _t)
		mr.set_instance_color(i, col.srgb_to_linear())
	_mat_suelo.set_shader_parameter("alfa", 0.62 * smoothstep(0.0, 0.15, _t) * fin)


func estado() -> Dictionary:
	return {"t": _t, "cruces": N_CRUCES, "rayas": N_RAYAS, "pos": global_position if is_inside_tree() else position}
