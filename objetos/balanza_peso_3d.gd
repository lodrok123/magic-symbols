extends "res://objetos/bandeja_peso_3d.gd"
## 25/12/2026 · LA BALANZA (lámina «La rampa del aserradero»): el dibujo de una placa de peso con `bandeja=` de dos casillas y `balanza=si`. Dos platos, una cruz dorada con su pesa
## y un fiel: con peso solo en un lado, ese plato baja y el otro sube; con el mismo en los dos, se nivela y el fiel se enciende. La cuenta y la señal son las del `Pulsador3D`;
## aquí cada plato mira lo que tiene con la cuenta común (`Peso.en_casilla`). Lo que está encima sube y baja con su plato como en la bandeja (hereda de ella). Se usa con `preload`.
## MODELOS (`res://arte/bosque03/`, sin escalar; si no existe el .glb, primitiva): `as_balanza_marco` (origen: en el suelo, en medio de los dos platos), `as_balanza_cruz` (origen en
## su eje de giro), `as_balanza_fiel` (origen en su eje), `as_balanza_plato` (se instancia dos veces; origen en el centro a ras de la tabla). Los tirantes son siempre primitivas.

const CARPETA: String = "res://arte/bosque03/"
const NIVEL_PLATO: float = 0.30              ## u: altura de los platos nivelados
const VAIVEN: float = 0.26                   ## u que baja el cargado y sube el vacío
const LADO_PLATO: float = 2.2
const Z_POSTES: float = -1.30                ## al norte de los platos: desde la cámara no los tapa
const X_POSTES: float = 2.36                 ## a cada lado del centro
const Y_CRUZ: float = 2.20
const BRAZO: float = 1.15                    ## del eje al tirante de cada plato (media casilla)
const Z_CRUZ: float = -1.14
const FAROL_MARCO := Vector3(2.36, 2.0, -0.62)     ## la luz de cada farol de `as_balanza_marco` (a los dos lados)
const Y_FIEL: float = 0.30
const Z_FIEL: float = -0.98
const ALTO_FIEL: float = 1.55
const GIRO_FIEL: float = 0.36                ## rad
const SONIDO_NIVELADA: String = "compuerta_tope"

var encendida: bool = false                  ## mismo peso en los dos platos (las pruebas)
var inclinacion: float = 0.0                 ## 1 = cargada a la izquierda (oeste), -1 = a la derecha, 0 = nivelada
var _platos: Array[Node3D] = []
var _cruz: Node3D = null
var _fiel: Node3D = null
var _pesa: Node3D = null
var _tirantes: Array[MeshInstance3D] = []
var _centros: Array[Vector3] = []            ## el centro de cada plato, local
var _medio_b := Vector3.ZERO
var _meta: float = 0.0
var _mat_fiel: StandardMaterial3D = null
var _mats_modelo: Array[StandardMaterial3D] = []     ## copias de los materiales de `as_balanza_fiel`: se encienden
var _luz_fiel: OmniLight3D = null


func montar(celdas: Array, centro: Vector2i, p_pide: int) -> void:
	pide = maxi(1, p_pide)
	_celdas = celdas.duplicate()
	_celdas.sort()                            # primero el oeste
	var s: float = Terreno3D.casilla
	for c: Vector2i in _celdas:
		_centros.append(Vector3(float(c.x - centro.x) * s, 0.0, float(c.y - centro.y) * s))
	_medio_b = (_centros[0] + _centros[1]) * 0.5
	_mitad = Vector2.ONE * LADO_PLATO * 0.5
	_montar_marco()
	_montar_platos()
	_montar_cruz()
	_montar_fiel()
	for i in 4:
		var b := BoxMesh.new()
		b.size = Vector3(0.05, 1.0, 0.05)
		_tirantes.append(_malla(self, b, Vector3.ZERO, Geo.material(Color(0.30, 0.26, 0.22))))
	_poner(0.0)


func _modelo(nombre: String, padre: Node3D, pos: Vector3) -> Node3D:
	var ruta: String = CARPETA + nombre + ".glb"
	if not ResourceLoader.exists(ruta):
		return null
	var escena: PackedScene = load(ruta) as PackedScene
	var n: Node3D = escena.instantiate() as Node3D if escena != null else null
	if n != null:
		n.position = pos
		padre.add_child(n)
	return n


