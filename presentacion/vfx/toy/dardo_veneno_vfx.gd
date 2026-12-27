class_name DardoVeneno
extends Node3D

## DARDO DE VENENO (27/12/2026; lámina del druida, viñeta 4, «flecha recta»): energía verde, no madera: asta recta fina y luminosa, punta triangular clara y estela de llama de veneno
## que se queda atrás. Solo dibujo. El origen es el CENTRO del asta; la punta mira a -Z local.
## API:  var d := DardoVeneno.crear(en)   ·  d.global_position = p (cada fotograma)  ·  d.apuntar(dir)
##       d.impactar(pos)  salpicadura pequeña y destello, y se apaga   ·   d.apagar()  la estela termina sola y se libera
## Señal `terminada`; `estado()` para las pruebas.

signal terminada

const LARGO: float = 1.0                ## m del asta (27/12/2026)
const GRUESO: float = 0.017             ## radio del núcleo (27/12/2026)
const HALO_GRUESO: float = 0.048
const PUNTA_LARGO: float = 0.23         ## m de la punta triangular (27/12/2026)
const PUNTA_ANCHO: float = 0.14
const COLA_S: float = 0.6               ## s que sigue vivo tras apagarse (la estela)
const PASO_ESTELA: float = 0.16

var viva: bool = true
var _t_fin: float = 0.0
var _cuerpo: Node3D = null
var _volutas: MeshInstance3D = null     ## lenguas de llama de veneno que ondean en torno al asta y se quedan atrás
var _t: float = 0.0
## [desfase, amplitud, inicio (z), largo, anchura, opacidad]
const VOLUTAS: Array = [[0.0, 0.085, -0.12, 0.95, 0.075, 0.80], [2.1, 0.070, 0.05, 0.80, 0.060, 0.70], [4.2, 0.110, 0.20, 0.70, 0.050, 0.55], [1.0, 0.045, 0.34, 0.55, 0.095, 0.45]]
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
	_cuerpo.add_child(_asta(GRUESO, ImpactoVeneno.LIMA_CLARO, 1.0, false))
	_cuerpo.add_child(_asta(HALO_GRUESO, ImpactoVeneno.LIMA, 0.35, true))
	# punta: un triángulo tumbado y otro de canto (se lee desde arriba y desde el lado)
	for plano in [false, true]:
		_cuerpo.add_child(_triangulo(PUNTA_LARGO, PUNTA_ANCHO, ImpactoVeneno.LIMA_CLARO, 1.0, plano, 0.0))
		_cuerpo.add_child(_triangulo(PUNTA_LARGO * 1.45, PUNTA_ANCHO * 1.55, ImpactoVeneno.LIMA, 0.38, plano, 0.02))
	var halo: MeshInstance3D = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.40, 0.40)
	halo.mesh = q
	var mh := ShaderMaterial.new()
	mh.shader = load("res://presentacion/vfx/toy/naturaleza_blob.gdshader") as Shader
	mh.set_shader_parameter("nucleo", 0.0)
	mh.set_shader_parameter("blandura", 0.9)
	mh.set_shader_parameter("modulo", Color(ImpactoVeneno.LIMA.r, ImpactoVeneno.LIMA.g, ImpactoVeneno.LIMA.b, 0.28))
	halo.material_override = mh
	halo.position.z = -LARGO * 0.5
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cuerpo.add_child(halo)
	var mw := StandardMaterial3D.new()
	mw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mw.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mw.vertex_color_use_as_albedo = true
	mw.vertex_color_is_srgb = true
	mw.cull_mode = BaseMaterial3D.CULL_DISABLED
	_volutas = MeshInstance3D.new()
	_volutas.name = "Volutas"
	_volutas.material_override = mw
	_volutas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_volutas.extra_cull_margin = 2.0
	add_child(_volutas)
	_dibujar_volutas()
	_manchas = NaturalezaManchas.new()
	_manchas.name = "Estela"
	add_child(_manchas)
	_manchas.montar(60, 0.0, 0.8)


