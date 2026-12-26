extends Node3D

## 22/12/2026 · LA BÁSCULA (Pablo: «puzzles que aprovechen sistemas de pesos y rampas»). Una bandeja de madera de varias casillas en un marco de piedra: el dibujo de una placa de
## peso grande (`Pulsador3D` con `bandeja=`). La cuenta y las señales son las de la placa de peso: aquí solo se dibuja. Se usa con `preload` (sin class_name).
## 24/12/2026 (Pablo dejó un peso y no supo que faltaba otro: «si hay en el peso un movimiento visible y un encaje mecánico visualmente funcionaría»):
##   · la bandeja vacía sobresale ALZA y baja un escalón por unidad de peso, con un rebote, hasta quedar a ras; lo que lleva encima (y la jugadora) baja con ella, solo el dibujo;
##   · un hueco redondo por casilla, con un aro que se enciende en la casilla que de verdad tiene algo encima;
##   · en la esquina noroeste, un poste con `pide` muescas y un contrapeso de hierro que baja una muesca por peso y encaja en su base con el último;
##   · las piedras del borde sur, grandes, para contarlas desde la cámara.
## 25/12/2026 (Pablo: parecía una interfaz; «lo que se empuja es redondo y encaja en un hueco redondo»): fuera aros, piedras-lámpara, muescas encendidas y cajas. Ahora, una CUNA
## de madera (`ca_placa`) por casilla, cuyas tablas bajan con el peso, y en la esquina suroeste un POSTE CON DIAL (`cb_tope_dial`): la aguja va de la izquierda (vacía) a la marca clara del
## peso pedido, con un golpe por cada unidad. Lo de arriba (24/12) queda solo de respaldo si faltan esos modelos.

const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const Peso = preload("res://nucleo/peso_3d.gd")
const CADA: float = 0.1                       ## s entre dos miradas a lo que pesa en cada casilla
const ALZA: float = 0.30                     ## u: altura de la tabla vacía sobre el suelo
const FONDO: float = 0.04                    ## u: llena, a ras del marco
const MARCO: float = 0.16
const ALTO_MARCO: float = 0.07               ## u que asoma el marco de piedra
const COLOR_APAGADA: Color = Color(0.62, 0.60, 0.55)
const COLOR_ENCENDIDA: Color = Color(1.0, 0.36, 0.10)
const COLOR_HUECO: Color = Color(0.74, 0.72, 0.66)      ## muesca vacía: clara, se cuenta de noche
const ALTO_POSTE: float = 1.8
const Y_ARRIBA: float = 1.72                 ## el contrapeso sin peso
const Y_BASE: float = 0.24                   ## el contrapeso encajado
const T_BAJA: float = 0.2                    ## s de la caída de un escalón
const SONIDO_PESO: String = "golpe_sordo"
const SONIDO_ULTIMO: String = "compuerta_tope"
const T_CARGA: float = 0.5                   ## s tras montar en los que un peso ya puesto aparece sin animar ni sonar
const MARGEN_PIE: float = 0.3                ## casillas: banda del borde en la que lo de encima sube o baja poco a poco

const RUTA_CUNA: String = "res://arte/bosque03/ca_placa.glb"
const RUTA_DIAL: String = "res://arte/bosque03/cb_tope_dial.glb"
const ESCALA_CUNA: float = 0.93              ## la cuna (2,45) en una casilla de 2,3
const BASE_CUNA: float = 0.03
const CENTRO_CUNA_GLB: float = -0.099        ## u del modelo: lo hondo del cuenco respecto al origen
const CUNA_VACIA: float = 0.24               ## u sobre el suelo del fondo del cuenco sin peso (la tabla sobresale del marco)
const CUNA_LLENA: float = 0.02               ## llena: el canto de la tabla a ras del marco
const AGUJA_VACIA: float = 62.0              ## grados: a la izquierda
const AGUJA_PEDIDA: float = -40.0            ## grados: a la derecha, donde está la marca
const HUNDIDO_DIAL: float = 0.7              ## u del poste que se meten en el suelo: la esfera queda bajo las copas y su rollo no estorba

