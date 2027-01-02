extends Node
## OLLA DE COCINA (1/1/2027). Hijo de un brasero `modelo=olla` (lo crea `Puzle3D._crear_brasero`): solo se cocina junto a una olla encendida.
## El fuego es el del brasero, sin reglas nuevas (lo enciende el fuego, lo apaga el agua). Aquí solo se ofrece «Cocinar» con la E, se abre la
## cocina de la Bolsa y, mientras arde, sale vapor por la boca del cazo. `jugador/cocina.gd` pregunta al grupo `olla_cocina` por `al_alcance`.

const GRUPO: StringName = &"olla_cocina"
const ArteEntorno = preload("res://presentacion/arte_entorno_3d.gd")
const VAPOR_ALTO: float = 1.3          ## u sobre el suelo: la boca del cazo (mide 1,35)
const VAPOR_ESC: float = 0.4
const VAPOR_RADIO: float = 0.25

var brasero: Reactivo3D = null
var vapor: GPUParticles3D = null


func preparar(br: Reactivo3D) -> void:
	brasero = br


## Convierte un brasero ya montado en olla: el cazo de campamento con la lumbre al pie y este componente. La usan los mapas (`modelo=olla`) y
## la economía de prueba de Monte Sumicio (escenas/economia_sumicio.gd).
static func vestir(br: Reactivo3D) -> void:
	var raiz: Node3D = (load("res://arte/piezas/campamento_cazo.tscn") as PackedScene).instantiate() as Node3D
	var modelo: Node3D = raiz.get_node("modelo") as Node3D      # sin el «cuerpo» de la escena: de la solidez se encarga quien pone el brasero
	raiz.remove_child(modelo)
	raiz.free()
	br.mult_emision = 0.2                                        # como los del pack: que el cazo entero no salga naranja al arder
	# La llama nace sobre las piedras de la base y lame el culo del cazo, que cuelga del trípode. Sin las lenguas de suelo, que a esa altura quedarían en el aire.
	br.llama.connect(BraseroPack._al_cambiar_llama.bind(br))
	br.cambiar_visual(modelo, [0.38, 0.55, 0.18, 1.35])
	var olla: Node = (load("res://objetos/olla_cocina_3d.gd") as GDScript).new()
	olla.name = "OllaCocina"
	olla.call("preparar", br)
	br.add_child(olla)


func _ready() -> void:
	add_to_group(GRUPO)
	add_to_group(PistaProximidad.GRUPO)
	PistaProximidad.asegurar(get_tree())
	# El brasero se apunta en su `_ready` a los que persigue el glifo Buscar: la olla se sale después, vaya en el orden que vaya.
	if brasero.is_node_ready():
		_fuera_de_buscar()
	else:
		brasero.ready.connect(_fuera_de_buscar, CONNECT_ONE_SHOT)
	brasero.hoguera_abierta.connect(_abrir)
	brasero.llama.connect(_al_cambiar_llama)
	if brasero.is_lit:
		_al_cambiar_llama(true)


func _fuera_de_buscar() -> void:
	brasero.remove_from_group(Reactivo3D.GRUPO_BRASERO)


## ¿Está encendida y `j` a su alcance? (el mismo alcance que la E de una hoguera)
func al_alcance(j: Node3D) -> bool:
	if j == null or not j.is_inside_tree() or brasero == null or not brasero.is_lit:
		return false
	return PistaProximidad.dist_plana(j.global_position, brasero.global_position) <= Reactivo3D.ALCANCE_HOGUERA


func accion_pista() -> String:
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	var j: Node3D = lanz.get("jugador") as Node3D if lanz != null else null
	return "Cocinar" if al_alcance(j) else ""


func _abrir(_celda: Vector2i) -> void:
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	var menu: Variant = lanz.get("menu") if lanz != null else null
	if menu is Node and (menu as Node).has_method("abrir_cocina"):
		(menu as Node).call("abrir_cocina")


func _al_cambiar_llama(encendida: bool) -> void:
	if encendida and vapor == null:
		vapor = ArteEntorno.vapor_emisor(brasero, Vector3(0.0, VAPOR_ALTO, 0.0), VAPOR_ESC, true, VAPOR_RADIO)
	if vapor != null:
		vapor.emitting = encendida
