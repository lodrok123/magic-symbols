extends Node3D

## LA HOJA DE GUARDIA del chamán goblin (31/12/2026; `Chaman3D`): un brote de luz que se junta en la punta del bastón durante el gesto y viaja en arco hasta el compañero. Solo dibujo,
## hecho con las piezas del escudo de naturaleza (hojas, manchas y paleta `natura_paleta`): crema, oro y esmeralda, para que no se confunda con el veneno lima del druida.
## API: `crear(en, pos, t_carga)` · `seguir(pos)` mientras carga · `volar(objetivo, dur)` (emite `llego`) · `apagar()`.

signal llego(objetivo: Combate3D)

const Mallas := preload("res://presentacion/vfx/toy/natura_mallas.gd")
const Paleta := preload("res://presentacion/vfx/toy/natura_paleta.gd")
const Sueltas := preload("res://presentacion/vfx/toy/natura_sueltas.gd")
const COLOR_BASTON: Color = Color(0.16, 0.78, 0.26)      ## `Paleta.RESPLANDOR`
const ENERGIA_BASTON: float = 2.4
const N_HOJAS: int = 5
const TAM_HOJA: float = 0.24            ## u
const RADIO_HOJAS: float = 0.17         ## u: cuánto giran alrededor del brote
const TAM_HALO: float = 0.95            ## u
const TAM_NUCLEO: float = 0.34          ## u
const ARCO: float = 0.45                ## u que sube a mitad de camino
const PASO_RASTRO: float = 0.09         ## u entre dos manchas de la estela: seguidas, sin cuentas sueltas
const T_APAGA: float = 0.8              ## s que aguantan la estela y las hojas sueltas al llegar
const T_HUERFANA: float = 1.0           ## s de más esperando en el bastón antes de apagarse sola

var _cabeza: Node3D = null
var _hojas: MultiMeshInstance3D = null
var _manchas: NaturalezaManchas = null
var _sueltas: Node3D = null
var _t: float = 0.0
var _t_carga: float = 0.45
var _desde: Vector3 = Vector3.ZERO
var _objetivo: Combate3D = null
var _dur: float = 0.25
var _t_vuelo: float = -1.0              ## < 0: aún cargando en el bastón
var _t_fin: float = -1.0                ## >= 0: apagándose
var _t_rastro: float = 0.0


static func crear(en: Node, pos: Vector3, t_carga: float) -> Node3D:
	var v: Node3D = (load("res://presentacion/vfx/toy/guardia_hoja_vfx.gd") as GDScript).new()
	v.name = "HojaGuardia"
	v._t_carga = maxf(t_carga, 0.05)
	en.add_child(v)
	v.seguir(pos)
	return v


func _ready() -> void:
	_cabeza = Node3D.new()
	_cabeza.name = "Cabeza"
	add_child(_cabeza)
	_cabeza.add_child(_blando("Halo", TAM_HALO, Color(Paleta.RESPLANDOR, 0.55), 0.0))
	_cabeza.add_child(_blando("Nucleo", TAM_NUCLEO, Color(Paleta.CREMA, 0.95), 0.6))
	_hojas = Mallas.multi("hoja_a", N_HOJAS, Paleta.material("pieza", {"por_instancia": true, "brillo": 0.25}, 2))
	_hojas.name = "Hojas"
	_cabeza.add_child(_hojas)
	_manchas = NaturalezaManchas.new()
	_manchas.name = "Estela"
	add_child(_manchas)
	_manchas.montar(160, 0.25, 0.7)
	_sueltas = Sueltas.new()
	_sueltas.name = "Sueltas"
	add_child(_sueltas)
	_sueltas.montar(16)


func _blando(nombre: String, tam: float, color: Color, nucleo: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://presentacion/vfx/toy/naturaleza_blob.gdshader") as Shader
	m.set_shader_parameter("nucleo", nucleo)
	m.set_shader_parameter("blandura", 0.85)
	m.set_shader_parameter("modulo", color)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func seguir(pos: Vector3) -> void:
	if _t_vuelo < 0.0 and _cabeza != null:
		_desde = pos
		_cabeza.global_position = pos


func volar(objetivo: Combate3D, dur: float) -> void:
	_objetivo = objetivo
	_dur = maxf(dur, 0.05)
	_t_vuelo = 0.0


func apagar() -> void:
	if _t_fin < 0.0:
		_t_fin = 0.0
		if _cabeza != null:
			_cabeza.visible = false


func _process(delta: float) -> void:
	_t += delta
	if _t_fin >= 0.0:
		_t_fin += delta
		if _t_fin >= T_APAGA:
			queue_free()
		return
	if _t_vuelo >= 0.0:
		_avanzar_vuelo(delta)
	elif _t > _t_carga + T_HUERFANA:
		apagar()                        # nadie la lanzó (retiraron al chamán a medio gesto): no se queda flotando
	var k: float = 1.0 if _t_vuelo >= 0.0 else lerpf(0.35, 1.0, clampf(_t / _t_carga, 0.0, 1.0))
	_cabeza.scale = Vector3.ONE * k
	var mm: MultiMesh = _hojas.multimesh
	for i in N_HOJAS:
		var a: float = TAU * float(i) / float(N_HOJAS) + _t * 11.0
		var fuera := Vector3(cos(a), sin(a * 2.0) * 0.25, sin(a))
		var rot := Basis(Quaternion(Vector3.UP, fuera.normalized()))
		mm.set_instance_transform(i, Transform3D(rot * Basis.from_scale(Vector3.ONE * TAM_HOJA), fuera * RADIO_HOJAS))
		mm.set_instance_custom_data(i, Color(1.0, 0.0, 0.0, 0.0))


func _avanzar_vuelo(delta: float) -> void:
	if _objetivo == null or not is_instance_valid(_objetivo) or _objetivo.muerto:
		apagar()
		return
	_t_vuelo += delta
	var u: float = clampf(_t_vuelo / _dur, 0.0, 1.0)
	var hasta: Vector3 = _objetivo.position + Vector3(0, _objetivo.altura * 0.55, 0)
	var antes: Vector3 = _cabeza.global_position
	var p: Vector3 = _desde.lerp(hasta, u) + Vector3(0, ARCO * 4.0 * u * (1.0 - u), 0)
	_cabeza.global_position = p
	# Estela seguida aunque el vuelo sea corto: manchas repartidas por el trecho recorrido.
	var n: int = maxi(1, int(ceil(antes.distance_to(p) / PASO_RASTRO)))
	for i in n:
		var q: Vector3 = antes.lerp(p, float(i + 1) / float(n))
		_manchas.emitir(q, Vector3.ZERO, 0.4, 0.26, 0.04, Paleta.CREMA, Paleta.ESMERALDA, 0.5)
	_t_rastro -= delta
	if _t_rastro <= 0.0:
		_t_rastro = 0.04
		_sueltas.emitir(p, Vector3(randf_range(-0.5, 0.5), randf_range(0.2, 0.7), randf_range(-0.5, 0.5)), 0.7, 0.14)
	if u >= 1.0:
		for i in 5:
			var a: float = TAU * float(i) / 5.0
			_sueltas.emitir(p, Vector3(cos(a) * 1.2, 0.8, sin(a) * 1.2), 0.7, 0.15)
		llego.emit(_objetivo)
		apagar()
