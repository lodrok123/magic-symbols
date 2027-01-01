extends Node3D
## El decorado de la sala: suelo, piezas, actores y marco. Solo pinta lo que le dicen.

const Plan = preload("plan.gd")
const Mundo = preload("mundo.gd")
const Dibujo = preload("dibujo.gd")
const MODELO = preload("res://arte/modelos/jugadora_intermedia_encaje.glb")
const C: float = Plan.CELDA
const ALTO_CAMARA: float = 24.0

var camara: Camera3D
var jugadora: Node3D
var caja: Node3D
var flecha: Node3D
var placa: MeshInstance3D
var brasero: MeshInstance3D
var cristal: MeshInstance3D
var _marcas: Dictionary = {}                      ## casilla -> Node3D (el marco del plan)
var _radio: Dictionary = {}                       ## casilla -> punto (hasta dónde llega Posición)
var _camino: Dictionary = {}                      ## casilla -> punto (por dónde vuela)
var _origen: Node3D
var _materiales: Dictionary = {}
var _reloj: float = 0.0


func _ready() -> void:
	_luz_y_camara()
	_suelo()
	_piezas()
	jugadora = Node3D.new()
	add_child(jugadora)
	var modelo: Node3D = MODELO.instantiate()
	modelo.scale = Vector3.ONE * 1.3
	jugadora.add_child(modelo)
	flecha = Node3D.new()
	add_child(flecha)
	for k in [-1, 1]:
		_cubo(flecha, Vector3(0.93, 0, k * 0.16), Vector3(0.5, 0.06, 0.1), "ffe09e", true).rotation.y = k * 0.76
	caja = Node3D.new()
	add_child(caja)
	_cubo(caja, Vector3.UP * 0.6, Vector3.ONE * 1.2, "c18951")
	for k in [-1, 1]:
		_cubo(caja, Vector3(k * 0.43, 0.6, 0), Vector3(0.13, 1.26, 1.26), "573e31")
		_cubo(caja, Vector3(0, 0.6, k * 0.43), Vector3(1.26, 1.26, 0.13), "654738")
	get_viewport().size_changed.connect(_encuadrar)
	_encuadrar()


func _luz_y_camara() -> void:
	camara = Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0c1920")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e2f1ff")
	env.ambient_light_energy = 0.75
	camara.environment = env
	add_child(camara)
	camara.current = true
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-56, -32, 0)
	sol.shadow_enabled = true
	add_child(sol)


## El panel tapa la izquierda: se corre la cámara para que la sala quede centrada en lo que sobra.
func _encuadrar() -> void:
	var tam: Vector2 = get_viewport().get_visible_rect().size
	camara.size = maxf(ALTO_CAMARA, 27.0 * tam.y / (tam.x - 300.0))
	var centro := Vector3(-150.0 * camara.size / tam.y, 1.0, 0.0)
	camara.position = centro + Vector3(0, 31, 24)
	camara.look_at_from_position(camara.position, centro)


func _suelo() -> void:
	var alturas: Dictionary = Mundo.alturas()
	for c: Vector2i in alturas:
		var h: float = float(alturas[c]) * Mundo.NIVEL_U
		var color: String = "39514d" if posmod(c.x + c.y, 2) == 1 else "425a54"
		if h > 0.0:
			_cubo(self, _en(c, h * 0.5 - 0.1), Vector3(2.28, h, 2.28), "495055")
			color = "839581" if int(alturas[c]) == 1 else "a9b58c"
		if Mundo.es_agua(c):
			color = "216485"
		_cubo(self, _en(c, h - 0.12), Vector3(2.27, 0.23, 2.27), color)
		if Mundo.MUROS.has(c):
			_cubo(self, _en(c, 1.5), Vector3(2.28, 3.0, 2.28), "665f57")
		_marcas[c] = _marco(1.02, 0.09)
		_radio[c] = _punto(0.22, "477571")
		_camino[c] = _punto(0.45, "ffe291")
	_origen = _marco(0.62, 0.07)


func _piezas() -> void:
	for k in [-1, 1]:
		_cubo(self, _en(Mundo.TECHO, 2.42) + Vector3(k, 0, 0), Vector3(0.15, 0.16, 2.2), "dba761")
		_cubo(self, _en(Mundo.TECHO, 2.42) + Vector3(0, 0, k), Vector3(2.2, 0.16, 0.15), "dba761")
	_cartel("TECHO", _en(Mundo.TECHO, 2.9))
	_cartel("AGUA", _en(Vector2i(-4, 3), 0.4), "82dcff")
	_cartel("I", _en(Vector2i(3, 1), 2.4))
	_cartel("II", _en(Mundo.CIMA, 5.6))
	placa = _cubo(self, _en(Mundo.PLACA, Mundo.NIVEL_U + 0.05), Vector3(1.7, 0.12, 1.7), "d3934b")
	_cartel("PLACA", _en(Mundo.PLACA, 2.7))
	_cubo(self, _en(Mundo.BRASERO, 0.8), Vector3(0.7, 1.6, 0.7), "624631")
	brasero = _cubo(self, _en(Mundo.BRASERO, 1.75), Vector3(1.2, 0.3, 1.2), "956348")
	_cartel("BRASERO", _en(Mundo.BRASERO, 2.7))
	cristal = _cubo(self, _en(Mundo.CIMA, 4.8), Vector3.ONE * 0.65, "ffe29a", true)


func _en(c: Vector2i, y: float) -> Vector3:
	return Vector3(c.x * C, y, c.y * C)


func _material(color: String, plano: bool = false, encima: bool = false) -> StandardMaterial3D:
	var clave: String = color + str(plano) + str(encima)
	if not _materiales.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color)
		m.no_depth_test = encima
		if plano:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materiales[clave] = m
	return _materiales[clave]


