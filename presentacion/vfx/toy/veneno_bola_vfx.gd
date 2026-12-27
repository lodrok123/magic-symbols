extends Node3D

## LA BOLA DEL DRUIDA (27/12/2026, lámina del druida, viñeta 2): una esfera de gas luminosa y translúcida, con remolino dentro y tres llamas cortas hacia atrás. Sustituye a la bola de naturaleza del chamán
## solo en la del druida (`BolaVeneno3D.vestir_druida`). Solo dibujo: mira hacia donde vuela (lo calcula ella de su posición) y deja un reguero oliva y ciruela.

const Veneno = preload("res://presentacion/vfx/toy/veneno_piezas.gd")
const RADIO: float = 0.17               ## u de la bola

var _vaina: MeshInstance3D = null
var _jirones: MeshInstance3D = null
var _orienta: Node3D = null
var _manchas: NaturalezaManchas = null
var _previa: Vector3 = Vector3.INF
var _t: float = 0.0
var _acum: float = 0.0


func _ready() -> void:
	_orienta = Node3D.new()
	add_child(_orienta)
	_vaina = Veneno.pieza("bola_gas", Veneno.material("bola"))
	_vaina.scale = Vector3.ONE * RADIO
	_orienta.add_child(_vaina)
	_jirones = Veneno.pieza("llamas_bola", Veneno.material("bola", {"parte": 1}))
	_jirones.scale = Vector3.ONE * RADIO
	_orienta.add_child(_jirones)
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.74, 0.74)
	halo.mesh = q
	var mh := ShaderMaterial.new()
	mh.shader = load("res://presentacion/vfx/toy/naturaleza_blob.gdshader") as Shader
	mh.set_shader_parameter("nucleo", 0.0)
	mh.set_shader_parameter("blandura", 0.95)
	mh.set_shader_parameter("modulo", Color(Veneno.LUZ.r, Veneno.LUZ.g, Veneno.LUZ.b, 0.26))
	halo.material_override = mh
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orienta.add_child(halo)
	_manchas = NaturalezaManchas.new()
	_manchas.name = "Reguero"
	add_child(_manchas)
	_manchas.montar(40, 0.0, 0.7)


func _process(delta: float) -> void:
	_t += delta
	var p: Vector3 = global_position
	if _previa == Vector3.INF:
		_previa = p
		return
	var d: Vector3 = p - _previa
	if d.length() > 0.001:
		var dir: Vector3 = d.normalized()
		var arriba: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
		_orienta.global_basis = Basis.looking_at(dir, arriba)
		_acum += d.length()
		var n: int = 0
		while _acum >= 0.09 and n < 4:
			_acum -= 0.09
			n += 1
			var alr := Vector3(sin(_t * 31.0 + n), cos(_t * 23.0 + n * 2), sin(_t * 17.0)) * 0.04
			_manchas.emitir(p - dir * (_acum + RADIO * 2.6) + alr * 0.4, Vector3(0, 0.05, 0), 0.34, 0.046, 0.006, Veneno.LUZ, Veneno.MEDIO, 0.8)
	_previa = p
	_vaina.rotation.z = _t * 1.6
	_jirones.rotation.z = 0.35 * sin(_t * 4.0)


## Al caer o pararse en el aire: se quita la vaina (el reguero termina solo).
func apagar() -> void:
	if _orienta != null:
		_orienta.visible = false
