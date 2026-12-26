extends Node3D
## 25/12/2026 · EL CARRO DE TABLONES (lámina «La rampa del aserradero»): el dibujo de una roca empujable con `aspecto=carro` (`BloqueEmpujable3D`). Solo dibuja: el peso, las
## casillas, la colisión y las reglas son los de la roca. Pequeña = una capa de tablones; mediana = cuatro, más grande. Atascado: hundido, con sus roderas y su charco.
## Se usa con `preload` (sin class_name).
## MODELOS: si existe `res://arte/bosque03/as_carro_ligero.glb` (o `as_carro_cargado.glb`) se usa en vez de las primitivas: mira a -Z, tirador en +Z, origen en el suelo y
## en el centro; nodos `rueda_1`..`rueda_4` con el origen en su centro y el eje de giro en X. Sin escalar.

const CARPETA: String = "res://arte/bosque03/"
const Cuestas = preload("res://mundo/cuestas_3d.gd")
## Medidas de las primitivas: ancho (X) y largo (Z) de la caja, suelo y alto de la caja, radio de rueda y capas de tablones.
const LIGERO: Dictionary = {"modelo": "as_carro_ligero", "ancho": 1.0, "largo": 1.35, "suelo": 0.28, "pared": 0.34, "radio": 0.30, "capas": 1, "tablas": 3}
const CARGADO: Dictionary = {"modelo": "as_carro_cargado", "ancho": 1.25, "largo": 1.55, "suelo": 0.34, "pared": 0.42, "radio": 0.36, "capas": 4, "tablas": 4}
const CAPA: float = 0.22                    ## u: alto de una capa de tablones
const MIRA_INICIAL: Vector2i = Vector2i(1, 0)      ## parado al cargar, de costado a la cámara: se ven las dos ruedas y el tirador
const VEL_GIRO: float = 8.0                 ## rad/s: un cuarto de vuelta en ~0,2 s
const CADA_INTENTO: float = 0.6             ## s entre dos sacudidas del atascado mientras se insiste
const HUNDIDO: float = 0.14                 ## u que se hunde el atascado
const HUNDIDO_BARRO: float = 0.06           ## con `as_barro`, que ya tapa la base de las ruedas
const SONIDO_INTENTO: String = "golpe_sordo"
const TONO_INTENTO: float = 0.62            ## grave

var intentos: int = 0                       ## sacudidas del atascado (las pruebas)
var atascado: bool = false
var _cfg: Dictionary = LIGERO
var _giro: Node3D = null                    ## hacia dónde mira
var _cuerpo: Node3D = null                  ## el carro: se inclina en la rampa y se balancea
var _ruedas: Array[Node3D] = []
var _radios: PackedFloat32Array = []
var _yaw: float = 0.0
var _antes := Vector3.INF
var _t_intento: float = 0.0

static var _mats: Dictionary = {}


var _hundido: float = HUNDIDO

func montar(grande: bool, p_atascado: bool) -> void:
	_cfg = CARGADO if grande else LIGERO
	atascado = p_atascado
	name = "carro"
	_giro = Node3D.new()
	_giro.name = "giro"
	_yaw = _angulo(MIRA_INICIAL)
	_giro.rotation.y = _yaw
	add_child(_giro)
	_cuerpo = Node3D.new()
	_cuerpo.name = "cuerpo"
	_giro.add_child(_cuerpo)
	if not _poner_modelo():
		_poner_primitivas()
	if atascado:
		_cuerpo.position.y = -_hundido
		_poner_barro()


func _poner_modelo() -> bool:
	var ruta: String = CARPETA + String(_cfg["modelo"]) + ".glb"
	if not ResourceLoader.exists(ruta):
		return false
	var escena: PackedScene = load(ruta) as PackedScene
	var n: Node3D = escena.instantiate() as Node3D if escena != null else null
	if n == null:
		return false
	_cuerpo.add_child(n)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for i in range(1, 5):
		var r: Node3D = n.find_child("rueda_%d" % i, true, false) as Node3D
		if r != null:
			var alto: float = 0.0
			var p: Node3D = r
			while p != null and p != _cuerpo:
				alto = (p.transform * Vector3(0.0, alto, 0.0)).y
				p = p.get_parent() as Node3D
			_ruedas.append(r)
			_radios.append(maxf(alto, 0.1))
	return true