var pide: int = 1
var _tablas: Array[Node3D] = []              ## las tablas de las cunas (vacía = dibujo de respaldo, o la balanza)
var _aguja: Node3D = null
var _aguja_base := Basis.IDENTITY
var _tabla: Node3D = null
var _cerrojo: Node3D = null
var _marcas: Array[MeshInstance3D] = []      ## las piedras del borde sur
var _muescas: Array[MeshInstance3D] = []     ## de arriba abajo
var _huecos: Array[MeshInstance3D] = []      ## el aro de cada hueco, en el orden de `_celdas`
var _celdas: Array = []
var _t_aros: float = 0.0
var _pestillo: MeshInstance3D = null         ## la banda del contrapeso: se enciende encajado
var _medio := Vector3.ZERO                   ## centro de la bandeja, local
var _mitad := Vector2.ONE                    ## media bandeja en planta (la tabla)
var _nivel: float = 0.0                      ## peso DIBUJADO (con sus rebotes)
var _peso: int = -1                          ## último peso recibido
var _edad: float = 0.0
var _tween: Tween = null
var _subidos: Dictionary = {}                ## id de instancia -> {"n": Node3D, "base": y sin desplazar, "puesto": y escrita}
var sonidos: int = 0                         ## golpes de encaje dados (para las pruebas)


## `celdas`: las de la bandeja; `centro`: la casilla del pulsador (el origen de este nodo).
func montar(celdas: Array, centro: Vector2i, p_pide: int) -> void:
	pide = maxi(1, p_pide)
	var s: float = Terreno3D.casilla
	var r := Rect2i(celdas[0], Vector2i.ONE)
	for c in celdas:
		r = r.merge(Rect2i(c, Vector2i.ONE))
	var tam: Vector2 = Vector2(r.size) * s - Vector2.ONE * 0.16
	var medio: Vector2 = (Vector2(r.position) + Vector2(r.size) * 0.5 - Vector2(centro) - Vector2(0.5, 0.5)) * s
	var o := Vector3(medio.x, 0.0, medio.y)
	var util: Vector2 = tam - Vector2.ONE * MARCO * 2.2
	_medio = o
	if ResourceLoader.exists(RUTA_CUNA) and ResourceLoader.exists(RUTA_DIAL):
		_mitad = Vector2(r.size) * s * 0.5 - Vector2.ONE * 0.1
		_montar_cunas(celdas, centro)
		_montar_dial(o + Vector3(-tam.x * 0.5 - 0.55, -HUNDIDO_DIAL, tam.y * 0.5 - 0.6))       # delante, al oeste: atrás lo tapaban las copas
		_poner_nivel(0.0)
		return
	_mitad = util * 0.5
	_montar_tabla(celdas, centro, util)
	var piedra: Material = Geo.comun("piedra")
	for z in [-1.0, 1.0]:
		Geo.caja(self, Vector3(tam.x, 0.14, MARCO), o + Vector3(0.0, ALTO_MARCO - 0.07, float(z) * (tam.y - MARCO) * 0.5), piedra)
	for x in [-1.0, 1.0]:
		Geo.caja(self, Vector3(MARCO, 0.14, tam.y - MARCO * 2.0), o + Vector3(float(x) * (tam.x - MARCO) * 0.5, ALTO_MARCO - 0.07, 0.0), piedra)
	_montar_piedras(o, tam)
	_montar_poste(o + Vector3(-tam.x * 0.5 + 0.55, 0.0, -tam.y * 0.5 + 0.06))
	_poner_nivel(0.0)
	_encender(0)


## Una cuna por casilla. `_tabla` es un nodo vacío cuya altura es la del fondo de los cuencos: las tablas van con él, y lo de encima también.
func _montar_cunas(celdas: Array, centro: Vector2i) -> void:
	_celdas = celdas.duplicate()
	_tabla = Node3D.new()
	_tabla.name = "Tabla"
	_tabla.position = _medio
	add_child(_tabla)
	var escena: PackedScene = load(RUTA_CUNA) as PackedScene
	var s: float = Terreno3D.casilla
	for c: Vector2i in celdas:
		var n: Node3D = escena.instantiate() as Node3D
		n.name = "cuna"
		n.scale = Vector3.ONE * ESCALA_CUNA
		n.position = Vector3(float(c.x - centro.x) * s, BASE_CUNA, float(c.y - centro.y) * s)
		add_child(n)
		var tabla: Node3D = n.find_child("tabla", true, false) as Node3D
		if tabla != null:
			_tablas.append(tabla)


