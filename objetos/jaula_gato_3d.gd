class_name JaulaGato3D
extends Node3D
## LA JAULA DEL GATIPEDRO (27/12/2026, docs/conceptos/gatipedro/FICHA.md §5). Abierta por un lado: el gato en pánico la toma por refugio y, al entrar,
## la puerta cae y queda capturado. Ocupada no se vuelve a usar. No tiene colisión: Mid y los hechizos pasan.
##
## CÓMO SE ESCRIBE EN UN MAPA (una casilla):
##   ; pieza j1 jaula 6 9 dir=s        `dir` = lado abierto (n, s, e, o; por defecto s)

const GRUPO: String = "jaula_gato"
const RUTA_REJA: String = "res://arte/bosque03/ca_reja.glb"
const ANCHO_REJA: float = 2.0
const ESCALA_REJA: float = 0.64
const ALTO: float = 1.36                     ## lo que mide la reja a esa escala
const COLOR_MADERA: Color = Color(0.45, 0.30, 0.18)
const T_CAE: float = 0.18

var celda: Vector2i = Vector2i.ZERO
var dir_txt: String = "s"
var ocupada: bool = false
var puerta: Node3D = null
var _mat: StandardMaterial3D = null


func _ready() -> void:
	add_to_group(GRUPO)
	_montar()


static func libres(arbol: SceneTree) -> Array:
	var r: Array = []
	if arbol == null:
		return r
	for n in arbol.get_nodes_in_group(GRUPO):
		if n is JaulaGato3D and not (n as JaulaGato3D).ocupada and not n.is_queued_for_deletion():
			r.append(n)
	return r


## Cae la puerta. Devuelve false si ya estaba ocupada.
func cerrar() -> bool:
	if ocupada:
		return false
	ocupada = true
	if puerta != null:
		if is_inside_tree():
			create_tween().tween_property(puerta, "position:y", 0.0, T_CAE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		else:
			puerta.position.y = 0.0
	Sfx3D.play(self, "reja_hierro")
	PlayLog.event("jaula_cerrada", {"celda": [celda.x, celda.y]})
	return true


func _montar() -> void:
	var giro: float = float({"s": 0.0, "e": PI * 0.5, "n": PI, "o": -PI * 0.5}.get(dir_txt, 0.0))
	var armazon := Node3D.new()
	armazon.rotation.y = giro
	add_child(armazon)
	var medio: float = ANCHO_REJA * ESCALA_REJA * 0.5
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = COLOR_MADERA
	_mat.roughness = 0.9
	_caja(armazon, Vector3(0, 0.03, 0), Vector3(2.0 * medio + 0.16, 0.06, 2.0 * medio + 0.16))      # la tarima
	for x in [-medio, medio]:
		for z in [-medio, medio]:
			_caja(armazon, Vector3(x, ALTO * 0.5, z), Vector3(0.11, ALTO + 0.08, 0.11))              # los postes
	# Tres lados de reja y el techo (el abierto es el +Z del armazón).
	_reja(armazon, Vector3(0, 0, -medio), Vector3.ZERO)
	_reja(armazon, Vector3(-medio, 0, 0), Vector3(0, PI * 0.5, 0))
	_reja(armazon, Vector3(medio, 0, 0), Vector3(0, PI * 0.5, 0))
	_reja(armazon, Vector3(0, ALTO, -medio), Vector3(PI * 0.5, 0, 0))
	puerta = Node3D.new()
	puerta.position = Vector3(0, ALTO * 0.92, 0)       # levantada sobre el lado abierto
	armazon.add_child(puerta)
	_reja(puerta, Vector3(0, 0, medio + 0.04), Vector3.ZERO)


## Una hoja de la reja de hierro de la ciudadela, a escala uniforme.
func _reja(padre: Node3D, pos: Vector3, giro: Vector3) -> void:
	var hoja: Node3D = (load(RUTA_REJA) as PackedScene).instantiate() as Node3D
	hoja.scale = Vector3.ONE * ESCALA_REJA
	hoja.position = pos
	hoja.rotation = giro
	padre.add_child(hoja)


func _caja(padre: Node3D, pos: Vector3, tam: Vector3) -> void:
	var b := BoxMesh.new()
	b.size = tam
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = _mat
	mi.position = pos
	padre.add_child(mi)