func _poner_primitivas() -> void:
	var ancho: float = _cfg["ancho"]
	var largo: float = _cfg["largo"]
	var suelo: float = _cfg["suelo"]
	var pared: float = _cfg["pared"]
	var radio: float = _cfg["radio"]
	var madera: Material = _mat("caja", Color(0.48, 0.26, 0.11))
	var borde: Material = _mat("borde", Color(0.68, 0.42, 0.19))
	var hierro: Material = _mat("hierro", Color(0.34, 0.36, 0.40))
	var oro: Material = _mat("oro", Color(0.86, 0.62, 0.22), 0.25)
	_caja(_cuerpo, Vector3(ancho, pared, largo), Vector3(0.0, suelo + pared * 0.5, 0.0), madera)
	for y in [suelo + 0.04, suelo + pared - 0.03]:          # los dos cercos
		_caja(_cuerpo, Vector3(ancho + 0.06, 0.07, largo + 0.06), Vector3(0.0, float(y), 0.0), borde)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:                                # cantoneras
			_caja(_cuerpo, Vector3(0.11, pared + 0.04, 0.11), Vector3(float(x) * ancho * 0.5, suelo + pared * 0.5, float(z) * largo * 0.5), hierro)
		for g in [-0.72, 0.72]:                              # las hachas cruzadas del aserradero, en cada costado
			var h := _caja(_cuerpo, Vector3(0.03, pared * 0.72, 0.07), Vector3(float(x) * (ancho * 0.5 + 0.035), suelo + pared * 0.5, 0.0), oro)
			h.rotation.x = float(g)
	# Ruedas: cuatro, por fuera de la caja.
	var i: int = 0
	for z in [-1.0, 1.0]:
		for x in [-1.0, 1.0]:
			i += 1
			var r := Node3D.new()
			r.name = "rueda_%d" % i
			r.position = Vector3(float(x) * (ancho * 0.5 + 0.10), radio, float(z) * (largo * 0.5 - radio * 0.7))
			_cuerpo.add_child(r)
			_rueda(r, radio, hierro, borde, oro)
			_ruedas.append(r)
			_radios.append(radio)
	# El tirador, detrás (+Z).
	var y_tirador: float = suelo + pared + 0.16
	for x in [-1.0, 1.0]:
		var brazo := _caja(_cuerpo, Vector3(0.07, 0.07, 0.44), Vector3(float(x) * ancho * 0.36, y_tirador - 0.09, largo * 0.5 + 0.12), hierro)
		brazo.rotation.x = -0.42
	_cilindro(_cuerpo, 0.055, ancho * 0.9, Vector3(0.0, y_tirador, largo * 0.5 + 0.31), hierro).rotation.z = PI * 0.5
	_poner_carga(ancho, largo, suelo + pared, int(_cfg["capas"]), int(_cfg["tablas"]))


## Los tablones atados: capas de tablones a lo largo, alternando dos tonos, y dos cuerdas que los abrazan.
func _poner_carga(ancho: float, largo: float, base: float, capas: int, tablas: int) -> void:
	var claro: Array = [_mat("tabla_a", Color(0.86, 0.60, 0.30)), _mat("tabla_b", Color(0.72, 0.47, 0.22))]
	var testa: Material = _mat("testa", Color(0.95, 0.76, 0.46))
	var cuerda: Material = _mat("cuerda", Color(0.93, 0.82, 0.55), 0.12)
	var w: float = (ancho - 0.08) / float(tablas)
	var largo_tabla: float = largo - 0.12
	for k in capas:
		var y: float = base + CAPA * (float(k) + 0.5)
		for j in tablas:
			var x: float = -(ancho - 0.08) * 0.5 + w * (float(j) + 0.5)
			var z: float = 0.03 if (j + k) % 2 == 0 else -0.03
			_caja(_cuerpo, Vector3(w - 0.035, CAPA - 0.035, largo_tabla), Vector3(x, y, z), claro[(j + k) % 2])
			_caja(_cuerpo, Vector3(w - 0.07, CAPA - 0.07, 0.012), Vector3(x, y, z + largo_tabla * 0.5 + 0.006), testa)
	var alto: float = CAPA * float(capas)
	for z in [-largo * 0.24, largo * 0.24]:
		_caja(_cuerpo, Vector3(ancho - 0.04, 0.045, 0.07), Vector3(0.0, base + alto, float(z)), cuerda)
		for x in [-1.0, 1.0]:
			_caja(_cuerpo, Vector3(0.045, alto + 0.12, 0.07), Vector3(float(x) * (ancho * 0.5 - 0.03), base + alto * 0.5 - 0.06, float(z)), cuerda)


