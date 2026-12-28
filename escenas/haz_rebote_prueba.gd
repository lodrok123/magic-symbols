extends Node
## 28/12/2026 · LOS MANDOS DEL NIVEL DE PRUEBA PtHazRebote. El haz hereda los glifos de serie (`HechizoVivo.HAZ_HEREDA_GLIFOS`, 26/12); este nodo lo asegura mientras el nivel está cargado y al salir lo deja
## como estaba. Pone las páginas ya preparadas en las teclas 1 a 3 (X cambia de tanda, como `paginas_posicion.gd`). Alt+F10 lo apaga y lo enciende para comparar (la tecla de PtHazCorto, que no se carga a la vez);
## un rótulo abajo a la izquierda dice cuál se está jugando. El salto de zona (Alt+1..4) es de `AtajosPlaytest`.

const TECLA: Key = KEY_F10         ## con Alt

## El libro de las pruebas tiene tres teclas de página: la cuarta (la flecha, para comparar) va en la segunda tanda, que se cambia con X.
const TANDAS: Array = [[
	{"elemento": "fuego", "glifos": ["linea_x", "rebote"], "texto": "Fuego · Haz + Rebote"},
	{"elemento": "agua", "glifos": ["linea_x", "rebote"], "texto": "Agua · Haz + Rebote"},
	{"elemento": "fuego", "glifos": ["linea_x", "rebote", "rebote"], "texto": "Fuego · Haz + 2 Rebotes"}], [
	{"elemento": "fuego", "glifos": ["flecha", "rebote"], "texto": "Fuego · Flecha + Rebote (comparar)"},
	{"elemento": "fuego", "glifos": ["linea_x", "rebote"], "texto": "Fuego · Haz + Rebote"},
	{"elemento": "agua", "glifos": ["linea_x", "rebote"], "texto": "Agua · Haz + Rebote"}]]

var rebota: bool = true            ## se está jugando el haz que rebota
var _antes: Variant = null         ## lo que valía el interruptor al entrar
var _rotulo: Label = null
var _tanda: int = 0                ## índice de `TANDAS`: qué llevan las teclas 1-3


func _ready() -> void:
	_antes = HechizoVivo.HAZ_HEREDA_GLIFOS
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
	_rotulo.add_theme_font_size_override("font_size", 15)
	_rotulo.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	panel.add_child(_rotulo)
	poner(true)


func _exit_tree() -> void:
	if _antes != null:
		HechizoVivo.HAZ_HEREDA_GLIFOS = _antes


## El lanzador se monta unos fotogramas después que la escena.
func _process(_delta: float) -> void:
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


## Enciende o apaga el haz que rebota.
func poner(encendido: bool) -> void:
	rebota = encendido
	HechizoVivo.HAZ_HEREDA_GLIFOS = encendido
	_pintar()


func _pintar() -> void:
	if _rotulo == null:
		return
	var t: String = "Haz que rebota: %s · Alt+F10 para comparar\nAlt+1..4 ir a la zona\n" % ("SÍ" if rebota else "NO")
	for i in (TANDAS[_tanda] as Array).size():
		t += "%d · %s\n" % [i + 1, TANDAS[_tanda][i]["texto"]]
	_rotulo.text = t + "X · cambiar las teclas 1-3\n" + "Vuelve a pulsar la tecla de un haz para sostenerlo"


func _input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == TECLA and k.alt_pressed:
		poner(not rebota)
		PlayLog.event("haz_rebote_alternado", {"rebota": rebota})
		get_viewport().set_input_as_handled()
	elif k != null and k.pressed and not k.echo and k.keycode == KEY_X and not k.alt_pressed:
		_tanda = (_tanda + 1) % TANDAS.size()
		var l: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
		if l != null:
			var ninguna: Array[Dictionary] = []
			l.fichas_combate = ninguna           # `_process` las vuelve a poner con la otra tanda
		_pintar()
		get_viewport().set_input_as_handled()
