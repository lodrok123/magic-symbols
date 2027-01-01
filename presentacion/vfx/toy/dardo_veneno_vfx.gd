class_name DardoVeneno
extends Node3D

## DARDO DE VENENO (27/12/2026; lámina del druida, viñeta 4, «flecha recta»): una espina retorcida con púas y una gota en la punta, con dos jirones en hélice irregular que giran y la
## estela que se queda atrás. Se lee como una flecha recta, sin ser un icono. Mallas de `herramientas/blender/vfx_veneno/proyectiles.py`.
## Solo dibujo. El origen es el CENTRO del asta; la punta mira a -Z local.
## API:  var d := DardoVeneno.crear(en)   ·  d.global_position = p (cada fotograma)  ·  d.apuntar(dir)
##       d.impactar(pos)  salpicadura pequeña y destello, y se apaga   ·   d.apagar()  la estela termina sola y se libera
## Señal `terminada`; `estado()` para las pruebas.

signal terminada

const Veneno = preload("res://presentacion/vfx/toy/veneno_piezas.gd")

const LARGO: float = 1.0                ## m del asta (27/12/2026)
const GRUESO: float = 1.12              ## escala de la espina (entera, en las tres direcciones)
const COLA_S: float = 0.6               ## s que sigue vivo tras apagarse (la estela)
const PASO_ESTELA: float = 0.16

var viva: bool = true
var _t_fin: float = 0.0
var _cuerpo: Node3D = null
var _helices: MeshInstance3D = null     ## los jirones: giran en torno al asta
var _mat_helices: ShaderMaterial = null
var _t: float = 0.0
var _manchas: NaturalezaManchas = null
var _ultima: Vector3 = Vector3.INF


static func crear(en: Node) -> DardoVeneno:
	var d := DardoVeneno.new()
	d.name = "DardoVeneno"
	en.add_child(d)
	return d


func _ready() -> void:
	_cuerpo = Node3D.new()
	_cuerpo.name = "Cuerpo"
	add_child(_cuerpo)
	var espina: MeshInstance3D = Veneno.pieza("espina", Veneno.material("pintado", {"emision": 0.60}))
	espina.name = "Espina"
	espina.scale = Vector3.ONE * GRUESO
	_cuerpo.add_child(espina)
	_mat_helices = Veneno.material("pintado", {"emision": 0.10, "erosion": 0.30, "alfa": 0.42})
	_helices = Veneno.pieza("jirones_dardo", _mat_helices)
	_helices.name = "Jirones"
	_helices.scale = Vector3.ONE * GRUESO
	add_child(_helices)
	# un resplandor pequeño en la cabeza
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.42, 0.42)
	halo.mesh = q
	var mh := ShaderMaterial.new()
	mh.shader = load("res://presentacion/vfx/toy/naturaleza_blob.gdshader") as Shader
	mh.set_shader_parameter("nucleo", 0.0)
	mh.set_shader_parameter("blandura", 0.9)
	mh.set_shader_parameter("modulo", Color(Veneno.LUZ.r, Veneno.LUZ.g, Veneno.LUZ.b, 0.30))
	halo.material_override = mh
	halo.position.z = -LARGO * 0.48
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cuerpo.add_child(halo)
	_manchas = NaturalezaManchas.new()
	_manchas.name = "Estela"
	add_child(_manchas)
	_manchas.montar(60, 0.0, 0.8)


func apuntar(dir: Vector3) -> void:
	if dir.length_squared() < 0.0001:
		return
	var d: Vector3 = dir.normalized()
	var arriba: Vector3 = Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT
	var b := Basis.looking_at(d, arriba)
	if is_inside_tree():
		global_basis = b
	else:
		basis = b


func impactar(pos: Vector3) -> void:
	if not viva:
		return
	if get_parent() != null:
		ImpactoVeneno.crear(get_parent(), pos, 0.38, false, 1.2)
	_manchas.emitir(pos + Vector3(0, 0.08, 0), Vector3.ZERO, 0.22, 0.3, 0.9, Veneno.CLARO, Veneno.LUZ, 0.9)
	apagar()


func apagar() -> void:
	if not viva:
		return
	viva = false
	_t_fin = 0.0
	_cuerpo.visible = false
	_manchas.visible = true


func _process(delta: float) -> void:
	_t += delta
	_helices.rotation.z = _t * 14.0
	if viva:
		var cola: Vector3 = global_transform * Vector3(0, 0, LARGO * 0.5)
		if _ultima == Vector3.INF:
			_ultima = cola
		var d: Vector3 = cola - _ultima
		var n: int = mini(int(d.length() / PASO_ESTELA), 6)
		for i in n:
			var p: Vector3 = _ultima + d * (float(i + 1) / float(n))
			_manchas.emitir(p + Vector3(0, 0.035 * sin(p.x * 14.0 + p.z * 14.0), 0), Vector3(0, 0.14, 0), 0.26, 0.028, 0.005, Veneno.LUZ, Veneno.MEDIO, 0.6)
		if n > 0:
			_ultima = cola
	else:
		_t_fin += delta
		# los jirones se deshacen donde ha quedado
		_mat_helices.set_shader_parameter("erosion", clampf(0.2 + _t_fin / 0.2, 0.0, 1.5))
		_helices.visible = _t_fin < 0.22
		if _t_fin >= COLA_S:
			terminada.emit()
			queue_free()


func estado() -> Dictionary:
	return {"viva": viva, "manchas": _manchas.vivas() if _manchas != null else 0, "t_fin": _t_fin}