## El poste del dial, de cara a la cámara (sur). Encima de su esfera: una muesca de hierro por cada unidad y, en la pedida, una cuña clara grande.
func _montar_dial(p: Vector3) -> void:
	var n: Node3D = (load(RUTA_DIAL) as PackedScene).instantiate() as Node3D
	n.name = "Poste"
	n.position = p
	add_child(n)
	_aguja = n.find_child("aguja", true, false) as Node3D
	if _aguja == null:
		return
	_aguja.scale = Vector3.ONE * 1.25          # llega hasta la marca: se lee desde la cámara
	_aguja_base = _aguja.basis
	var eje: Vector3 = _aguja.position
	var hierro := Geo.material(Color(0.16, 0.12, 0.09))
	var claro := Geo.material(Color(0.97, 0.94, 0.84))
	for i in range(0, pide):
		_marca(n, eje, _angulo_aguja(float(i)), 0.54, Vector3(0.055, 0.15, 0.04), hierro)
	var a: float = _angulo_aguja(float(pide))
	_marca(n, eje, a, 0.76, Vector3(0.2, 0.34, 0.05), hierro)          # el reborde oscuro que la recorta
	_marca(n, eje, a, 0.76, Vector3(0.13, 0.28, 0.1), claro)


func _angulo_aguja(v: float) -> float:
	return deg_to_rad(lerpf(AGUJA_VACIA, AGUJA_PEDIDA, v / float(pide)))


## Una marca a `radio` del eje de la aguja, girada `a`, sobre la esfera (que está algo echada hacia atrás).
func _marca(padre: Node3D, eje: Vector3, a: float, radio: float, tam: Vector3, mat: Material) -> void:
	var normal: Vector3 = Vector3(0.0, 0.25, 1.0).normalized()
	var p: Vector3 = eje + Vector3(-sin(a) * radio, cos(a) * radio, -0.25 * cos(a) * radio) + normal * 0.07
	var m: MeshInstance3D = Geo.caja(padre, tam, p, mat)
	m.basis = Basis(normal, a)


func _montar_tabla(celdas: Array, centro: Vector2i, util: Vector2) -> void:
	_tabla = Node3D.new()
	_tabla.name = "Tabla"
	_tabla.position = _medio + Vector3.UP * ALZA
	add_child(_tabla)
	var madera: Material = Geo.comun("madera")
	var hierro: Material = Geo.comun("hierro")
	var n: int = maxi(3, roundi(util.y / 0.42))
	for i in n:                                  # tablones a lo largo
		var ancho: float = util.y / float(n)
		Geo.caja(_tabla, Vector3(util.x, 0.12, ancho - 0.035), Vector3(0.0, -0.06, -util.y * 0.5 + ancho * (float(i) + 0.5)), madera)
	# El canto: un cajón bajo la tabla (lo que se ve sobresalir y se va metiendo en el suelo) con un labio claro arriba.
	var canto := Geo.material(Color(0.25, 0.16, 0.09))
	Geo.caja(_tabla, Vector3(util.x - 0.04, ALZA, util.y - 0.04), Vector3(0.0, -0.1 - ALZA * 0.5, 0.0), canto)
	var labio := _luz(Color(0.66, 0.49, 0.29))       # un punto de brillo: el escalón se ve de noche
	for z in [-1.0, 1.0]:
		Geo.caja(_tabla, Vector3(util.x + 0.02, 0.05, 0.07), Vector3(0.0, -0.022, float(z) * (util.y * 0.5 - 0.025)), labio)
	for x in [-1.0, 1.0]:
		Geo.caja(_tabla, Vector3(0.07, 0.05, util.y - 0.1), Vector3(float(x) * (util.x * 0.5 - 0.025), -0.022, 0.0), labio)
		for z in [-1.0, 1.0]:                    # cantoneras de hierro
			Geo.caja(_tabla, Vector3(0.14, ALZA + 0.08, 0.14), Vector3(float(x) * (util.x * 0.5 - 0.05), -(ALZA + 0.08) * 0.5, float(z) * (util.y * 0.5 - 0.05)), hierro)
	for x in [-0.42, 0.42]:                      # dos flejes que los atan
		Geo.caja(_tabla, Vector3(0.12, 0.02, util.y - 0.1), Vector3(util.x * float(x), 0.006, 0.0), hierro)
	_montar_huecos(celdas, centro)