func _rueda(r: Node3D, radio: float, hierro: Material, madera: Material, oro: Material) -> void:
	var t := TorusMesh.new()
	t.inner_radius = radio - 0.085
	t.outer_radius = radio
	t.rings = 20
	t.ring_segments = 8
	var aro := _malla(r, t, Vector3.ZERO, madera)
	aro.rotation.z = PI * 0.5
	aro.scale = Vector3(1.0, 1.6, 1.0)
	for k in 3:                                              # radios: se les ve girar
		var radio_palo := _caja(r, Vector3(0.07, (radio - 0.05) * 2.0, 0.065), Vector3.ZERO, madera)
		radio_palo.rotation.x = float(k) * PI / 3.0
	_cilindro(r, 0.075, 0.2, Vector3.ZERO, oro).rotation.z = PI * 0.5


## El barro de `as_barro` (centro bajo el carro, roderas hacia +Z). Cuelga del padre del bloque, no del carro: sus roderas no son parte del obstáculo (la forma con la que
## choca la jugadora sale de las mallas del bloque).
func _poner_barro_modelo() -> bool:
	var ruta: String = CARPETA + "as_barro.glb"
	var bloque := get_parent() as Node3D
	if not ResourceLoader.exists(ruta) or bloque == null or bloque.get_parent() == null:
		return false
	var escena: PackedScene = load(ruta) as PackedScene
	var n: Node3D = escena.instantiate() as Node3D if escena != null else null
	if n == null:
		return false
	n.name = "barro_" + String(bloque.name)
	_hundido = HUNDIDO_BARRO
	_cuerpo.position.y = -_hundido
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat != null:                      # de noche el barro se lee como una mancha negra: un poco de luz propia, marrón
				var copia := mat.duplicate() as StandardMaterial3D
				copia.emission_enabled = true
				copia.emission = Color(0.22, 0.11, 0.04)
				copia.emission_energy_multiplier = 0.6
				mi.set_surface_override_material(i, copia)
	n.transform = Transform3D(Basis(Vector3.UP, _yaw), bloque.position)
	bloque.get_parent().add_child.call_deferred(n)
	return true


## Lo que no se mueve con el carro: el charco bajo las ruedas y las dos roderas que trae por detrás. Plano: no es obstáculo.
func _poner_barro() -> void:
	var barro := Node3D.new()
	barro.name = "barro"
	if _poner_barro_modelo():
		barro.free()
		return
	_giro.add_child(barro)
	var oscuro: Material = _mat("barro", Color(0.20, 0.10, 0.04), 0.14, 0.3)
	var charco: Material = _mat("charco", Color(0.28, 0.36, 0.46), 0.3, 0.05)
	var monton: Material = _mat("monton", Color(0.55, 0.31, 0.11), 0.34, 0.25)
	var ancho: float = _cfg["ancho"]
	var largo: float = _cfg["largo"]
	_disco(barro, ancho * 0.95, 0.012, Vector3(0.0, 0.012, 0.0), oscuro).scale = Vector3(1.0, 1.0, 1.15)
	_disco(barro, ancho * 0.52, 0.012, Vector3(0.22, 0.02, -0.3), charco)
	for k in 11:                                            # salpicones de barro alrededor, en corro
		var a: float = float(k) * TAU / 11.0 + 0.3
		var bola := SphereMesh.new()
		bola.radius = 0.09 + 0.05 * float(k % 3)
		bola.height = bola.radius * 1.1
		bola.radial_segments = 8
		bola.rings = 4
		_malla(barro, bola, Vector3(cos(a) * ancho * 0.92, 0.02, sin(a) * ancho * 1.06), monton)
	for x in [-1.0, 1.0]:
		var cx: float = float(x) * (ancho * 0.5 + 0.10)
		_caja(barro, Vector3(0.26, 0.02, 1.5), Vector3(cx, 0.016, largo * 0.5 + 0.7), oscuro)
		_caja(barro, Vector3(0.09, 0.02, 1.4), Vector3(cx, 0.028, largo * 0.5 + 0.7), charco)
		for k in [-1.0, 1.0]:                                # barro amontonado contra cada rueda
			var e := SphereMesh.new()
			e.radius = 0.27
			e.height = 0.34
			e.radial_segments = 10
			e.rings = 5
			var z: float = float(k) * (largo * 0.5 - float(_cfg["radio"]) * 0.7)
			_malla(barro, e, Vector3(cx, 0.02, z + 0.12), monton)
			_malla(barro, e, Vector3(cx - float(x) * 0.04, 0.0, z - 0.2), monton).scale = Vector3(0.75, 0.8, 0.75)


