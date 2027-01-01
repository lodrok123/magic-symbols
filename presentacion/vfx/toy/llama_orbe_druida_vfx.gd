class_name LlamaOrbeDruida
extends Node3D

## LLAMA DEL ORBE DEL DRUIDA (27/12/2026; láminas del druida, viñetas 2, 4 y 5): un orbe lima con su llama modelada (hueco oscuro, lenguas desiguales) y dos volutas. Pequeña: no tapa la cara.
## API: `LlamaOrbeDruida.crear(en)`; se coloca en la cima del bastón (la mueve quien la usa) y dura hasta que se libera. Solo dibujo: no toca `BloquesVfx.crear_veneno_chaman`.
## El orbe del chamán no lleva llama (se queda blanco perla).

const Veneno = preload("res://presentacion/vfx/toy/veneno_piezas.gd")

const RADIO_ORBE: float = 0.055        ## u (27/12/2026)
const ESCALA: float = 0.115            ## la llama está modelada con el orbe de radio 0,5

var _t: float = 0.0
var _giro: Node3D = null               ## mira a la cámara (el hueco, de frente)
var _volutas: MeshInstance3D = null


static func crear(en: Node) -> LlamaOrbeDruida:
	var l := LlamaOrbeDruida.new()
	l.name = "LlamaOrbeDruida"
	en.add_child(l)
	return l


func _ready() -> void:
	_giro = Node3D.new()
	_giro.name = "Llama"
	_giro.top_level = true
	add_child(_giro)
	var llama: MeshInstance3D = Veneno.pieza("llama_orbe", Veneno.material("pintado", {"emision": 0.75, "ondea": 1.0}), "llama")
	llama.scale = Vector3.ONE * ESCALA
	_giro.add_child(llama)
	_volutas = Veneno.pieza("llama_orbe", Veneno.material("pintado", {"emision": 0.45, "erosion": 0.05}), "volutas")
	_volutas.scale = Vector3.ONE * ESCALA
	_giro.add_child(_volutas)
	# el orbe, delante de la llama: corazón claro
	var orbe: MeshInstance3D = Veneno.pieza("seta_mota", Veneno.material("pintado", {"emision": 0.9}))
	orbe.rotation.x = PI * 0.5
	orbe.scale = Vector3.ONE * RADIO_ORBE * 0.95
	orbe.position.z = RADIO_ORBE * 0.45
	_giro.add_child(orbe)
	var luz := OmniLight3D.new()
	luz.light_color = Veneno.LUZ
	luz.light_energy = 0.5
	luz.omni_range = 0.9
	luz.shadow_enabled = false
	add_child(luz)
	_colocar()


func _process(delta: float) -> void:
	_t += delta
	_colocar()


func _colocar() -> void:
	if _giro == null or not is_inside_tree():
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	var yaw: float = cam.global_rotation.y if cam != null else 0.0
	_giro.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position)
	_volutas.position = Vector3(0.006 * sin(_t * 5.0), 0.012 * sin(_t * 3.3), 0.0)
