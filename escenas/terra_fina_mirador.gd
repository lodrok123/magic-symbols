extends Node
## LOS MIRADORES del valle de Terra Fina (31/12/2026) y la presentación al cruzar el río. La cámara A mira hacia abajo y nunca enseña al
## titán, y los movimientos de cámara marean: en unas piedras marcadas, con E, la pantalla funde a negro, aparece un encuadre FIJO y, al pulsar
## otra vez E, moverse o Esc, funde y vuelve la cámara A tal como estaba. Sin barridos, giros ni acercamientos.
##
## La presentación (MS-722: «escena corta sin control, una sola vez, y luego la cámara fija») es el mismo encuadre fijo del puente, la
## primera vez que se cruza cualquiera de los dos; se salta con E.

const FUNDIDO_S := 0.25
const PRESENTACION_S := 3.5
const BANDERA := "terrafina.valle.presentacion"
const ALCANCE_MARCA := 1.3          ## m de maqueta
## Los dos puentes: el río se cruza por x = -8 (maqueta) en z = 1 y z = 16.
const RIO_X := -8.0
const PUENTES_Z: Array[float] = [1.0, 16.0]
## La cabeza del titán (maqueta): lo que ningún encuadre puede tener tapado.
const CABEZA_TITAN := Vector3(-17.0, 41.0, -47.0)
const MOVERSE: Array[String] = ["mover_adelante", "mover_atras", "mover_izquierda", "mover_derecha"]

## [nombre, punto donde se pone Mid (x, z de la maqueta), posición de la cámara, punto mirado, fov]
const MIRADORES: Array = [
	["Valle de Giamonios", Vector2(4.0, 17.75), Vector3(6.6, 3.8, 24.6), Vector3(-6.5, 10.4, -14.0), 60.0],
	["El río y el guardián", Vector2(-8.0, 1.0), Vector3(-6.2, 6.0, 6.4), Vector3(-12.5, 13.0, -30.0), 68.0],
	["El guardián", Vector2(-22.0, -15.5), Vector3(-22.8, 12.2, -12.6), Vector3(-17.0, 26.0, -48.0), 70.0],
	["La mano sobre los bancales", Vector2(32.75, 6.0), Vector3(33.9, 12.6, 13.0), Vector3(5.0, 11.4, -30.0), 64.0],
]
const PRESENTA := 1                 ## el encuadre de la presentación

enum Estado_ {NADA, ENTRANDO, MIRANDO, SALIENDO}

var nivel_raiz: Node                ## el nivel: `jugadora`, `suelo_maqueta`, `de_maqueta`, `en_maqueta`, `cerrar_recorte`
var estado: int = Estado_.NADA
var actual := -1                    ## el mirador que se está viendo (-1 = ninguno)
var presentando := false
var camara: Camera3D
var _negro: ColorRect
var _t := 0.0
var _t_presentacion := 0.0
var _antes: Dictionary = {}
var _lado_rio := 0.0


func _ready() -> void:
	name = "Miradores"
	camara = Camera3D.new()
	camara.name = "CamaraMirador"
	camara.near = 0.1
	camara.far = 300.0
	add_child(camara)
	var capa := CanvasLayer.new()
	capa.layer = 60
	add_child(capa)
	_negro = ColorRect.new()
	_negro.color = Color(0, 0, 0, 1)
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_negro.modulate.a = 0.0
	capa.add_child(_negro)
	_marcar()
	add_to_group(PistaProximidad.GRUPO)
	PistaProximidad.asegurar(get_tree())


## Un corro de piedras claras en el suelo: aquí se mira.
func _marcar() -> void:
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = Color(0.93, 0.84, 0.60)
	piedra.roughness = 0.9
	piedra.emission_enabled = true
	piedra.emission = Color(0.9, 0.65, 0.25)
	piedra.emission_energy_multiplier = 0.25
	var malla := CylinderMesh.new()
	malla.top_radius = 0.045
	malla.bottom_radius = 0.055
	malla.height = 0.03
	malla.radial_segments = 8
	for i in MIRADORES.size():
		var corro := Node3D.new()
		corro.name = "Marca_%d" % (i + 1)
		var p: Vector2 = MIRADORES[i][1]
		corro.position = nivel_raiz.call("suelo_maqueta", p.x, p.y)
		for k in 10:
			var a := TAU * k / 10.0
			var m := MeshInstance3D.new()
			m.mesh = malla
			m.material_override = piedra
			m.position = Vector3(cos(a) * 0.27, 0.012, sin(a) * 0.27)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			corro.add_child(m)
		add_child(corro)


## El mirador a mano (-1 = ninguno).
func mirador_a_mano() -> int:
	var jugadora := nivel_raiz.call("jugadora") as Node3D
	if jugadora == null:
		return -1
	for i in MIRADORES.size():
		var p: Vector2 = MIRADORES[i][1]
		var q: Vector3 = nivel_raiz.call("suelo_maqueta", p.x, p.y)
		var d := jugadora.position - q
		if absf(d.y) < 0.8 and Vector2(d.x, d.z).length() <= ALCANCE_MARCA / 2.2:
			return i
	return -1


func accion_pista() -> String:
	if estado == Estado_.MIRANDO and not presentando:
		return "Volver"
	if estado == Estado_.NADA and not Niveles.en_curso and mirador_a_mano() >= 0:
		return "Mirar"
	return ""


