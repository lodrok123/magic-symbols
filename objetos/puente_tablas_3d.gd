class_name PuenteTablas3D
extends Node3D
## 15/12/2026 · Puente de tablas que el agua levanta (concepto `cadena_puente`, tanda `fisica_totk`; Pablo: «a cambiar, de acuerdo con lo que falta»).
## Unos tramos de tablas, unidos entre sí y anclados a UNA orilla, cuelgan dentro de un foso. Flotan: suben con el agua de sus casillas.
##   · foso seco: cuelgan del borde y el resto descansa en el fondo;
##   · a medio llenar: hacen rampa y la punta no alcanza la otra orilla;
##   · lleno (el agua a `margen` u del borde o menos): quedan a ras y SE PISAN (sus casillas pasan a ser puente «b»). Si el agua baja, vuelven a caer.
## La forma se CALCULA a partir del nivel del agua (una cadena de tramos rígidos que baja hasta la altura a la que flota), no la resuelve el motor:
## el ensayo `fisica_pc2/bisagras` midió que la cadena aguanta; aquí el paso de la jugadora depende solo del nivel, como pidió el análisis.
signal cambia(a_ras: bool)

const TABLA: String = "res://arte/lostcave/piezas/lost_woodenplank.tscn"
const POSTE: String = "res://arte/meshy/trampas/piezas/poste_muescas.glb"
const TRAMOS_POR_CASILLA: int = 2
const TABLAS_POR_TRAMO: int = 5
const CAIDA_MAX: float = 1.3        ## rad: lo más que cuelga un tramo (75°)
const SUBE_U_S: float = 0.7
const HISTERESIS: float = 0.06

var celdas: Array = []              ## las casillas del foso que cruza, desde la orilla del anclaje
var margen: float = 0.15            ## u por debajo del borde a las que ya se pisa
var a_ras: bool = false
var alcance: float = 0.0            ## 0..1: cuánto del vano cubre la punta (solo lectura)
var _dir := Vector3.RIGHT
var _alto: float = 0.9              ## del fondo del foso al borde
var _y_flota: float = 0.0           ## altura sobre el fondo a la que están ahora las tablas que flotan
var _y_vis: float = 0.05            ## altura a la que se DIBUJAN las tablas: va hacia su objetivo sin saltos (Pablo, 15/12: «hay un tirón» al quedar a ras)
var _largo: float = 1.0
var _tramos: Array = []
var _letras: Dictionary = {}
var _preparado: bool = false
var _callado: bool = false         ## recién asentado al montar: el primer «a ras» no suena


func preparar(p_celdas: Array, p_margen: float = 0.0) -> void:
	celdas = p_celdas.duplicate()
	if p_margen > 0.0:
		margen = p_margen
	var c0: Vector2i = celdas[0]
	var paso: Vector2i = (celdas[1] as Vector2i) - c0 if celdas.size() > 1 else Vector2i.RIGHT
	_dir = Vector3(paso.x, 0.0, paso.y)
	var orilla: Vector2i = c0 - paso
	_alto = maxf(Terreno3D.y_pies(orilla) - Terreno3D.y_pies(c0), 0.3)
	_largo = Terreno3D.casilla / float(TRAMOS_POR_CASILLA)
	# El origen de la pieza es el punto de anclaje: el borde de la orilla, a la altura del fondo.
	position = Terreno3D.centro_de(c0, Terreno3D.y_pies(c0)) - _dir * Terreno3D.casilla * 0.5
	for c in celdas:
		_letras[c] = Terreno3D.letra_de(c)
	_preparado = true


func _ready() -> void:
	_montar()
	_colocar()


func _modelo(ruta: String, medida: float, eje: int) -> Node3D:
	if not ResourceLoader.exists(ruta):
		return null
	var m: Node3D = (load(ruta) as PackedScene).instantiate()
	var caja: AABB = Pulsador3D.aabb_de(m)
	var k: float = medida / maxf(caja.size[eje], 0.001)      # escala uniforme
	m.scale = Vector3.ONE * k
	m.position = -caja.get_center() * k
	var apoyo := Node3D.new()
	apoyo.add_child(m)
	return apoyo