## Un hueco en el centro de cada casilla. Grande, para que el aro asome alrededor de lo que se le ponga encima.
func _montar_huecos(celdas: Array, centro: Vector2i) -> void:
	var s: float = Terreno3D.casilla
	var negro := _plano(Color(0.11, 0.075, 0.05))
	var radio: float = minf(0.72, minf(_mitad.y - 0.1, s * 0.32))
	_celdas = celdas.duplicate()
	for c: Vector2i in celdas:
		var p := Vector3(float(c.x - centro.x) * s, 0.0, float(c.y - centro.y) * s) - _medio
		p.x = clampf(p.x, -_mitad.x + radio + 0.1, _mitad.x - radio - 0.1)
		p.z = clampf(p.z, -_mitad.y + radio + 0.1, _mitad.y - radio - 0.1)
		var fondo := CylinderMesh.new()
		fondo.top_radius = radio
		fondo.bottom_radius = radio
		fondo.height = 0.02
		_malla(_tabla, fondo, p + Vector3(0.0, 0.012, 0.0), negro)
		var aro := TorusMesh.new()
		aro.inner_radius = radio - 0.03
		aro.outer_radius = radio + 0.1
		aro.rings = 32
		aro.ring_segments = 8
		var m := _malla(_tabla, aro, p + Vector3(0.0, 0.02, 0.0), _luz(COLOR_APAGADA))
		m.scale = Vector3(1.0, 0.5, 1.0)
		_huecos.append(m)


## El aro se enciende en la casilla que tiene peso (la cuenta común, casilla a casilla): el total puede no cambiar al moverlo de una a otra.
func _encender_aros() -> void:
	if not is_inside_tree():
		return
	for i in _huecos.size():
		_pintar(_huecos[i], Peso.en_casilla(get_tree(), _celdas[i]) > 0, COLOR_APAGADA, 0.12)


## Las piedras del borde que mira a la cámara: una por unidad de peso.
func _montar_piedras(o: Vector3, tam: Vector2) -> void:
	var paso: float = minf(0.66, (tam.x - 0.5) / float(pide))
	var radio: float = minf(0.21, paso * 0.4)
	for i in pide:
		var p: Vector3 = o + Vector3((float(i) - float(pide - 1) * 0.5) * paso, 0.0, tam.y * 0.5 + 0.24)
		Geo.caja(self, Vector3(radio * 2.3, 0.14, radio * 2.0), p + Vector3(0.0, 0.05, 0.0), Geo.comun("piedra"))
		var e := SphereMesh.new()
		e.radius = radio
		e.height = radio * 1.5
		e.radial_segments = 14
		e.rings = 7
		_marcas.append(_malla(self, e, p + Vector3(0.0, 0.22, 0.0), _luz(COLOR_APAGADA)))


## El poste del borde norte, esquina oeste: tablero con `pide` muescas y, a su izquierda, el contrapeso que baja por una guía hasta su caja.
func _montar_poste(p: Vector3) -> void:
	var poste := Node3D.new()
	poste.name = "Poste"
	poste.position = p
	add_child(poste)
	var madera: Material = Geo.comun("madera")
	var hierro: Material = Geo.comun("hierro")
	Geo.caja(poste, Vector3(0.62, ALTO_POSTE, 0.14), Vector3(0.14, ALTO_POSTE * 0.5, 0.0), madera)
	Geo.caja(poste, Vector3(1.04, 0.12, 0.22), Vector3(-0.04, ALTO_POSTE + 0.06, 0.0), hierro)          # remate, del que cuelga
	Geo.caja(poste, Vector3(0.05, ALTO_POSTE, 0.05), Vector3(-0.32, ALTO_POSTE * 0.5, 0.0), hierro)    # la guía
	var paso: float = (Y_ARRIBA - Y_BASE) / float(pide)
	var alto: float = minf(paso * 0.68, 0.42)
	for i in pide:
		var y: float = Y_ARRIBA - paso * (float(i) + 0.5)
		Geo.caja(poste, Vector3(0.52, alto + 0.05, 0.03), Vector3(0.14, y, 0.075), hierro)
		var b := BoxMesh.new()
		b.size = Vector3(0.42, alto - 0.03, 0.05)
		_muescas.append(_malla(poste, b, Vector3(0.14, y, 0.09), _luz(COLOR_HUECO)))
	# La caja de la base, donde encaja.
	Geo.caja(poste, Vector3(0.48, 0.08, 0.34), Vector3(-0.34, 0.04, 0.06), hierro)
	for x in [-0.56, -0.12]:
		Geo.caja(poste, Vector3(0.08, 0.26, 0.34), Vector3(float(x), 0.13, 0.06), hierro)
	_cerrojo = Node3D.new()
	_cerrojo.name = "Cerrojo"
	_cerrojo.position = Vector3(-0.34, Y_ARRIBA, 0.1)
	poste.add_child(_cerrojo)
	var oscuro := Geo.material(Color(0.2, 0.21, 0.24), true)
	Geo.caja(_cerrojo, Vector3(0.32, 0.3, 0.26), Vector3.ZERO, oscuro)
	Geo.caja(_cerrojo, Vector3(0.22, 0.09, 0.08), Vector3(0.23, 0.0, 0.02), oscuro)                     # la lengüeta que señala la muesca
	var banda := BoxMesh.new()
	banda.size = Vector3(0.34, 0.08, 0.28)
	_pestillo = _malla(_cerrojo, banda, Vector3.ZERO, _luz(COLOR_APAGADA))