func mirar(i: int, es_presentacion: bool = false) -> void:
	if estado != Estado_.NADA or i < 0:
		return
	var jugadora := nivel_raiz.call("jugadora") as Node3D
	if jugadora == null:
		return
	actual = i
	presentando = es_presentacion
	_t = 0.0
	_t_presentacion = 0.0
	estado = Estado_.ENTRANDO
	jugadora.call("bloquear", true)
	_antes = {"pos": jugadora.position, "giro": nivel_raiz.get("_giro_cam"), "yaw": nivel_raiz.get("_yaw_vista"),
		"apunte": nivel_raiz.get("cp_apunte"), "camara": (nivel_raiz.get("_camara") as Camera3D).global_transform}


func volver() -> void:
	if estado == Estado_.MIRANDO or estado == Estado_.ENTRANDO:
		estado = Estado_.SALIENDO
		_t = 0.0


func _process(delta: float) -> void:
	match estado:
		Estado_.NADA:
			_vigilar_puentes()
		Estado_.ENTRANDO:
			_t += delta
			_negro.modulate.a = minf(1.0, _t / FUNDIDO_S)
			if _t >= FUNDIDO_S:
				_poner_encuadre()
				estado = Estado_.MIRANDO
				_t = 0.0
		Estado_.MIRANDO:
			_t += delta
			_negro.modulate.a = maxf(0.0, 1.0 - _t / FUNDIDO_S)
			if presentando:
				_t_presentacion += delta
				if _t_presentacion >= PRESENTACION_S:
					volver()
		Estado_.SALIENDO:
			_t += delta
			if camara.current:
				_negro.modulate.a = minf(1.0, _t / FUNDIDO_S)
				if _t >= FUNDIDO_S:
					_quitar_encuadre()
					_t = 0.0
			else:
				_negro.modulate.a = maxf(0.0, 1.0 - _t / FUNDIDO_S)
				if _t >= FUNDIDO_S:
					estado = Estado_.NADA
					actual = -1
					presentando = false


func _poner_encuadre() -> void:
	var jugadora := nivel_raiz.call("jugadora") as Node3D
	var m: Array = MIRADORES[actual]
	var p: Vector2 = m[1]
	var q: Vector3 = nivel_raiz.call("suelo_maqueta", p.x, p.y)
	if presentando:
		# Se cruza por donde sea: el encuadre es el del puente alto y ella se queda donde va.
		q = jugadora.position
	_mover(jugadora, q)
	var ojo: Vector3 = nivel_raiz.call("de_maqueta", m[2])
	var mirado: Vector3 = nivel_raiz.call("de_maqueta", m[3])
	camara.fov = m[4]
	camara.global_position = ojo
	camara.look_at(mirado)
	var dir := mirado - ojo
	dir.y = 0.0
	jugadora.call("mirar_hacia", dir.normalized())
	var figura := jugadora.get("pj") as Node3D
	if figura != null:
		figura.call("mirar", dir.normalized(), 1.0)
	nivel_raiz.call("cerrar_recorte")
	_ver_hud(false)
	camara.make_current()


func _quitar_encuadre() -> void:
	var jugadora := nivel_raiz.call("jugadora") as Node3D
	_mover(jugadora, _antes["pos"])
	nivel_raiz.set("_giro_cam", _antes["giro"])
	nivel_raiz.set("_yaw_vista", _antes["yaw"])
	nivel_raiz.set("cp_apunte", _antes["apunte"])
	nivel_raiz.set("_pies_suave", _antes["pos"])
	nivel_raiz.set("_camara_salto", true)
	(nivel_raiz.get("_camara") as Camera3D).make_current()
	_ver_hud(true)
	jugadora.call("bloquear", false)


## La vida y el círculo de consumibles no salen en las vistas.
func _ver_hud(on: bool) -> void:
	for h: Node in get_tree().get_nodes_in_group("hud_eow"):
		h.set("visible", on)


## Lo que había en la cámara A al pedir el mirador (para las pruebas).
func camara_de_antes() -> Transform3D:
	return _antes.get("camara", Transform3D.IDENTITY)


func _mover(jugadora: Node3D, p: Vector3) -> void:
	jugadora.position = p
	var figura := jugadora.get("pj") as Node3D
	if figura != null:
		figura.position = p


## La primera vez que cruza el río por un puente.
func _vigilar_puentes() -> void:
	var jugadora := nivel_raiz.call("jugadora") as Node3D
	if jugadora == null or Niveles.en_curso:
		return
	var m: Vector2 = nivel_raiz.call("en_maqueta", jugadora.position)
	var en_puente := false
	for z: float in PUENTES_Z:
		en_puente = en_puente or absf(m.y - z) < 2.0
	if not en_puente or absf(m.x - RIO_X) > 6.0:
		_lado_rio = 0.0
		return
	var lado := signf(m.x - RIO_X)
	if _lado_rio != 0.0 and lado != 0.0 and lado != _lado_rio and not Flags.i().tiene(BANDERA):
		Flags.i().poner(BANDERA)
		mirar(PRESENTA, true)
	if lado != 0.0:
		_lado_rio = lado


func _input(ev: InputEvent) -> void:
	var pide: bool = ev.is_action_pressed("interactuar", false)
	if estado == Estado_.NADA:
		if pide and not Niveles.en_curso and not get_tree().paused:
			var i := mirador_a_mano()
			if i >= 0:
				mirar(i)
				get_viewport().set_input_as_handled()
		return
	# Mientras se mira, nada llega a la cámara ni a la jugadora.
	var sale := pide
	var escape: bool = ev is InputEventKey and ev.pressed and not ev.echo and (ev as InputEventKey).keycode == KEY_ESCAPE
	sale = sale or escape
	if not presentando:
		for a in MOVERSE:
			if InputMap.has_action(a) and ev.is_action_pressed(a, false):
				sale = true
	if sale and estado == Estado_.MIRANDO:
		volver()
	if sale or ev is InputEventMouseMotion or ev is InputEventMouseButton or escape:
		get_viewport().set_input_as_handled()
