extends Node3D
## 12/12/2026 (Pablo: «incluso añadir un jabalí no agresivo para aprovechar el modelo»). El jabalí de Meshy del Verraco (arte/modelos/jabali.glb,
## esqueleto «Wolf» ajustado, herramientas/rig/rigar_jabali.py), sin barda y sin combate: vive en un corral de Monte Sumicio.
##   · Pasea: elige un punto del corral y va andando (clip Walk), girando poco a poco.
##   · Se para un rato: come (Eating), mira (Idle, Idle_2_HeadLow) o, alguna vez, se sienta (Sit).
##   · Si la jugadora se acerca a la cerca, se aparta trotando hacia el otro lado (Walk_Alt): es manso, no ataca.
## No tiene cuerpo sólido: la cerca del corral es la que choca. El modelo mira a +Z (como en enemigos/verraco_3d.gd: rotation.y = atan2(x, z)).

const MODELO := "res://arte/modelos/jabali.glb"
const LARGO := 1.45                 ## m del hocico a la cola: un jabalí de corral (el Verraco mide 2,5)
const VEL_ANDAR := 0.55             ## m/s
const VEL_APARTARSE := 1.5
const CLIP_ANDAR_VEL := 0.62        ## m/s a los que el clip Walk no patina; se escala con la velocidad
const GIRO := 2.2                   ## rad/s
const PARADA := Vector2(3.0, 7.0)   ## s quieto entre paseo y paseo
const MIEDO := 3.2                  ## m: a menos de esto de la jugadora se aparta
const QUIETO := ["Eating", "Eating", "Idle", "Idle_2_HeadLow", "Idle_2"]

var _rect: Rect2
var _mundo: Node3D
var _modelo: Node3D
var _ap: AnimationPlayer
var _destino := Vector3.ZERO
var _vel := 0.0
var _espera := 0.0
var _clip := ""
var _bebiendo := false             ## 01/01/2027 (lección de agua): va al abrevadero y se queda; ahí no huye de Mid
var _mira := Vector3.ZERO
var _rng := RandomNumberGenerator.new()


static func poner(padre: Node3D, posicion: Vector3, rect: Rect2, mundo: Node3D) -> Node3D:
	var j: Node3D = load("res://escenas/jabali_manso.gd").new()
	j.name = "JabaliManso"
	j.set("_rect", rect)
	j.set("_mundo", mundo)
	padre.add_child(j)
	j.global_position = posicion
	return j


func _ready() -> void:
	_rng.seed = 12122026
	if not ResourceLoader.exists(MODELO):
		return
	_modelo = (load(MODELO) as PackedScene).instantiate() as Node3D
	add_child(_modelo)
	var caja := AABB()
	var primera := true
	for h in _modelo.find_children("*", "MeshInstance3D", true, false):
		var mi := h as MeshInstance3D
		var c: AABB = mi.transform * mi.get_aabb()
		caja = c if primera else caja.merge(c)
		primera = false
	var k := LARGO / maxf(caja.size.z, 0.01)
	_modelo.scale = Vector3.ONE * k
	_modelo.position = Vector3(-caja.get_center().x * k, -caja.position.y * k, -caja.get_center().z * k)
	_ap = _modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _ap != null:
		for n in ["Walk", "Walk_Alt", "Eating", "Idle", "Idle_2", "Idle_2_HeadLow"]:
			if _ap.has_animation(n):
				_ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	rotation.y = _rng.randf() * TAU
	_parar()


## Con el abrevadero lleno: va a punto y bebe mirando a mira. Con ya aparece allí (partida cargada).
func ir_a_beber(punto: Vector3, mira: Vector3, ya: bool = false) -> void:
	_bebiendo = true
	_mira = mira
	_destino = punto
	if _ap == null or ya:
		global_position = punto
	_vel = VEL_ANDAR
	if _ap != null:
		_poner("Walk", VEL_ANDAR / CLIP_ANDAR_VEL)