func _montar_marco() -> void:
	if _modelo("as_balanza_marco", self, _medio_b) != null:
		for x in [-1.0, 1.0]:
			var luz := OmniLight3D.new()
			luz.light_color = Color(1.0, 0.64, 0.3)
			luz.light_energy = 1.5
			luz.omni_range = Terreno3D.casilla * 2.2
			luz.position = _medio_b + FAROL_MARCO * Vector3(float(x), 1.0, 1.0)
			add_child(luz)
		return
	var marco := Node3D.new()
	marco.name = "marco"
	marco.position = _medio_b
	add_child(marco)
	var madera: Material = Geo.material(Color(0.27, 0.15, 0.07))
	var oro: Material = _oro(0.3)
	for x in [-1.0, 1.0]:
		Geo.caja(marco, Vector3(0.24, Y_CRUZ + 0.34, 0.24), Vector3(float(x) * X_POSTES, (Y_CRUZ + 0.34) * 0.5, Z_POSTES), madera)
		Geo.caja(marco, Vector3(0.34, 0.16, 0.34), Vector3(float(x) * X_POSTES, 0.08, Z_POSTES), Geo.comun("piedra"))
	Geo.caja(marco, Vector3(X_POSTES * 2.0 + 0.5, 0.18, 0.28), Vector3(0.0, Y_CRUZ + 0.40, Z_POSTES), madera)
	Geo.caja(marco, Vector3(0.09, 0.34, 0.09), Vector3(0.0, Y_CRUZ + 0.17, Z_POSTES + 0.06), oro)        # de donde cuelga la cruz
	# El marco dorado en el suelo: dos huecos iguales.
	var medio_x: float = BRAZO + LADO_PLATO * 0.5 + 0.09
	var medio_z: float = LADO_PLATO * 0.5 + 0.09
	for z in [-1.0, 1.0]:
		Geo.caja(marco, Vector3(medio_x * 2.0, 0.07, 0.11), Vector3(0.0, 0.04, float(z) * medio_z), oro)
	for x in [-medio_x, 0.0, medio_x]:
		Geo.caja(marco, Vector3(0.11, 0.07, medio_z * 2.0), Vector3(float(x), 0.04, 0.0), oro)


func _montar_platos() -> void:
	for i in 2:
		var p := Node3D.new()
		p.name = "plato_%d" % i
		p.position = _centros[i] + Vector3.UP * NIVEL_PLATO
		add_child(p)
		_platos.append(p)
		if _modelo("as_balanza_plato", p, Vector3.ZERO) != null:
			continue
		var madera: Material = Geo.material(Color(0.50, 0.30, 0.13))
		var oscura: Material = Geo.material(Color(0.22, 0.13, 0.07))
		var oro: Material = _oro(0.35)
		var n: int = 5
		var ancho: float = LADO_PLATO / float(n)
		for k in n:
			Geo.caja(p, Vector3(LADO_PLATO, 0.12, ancho - 0.03), Vector3(0.0, -0.06, -LADO_PLATO * 0.5 + ancho * (float(k) + 0.5)), madera)
		for z in [-1.0, 1.0]:
			Geo.caja(p, Vector3(LADO_PLATO + 0.04, 0.15, 0.1), Vector3(0.0, -0.06, float(z) * LADO_PLATO * 0.5), oro)
		for x in [-1.0, 1.0]:
			Geo.caja(p, Vector3(0.1, 0.15, LADO_PLATO - 0.1), Vector3(float(x) * LADO_PLATO * 0.5, -0.06, 0.0), oro)
		Geo.caja(p, Vector3(0.5, NIVEL_PLATO + VAIVEN, 0.5), Vector3(0.0, -0.1 - (NIVEL_PLATO + VAIVEN) * 0.5, 0.0), oscura)    # el vástago, que se mete en el suelo


func _montar_cruz() -> void:
	_cruz = Node3D.new()
	_cruz.name = "cruz"
	_cruz.position = _medio_b + Vector3(0.0, Y_CRUZ, Z_CRUZ)
	add_child(_cruz)
	var modelo: Node3D = _modelo("as_balanza_cruz", _cruz, Vector3.ZERO)
	if modelo != null:
		_pesa = modelo.find_child("pesa", true, false) as Node3D
		return
	var oro: Material = _oro(0.45)
	var oscuro: Material = Geo.material(Color(0.35, 0.22, 0.07))
	Geo.caja(_cruz, Vector3(BRAZO * 2.0 + 0.5, 0.17, 0.12), Vector3.ZERO, oro)
	for i in range(-10, 11):                                  # las marcas de la romana
		Geo.caja(_cruz, Vector3(0.025, 0.09, 0.02), Vector3(float(i) * 0.125, 0.0, 0.07), oscuro)
	for x in [-1.0, 1.0]:
		Geo.caja(_cruz, Vector3(0.14, 0.3, 0.16), Vector3(float(x) * (BRAZO + 0.25), 0.0, 0.0), oro)
	_pesa = Node3D.new()
	_cruz.add_child(_pesa)
	Geo.caja(_pesa, Vector3(0.3, 0.36, 0.24), Vector3(0.0, 0.02, 0.02), oro)


