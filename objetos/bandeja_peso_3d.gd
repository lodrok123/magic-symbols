extends Node3D

## 22/12/2026 · LA BÁSCULA (Pablo: «puzzles que aprovechen sistemas de pesos y rampas»). Una bandeja de madera de varias casillas en un marco de piedra: el dibujo de una placa de
## peso grande (`Pulsador3D` con `bandeja=`). Baja un poco con cada peso, y las piedras de su borde se encienden una a una: se ve cuánto pide y cuánto falta sin leer nada.
## La cuenta y las señales son las de la placa de peso. Se usa con `preload` (sin class_name).

const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const ALZA: float = 0.12                     ## u que sobresale la bandeja vacía; llena, queda a ras
const MARCO: float = 0.16
const COLOR_APAGADA: Color = Color(0.30, 0.29, 0.28)
const COLOR_ENCENDIDA: Color = Color(1.0, 0.36, 0.10)

var pide: int = 1
var _tabla: Node3D = null
var _marcas: Array[MeshInstance3D] = []
var _y: float = ALZA


## `celdas`: las de la bandeja; `centro`: la casilla del pulsador (el origen de este nodo).
func montar(celdas: Array, centro: Vector2i, p_pide: int) -> void:
	pide = maxi(1, p_pide)
	var s: float = Terreno3D.casilla
	var r := Rect2i(celdas[0], Vector2i.ONE)
	for c in celdas:
		r = r.merge(Rect2i(c, Vector2i.ONE))
	var tam: Vector2 = Vector2(r.size) * s * 1.0 - Vector2.ONE * 0.16
	var medio: Vector2 = (Vector2(r.position) + Vector2(r.size) * 0.5 - Vector2(centro) - Vector2(0.5, 0.5)) * s
	var o := Vector3(medio.x, 0.0, medio.y)
	_tabla = Node3D.new()
	_tabla.name = "Tabla"
	_tabla.position = o + Vector3.UP * ALZA
	add_child(_tabla)
	var madera: Material = Geo.comun("madera")
	var hierro: Material = Geo.comun("hierro")
	var util: Vector2 = tam - Vector2.ONE * MARCO * 2.2
	var n: int = maxi(3, roundi(util.y / 0.42))
	for i in n:                                  # tablones a lo largo
		var ancho: float = util.y / float(n)
		_caja(_tabla, Vector3(util.x, 0.12, ancho - 0.035), Vector3(0.0, -0.06, -util.y * 0.5 + ancho * (float(i) + 0.5)), madera)
	for x in [-0.36, 0.36]:                      # dos flejes que los atan
		_caja(_tabla, Vector3(0.14, 0.03, util.y), Vector3(util.x * float(x), 0.012, 0.0), hierro)
	var piedra: Material = Geo.comun("piedra")
	for z in [-1.0, 1.0]:
		_caja(self, Vector3(tam.x, 0.14, MARCO), o + Vector3(0.0, 0.05, float(z) * (tam.y - MARCO) * 0.5), piedra)
	for x in [-1.0, 1.0]:
		_caja(self, Vector3(MARCO, 0.14, tam.y - MARCO * 2.0), o + Vector3(float(x) * (tam.x - MARCO) * 0.5, 0.05, 0.0), piedra)
	for i in pide:                               # una piedra por cada unidad de peso, en el borde que mira a la cámara
		var m := MeshInstance3D.new()
		var e := SphereMesh.new()
		e.radius = 0.13
		e.height = 0.2
		e.radial_segments = 12
		e.rings = 6
		m.mesh = e
		var mat := StandardMaterial3D.new()
		mat.albedo_color = COLOR_APAGADA
		mat.roughness = 0.8
		m.material_override = mat
		m.position = o + Vector3((float(i) - float(pide - 1) * 0.5) * 0.42, 0.15, (tam.y - MARCO) * 0.5)
		add_child(m)
		_marcas.append(m)


func poner_peso(p: int) -> void:
	_y = ALZA * (1.0 - clampf(float(p) / float(pide), 0.0, 1.0))
	for i in _marcas.size():
		var mat: StandardMaterial3D = _marcas[i].material_override
		var luce: bool = i < p
		mat.albedo_color = COLOR_ENCENDIDA if luce else COLOR_APAGADA
		mat.emission_enabled = luce
		mat.emission = COLOR_ENCENDIDA
		mat.emission_energy_multiplier = 0.9


func _process(delta: float) -> void:
	if _tabla != null and absf(_tabla.position.y - _y) > 0.0005:
		_tabla.position.y = move_toward(_tabla.position.y, _y, 0.35 * delta)


func _caja(padre: Node3D, tam: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	m.material_override = mat
	m.position = pos
	padre.add_child(m)
