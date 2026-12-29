class_name JaulaGato3D
extends Node3D
## LA JAULA DEL GATIPEDRO (27/12/2026, docs/conceptos/gatipedro/FICHA.md §5). Abierta por un lado: el gato en pánico la toma por refugio y, al entrar,
## la puerta cae y queda capturado. Ocupada no se vuelve a usar. No tiene colisión: Mid y los hechizos pasan.
##
## CÓMO SE ESCRIBE EN UN MAPA (una casilla):
##   ; pieza j1 jaula 6 9 dir=s        `dir` = lado abierto (n, s, e, o; por defecto s)

const GRUPO: String = "jaula_gato"
## Trampa de madera y hierro (28/12, `herramientas/blender/jaula_gatipedro/`): `Cuerpo` y `Puerta`, abierta hacia +Z.
const RUTA_MODELO: String = "res://arte/modelos/jaula_gatipedro.glb"
const ALTO_PUERTA: float = 1.25              ## levantada: con esta altura la argolla cuelga justo del gancho del dintel
const T_CAE: float = 0.18
const BRILLO: float = 0.10                   ## luz propia con su textura: en la cueva las caras sin luz salían negras

var celda: Vector2i = Vector2i.ZERO
var dir_txt: String = "s"
var ocupada: bool = false
var puerta: Node3D = null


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
	var modelo: Node3D = (load(RUTA_MODELO) as PackedScene).instantiate() as Node3D
	modelo.rotation.y = float({"s": 0.0, "e": PI * 0.5, "n": PI, "o": -PI * 0.5}.get(dir_txt, 0.0))
	add_child(modelo)
	for m in modelo.find_children("*", "MeshInstance3D", true, false):
		_aclarar(m as MeshInstance3D)
	puerta = modelo.find_child("Puerta", true, false) as Node3D
	if puerta != null:
		puerta.position.y = ALTO_PUERTA


func _aclarar(m: MeshInstance3D) -> void:
	for i in range(m.mesh.get_surface_count()):
		var mat: BaseMaterial3D = m.get_active_material(i).duplicate() as BaseMaterial3D
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_texture = mat.albedo_texture
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_energy_multiplier = BRILLO
		m.set_surface_override_material(i, mat)