func _montar_fiel() -> void:
	_fiel = Node3D.new()
	_fiel.name = "fiel"
	_fiel.position = _medio_b + Vector3(0.0, Y_FIEL, Z_FIEL)
	add_child(_fiel)
	_mat_fiel = _oro(0.4)
	_luz_fiel = OmniLight3D.new()
	_luz_fiel.light_color = Color(1.0, 0.72, 0.3)
	_luz_fiel.omni_range = 2.6
	_luz_fiel.light_energy = 0.0
	_luz_fiel.position = Vector3(0.0, ALTO_FIEL, 0.3)
	_fiel.add_child(_luz_fiel)
	var m: Node3D = _modelo("as_balanza_fiel", _fiel, Vector3.ZERO)
	if m != null:
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i) as StandardMaterial3D
				if mat != null:
					var copia := mat.duplicate() as StandardMaterial3D
					mi.set_surface_override_material(i, copia)
					_mats_modelo.append(copia)
		return
	Geo.caja(_fiel, Vector3(0.09, ALTO_FIEL, 0.07), Vector3(0.0, ALTO_FIEL * 0.5, 0.0), _mat_fiel)
	var punta := PrismMesh.new()
	punta.size = Vector3(0.32, 0.38, 0.09)
	_malla(_fiel, punta, Vector3(0.0, ALTO_FIEL + 0.17, 0.0), _mat_fiel)
	var eje := SphereMesh.new()
	eje.radius = 0.13
	eje.height = 0.26
	_malla(_fiel, eje, Vector3.ZERO, _mat_fiel)


func poner_peso(p: int) -> void:
	_peso = maxi(0, p)
	_mirar_platos()


## Lo que hay en cada plato. Cambia la inclinación (con rebote corto al nivelarse) y enciende el fiel si los dos pesan lo mismo.
func _mirar_platos() -> void:
	if not is_inside_tree():
		return
	var a: int = Peso.en_casilla(get_tree(), _celdas[0])
	var b: int = Peso.en_casilla(get_tree(), _celdas[1])
	var meta: float = float(signi(a - b))
	var igual: bool = a == b and a > 0
	var quieta: bool = _edad < T_CARGA                        # ya estaba así al cargar: ni animación ni sonido
	if igual != encendida:
		encendida = igual
		_encender_fiel()
		if igual and not quieta:
			sonidos += 1
			Sfx.play(self, SONIDO_NIVELADA)
	if quieta:
		_meta = meta
		_poner(meta)
		return
	if meta == _meta:
		return
	_meta = meta
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_poner, inclinacion, meta, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _encender_fiel() -> void:
	_mat_fiel.emission_energy_multiplier = 2.6 if encendida else 0.4
	_mat_fiel.albedo_color = Color(1.0, 0.86, 0.5) if encendida else Color(0.9, 0.66, 0.22)
	_mat_fiel.emission = _mat_fiel.albedo_color
	_luz_fiel.light_energy = 1.6 if encendida else 0.0
	for m in _mats_modelo:
		m.emission_enabled = encendida
		m.emission = Color(1.0, 0.70, 0.26)
		m.emission_energy_multiplier = 1.8


func _poner(v: float) -> void:
	inclinacion = v
	for i in 2:
		_platos[i].position.y = NIVEL_PLATO + (-VAIVEN if i == 0 else VAIVEN) * v
	var ang: float = atan2(VAIVEN, BRAZO) * v
	_cruz.rotation.z = ang
	_fiel.rotation.z = GIRO_FIEL * v
	if _pesa != null:
		_pesa.position.x = -0.42 * v
	for i in 2:
		var signo: float = -1.0 if i == 0 else 1.0
		var arriba: Vector3 = _cruz.position + Vector3(signo * BRAZO * cos(ang), signo * BRAZO * sin(ang), 0.0)
		var k: int = 0
		for dx in [-0.78, 0.78]:
			var abajo: Vector3 = _platos[i].position + Vector3(float(dx), 0.0, -LADO_PLATO * 0.5)
			var d: Vector3 = abajo - arriba
			var t: MeshInstance3D = _tirantes[i * 2 + k]
			t.position = (arriba + abajo) * 0.5
			t.basis = Basis(Quaternion(Vector3.DOWN, d.normalized())) * Basis.from_scale(Vector3(1.0, d.length(), 1.0))
			k += 1


func _process(delta: float) -> void:
	_edad += delta
	_t_aros -= delta
	if _t_aros <= 0.0:
		_t_aros = CADA
		_mirar_platos()
	_llevar_lo_de_encima()


func _hay_tabla() -> bool:
	return _platos.size() == 2


func _alzado_en(g: Vector3) -> float:
	var alto: float = 0.0
	for i in 2:
		_medio = _centros[i]                                  # `_sobre` mira un rectángulo: el de este plato
		var k: float = _sobre(g)
		alto = maxf(alto, maxf(_platos[i].position.y + 0.015, 0.0) * k)
	return alto


func _oro(brillo: float) -> StandardMaterial3D:
	var m := _luz(Color(0.9, 0.66, 0.22))
	m.roughness = 0.4
	m.metallic = 0.25
	m.emission_energy_multiplier = brillo
	return m
