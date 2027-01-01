class_name GatipedroActuacion
extends RefCounted
## Reproduce una secuencia de la ficha (GatipedroFichas) sobre el Pj3D del gato. El RELOJ es propio y a 30 fotogramas por segundo: manda
## cuándo empieza cada pose y cuánto dura, exista el clip definitivo o el de reserva. El clip se pide al árbol de animación estirado a la
## duración de la ficha y el motor lo avanza a la par. Sin modelo (pruebas) solo corre el reloj.

signal pose_iniciada(secuencia: String, pose: Dictionary)     ## {n, nombre, ini, fin, ev}
signal secuencia_terminada(secuencia: String)

const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")
const MEZCLA: float = 0.12

var pj: Pj3D = null
var secuencia: String = ""
var fotograma: int = 0               ## el fotograma de la ficha (1..total) que se está enseñando
var t: float = 0.0                   ## s desde que empezó (sin recortar el bucle): la marcha saca de aquí su avance
var t_prev: float = 0.0
var usa_reserva: bool = false        ## el clip en curso es de reserva
var _ficha: Dictionary = {}
var _pose: int = 0
var _contados: int = 0               ## fotogramas ya recorridos (con las vueltas)
var _primero: int = 1
var _sostener: bool = true
var _en_bucle: bool = false
var _clip: String = ""
var _tanda: int = 0                  ## sube con cada `reproducir`


func _init(p_pj: Pj3D = null) -> void:
	pj = p_pj


func activa() -> bool:
	return secuencia != ""


## Empieza `nombre` en la pose `desde_pose` (1 = la primera). Con `sostener_bucle`, el tramo de bucle se repite hasta `salir()`.
func reproducir(nombre: String, desde_pose: int = 1, sostener_bucle: bool = true) -> bool:
	var f: Dictionary = F.secuencia(nombre)
	if f.is_empty():
		return false
	_tanda += 1
	secuencia = nombre
	_ficha = f
	_sostener = sostener_bucle
	_en_bucle = false
	var poses: Array = f["poses"]
	_primero = int((poses[clampi(desde_pose, 1, poses.size()) - 1] as Dictionary)["ini"])
	_contados = 0
	t = 0.0
	t_prev = 0.0
	_pose = 0
	_clip = clip_real(pj, String(f["clip"]))
	usa_reserva = _clip.to_lower() != String(f["clip"]).to_lower()
	_pedir_visual(_primero, int(f["total"]), false)
	_entrar(_primero)
	return true


## Deja de repetir el bucle: acaba la vuelta en curso y sigue hasta el final.
func salir() -> void:
	_sostener = false


func cancelar() -> void:
	secuencia = ""
	_ficha = {}
	_pose = 0
	fotograma = 0


func avanzar(delta: float) -> void:
	if not activa():
		return
	t_prev = t
	t += delta
	var hasta: int = int(floor(t * F.FPS + 0.0001))
	var tanda: int = _tanda
	while activa() and tanda == _tanda and _contados < hasta:     # quien escucha puede empezar OTRA secuencia: esta cuenta no es suya
		_contados += 1
		_paso()


func _paso() -> void:
	var total: int = int(_ficha["total"])
	var bucle: Array = _ficha["bucle"]
	var f: int = fotograma + 1
	if not bucle.is_empty() and _sostener and f > int(bucle[1]):
		f = int(bucle[0])
		if not _en_bucle:
			_en_bucle = true
			_pedir_visual(f, int(bucle[1]), true)
	if f > total:
		var acabada: String = secuencia
		cancelar()
		secuencia_terminada.emit(acabada)
		return
	_entrar(f)


func _entrar(f: int) -> void:
	fotograma = f
	for p in (_ficha["poses"] as Array):
		if f >= int(p["ini"]) and f <= int(p["fin"]):
			if _pose != int(p["n"]):
				_pose = int(p["n"])
				pose_iniciada.emit(secuencia, p)
			return


## La pose en curso ({} si no hay secuencia).
func pose() -> Dictionary:
	if not activa() or _pose < 1:
		return {}
	return (_ficha["poses"] as Array)[_pose - 1]


## Si otra animación pisó la nuestra (un golpe, el empujón), se vuelve a poner desde donde va el reloj.
func mantener_visual() -> void:
	if activa() and pj != null and pj.animacion_actual != _marca():
		var bucle: Array = _ficha["bucle"]
		if _en_bucle:
			_pedir_visual(int(bucle[0]), int(bucle[1]), true)
		else:
			_pedir_visual(fotograma, int(_ficha["total"]), false)


func _marca() -> String:
	return "gati_" + secuencia


func _pedir_visual(desde_f: int, hasta_f: int, en_bucle: bool) -> void:
	if pj == null or not is_instance_valid(pj) or _clip == "" or pj.arbol() == null:
		return
	var largo: float = _largo_clip(_clip)
	if largo <= 0.0:
		return
	var total: int = int(_ficha["total"])
	var dur: float = float(total) / F.FPS
	var o: Dictionary = {
		"desde": largo * float(desde_f - 1) / total,
		"hasta": largo * float(hasta_f) / total,
		"bucle": Animation.LOOP_LINEAR if en_bucle else Animation.LOOP_NONE,
		"vel": largo / dur,
		"mezcla": MEZCLA,
		"reiniciar": true,
	}
	pj.set_velocidad_animacion(1.0, false)
	if pj.arbol().pedir(_marca() + ("_bucle" if en_bucle else ""), _clip, o):
		pj.animacion_actual = _marca()


func _largo_clip(clip: String) -> float:
	var ap: AnimationPlayer = pj.arbol().get_node_or_null(pj.arbol().anim_player) as AnimationPlayer
	if ap == null:
		var lista: Array[Node] = pj.find_children("*", "AnimationPlayer", true, false)
		ap = lista[0] as AnimationPlayer if not lista.is_empty() else null
	return ap.get_animation(clip).length if ap != null and ap.has_animation(clip) else 0.0


## El clip del modelo que sirve para `nombre`: el suyo si está; si no, el de reserva del lince. "" si no hay ninguno.
static func clip_real(p_pj: Pj3D, nombre: String) -> String:
	var lista: PackedStringArray = p_pj.lista_clips() if p_pj != null else PackedStringArray()
	for buscado in [nombre, String(F.CLIPS_RESERVA.get(nombre, ""))]:
		var b: String = String(buscado).to_lower()
		if b == "":
			continue
		for c in lista:
			var n: String = String(c).to_lower()
			if n == b or n.ends_with("|" + b):
				return String(c)
	return ""
