extends Node3D
## 26/12/2026 · EL GOLPE F ES UN EMPUJÓN CON EL GRIMORIO (docs/PLAN_PULIDO_ANIMACIONES_2026-12-26.md, fase 1). El cuerpo es el clip «12_01_empujon_grimorio» de Mid
## (laboratorios/mid/defensa.json); aquí va el libro: sale del cinto abriéndose, las dos manos lo echan hacia delante y vuelve al cinto. Solo es imagen: el daño, el
## alcance y los tiempos son los de siempre (`GolpeCuerpo`, `Pj3D.golpe_retardo`).
## Lo monta `Pj3D` con el modelo y lo arranca `Pj3D.golpear_cuerpo`. Vuelve solo al cinto en cuanto el árbol sale del estado «golpe_cuerpo» (acaba, le pegan, muere, rueda…).
## Interruptor: `Pj3D.GOLPE_GRIMORIO = false` y el golpe vuelve a ser el conjuro recortado de antes.

const MidAcciones = preload("res://laboratorios/mid/acciones.gd")
const ACCION: String = "12_01_empujon_grimorio"
const CLIP: String = "Mid_" + ACCION
## Dónde va el lomo respecto al centro de las dos manos y cuánto se inclina: los del laboratorio (`MidAcciones.actualizar`), en el espacio del esqueleto.
const DESDE_MANOS: Vector3 = Vector3(0.0, 0.015, 0.064)
const INCLINA: float = -1.34
## El libro llega a las manos en `LLEGA` (fracción del golpe; el impacto es 0,54) y vuelve al cinto en `T_GUARDA` s cuando el golpe acaba, mientras ella baja los brazos.
const LLEGA: float = 0.34
const T_GUARDA: float = 0.14

var pj: Pj3D = null
var _sk: Skeleton3D = null
var _manos: Array[int] = []
var _libro: GrimorioArticulado3D = null
var _cinto: Node3D = null
var _activo: bool = false
var _guarda: float = -1.0                       ## s que lleva volviendo al cinto (−1 = aún en el golpe)
var _k: float = 0.0                             ## 0 = en el cinto, 1 = en las manos


## Monta el clip y el libro sobre `p`. false si a su esqueleto le falta algún hueso.
func preparar(p: Pj3D, ap: AnimationPlayer) -> bool:
	pj = p
	_sk = p._esqueleto()
	if _sk == null or ap == null:
		return false
	for h in ["mixamorig_LeftHand", "mixamorig_RightHand", "mixamorig_Hips"]:
		if _sk.find_bone(h) < 0:
			return false
	_manos = [_sk.find_bone("mixamorig_LeftHand"), _sk.find_bone("mixamorig_RightHand")]
	MidAcciones.montar(ap, _sk, [ACCION])
	return ap.has_animation(CLIP)


func activo() -> bool:
	return _activo


func empezar() -> void:
	acabar()
	_cinto = pj._libro_cinto()
	if _cinto == null or not _cinto.visible:
		return                                           # sin libro en el cinto (o ya lo tiene en la mano): empuja con las manos
	if _libro == null or _libro.nivel_libro != Equipo3D.nivel_grimorio:
		if _libro != null:
			_libro.queue_free()
		_libro = GrimorioArticulado3D.new()
		_libro.name = "LibroGolpe"
		_libro.top_level = true
		add_child(_libro)
		_libro.preparar(Equipo3D.nivel_grimorio)
	_activo = true
	_guarda = -1.0
	_k = 0.0
	_cinto.visible = false
	_libro.visible = true
	_colocar()
	if not _sk.skeleton_updated.is_connected(_colocar):
		_sk.skeleton_updated.connect(_colocar)           # con la pose de este fotograma ya puesta: el libro no va por detrás de las manos


func acabar() -> void:
	if _sk != null and is_instance_valid(_sk) and _sk.skeleton_updated.is_connected(_colocar):
		_sk.skeleton_updated.disconnect(_colocar)
	if not _activo:
		return
	_activo = false
	if _libro != null and is_instance_valid(_libro):
		_libro.visible = false
	# Si mientras tanto ha empezado un conjuro, el del cinto lo lleva ya ese gesto.
	if _cinto != null and is_instance_valid(_cinto) and not pj.casteo_libro_activo() and pj.libro_estado() == "cinto":
		_cinto.visible = true


func _process(delta: float) -> void:
	if not _activo or (_guarda < 0.0 and pj.estado_anim() == "golpe_cuerpo"):
		return
	_guarda = maxf(_guarda, 0.0) + delta
	if _guarda >= T_GUARDA or pj.casteo_libro_activo() or pj.libro_estado() != "cinto" or not is_instance_valid(_cinto):
		acabar()


func _colocar() -> void:
	if not _activo or _libro == null or not is_instance_valid(_cinto):
		return
	var arbol: ArbolAnimPj = pj.arbol()
	if _guarda < 0.0 and arbol != null and arbol.listo():
		_k = smoothstep(0.0, LLEGA, arbol.posicion() / maxf(arbol.largo(), 0.01))
	var k: float = _k * (1.0 - smoothstep(0.0, T_GUARDA, maxf(_guarda, 0.0)))
	var medio: Vector3 = (_sk.get_bone_global_pose(_manos[0]).origin + _sk.get_bone_global_pose(_manos[1]).origin) * 0.5
	var t: Transform3D = _sk.global_transform * Transform3D(Basis(Vector3.RIGHT, INCLINA), medio + DESDE_MANOS)
	var esc: float = CasteoLibro3D.LIBRO_ANCHO * pj.alto_modelo() * pj.scale.y / GrimorioArticulado3D.ANCHO_ABIERTO
	t.basis = t.basis.orthonormalized().scaled(Vector3.ONE * esc)
	_libro.global_transform = CasteoLibro3D._mezclar(_en_cinto(), t, k)
	_libro.poner_apertura(k)


func _en_cinto() -> Transform3D:
	var m: Array[Node] = _cinto.find_children("*", "MeshInstance3D", true, false)
	return _libro.desde_modelo((m[0] as MeshInstance3D).global_transform) if not m.is_empty() else _cinto.global_transform
