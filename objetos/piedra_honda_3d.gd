extends Node3D
## LA PIEDRA DE LA HONDA EN EL AIRE (28/12/2026, Pablo: «integra las piedras para todo el recorrido»). Vuela en arco de `desde` a `hasta`, toca, da un bote bajo,
## rueda hasta quedarse apoyada, espera y se hunde. SIN DAÑO: no pega a nadie; lo pondrá el combate del hondero cuando se pida.
## Con mundo choca con los muros como Lanzable3D (Choques.muro_en_vuelo) y cae delante; sin él (laboratorio) vuela sin más.
## Sin class_name: se usa con preload, `lanzar(...)`. El paso está en `avanzar(delta)` (lo llaman `_process` y las capturas).

signal toca(pos: Vector3)              ## primer contacto (muro o suelo): el centro de la piedra
signal fin                             ## justo antes de liberarse

const Choques = preload("res://nucleo/choques_3d.gd")
const VEL: float = 8.0                 ## u/s en planta
const ALTO_BASE: float = 0.2           ## flecha del arco: ALTO_BASE + ALTO_POR_U · distancia
const ALTO_POR_U: float = 0.12
const AUMENTO: float = 1.7             ## la piedra crece (uniforme) al soltarse: a su tamaño no se lee con la cámara del juego
const T_CRECE: float = 0.12
const GIRO: float = 16.0               ## rad/s en vuelo, sobre el eje perpendicular a la marcha
const BOTE_LARGO: float = 0.5
const BOTE_ALTO: float = 0.1
const T_BOTE: float = 0.22
const RUEDA_LARGO: float = 0.16
const T_RUEDA: float = 0.3
const T_QUIETA: float = 1.2
const T_HUNDE: float = 0.45
const G_CAIDA: float = 22.0
const ESTELA_LARGO: float = 0.45
const ESTELA_ANCHO: float = 0.06
const ESTELA_ALFA: float = 0.6
const SOMBRA_ALFA: float = 0.65

enum { VUELO, CAE, BOTE, RUEDA, QUIETA, HUNDE, IDA }

var desde: Vector3 = Vector3.ZERO
var hasta: Vector3 = Vector3.ZERO      ## punto del suelo al que va
var alto: float = 0.0
var escala: float = 1.0
var dura_pedida: float = -1.0          ## s de vuelo que pide quien la tira (< 0 = según la distancia)
var malla: Mesh = null
var choca_en: Dictionary = {}          ## lo de Choques.muro_en_vuelo ({} = llega sin tocar nada)
var fase: int = VUELO
var cuerpo: MeshInstance3D = null

var _estela: Node3D = null
var _sombra: MeshInstance3D = null    ## la mancha en el suelo: sin ella la piedra quieta parece flotar
var _puntos: PackedVector3Array = PackedVector3Array()
var _u_choque: float = 1.0             ## fracción del vuelo en que toca el muro
var _t: float = 0.0                    ## tiempo en la fase
var _vivo: float = 0.0                 ## tiempo total (para el aumento)
var _dura: float = 0.3
var _dir: Vector3 = Vector3.BACK       ## marcha en planta
var _q: Quaternion = Quaternion.IDENTITY
var _a: Vector3 = Vector3.ZERO         ## origen y final (en el suelo) del tramo en curso
var _b: Vector3 = Vector3.ZERO


## Crea la piedra bajo `padre`. `desde` = centro del que sale; `hasta` = punto del suelo; `alto` < 0 = según la distancia; `dura` < 0 = a `VEL` u/s.
static func lanzar(padre: Node3D, desde_: Vector3, hasta_: Vector3, malla_: Mesh, material: Material, escala_: float, alto_: float = -1.0, dura_: float = -1.0) -> Node3D:
	var p: Node3D = (load("res://objetos/piedra_honda_3d.gd") as GDScript).new()
	p.dura_pedida = dura_
	p.name = "PiedraHondaVuelo"
	p.desde = desde_
	p.hasta = hasta_
	p.malla = malla_
	p.escala = escala_
	var plano: float = Vector2(hasta_.x - desde_.x, hasta_.z - desde_.z).length()
	p.alto = alto_ if alto_ >= 0.0 else ALTO_BASE + ALTO_POR_U * plano
	var mi := MeshInstance3D.new()
	mi.name = "Piedra"
	mi.mesh = malla_
	mi.material_override = material
	p.cuerpo = mi
	padre.add_child(p, true)
	return p