func poner_peso(p: int) -> void:
	var antes: int = _peso
	_peso = maxi(0, p)
	var meta: int = mini(_peso, pide)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if antes < 0 or _edad < T_CARGA or not is_inside_tree():
		_poner_nivel(float(meta))                # ya estaba puesto: aparece en su estado, sin animar ni sonar
		_encender(meta)
		return
	var sube_peso: bool = meta > mini(antes, pide)
	_tween = create_tween()
	if not sube_peso:
		_encender(meta)
		_tween.tween_method(_poner_nivel, _nivel, float(meta), 0.3).set_trans(Tween.TRANS_SINE)
		return
	_tween.tween_method(_poner_nivel, _nivel, float(meta), T_BAJA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_encajar.bind(meta))
	_tween.tween_method(_poner_nivel, float(meta), float(meta) - 0.22, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_poner_nivel, float(meta) - 0.22, float(meta), 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


## El golpe del encaje, al llegar abajo el escalón.
func _encajar(meta: int) -> void:
	_encender(meta)
	sonidos += 1
	Sfx.play(self, SONIDO_ULTIMO if meta >= pide else SONIDO_PESO)


func _poner_nivel(v: float) -> void:
	_nivel = v
	var f: float = v / float(pide)
	if not _tablas.is_empty():
		_tabla.position.y = lerpf(CUNA_VACIA, CUNA_LLENA, f)
		for t in _tablas:
			t.position.y = (_tabla.position.y - BASE_CUNA) / ESCALA_CUNA - CENTRO_CUNA_GLB
		if _aguja != null:
			_aguja.basis = Basis(Vector3(0.0, 0.25, 1.0).normalized(), _angulo_aguja(v)) * _aguja_base
		return
	if _tabla != null:
		_tabla.position.y = lerpf(ALZA, FONDO, f)
	if _cerrojo != null:
		_cerrojo.position.y = lerpf(Y_ARRIBA, Y_BASE, f)


func _encender(p: int) -> void:
	for i in _marcas.size():
		_pintar(_marcas[i], i < p, COLOR_APAGADA, 0.22)
	for i in _muescas.size():
		_pintar(_muescas[i], i < p, COLOR_HUECO, 0.45)
	if _pestillo != null:
		_pintar(_pestillo, p >= pide, COLOR_APAGADA, 0.1)


func _pintar(m: MeshInstance3D, llena: bool, apagada: Color, brillo_apagada: float) -> void:
	var mat: StandardMaterial3D = m.material_override
	var c: Color = COLOR_ENCENDIDA if llena else apagada
	mat.albedo_color = c
	mat.emission = c
	mat.emission_energy_multiplier = 1.1 if llena else brillo_apagada


func _process(delta: float) -> void:
	_edad += delta
	_t_aros -= delta
	if _t_aros <= 0.0:
		_t_aros = CADA
		_encender_aros()
	_llevar_lo_de_encima()


func _exit_tree() -> void:
	for id in _subidos.keys():
		_bajar(id)


# --- lo que está encima baja con la tabla (solo su dibujo: ni el cuerpo, ni la casilla, ni la colisión) --------------------

func _llevar_lo_de_encima() -> void:
	if not _hay_tabla() or not is_inside_tree():
		return
	var vistos: Dictionary = {}
	for grupo in ["peso", "barriles_polvora", "rompible"]:
		for n in get_tree().get_nodes_in_group(grupo):
			var q := n as Node3D
			if q == null or not is_instance_valid(q) or q == get_parent() or q.get("en_brazos") == true or q.get("roto_ya") == true:
				continue
			# la bola asienta en el fondo del cuenco; lo de base plana queda algo más arriba, sobre la curva
			var alto: float = _alzado_de(q.global_position, 0.0 if q.has_meta("bola") else 0.1)
			if alto != 0.0:
				for v in _dibujos(q):
					_subir(v, alto, vistos)
	for n in get_tree().get_nodes_in_group("spellcaster"):
		var j: Variant = n.get("jugador")
		if j == null or not is_instance_valid(j):
			continue
		var pj: Variant = (j as Object).get("pj")
		if pj == null or not is_instance_valid(pj):
			continue
		var alto: float = _alzado_de((pj as Node3D).global_position, 0.08)
		var modelo: Variant = (pj as Object).get("_modelo")
		if alto != 0.0 and modelo != null and is_instance_valid(modelo):
			_subir(modelo as Node3D, alto, vistos)
		break
	for id in _subidos.keys():
		if not vistos.has(id):
			_bajar(id)


## Si ya hay algo que pisar (la balanza, que hereda de esta, tiene dos platos).
func _hay_tabla() -> bool:
	return _tabla != null


## Cuánto hay que subir el dibujo de lo que está en `g`.
func _alzado_en(g: Vector3) -> float:
	return maxf(_tabla.position.y + 0.015, 0.0) * _sobre(g)


## Como `_alzado_en`, contando la forma del cuenco (`extra` sobre su fondo). Sin cunas, el de siempre.
func _alzado_de(g: Vector3, extra: float) -> float:
	if _tablas.is_empty():
		return _alzado_en(g)
	return (_tabla.position.y + extra) * _sobre(g)


## Cuánto pisa la tabla algo que está en `g`: 1 dentro, 0 fuera, en rampa junto al borde (para que no dé saltos al entrar y salir).
func _sobre(g: Vector3) -> float:
	var l: Vector3 = g - global_position - _medio
	if absf(g.y - global_position.y) > 0.25:     # en el aire, cayendo o en otro nivel
		return 0.0
	var fuera: float = maxf(absf(l.x) - _mitad.x, absf(l.z) - _mitad.y)
	var banda: float = MARGEN_PIE * Terreno3D.casilla
	return clampf((banda * 0.4 - fuera) / banda, 0.0, 1.0)


## Las ramas de dibujo de `n`: sus hijos 3D que no llevan colisión ni sonido dentro (si la llevan, se baja por ellos).
func _dibujos(n: Node) -> Array[Node3D]:
	var r: Array[Node3D] = []
	for h in n.get_children():
		var q := h as Node3D
		if q == null or q is CollisionShape3D or q is CollisionObject3D or q is AudioStreamPlayer3D:
			continue
		if q.find_children("*", "CollisionObject3D", true, false).is_empty():
			r.append(q)
		else:
			r.append_array(_dibujos(q))
	return r


## Sube el dibujo `v` `alto` u sobre su sitio. Si alguien le ha cambiado la altura entretanto, esa pasa a ser su sitio.
func _subir(v: Node3D, alto: float, vistos: Dictionary) -> void:
	var id: int = v.get_instance_id()
	vistos[id] = true
	var e: Dictionary = _subidos.get(id, {})
	if e.is_empty():
		e = {"n": v, "base": v.position.y, "puesto": v.position.y}
		_subidos[id] = e
	elif absf(v.position.y - float(e["puesto"])) > 0.0001:
		e["base"] = v.position.y
	var padre := v.get_parent() as Node3D
	var escala: float = padre.global_basis.get_scale().y if padre != null else 1.0
	v.position.y = float(e["base"]) + alto / maxf(escala, 0.001)
	e["puesto"] = v.position.y


func _bajar(id: int) -> void:
	var e: Dictionary = _subidos[id]
	_subidos.erase(id)
	if is_instance_valid(e["n"]):
		var v: Node3D = e["n"]
		if absf(v.position.y - float(e["puesto"])) <= 0.0001:
			v.position.y = float(e["base"])


# --- piezas ---------------------------------------------------------------------------------------------------------------

func _malla(padre: Node3D, malla: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = mat
	m.position = pos
	padre.add_child(m)
	return m


## Material propio de una marca: se le cambia el color y el brillo.
func _luz(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.2
	return mat


func _plano(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat
