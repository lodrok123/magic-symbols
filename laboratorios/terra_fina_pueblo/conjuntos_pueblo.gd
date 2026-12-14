extends RefCounted
## CONJUNTOS MODULARES del pueblo de Terra Fina (12/12/2026). Cada conjunto es un Node3D hecho de módulos que ya existen (pack de ruinas
## `ss_*`, atrezo `sh_*`, estandarte). Nada se deforma: solo posición, giro en Y y escala uniforme. Lista: docs/conceptos/terra_fina_pueblo/KIT_PUEBLO.md.
## Marco de cada conjunto: x a lo ancho, la fachada mira a +Z, origen en el centro del pie de la fachada.
## Medidas del pack: un muro mide 2,3 u de ancho (una casilla) y 1,72 u de alto; el grueso tiene 0,58 u de fondo.
## Lo que todavía no existe (teja, ojo de puente, almena) sale como caja de color liso y lleva el meta `falta`.

const W: float = 2.3            ## ancho de un módulo de muro = una casilla
const A: float = 1.72           ## alto de un muro
const G: float = 0.58           ## fondo del muro grueso
const SS: String = "res://arte/stylescape/piezas/%s.tscn"
const FAROL: String = "res://arte/sh_assets/atrezo/sh_farol_pared.glb"
const ESTANDARTE: String = "res://arte/piezas/estandarte_trisquel.tscn"
const TEJA: Color = Color(0.72, 0.36, 0.22)
const HUECO: Color = Color(0.10, 0.08, 0.07)

const NOMBRES: Array = ["casa_cueva_a", "casa_cueva_b", "casa_cueva_balcon", "terraza_tramo", "terraza_baja", "escalera_terraza",
	"castillo_lienzo", "castillo_porton", "castillo_torre", "claustro_tramo"]


static func crear(nombre: String) -> Node3D:
	var n := Node3D.new()
	n.name = nombre
	match nombre:
		"casa_cueva_a": _casa(n, false, false)
		"casa_cueva_b": _casa(n, true, false)
		"casa_cueva_balcon": _casa(n, false, true)
		"terraza_tramo": _terraza(n, false)
		"terraza_baja": _terraza(n, true)
		"escalera_terraza": _escalera(n)
		"castillo_lienzo": _lienzo(n)
		"castillo_porton": _porton(n)
		"castillo_torre": _torre(n)
		"claustro_tramo": _claustro(n)
	return n


static func pon(padre: Node3D, id: String, pos: Vector3, giro_y: float = 0.0, escala: float = 1.0) -> Node3D:
	var ruta: String = (SS % id) if id.begins_with("ss_") else id
	var ps: PackedScene = load(ruta) as PackedScene
	if ps == null:
		push_warning("conjuntos_pueblo: no hay pieza " + ruta)
		return null
	var inst: Node3D = ps.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees = Vector3(0, giro_y, 0)
	inst.scale = Vector3.ONE * escala
	padre.add_child(inst)
	return inst