func _cubo(padre: Node3D, pos: Vector3, tam: Vector3, color: String, plano: bool = false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = tam
	n.mesh = malla
	n.material_override = _material(color, plano)
	padre.add_child(n)
	n.position = pos
	return n


func _cartel(texto: String, pos: Vector3, color: String = "ffe6a5") -> void:
	var l := Label3D.new()
	l.text = texto
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 42
	l.pixel_size = 0.011
	l.modulate = Color(color)
	l.outline_size = 10
	l.no_depth_test = true
	add_child(l)
	l.position = pos


func _marco(medio: float, grueso: float) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.visible = false
	for k in [-1, 1]:
		_cubo(m, Vector3(k * medio, 0, 0), Vector3(grueso, 0.05, medio * 2.0 + grueso), "a3ffb8", true)
		_cubo(m, Vector3(0, 0, k * medio), Vector3(medio * 2.0 + grueso, 0.05, grueso), "a3ffb8", true)
	return m


func _punto(tam: float, color: String) -> MeshInstance3D:
	var p := _cubo(self, Vector3.ZERO, Vector3(tam, 0.05, tam), color, true)
	p.visible = false
	return p


func _tinte(marco: Node3D, color: String, encima: bool = false) -> void:
	for n: MeshInstance3D in marco.get_children():
		n.material_override = _material(color, true, encima)


## El marco son exactamente las casillas del plan; el origen y el vuelo se marcan aparte, más pequeños.
func marcar(plan: Dictionary, estado: Dictionary, radio: int) -> void:
	var yo: Vector2i = estado["jugadora"]
	for c: Vector2i in _marcas:
		var en_marco: bool = (plan["casillas"] as Array).has(c)
		# Lo que cierra el paso no se pisa: su marco va al pie, por encima de las rocas.
		var pie: bool = en_marco and bool(plan["bloquea"])
		var y: float = (float(plan["base"]) if pie else Mundo.altura(estado, c)) * Mundo.NIVEL_U + 0.14
		var marco: Node3D = _marcas[c]
		marco.visible = en_marco
		marco.position = _en(c, y)
		if marco.visible:
			_tinte(marco, "ff796d" if not plan["vale"] else "ffe291", pie)
		_radio[c].visible = radio > 0 and not marco.visible and Vector2(c - yo).length() <= radio + 0.001
		_radio[c].position = _en(c, y)
		_camino[c].visible = plan["vale"] and (plan["recorrido"] as Array).has(c) and not marco.visible
		_camino[c].position = _en(c, y)
	var o: Vector2i = plan["origen"]
	_origen.visible = _marcas.has(o) and not (plan["casillas"] as Array).has(o)
	_origen.position = _en(o, Mundo.altura(estado, o) * Mundo.NIVEL_U + 0.16)
	_tinte(_origen, "ffe291" if plan["vale"] else "ff796d")
	placa.material_override = _material("59dfae" if estado["caja"] == Mundo.PLACA else "d3934b")


func marcadas() -> Array[Vector2i]:
	var salida: Array[Vector2i] = []
	for c: Vector2i in _marcas:
		if _marcas[c].visible:
			salida.append(c)
	return salida


## La cara de arriba de un pilar: marca dónde se pisa (el toy es roca irregular).
func tapas(padre: Node3D, plan: Dictionary) -> void:
	for c: Vector2i in plan["casillas"]:
		var y: float = (float(plan["base"]) + float(plan["sube"])) * Mundo.NIVEL_U - 0.07
		var t := _cubo(padre, _en(c, float(plan["base"]) * Mundo.NIVEL_U), Vector3(2.1, 0.13, 2.1), "af8a65")
		t.create_tween().tween_property(t, "position:y", y, 0.4)


func colocar_actores(estado: Dictionary, mirada: int, dt: float) -> void:
	_reloj += minf(dt, 0.1)
	for par in [[jugadora, estado["jugadora"]], [caja, estado["caja"]]]:
		var n: Node3D = par[0]
		var c: Vector2i = par[1]
		var meta: float = Mundo.altura(estado, c) * Mundo.NIVEL_U
		var p: Vector3 = n.position
		var y: float = move_toward(p.y, meta, dt * (5.0 if meta > p.y else 9.0))
		n.position = Vector3(p.x, y, p.z).move_toward(_en(c, y), dt * 16.0)
	jugadora.rotation.y = PI / 2.0 - mirada * PI / 2.0
	flecha.position = jugadora.position + Vector3.UP * 0.16
	flecha.rotation.y = -mirada * PI / 2.0
	cristal.visible = estado["jugadora"] != Mundo.CIMA
	cristal.rotation.y = _reloj


func encender(si: bool) -> void:
	brasero.material_override = _material("ff872e" if si else "956348", si)


## La casilla bajo el ratón, mirando la altura real de cada una; si ninguna, se queda la de antes.
func casilla_en(punto: Vector2, estado: Dictionary, antes: Vector2i) -> Vector2i:
	var desde: Vector3 = camara.project_ray_origin(punto)
	var hacia: Vector3 = camara.project_ray_normal(punto)
	var mejor: float = INF
	var salida: Vector2i = antes
	for c: Vector2i in _marcas:
		var y: float = Mundo.altura(estado, c) * Mundo.NIVEL_U
		var toca: Variant = Plane(Vector3.UP, y).intersects_ray(desde, hacia)
		if toca == null:
			continue
		var d: Vector3 = (toca as Vector3) - _en(c, y)
		if maxf(absf(d.x), absf(d.z)) <= C * 0.5 and desde.distance_to(toca) < mejor:
			mejor = desde.distance_to(toca)
			salida = c
	return salida