func _asta(r: float, c: Color, a: float, aditivo: bool) -> MeshInstance3D:
	var cil := CylinderMesh.new()
	cil.top_radius = r
	cil.bottom_radius = r * 0.25             # se afila hacia la cola
	cil.height = LARGO
	cil.radial_segments = 8
	cil.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cil
	mi.material_override = SetaVenenoVfx._plano_color(c, a, aditivo)
	mi.rotation.x = -PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _triangulo(largo: float, ancho: float, c: Color, a: float, canto: bool, adelanta: float) -> MeshInstance3D:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var lado := Vector3(0, ancho * 0.5, 0) if canto else Vector3(ancho * 0.5, 0, 0)
	var punta := Vector3(0, 0, -LARGO * 0.5 - largo * 0.75 - adelanta)
	var base: float = -LARGO * 0.5 + largo * 0.25
	for v in [punta, Vector3(0, 0, base) + lado, Vector3(0, 0, base - largo * 0.28), punta, Vector3(0, 0, base - largo * 0.28), Vector3(0, 0, base) - lado]:
		im.surface_add_vertex(v)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.material_override = SetaVenenoVfx._plano_color(c, a, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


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
	_manchas.emitir(pos + Vector3(0, 0.08, 0), Vector3.ZERO, 0.22, 0.3, 0.9, ImpactoVeneno.LIMA_CLARO, ImpactoVeneno.LIMA, 0.9)
	apagar()


func apagar() -> void:
	if not viva:
		return
	viva = false
	_t_fin = 0.0
	_cuerpo.visible = false
	_manchas.visible = true


## Cintas onduladas, en el plano que mira a la cámara: nacen en punta, engordan y se deshacen hacia atrás.
func _dibujar_volutas() -> void:
	if _volutas == null:
		return
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var mira: Vector3 = global_basis.inverse() * cam.global_basis.z if cam != null else Vector3.RIGHT
	var ancho_eje: Vector3 = Vector3(0, 0, 1).cross(mira)
	ancho_eje = ancho_eje.normalized() if ancho_eje.length() > 0.05 else Vector3.UP
	var vida: float = 1.0 if viva else maxf(1.0 - _t_fin / 0.25, 0.0)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 22
	for k in VOLUTAS.size():
		var v: Array = VOLUTAS[k]
		var ant: Array = []
		for i in n + 1:
			var u: float = float(i) / float(n)
			var z: float = float(v[2]) + float(v[3]) * u
			var onda: float = sin(z * 11.0 - _t * 17.0 + float(v[0])) * float(v[1]) * smoothstep(0.0, 0.35, u)
			var c: Vector3 = Vector3(0, 0, z) + ancho_eje * onda
			var w: float = float(v[4]) * pow(sin(PI * clampf(u * 0.92 + 0.04, 0.0, 1.0)), 1.3) * (0.75 + 0.25 * sin(u * 19.0 - _t * 23.0 + float(k)))
			var col: Color = ImpactoVeneno.LIMA.lerp(NubeVenenoVfx.VERDE_OSCURO, smoothstep(0.15, 0.9, u))
			col.a = float(v[5]) * (1.0 - smoothstep(0.55, 1.0, u)) * vida
			var nada := Color(col.r, col.g, col.b, 0.0)
			var fila: Array = [[c - ancho_eje * w, nada], [c, col], [c + ancho_eje * w, nada]]
			if not ant.is_empty():
				for j in 2:
					for q in [ant[j], ant[j + 1], fila[j + 1], ant[j], fila[j + 1], fila[j]]:
						im.surface_set_color(q[1])
						im.surface_add_vertex(q[0])
			ant = fila
	im.surface_end()
	_volutas.mesh = im


func _process(delta: float) -> void:
	_t += delta
	_dibujar_volutas()
	if viva:
		var cola: Vector3 = global_transform * Vector3(0, 0, LARGO * 0.5)
		if _ultima == Vector3.INF:
			_ultima = cola
		var d: Vector3 = cola - _ultima
		var n: int = mini(int(d.length() / PASO_ESTELA), 6)
		for i in n:
			var p: Vector3 = _ultima + d * (float(i + 1) / float(n))
			_manchas.emitir(p + Vector3(0, 0.035 * sin(p.x * 14.0 + p.z * 14.0), 0), Vector3(0, 0.14, 0), 0.30, 0.042, 0.010, ImpactoVeneno.LIMA_CLARO, ImpactoVeneno.LIMA, 0.8)
		if n > 0:
			_ultima = cola
	else:
		_t_fin += delta
		if _t_fin >= COLA_S:
			terminada.emit()
			queue_free()


func estado() -> Dictionary:
	return {"viva": viva, "manchas": _manchas.vivas() if _manchas != null else 0, "t_fin": _t_fin}