func _beber(delta: float) -> void:
	var yo := global_position
	var a := Vector2(_destino.x - yo.x, _destino.z - yo.z)
	if a.length() < 0.15:
		_vel = 0.0
		rotation.y = rotate_toward(rotation.y, atan2(_mira.x - yo.x, _mira.z - yo.z), GIRO * delta)
		_poner("Eating", 1.0)
		return
	rotation.y = rotate_toward(rotation.y, atan2(a.x, a.y), GIRO * 1.6 * delta)
	var p := yo + Vector3(a.x, 0.0, a.y).normalized() * minf(VEL_ANDAR * delta, a.length())
	p.y = Terreno3D.y_pies(Terreno3D.celda_de(p)) + Terreno3D.realce_en(p)
	global_position = p


func _process(delta: float) -> void:
	if _ap == null:
		return
	if _bebiendo:
		_beber(delta)
		return
	var yo := global_position
	var ella = _jugadora()
	if ella != null and _vel < VEL_APARTARSE and Vector2(ella.x - yo.x, ella.z - yo.z).length() < MIEDO:
		_apartarse(ella)
	if _vel <= 0.0:
		_espera -= delta
		if _espera <= 0.0:
			_pasear()
		return
	var a := Vector2(_destino.x - yo.x, _destino.z - yo.z)
	if a.length() < 0.15:
		_parar()
		return
	var objetivo := atan2(a.x, a.y)
	rotation.y = rotate_toward(rotation.y, objetivo, GIRO * delta * (2.0 if _vel >= VEL_APARTARSE else 1.0))
	# Anda hacia donde mira (no de lado), más despacio mientras gira mucho.
	var frente := Vector2(sin(rotation.y), cos(rotation.y))
	var paso := _vel * delta * clampf(frente.dot(a.normalized()), 0.15, 1.0)
	var p := yo + Vector3(frente.x, 0.0, frente.y) * minf(paso, a.length())
	if not _rect.has_point(Vector2(p.x, p.z)):
		_parar()
		return
	p.y = Terreno3D.y_pies(Terreno3D.celda_de(p)) + Terreno3D.realce_en(p)
	global_position = p


func _pasear() -> void:
	_destino = Vector3(_rng.randf_range(_rect.position.x, _rect.end.x), 0.0, _rng.randf_range(_rect.position.y, _rect.end.y))
	_vel = VEL_ANDAR
	_poner("Walk", VEL_ANDAR / CLIP_ANDAR_VEL)


func _apartarse(ella: Vector3) -> void:
	# La esquina del corral más lejos de la jugadora.
	var mejor := Vector2.ZERO
	var lejos := -1.0
	for e in [_rect.position, Vector2(_rect.end.x, _rect.position.y), _rect.end, Vector2(_rect.position.x, _rect.end.y)]:
		var d := (e as Vector2).distance_to(Vector2(ella.x, ella.z))
		if d > lejos:
			lejos = d
			mejor = e
	var c := _rect.get_center()
	mejor = mejor.lerp(c, 0.25)
	_destino = Vector3(mejor.x, 0.0, mejor.y)
	_vel = VEL_APARTARSE
	_poner("Walk_Alt" if _ap.has_animation("Walk_Alt") else "Walk", 1.3)


func _parar() -> void:
	_vel = 0.0
	if _rng.randf() < 0.12 and _ap.has_animation("Sit"):
		_poner("Sit", 1.0)
		_espera = _ap.get_animation("Sit").length + 1.0
		return
	_espera = _rng.randf_range(PARADA.x, PARADA.y)
	_poner(QUIETO[_rng.randi() % QUIETO.size()], _rng.randf_range(0.85, 1.1))


func _poner(clip: String, vel: float) -> void:
	if not _ap.has_animation(clip):
		clip = "Idle"
	_ap.speed_scale = vel
	if clip != _clip:
		_ap.play(clip, 0.35)
		_clip = clip


func _jugadora() -> Variant:
	var j := _mundo.get_node_or_null("Jugador3D") if is_instance_valid(_mundo) else null
	if j == null:
		return null
	var pj = j.get("pj")
	return (pj as Node3D).global_position if pj is Node3D else (j as Node3D).global_position
