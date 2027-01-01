extends Node
## 27/12/2026 · EL INTERRUPTOR DEL NIVEL DE PRUEBA PtIaGoblins. La IA nueva de los goblins viene encendida de serie desde el 30/12; este nodo la enciende (por si acaso) mientras el nivel está cargado y al salir deja cada
## interruptor como estaba (así jugarlo no cambia el resto del juego). Alt+F8 alterna TODO entre «IA nueva» e «IA de antes», para compararlas en el mismo sitio; un rótulo abajo a la
## izquierda dice cuál se está jugando.
## Alt+F8 no pisa otra: F8 sola es de la maqueta (y en el kit demo no responde), Ctrl+F6 las capacidades y Alt+F7 el pulido del canouro.

const TECLA: Key = KEY_F8          ## con Alt

var nueva: bool = true             ## se está jugando la IA nueva
var _antes: Array = []             ## lo que valía cada interruptor al entrar
var _rotulo: Label = null


func _ready() -> void:
	_antes = valores()
	poner(true)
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
	_pintar()


func _exit_tree() -> void:
	_aplicar(_antes)


## 28/12: los guerreros de la sala llevan escudo de madera (para probar AVANZA CUBIERTO). Se mira cada fotograma: así lo llevan también los que la sala vuelva a crear al reintentar.
func _process(_delta: float) -> void:
	for n in get_tree().get_nodes_in_group("combate3d"):
		var c: Combate3D = n as Combate3D
		if c != null and not c.muerto and c.escudo == null and c.pj != null and is_instance_valid(c.pj) and c.pj.id == "goblin_warrior_chibi":
			Escudo3D.equipar(c)


## Los ocho interruptores, en este orden: embestida, flanqueo, cubrir al arquero, recoloca, huida, escape, adelanto, avanzar cubierto.
static func valores() -> Array:
	return [GoblinEmbestida.ACTIVO, Combate3D.FLANQUEO_REAL, Combate3D.CUBRE_ARQUERO, ArqueroTactica.RECOLOCA, ArqueroTactica.HUIDA, ArqueroTactica.ESCAPE, ArqueroTactica.ADELANTO,
		Escudo3D.AVANZA_CUBIERTO]


static func _aplicar(v: Array) -> void:
	if v.size() != 8:
		return
	GoblinEmbestida.ACTIVO = v[0]
	Combate3D.FLANQUEO_REAL = v[1]
	Combate3D.CUBRE_ARQUERO = v[2]
	ArqueroTactica.RECOLOCA = v[3]
	ArqueroTactica.HUIDA = v[4]
	ArqueroTactica.ESCAPE = v[5]
	ArqueroTactica.ADELANTO = v[6]
	Escudo3D.AVANZA_CUBIERTO = v[7]


## Enciende (IA nueva) o apaga (la de antes) los ocho a la vez.
func poner(encendida: bool) -> void:
	nueva = encendida
	var v: Array = []
	v.resize(8)
	v.fill(encendida)
	_aplicar(v)
	_pintar()


func _pintar() -> void:
	if _rotulo != null:
		_rotulo.text = "IA de goblins: %s (Alt+F8 para comparar)" % ("NUEVA" if nueva else "DE ANTES")


func _input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == TECLA and k.alt_pressed:
		poner(not nueva)
		PlayLog.event("ia_goblins_alternada", {"nueva": nueva})
		get_viewport().set_input_as_handled()