func _ready() -> void:
	global_position = desde
	add_child(cuerpo)
	_puntos = malla.get_faces()
	var d := Vector3(hasta.x - desde.x, 0.0, hasta.z - desde.z)
	_dura = maxf(0.05, dura_pedida if dura_pedida > 0.0 else d.length() / VEL)
	if d.length() > 0.001:
		_dir = d.normalized()
	_q = Basis(Vector3.UP, atan2(-_dir.z, _dir.x)).get_rotation_quaternion()     # el largo (X) en la marcha
	if _hay_mundo() and Choques.LANZABLES:
		choca_en = Choques.muro_en_vuelo(desde, hasta, alto)
	if not choca_en.is_empty():
		# El punto de Choques ya está dentro del muro: se para un muestreo (0,1 u) y media piedra antes.
		_u_choque = maxf(0.0, float(choca_en["u"]) - (0.1 + _largo() * 0.5) / maxf(d.length(), 0.01))
	_estela = EstelaFlecha3D.crear(_largo() * 0.4, ESTELA_LARGO, ESTELA_ANCHO, EstelaFlecha3D.COLOR_DEFECTO, ESTELA_ALFA)
	_estela.visible = false
	add_child(_estela)
	_orientar()
	_sombra = SombraContacto3D.poner(self, 1.0, 1.0, 0.0, SOMBRA_ALFA)     # tamaño y sitio los pone _sombrear
	_sombra.top_level = true
	_sombrear()


func _process(delta: float) -> void:
	avanzar(delta)


func avanzar(delta: float) -> void:
	if fase == IDA:
		return
	_t += delta
	_vivo += delta
	_paso(delta)
	_sombrear()


func _paso(delta: float) -> void:
	match fase:
		VUELO:
			_volar(delta)
		CAE:
			_caer(delta)
		BOTE:
			var k: float = clampf(_t / T_BOTE, 0.0, 1.0)
			_q = Quaternion(_eje(), GIRO * 0.6 * delta) * _q
			_orientar()
			var p: Vector3 = _a.lerp(_b, k)
			p.y += 4.0 * BOTE_ALTO * k * (1.0 - k) - _bajo()
			global_position = p
			if k >= 1.0:
				_pasar(RUEDA)
				_a = _b
				_b = _destino(_a, RUEDA_LARGO)
		RUEDA:
			var k2: float = clampf(_t / T_RUEDA, 0.0, 1.0)
			var avance: float = 1.0 - (1.0 - k2) * (1.0 - k2)      # va frenando
			var llano: Quaternion = Basis(Vector3.UP, atan2(-_dir.z, _dir.x)).get_rotation_quaternion()     # tumbada: el lado corto, abajo
			_q = Quaternion(_eje(), GIRO * 0.5 * (1.0 - k2) * delta) * _q
			_q = _q.slerp(llano, k2 * k2)
			_orientar()
			var p2: Vector3 = _a.lerp(_b, avance)
			p2.y -= _bajo()                                          # apoyada, se gire como se gire
			global_position = p2
			if k2 >= 1.0:
				_pasar(QUIETA)
		QUIETA:
			if _t >= T_QUIETA:
				_pasar(HUNDE)
				_a = global_position
		HUNDE:
			var k3: float = clampf(_t / T_HUNDE, 0.0, 1.0)
			global_position = _a + Vector3.DOWN * _largo() * k3
			if k3 >= 1.0:
				_pasar(IDA)
				fin.emit()
				queue_free()


## La mancha, en el suelo bajo la piedra (al hundirse se va).
func _sombrear() -> void:
	_sombra.visible = fase < HUNDE
	var p: Vector3 = global_position
	var suelo: float = Terreno3D.y_pies(Terreno3D.celda_de(p)) if _hay_mundo() else hasta.y
	_sombra.global_transform = Transform3D(Basis.from_scale(Vector3(_largo() * 2.3, 1.0, _largo() * 1.9)), Vector3(p.x, suelo + 0.02, p.z))


