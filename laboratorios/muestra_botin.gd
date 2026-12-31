extends Node
## MUESTRA DEL BOTÍN (31/12/2026): los doce objetos que enseñan las piezas de la hoja «materiales_botin», en fila en un claro del Bosque. Se cogen al pasar cerca, como en el juego.
## X los vuelve a soltar. Partida aparte (user://muestra_botin/) y sin autoguardado: no toca las partidas de la demo.

const TECLA: Key = KEY_X
const DIR_PARTIDA: String = "user://muestra_botin/"
const INICIO := Vector2i(7, 21)
const IDS: Array = ["colmillo_goblin", "pelaje_loberno", "garra_canouro", "jiron_escudo", "baba_limo", "resina", "ambar", "corteza", "carbon", "zanahoria", "baya", "esporas"]
const PASO: float = 0.75         ## u entre dos piezas
const DELANTE: float = 2.5       ## u de la jugadora a la fila: fuera del imán, para verlas antes de cogerlas

var piezas: Array = []
var _lanz: Node = null


func _enter_tree() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_PARTIDA + "partidas/"))
	Partida.carpeta = DIR_PARTIDA + "partidas/"
	Partida.ruta_flags_v1 = DIR_PARTIDA + "flags.json"
	Partida.ruta_misiones_v1 = DIR_PARTIDA + "misiones.json"
	Partida.AUTOGUARDADO = false
	Partida.continuar = false
	Partida.ranura_a_cargar = -1
	Flags.nuevo().ruta_guardado = DIR_PARTIDA + "flags.json"
	Misiones.nuevo().ruta_guardado = DIR_PARTIDA + "misiones.json"
	Estado.nuevo()


func _ready() -> void:
	while _lanz == null or _lanz.get("jugador") == null:
		await get_tree().process_frame
		_lanz = get_tree().get_first_node_in_group("spellcaster")
	while not _lanz.jugador.puede_lanzar():
		await get_tree().process_frame
	for n in get_tree().get_nodes_in_group("combate3d"):
		n.quieto = true              # que ningún goblin interrumpa mientras se miran
	soltar()


## Lleva a la jugadora al claro y pone la fila entera otra vez.
func soltar() -> void:
	for b in piezas:
		if is_instance_valid(b):
			b.queue_free()
	piezas.clear()
	var lugar: Node3D = get_parent() as Node3D
	var p: Vector3 = Terreno3D.centro_de(INICIO, Terreno3D.y_pies(INICIO))
	_lanz.jugador.position = p
	lugar._jugador.position = p
	lugar._camara_salto = true
	for i in IDS.size():
		var b: BotinObjeto3D = BotinObjeto3D.soltar(lugar, _lanz.jugador, IDS[i], 1, p)
		b._hasta = p + Vector3((i - (IDS.size() - 1) * 0.5) * PASO, BotinObjeto3D.ALTURA, DELANTE)
		b._base_y = b._hasta.y
		piezas.append(b)


func _unhandled_input(ev: InputEvent) -> void:
	if piezas.is_empty() or not ev is InputEventKey or not ev.pressed or ev.echo or ev.keycode != TECLA:
		return
	soltar()
	get_viewport().set_input_as_handled()
