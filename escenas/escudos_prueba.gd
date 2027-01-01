extends Node
## 27/12/2026 · EL INTERRUPTOR DEL NIVEL DE PRUEBA PtEscudos. Alt+F5 alterna `Escudo3D.BLOQUEO_NUEVO` (las animaciones de bloqueo por material frente al parry de antes) y un rótulo abajo a la
## izquierda dice cuál se está viendo. Al salir del nivel queda como estaba.
## Alt+F5 no pisa otra: cogidas Alt+F7, Alt+F8, Alt+F9, Alt+F10, Alt+F11, Ctrl+F6, F7 y F8. El evento se da por gestionado para que no llegue a las teclas de función sueltas.

const TECLA: Key = KEY_F5         ## con Alt

var _antes: bool = true
var _rotulo: Label = null


func _ready() -> void:
	_antes = Escudo3D.BLOQUEO_NUEVO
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
	Escudo3D.BLOQUEO_NUEVO = _antes


func poner(nuevo: bool) -> void:
	Escudo3D.BLOQUEO_NUEVO = nuevo
	if _rotulo != null:
		_rotulo.text = "Bloqueo: NUEVO (madera y metal) · Alt+F5 para comparar" if nuevo else "Bloqueo: DE ANTES (el mismo parry para los dos, sin aguante) · Alt+F5 para comparar"


func _input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == TECLA and k.alt_pressed:
		poner(not Escudo3D.BLOQUEO_NUEVO)
		PlayLog.event("bloqueo_escudo_alternado", {"nuevo": Escudo3D.BLOQUEO_NUEVO})
		get_viewport().set_input_as_handled()
