extends Node
## 27/12/2026 · EL INTERRUPTOR DEL NIVEL DE PRUEBA PtHazCorto. El haz corto con daño sostenido (`Hechizo.HAZ_CORTO`) y el guerrero que corre (`Combate3D.GUERRERO_CORRE`) venían apagados de
## serie (el haz, encendido desde el 29/12); este nodo los ENCIENDE mientras el nivel está cargado y al salir los deja como estaban. Alt+F10 alterna SOLO el haz (el guerrero sigue corriendo en los dos casos, para comparar el haz
## en igualdad); un rótulo abajo a la izquierda dice cuál se está jugando.
## Alt+F10 no pisa otra: F10 sola es de laboratorio (ver colisiones en `PlayLog`, capa de agua de la maqueta) y en el kit demo lo de ver colisiones no responde; aquí el evento se da por gestionado
## antes de que llegue a ellas. Cogidas: Alt+F7, Alt+F8, Alt+F9, Alt+F11, Ctrl+F6, F7 y F8.

const TECLA: Key = KEY_F10         ## con Alt

var corto: bool = true             ## se está jugando el haz corto
var _antes: Array = []             ## lo que valía cada interruptor al entrar
var _rotulo: Label = null


func _ready() -> void:
	_antes = valores()
	Combate3D.GUERRERO_CORRE = true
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
	if _antes.size() == 2:
		Hechizo.HAZ_CORTO = _antes[0]
		Combate3D.GUERRERO_CORRE = _antes[1]


## Los dos interruptores, en este orden: haz corto, guerrero que corre.
static func valores() -> Array:
	return [Hechizo.HAZ_CORTO, Combate3D.GUERRERO_CORRE]


## Enciende o apaga el haz corto (el guerrero no se toca).
func poner(encendido: bool) -> void:
	corto = encendido
	Hechizo.HAZ_CORTO = encendido
	_pintar()


## Las casillas que mide el haz de la jugadora con una ᛁ tal como está el interruptor (se calcula, no se escribe a mano).
static func casillas() -> float:
	var h: Hechizo = Hechizo.construir(load("res://nucleo/fire_rune.tres") as RuneData, {"linea_x": 1})
	h.haz_de_jugadora = true
	return h.alcance_haz


func _pintar() -> void:
	if _rotulo == null:
		return
	var n: String = Hechizo.texto_numero(casillas())
	if corto:
		_rotulo.text = "Haz: CORTO (%s casillas, daño sostenido) · Alt+F10 para comparar" % n
	else:
		_rotulo.text = "Haz: DE ANTES (%s casillas, un golpe) · Alt+F10 para comparar" % n


func _input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == TECLA and k.alt_pressed:
		poner(not corto)
		PlayLog.event("haz_corto_alternado", {"corto": corto})
		get_viewport().set_input_as_handled()