func _volar(delta: float) -> void:
	_q = Quaternion(_eje(), GIRO * delta) * _q
	_orientar()
	var u: float = clampf(_t / _dura, 0.0, 1.0)
	if not choca_en.is_empty() and u >= _u_choque:
		global_position = _en_arco(_u_choque)
		_contacto()
		_pasar(CAE)
		_a = global_position
		var c: Vector2i = choca_en["celda"]
		_b = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		return
	var p: Vector3 = _en_arco(u)
	var marcha: Vector3 = p - global_position
	global_position = p
	# La cola sale cuando ya cabe entera detrás: así no cruza la cara de quien tira.
	_estela.visible = p.distance_to(desde) > ESTELA_LARGO + _largo()
	if marcha.length() > 0.001:
		_estela.look_at(p + marcha, Vector3.UP if absf(marcha.normalized().y) < 0.99 else Vector3.RIGHT)
	if u >= 1.0:
		_contacto()
		_empezar_bote(Vector3(hasta.x, hasta.y, hasta.z), BOTE_LARGO)


func _en_arco(u: float) -> Vector3:
	var p: Vector3 = desde.lerp(hasta - Vector3.UP * _bajo(), u)
	p.y += 4.0 * alto * u * (1.0 - u)
	return p


## Tras chocar: cae acelerando hacia la última casilla libre.
func _caer(delta: float) -> void:
	_q = Quaternion(_eje(), -GIRO * 0.4 * delta) * _q
	_orientar()
	var suelo: float = _b.y - _bajo()
	var total: float = sqrt(maxf(2.0 * (_a.y - suelo), 0.02) / G_CAIDA)
	var k: float = clampf(_t / total, 0.0, 1.0)
	global_position = Vector3(lerpf(_a.x, _b.x, k), lerpf(_a.y, suelo, k * k), lerpf(_a.z, _b.z, k))
	if k >= 1.0:
		_polvo(_b)
		_empezar_bote(_b, 0.0)


func _empezar_bote(suelo: Vector3, largo: float) -> void:
	_pasar(BOTE)
	_a = suelo
	_b = _destino(suelo, largo)


## `largo` u por delante de `p`, o el propio `p` si hay un muro o un escalón.
func _destino(p: Vector3, largo: float) -> Vector3:
	if largo <= 0.0 or (not choca_en.is_empty()):
		return p
	var q: Vector3 = p + _dir * largo
	if not _hay_mundo():
		return q
	var c: Vector2i = Terreno3D.celda_de(q)
	if not Choques.muro_en_vuelo(p, q, BOTE_ALTO).is_empty() or absf(Terreno3D.y_pies(c) - p.y) > BOTE_ALTO:
		return p
	q.y = Terreno3D.y_pies(c)
	return q


func _contacto() -> void:
	if _estela != null:
		_estela.queue_free()
		_estela = null
	toca.emit(global_position)
	_polvo(global_position + Vector3.UP * _bajo())
	Sfx3D.play(self, "golpe_piedra")


func _polvo(p: Vector3) -> void:
	VfxPuzle3D.polvo(get_parent() as Node3D, p, 0.18)


func _pasar(f: int) -> void:
	fase = f
	_t = 0.0


func _orientar() -> void:
	var k: float = escala * lerpf(1.0, AUMENTO, clampf(_vivo / T_CRECE, 0.0, 1.0))
	cuerpo.basis = Basis(_q) * Basis.from_scale(Vector3.ONE * k)


## Lo que baja la malla desde su centro tal como está girada (negativo).
func _bajo() -> float:
	var y: float = 0.0
	for v in _puntos:
		y = minf(y, (cuerpo.basis * v).y)
	return y


func _largo() -> float:
	return malla.get_aabb().size.x * escala * AUMENTO


func _eje() -> Vector3:
	return Vector3.UP.cross(_dir).normalized()


func _hay_mundo() -> bool:
	return Terreno3D.fuente != null and Terreno3D.hay_mundo()