static func caja(padre: Node3D, pos: Vector3, tam: Vector3, col: Color, falta: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	mi.material_override = m
	mi.position = pos
	if falta != "":
		mi.set_meta("falta", falta)
	padre.add_child(mi)
	return mi


## Casa-cueva de dos casillas de frente: arco con puerta en una, muro o ventana en la otra. Con balcón: segunda planta con tarima.
static func _casa(n: Node3D, ventana: bool, balcon: bool) -> void:
	var zc: float = -G * 0.5
	# la puerta: muro grueso con hueco de medio punto y la puerta doble del pack (el arco ancho `ss_wall_arch_01` es más bajo que una puerta)
	pon(n, "ss_wall_door_thick_01", Vector3(-W * 0.5, 0, zc))
	pon(n, "ss_wooddoor_double", Vector3(-W * 0.5, 0, zc))
	caja(n, Vector3(-W * 0.5, A * 0.5, zc - 0.32), Vector3(W - 0.1, A - 0.05, 0.06), HUECO)
	if ventana:
		# boca de cueva abierta al lado de la puerta (bodega o cuadra): el arco ancho con el fondo oscuro
		pon(n, "ss_wall_arch_01", Vector3(W * 0.5, 0, zc))
		caja(n, Vector3(W * 0.5, A * 0.5, zc - 0.32), Vector3(W - 0.1, A - 0.05, 0.06), HUECO)
	else:
		pon(n, "ss_wall_thick_04", Vector3(W * 0.5, 0, zc))
	var alto: float = A
	if balcon:
		pon(n, "ss_wall_door_thick_01", Vector3(-W * 0.5, A, zc))
		caja(n, Vector3(-W * 0.5, A * 1.5, zc - 0.32), Vector3(W - 0.1, A - 0.05, 0.06), HUECO)
		pon(n, "ss_wall_thick_04", Vector3(W * 0.5, A, zc))
		# balcón: tarima sobre vigas, con baranda
		for i in 4:
			pon(n, "ss_wood_floor_2x1", Vector3(-W + 0.575 + i * 1.15, A - 0.06, 0.29))
		for i in 5:
			pon(n, "ss_rafter_01", Vector3(-W + 0.1 + i * 1.1, A - 0.16, 0.25), 90.0)
		for i in 8:
			pon(n, "ss_railing_02_01", Vector3(-W + 0.29 + i * 0.575, A, 0.5))
		alto = 2.0 * A
		caja(n, Vector3(0, alto + 0.25, 0.25), Vector3(2.0 * W + 0.3, 0.12, 1.3), TEJA, "tejadillo de teja")
	else:
		caja(n, Vector3(-W * 0.5, A + 0.2, 0.3), Vector3(W * 0.8, 0.1, 0.8), TEJA, "tejadillo de teja")
	pon(n, "ss_wall_ledge_thick_04", Vector3(-W * 0.5, alto, zc))
	pon(n, "ss_wall_ledge_thick_04", Vector3(W * 0.5, alto, zc))
	pon(n, FAROL, Vector3(0.0, 0.75, 0.02), 90.0, 0.7)
	pon(n, "ss_hangingivy_02", Vector3(W * 0.6, alto - 1.1, 0.06))
	pon(n, "ss_hangingivy_01", Vector3(-W * 0.9, alto - 0.5, 0.06))


## Muro de contención de una casilla: alto (1,72 u) o bajo (0,86 u, dos medios muros para darle fondo), con cornisa.
static func _terraza(n: Node3D, baja: bool) -> void:
	var zc: float = -G * 0.5
	if baja:
		pon(n, "ss_wall_half_04", Vector3(0, 0, -0.14))
		pon(n, "ss_wall_half_04", Vector3(0, 0, -0.43))
		pon(n, "ss_wall_ledge_thick_04", Vector3(0, 0.86, zc))
	else:
		pon(n, "ss_wall_thick_04", Vector3(0, 0, zc))
		pon(n, "ss_wall_ledge_thick_04", Vector3(0, A, zc))


## Escalera que sube un muro entero (1,72 u) en dos tramos, con pretiles.
static func _escalera(n: Node3D) -> void:
	# el tramo del pack sube hacia −X con giro 0; con giro 270 sube hacia −Z (hacia el muro). Mide 1,26 de ancho, 1,67 de fondo y 0,82 de alto.
	pon(n, "ss_stairs_half", Vector3(0, 0, 2.5), 270.0)
	pon(n, "ss_stairs_half", Vector3(0, 0.82, 0.835), 270.0)
	caja(n, Vector3(0, 0.41, 0.835), Vector3(1.26, 0.82, 1.67), Color(0.45, 0.43, 0.40))      # relleno bajo el segundo tramo
	for sx in [-1.0, 1.0]:
		pon(n, "ss_stairs_railing", Vector3(sx * 0.72, 0.0, 2.4), 270.0)
		pon(n, "ss_stairs_railing", Vector3(sx * 0.72, 0.82, 0.74), 270.0)


## Muralla de dos alturas: muro grueso abajo, saeteras arriba, cornisa. Las almenas no existen todavía.
static func _lienzo(n: Node3D) -> void:
	var zc: float = -G * 0.5
	pon(n, "ss_wall_thick_04", Vector3(0, 0, zc))
	pon(n, "ss_wall_loopholes_thick_01", Vector3(0, A, zc))
	pon(n, "ss_wall_ledge_thick_04", Vector3(0, 2.0 * A, zc))
	for i in 3:
		caja(n, Vector3(-0.77 + i * 0.77, 2.0 * A + 0.36, zc), Vector3(0.45, 0.4, G), Color(0.52, 0.50, 0.47), "almena")


static func _porton(n: Node3D) -> void:
	var zc: float = -G * 0.5
	pon(n, "ss_wall_door_thick_01", Vector3(0, 0, zc))
	pon(n, "ss_wooddoor_double", Vector3(0, 0, zc))
	caja(n, Vector3(0, A * 0.5, zc - 0.32), Vector3(W - 0.1, A - 0.05, 0.06), HUECO)
	pon(n, "ss_wall_thick_04", Vector3(0, A, zc))
	pon(n, "ss_wall_ledge_thick_04", Vector3(0, 2.0 * A, zc))
	for sx in [-1.0, 1.0]:
		pon(n, ESTANDARTE, Vector3(sx * 0.75, A + 0.2, 0.05))
	for i in 3:
		caja(n, Vector3(-0.77 + i * 0.77, 2.0 * A + 0.36, zc), Vector3(0.45, 0.4, G), Color(0.52, 0.50, 0.47), "almena")


## Torre de una casilla de lado y tres alturas. La cubierta de teja no existe todavía.
static func _torre(n: Node3D) -> void:
	var m: float = W * 0.5 - G * 0.5
	for piso in 3:
		var y: float = piso * A
		var frente: String = "ss_wall_loopholes_thick_01" if piso == 2 else "ss_wall_thick_04"
		pon(n, frente, Vector3(0, y, -G * 0.5))
		pon(n, "ss_wall_thick_04", Vector3(0, y, -W + G * 0.5))
		pon(n, "ss_wall_thick_04", Vector3(-m, y, -W * 0.5), 90.0)
		pon(n, "ss_wall_thick_04", Vector3(m, y, -W * 0.5), 90.0)
	pon(n, "ss_wall_ledge_thick_04", Vector3(0, 3.0 * A, -G * 0.5))
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = W * 0.8
	c.height = 1.5
	c.radial_segments = 4
	mi.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = TEJA
	mat.roughness = 1.0
	mi.material_override = mat
	mi.position = Vector3(0, 3.0 * A + 0.9, -W * 0.5)
	mi.rotation_degrees = Vector3(0, 45, 0)
	mi.set_meta("falta", "cubierta de torre de teja")
	n.add_child(mi)


## Tramo de claustro: dos pilares, arco encima y baranda entre ellos.
static func _claustro(n: Node3D) -> void:
	for sx in [-1.0, 1.0]:
		pon(n, "ss_pillar_02", Vector3(sx * 1.55, 0, -0.43))
	pon(n, "ss_arch_01", Vector3(0, 1.78, -0.43))
	for i in 3:
		pon(n, "ss_railing_02_01", Vector3(-0.575 + i * 0.575, 0, -0.43))
