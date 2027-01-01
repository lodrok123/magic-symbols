extends Node
## 27/12/2026 · EL INTERRUPTOR DEL NIVEL DE PRUEBA PtBalance. Los seis interruptores del balance (nucleo/balance_combate.gd, R1 a R5) y el guerrero que corre (`Combate3D.GUERRERO_CORRE`)
## se encienden aquí mientras el nivel está cargado (desde el 30/12 los seis ya vienen encendidos de serie; el guerrero que corre, no) y al salir los deja como estaban. Alt+F3 alterna los siete: «de ahora» y «de antes»; un rótulo abajo a la
## izquierda dice cuál se está jugando. No toca el haz corto. Los avisos de R6 no tienen interruptor: se ven en los dos.
## F3 sola es de laboratorio (panel de luz de la maqueta): aquí el evento se da por gestionado antes de que llegue.

const Balance = preload("res://nucleo/balance_combate.gd")
const TECLA: Key = KEY_F3          ## con Alt

var nuevo: bool = true             ## se está jugando el balance nuevo
var _antes: Array = []             ## lo que valía cada interruptor al entrar
var _rotulo: Label = null


func _ready() -> void:
	_antes = valores()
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
	panel.offset_bottom = -16.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(panel)
	_rotulo = Label.new()
	_rotulo.add_theme_font_size_override("font_size", 16)
	_rotulo.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	panel.add_child(_rotulo)
	poner(true)


func _exit_tree() -> void:
	if _antes.size() == 7:
		Balance.poner(_antes.slice(0, 6))
		Combate3D.GUERRERO_CORRE = _antes[6]


## Los siete: los seis de Balance (en el orden de `Balance.valores()`) y el guerrero que corre.
static func valores() -> Array:
	var v: Array = Balance.valores()
	v.append(Combate3D.GUERRERO_CORRE)
	return v


## Enciende o apaga los siete.
func poner(encendido: bool) -> void:
	nuevo = encendido
	Balance.poner_todos(encendido)
	Combate3D.GUERRERO_CORRE = encendido
	if _rotulo != null:
		_rotulo.text = "Combate: %s · Alt+F3 para comparar" % ("NUEVO" if nuevo else "DE ANTES")


func _input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == TECLA and k.alt_pressed:
		poner(not nuevo)
		PlayLog.event("balance_alternado", {"nuevo": nuevo})
		get_viewport().set_input_as_handled()