func _montar() -> void:
	var oscura := StandardMaterial3D.new()
	oscura.albedo_color = Color(0.2, 0.15, 0.1)
	oscura.roughness = 0.9
	var ancho: float = Terreno3D.casilla * 0.48
	for i in range(celdas.size() * TRAMOS_POR_CASILLA):
		var tramo := Node3D.new()
		tramo.name = "Tramo%d" % i
		add_child(tramo)
		_tramos.append(tramo)
		for k in range(TABLAS_POR_TRAMO):
			var z: float = (float(k) / float(TABLAS_POR_TRAMO - 1) - 0.5) * ancho * 2.0 * 0.82
			var tabla: Node3D = _modelo(TABLA, _largo * 0.97, 0)        # el tablón va a lo largo del tramo
			if tabla == null:
				tabla = Node3D.new()
				var mi := MeshInstance3D.new()
				var b := BoxMesh.new()
				b.size = Vector3(_largo * 0.97, 0.05, ancho * 0.36)
				mi.mesh = b
				tabla.add_child(mi)
			tabla.position = Vector3(_largo * 0.5, 0.0, z)
			tramo.add_child(tabla)
		# El herraje de unión: un travesaño oscuro en el arranque de cada tramo.
		var union := MeshInstance3D.new()
		var bu := BoxMesh.new()
		bu.size = Vector3(0.09, 0.09, ancho * 2.0)
		union.mesh = bu
		union.material_override = oscura
		tramo.add_child(union)
	# Las dos estacas del anclaje, en el borde de la orilla.
	var lado := Vector3(-_dir.z, 0.0, _dir.x)
	for signo in [-1.0, 1.0]:
		var poste: Node3D = _modelo(POSTE, 0.6, 1)
		if poste != null:
			add_child(poste)
			poste.position = lado * ancho * 1.05 * signo + Vector3(0.0, _alto + 0.2, 0.0) - _dir * 0.12


## El agua ya estaba al montar el nivel (cuenca con `lleno_si`): las tablas nacen a la altura a la que flotan, sin subir ni sonar.
## `a_ras` lo pone el primer paso de física, con las reglas ya conectadas: así `cuando=<id>.a_ras` salta igual que jugando.
func asentar() -> void:
	_y_flota = clampf(_profundidad(), 0.0, _alto)
	_y_vis = _alto if _y_flota >= _alto - margen else maxf(_y_flota, 0.05)
	_callado = true
	_colocar()


## Profundidad de agua que sostiene el puente: la menor de sus casillas.
func _profundidad() -> float:
	var a: AguaSim3D = Terreno3D.agua_sim
	if a == null:
		return 0.0
	var d: float = INF
	for c in celdas:
		d = minf(d, a.profundidad_casilla(c))
	return d if d != INF else 0.0


func _physics_process(delta: float) -> void:
	var d: float = _profundidad()
	_y_flota = move_toward(_y_flota, clampf(d, 0.0, _alto), SUBE_U_S * delta)
	var umbral: float = _alto - margen
	var ahora: bool = d >= umbral and _y_flota >= umbral - 0.02 if not a_ras else d >= umbral - HISTERESIS
	if ahora != a_ras:
		a_ras = ahora
		for c in celdas:
			if a_ras:
				Terreno3D.poner_letra(c, "b")
				Terreno3D.liberar_celda(c)
			else:
				Terreno3D.poner_letra(c, String(_letras.get(c, "c")))
		if a_ras and not _callado:
			Sfx.play(self, "balsa_atraca")
		cambia.emit(a_ras)
	_callado = false
	# A ras, las tablas suben lo que falta hasta el borde (`margen`) poco a poco, no de golpe; al caer, lo mismo.
	_y_vis = move_toward(_y_vis, _alto if a_ras else maxf(_y_flota, 0.05), SUBE_U_S * 0.6 * delta)
	_colocar()


## Coloca los tramos: cada uno baja lo que le falta hasta la altura a la que flota (con tope), y a partir de ahí va tumbado sobre el agua o el fondo.
func _colocar() -> void:
	var y_obj: float = _y_vis
	var p := Vector3(0.0, _alto, 0.0)
	var lado := Vector3(-_dir.z, 0.0, _dir.x)
	for tramo in _tramos:
		var baja: float = clampf(p.y - y_obj, 0.0, _largo * sin(CAIDA_MAX))
		var ang: float = asin(baja / _largo)
		var v: Vector3 = _dir * cos(ang) + Vector3.DOWN * sin(ang)
		(tramo as Node3D).transform = Transform3D(Basis(v, lado.cross(v), lado), p)
		p += v * _largo
	alcance = clampf(Vector2(p.x, p.z).length() / (Terreno3D.casilla * float(celdas.size())), 0.0, 1.0)


func _exit_tree() -> void:
	if _preparado and a_ras:
		for c in celdas:
			Terreno3D.poner_letra(c, String(_letras.get(c, "c")))