## El intento de empujar el atascado: se balancea y vuelve, las ruedas patinan, salta barro y suena grave. Como mucho una vez cada CADA_INTENTO.
func intento(dir: Vector2i) -> void:
	if _t_intento > 0.0 or not is_inside_tree():
		return
	_t_intento = CADA_INTENTO
	intentos += 1
	var d := Vector3(float(dir.x), 0.0, float(dir.y))
	var local: Vector3 = d.rotated(Vector3.UP, -_yaw)
	var tw: Tween = create_tween()
	tw.tween_property(_cuerpo, "position", local * 0.11 + Vector3(0.0, -_hundido + 0.03, 0.0), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_cuerpo, "rotation", Vector3(local.z * 0.05, 0.0, -local.x * 0.05), 0.14)
	tw.tween_property(_cuerpo, "position", Vector3(0.0, -_hundido - 0.02, 0.0), 0.16).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_cuerpo, "rotation", Vector3.ZERO, 0.16)
	tw.tween_property(_cuerpo, "position", Vector3(0.0, -_hundido, 0.0), 0.1)
	for i in _ruedas.size():
		create_tween().tween_property(_ruedas[i], "rotation:x", _ruedas[i].rotation.x - TAU * 0.8, 0.38).set_ease(Tween.EASE_OUT)
	var bloque: Node3D = get_parent() as Node3D
	if bloque != null and bloque.get_parent() is Node3D:
		var lado := Vector3(-d.z, 0.0, d.x)
		for k in [-0.55, 0.55]:
			preload("res://presentacion/feedback_objeto_3d.gd").rafaga(bloque.get_parent() as Node3D, global_position - d * 0.6 + lado * float(k) + Vector3(0.0, 0.12, 0.0), "polvo", Color(0.22, 0.12, 0.05), 9, 0.8)
	Sfx.play(self, SONIDO_INTENTO, TONO_INTENTO)


func _process(delta: float) -> void:
	_t_intento -= delta
	var bloque := get_parent() as BloqueEmpujable3D
	if bloque == null or atascado:
		return
	if bloque.moviendo and bloque._dir != Vector2i.ZERO:
		_yaw = _angulo(bloque._dir)
	_giro.rotation.y += clampf(angle_difference(_giro.rotation.y, _yaw), -VEL_GIRO * delta, VEL_GIRO * delta)
	var aqui: Vector3 = bloque.position
	if _antes != Vector3.INF:
		var recorrido: float = Vector2(aqui.x - _antes.x, aqui.z - _antes.z).length()
		if recorrido < 0.6:                                  # más es que ha vuelto a formarse en su casilla: no ha rodado
			for i in _ruedas.size():
				_ruedas[i].rotation.x = fposmod(_ruedas[i].rotation.x - recorrido / _radios[i], TAU)
	_antes = aqui
	# En la cuesta se inclina con ella (solo el dibujo).
	var meta: float = 0.0
	if Cuestas.activo:
		var f := Vector3(0.0, 0.0, -0.5).rotated(Vector3.UP, _giro.rotation.y)
		var sube: float = Cuestas.altura(bloque.position + f) - Cuestas.altura(bloque.position - f)
		if absf(sube) < 0.6:
			meta = atan2(sube, 1.0)
	_cuerpo.rotation.x = move_toward(_cuerpo.rotation.x, meta, 1.2 * delta)


static func _angulo(dir: Vector2i) -> float:
	return atan2(float(-dir.x), float(-dir.y))


static func _mat(nombre: String, color: Color, brillo: float = 0.16, rugoso: float = 0.85) -> StandardMaterial3D:
	if _mats.has(nombre):
		return _mats[nombre]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugoso
	if brillo > 0.0:                                         # un poco de luz propia: de noche se sigue leyendo
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = brillo
	_mats[nombre] = m
	return m


static func _malla(padre: Node3D, malla: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = mat
	m.position = pos
	padre.add_child(m)
	return m


static func _caja(padre: Node3D, tam: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	return _malla(padre, b, pos, mat)


static func _cilindro(padre: Node3D, radio: float, alto: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radio
	c.bottom_radius = radio
	c.height = alto
	c.radial_segments = 12
	c.rings = 1
	return _malla(padre, c, pos, mat)


static func _disco(padre: Node3D, radio: float, alto: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	return _cilindro(padre, radio, alto, pos, mat)
