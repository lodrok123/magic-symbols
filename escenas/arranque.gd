extends Control
## ARRANQUE DEL JUEGO (29/11). Es la `run/main_scene`: una pantalla negra con «Cargando» que lee el menú principal en segundo plano y salta a él.
##
## POR QUÉ. El primer script del juego que se carga arrastra a todos los demás (se nombran unos a otros con `class_name`): compilarlos son unos 7 s desde el proyecto
## y unos 4,5 s en un juego exportado (medido el 29/11). Con el menú como escena principal, ese tiempo era la ventana con el logo de Godot, sin moverse. Aquí la
## compilación va en otro hilo y mientras tanto la pantalla dice qué pasa y los puntos se mueven.
##
## REGLA: este script NO puede nombrar ninguna clase del juego (ni `Niveles`, ni `Sfx`, ni un `preload` de otro script): en cuanto nombre una, se compila todo
## antes de pintar el primer fotograma y la pantalla no sirve de nada. Por eso el aspecto (negro, rótulo abajo a la derecha) está copiado del fundido de
## `Niveles._velo` en vez de reutilizarlo.

const MENU: String = "res://escenas/MenuPrincipal.tscn"
const FOTOGRAMAS_ANTES_DE_LEER: int = 2          ## que el rótulo llegue a pantalla antes de pedir la lectura
const PUNTOS_POR_SEGUNDO: float = 2.5
const TXT: String = "Cargando"

var _rotulo: Label
var _fotogramas: int = 0
var _t: float = 0.0
var _pedido: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var negro := ColorRect.new()
	negro.color = Color.BLACK
	negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(negro)
	_rotulo = Label.new()
	_rotulo.text = TXT
	_rotulo.add_theme_font_size_override("font_size", 26)
	_rotulo.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	_rotulo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_rotulo.offset_left = -200.0          # alineado a la izquierda desde un punto fijo: los puntos crecen sin mover la palabra
	_rotulo.offset_top = -70.0
	_rotulo.offset_right = -20.0
	_rotulo.offset_bottom = -30.0
	add_child(_rotulo)


func _process(delta: float) -> void:
	_fotogramas += 1
	_t += delta
	_rotulo.text = TXT + ".".repeat(1 + int(_t * PUNTOS_POR_SEGUNDO) % 3)
	if not _pedido:
		if _fotogramas >= FOTOGRAMAS_ANTES_DE_LEER:
			_pedido = true
			if ResourceLoader.load_threaded_request(MENU, "PackedScene", false) != OK:
				get_tree().change_scene_to_file(MENU)      # no se pudo pedir en segundo plano: como antes
		return
	match ResourceLoader.load_threaded_get_status(MENU):
		ResourceLoader.THREAD_LOAD_LOADED:
			set_process(false)
			get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(MENU) as PackedScene)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			set_process(false)
			get_tree().change_scene_to_file(MENU)
