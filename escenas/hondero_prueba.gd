extends Node
## 28/12/2026 · LOS MANDOS DE LA SALA DEL HONDERO (PtHondero). Pone las páginas ya preparadas en las teclas 1 a 3 (X cambia de tanda, como en `haz_rebote_prueba.gd`) y Alt+R
## repite el combate (recarga la escena). Un panel abajo a la izquierda dice qué hay en cada tecla.

const TANDAS: Array = [[
	{"elemento": "fuego", "glifos": ["flecha"], "texto": "Fuego · Flecha"},
	{"elemento": "fuego", "glifos": ["flecha", "rebote"], "texto": "Fuego · Flecha + Rebote"},
	{"elemento": "fuego", "glifos": ["flecha", "buscar"], "texto": "Fuego · Flecha + Buscar"}], [
	{"elemento": "fuego", "glifos": ["linea_x"], "texto": "Fuego · Haz"},
	{"elemento": "fuego", "glifos": ["linea_z"], "texto": "Fuego · Muro"},
	{"elemento": "fuego", "glifos": ["flecha", "rebote", "buscar"], "texto": "Fuego · Flecha + Rebote + Buscar"}]]

## La cámara A de esta sala (solo aquí): más atrás y mirando más adelante que la de serie, para que desde la entrada se vean él y sus tres puestos por debajo de los rótulos.
const CAM_ELEV := 30.0
const CAM_DIST := 8.0
const CAM_APUNTE := 3.0            ## casillas por delante de ella (el tope de la cámara)

const FILA_PASILLO := 3            ## la fila de los puestos en PtHondero.txt

var _limpio: bool = false           ## ya se ha quitado el adorno del pasillo
var _rotulo: Label = null
var _tanda: int = 0                ## índice de `TANDAS`: qué llevan las teclas 1-3


func _ready() -> void:
	_camara.call_deferred()             # el nodo raíz pone su preajuste en su _ready, después que este
	var capa := CanvasLayer.new()
	capa.layer = 7
	add_child(capa)
	var panel := PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.04, 0.04, 0.72)
	fondo.set_corner_radius_all(6)
	fondo.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", fondo)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 16.0
	panel.offset_bottom = -170.0             # encima del brazal del HUD
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(panel)
	_rotulo = Label.new()
	_rotulo.add_theme_font_size_override("font_size", 14)
	_rotulo.add_theme_color_override("font_color", Color(0.93, 0.92, 0.88))
	panel.add_child(_rotulo)
	_pintar()


func _camara() -> void:
	var m: Node = get_parent()
	m.set("cp_elev", CAM_ELEV)
	m.set("cp_dist", CAM_DIST)
	m.set("cp_apunte", CAM_APUNTE * Terreno3D.casilla)


## El pasillo del hondero, limpio: fuera los helechos, piedras, ramas y raíces que el bosque arrima a los muros (se confunden con él y le tapan las piernas). Solo la fila de
## los puestos y la de su cobertura.
func _limpiar_pasillo() -> void:
	var borde: Node = get_parent().get_node_or_null("ArteBordeBosque")
	if borde == null or borde.get_child_count() == 0:
		return
	_limpio = true
	for n in borde.get_children():
		if n is Node3D and Terreno3D.celda_de((n as Node3D).global_position).y in [FILA_PASILLO, FILA_PASILLO + 1]:
			n.queue_free()


## El lanzador se monta unos fotogramas después que la escena (y el borde del bosque, también).
func _process(_delta: float) -> void:
	if not _limpio:
		_limpiar_pasillo()
	var l: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if l == null or not l.fichas_combate.is_empty():
		return
	var fichas: Array[Dictionary] = []
	for r in TANDAS[_tanda]:
		for k in l.rune_database:
			if Objetos.elemento_de(l.rune_database[k] as RuneData) == String(r["elemento"]):
				fichas.append({"element": k, "components": [{"sigils": (r["glifos"] as Array).duplicate()}], "origen_explicito": true})
				break
	l.fichas_combate = fichas


func _pintar() -> void:
	var t: String = ""
	for i in (TANDAS[_tanda] as Array).size():
		t += "%d · %s\n" % [i + 1, TANDAS[_tanda][i]["texto"]]
	_rotulo.text = t + "X · cambiar las teclas 1-3\nAlt+R · repetir el combate"


func _input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_R and k.alt_pressed:
		get_viewport().set_input_as_handled()
		PlayLog.event("hondero_repetir")
		get_tree().reload_current_scene()
	elif k.keycode == KEY_X and not k.alt_pressed:
		_tanda = (_tanda + 1) % TANDAS.size()
		var l: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
		if l != null:
			var ninguna: Array[Dictionary] = []
			l.fichas_combate = ninguna           # `_process` las vuelve a poner con la otra tanda
		_pintar()
		get_viewport().set_input_as_handled()
