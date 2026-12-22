extends Node
## PROBAR «EL DIBUJO COMO IDENTIDAD» (22/12/2026). `tools\probar_identidad_dibujo.cmd`. El Bosque 01 de la ruta, junto al cofre legendario de la laxe del laberinto (el que da Rebote), con tres
## hechizos de fuego en el libro: E abre el cofre y se dibuja la runa nueva; F6 lo cierra y olvida la runa para repetir. Abajo, el nombre de cada página; al apuntar, las runas del hechizo; en el
## libro (T), la hoja «Tus hechizos» en cuanto se ha lanzado alguno. La partida nace vacía y no se guarda.

const RUTA: String = "res://escenas/Bosque01C.tscn"
const COFRE: String = "cats10_cofre"

var cofre: Puzle3D.CofrePuzle = null             ## (las pruebas miran si ya está lista)
var _lanzador: Lanzador3D = null
var _jugador: Node3D = null


func _ready() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Repertoire.recordados = []
	var nivel: Node = (load(RUTA) as PackedScene).instantiate()
	add_child(nivel)
	while _jugador == null or not bool(_jugador.call("puede_lanzar")):
		await get_tree().process_frame
		_lanzador = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
		_jugador = _lanzador.jugador if _lanzador != null else null
	for pz: Node in nivel.find_children("*", "Puzle3D", true, false):
		if cofre == null:
			cofre = pz.call("nodo", COFRE) as Puzle3D.CofrePuzle
	if cofre == null:
		push_error("probar_identidad_dibujo: no está el cofre «%s»" % COFRE)
		return
	for e in get_tree().get_nodes_in_group("combate3d"):
		(e as Combate3D).quieto = true
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	var l := Label.new()
	l.text = _texto()
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.position.y = 8
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(l)
	_preparar()


func _texto() -> String:
	return "E  Abrir el cofre   ·   F6  Repetir   ·   T  Libro"


func _preparar() -> void:
	for i in 3:
		_lanzador.select_page(i)
		_lanzador.clear_sequence()
		_lanzador.place_element("fuego")
		_lanzador.place_sigil(["flecha", "linea_x", "linea_z"][i])
	_lanzador.select_page(0)
	var c: Vector2i = cofre.celda + Vector2i(0, 1)
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var pj: Node3D = _jugador.get("pj") as Node3D
	if pj != null:
		pj.position = p
	_jugador.position = p


func _unhandled_key_input(ev: InputEvent) -> void:
	if cofre == null or not ev.is_pressed() or ev.is_echo() or (ev as InputEventKey).keycode != KEY_F6:
		return
	if is_instance_valid(cofre.secuencia):
		if cofre.secuencia.activa:
			cofre.secuencia.cancelar()
		cofre.secuencia.queue_free()
	cofre.secuencia = null
	for pista in get_tree().get_nodes_in_group(PistaGlifo.GRUPO):
		pista.queue_free()
	Flags.i().quitar(cofre.flag_abierto)
	Flags.i().quitar(Puzle3D.FLAG_GLIFO_GANADO + cofre.glifo)
	Repertoire.lock_sigil(cofre.glifo)
	cofre._gastado_ya = false
	cofre._abriendo = false
	cofre._poner_estado("cerrado")
	_preparar()