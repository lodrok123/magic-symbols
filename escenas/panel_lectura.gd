class_name PanelLectura
extends CanvasLayer
## 22/12/2026 · EL PANEL DE LECTURA (contrato del hilo de la demo). Todo lo que se lee en la ruta (las hojas de Leonardo, el grimorio, el
## brazalete, la carta) va aquí: título, páginas de texto y un botón para seguir. PAUSA el juego y NO tiene tiempo límite.
## POR QUÉ NO `Habla3D`: sus cajas duran 7 s (`DURA_S`, común a todos los niveles) y las hojas llevan 35-45 palabras: desaparecían antes
## de acabarse de leer, y de las hojas depende el avance. Quien llama pone su flag AL ABRIR (señal `abierto`), no al cerrar.
##
## Uso:  PanelLectura.leer(self, "Hoja V", ["Primera página…", "Segunda…"], func() -> void: Flags.i().poner(HiloDemo.F_VIGAS))
## Una página ronda las 60 palabras (cabe en 1152×648 con la letra del juego). Teclas: E, Intro o Espacio siguen y, en la última,
## cierran; Escape cierra. Mientras está abierto se comen esas teclas (pulsar y soltar) para que no lleguen al juego ni a otros nodos.

signal abierto
signal cerrado

const CAPA: int = 60                              ## por encima de la conversación de la Fraga (56) y del HUD
const ANCHO_PANEL_PX: float = 640.0
const MARGEN_PANTALLA_PX: float = 80.0
const ALTO_TEXTO_MIN_PX: float = 230.0           ## fijo: el panel no salta al cambiar de página
const TAM_TITULO: int = 28
const TAM_TEXTO: int = 21
const TAM_PIE: int = 15
const GUARDA_ENTRADA_FOTOGRAMAS: int = 8          ## la pulsación que abre el panel no lo cierra (en fotogramas, no en segundos: el juego va en pausa)
const FONDO_VELO: Color = Color(0.0, 0.0, 0.0, 0.55)
const TXT_SEGUIR: String = "Seguir  [E]"
const TXT_CERRAR: String = "Cerrar  [E]"

var titulo: String = ""
var paginas: Array = []
var pagina: int = 0
var esta_abierto: bool = false

var _lbl_titulo: Label = null
var _lbl_texto: Label = null
var _lbl_pie: Label = null
var _boton: Button = null
var _raiz: Control = null
var _fotograma_abierto: int = 0
var _estaba_en_pausa: bool = false
var _raton_antes: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


## Crea el panel como hijo de `padre`, lo abre y se libera solo al cerrarse. `al_abrir` / `al_cerrar` se conectan ANTES de abrir
## (si no, `abierto` saldría sin nadie escuchando).
static func leer(padre: Node, titulo_: String, paginas_: Array, al_abrir: Callable = Callable(), al_cerrar: Callable = Callable()) -> PanelLectura:
	var p: PanelLectura = PanelLectura.new()
	padre.add_child(p)
	if al_abrir.is_valid():
		p.abierto.connect(al_abrir)
	if al_cerrar.is_valid():
		p.cerrado.connect(al_cerrar)
	p.cerrado.connect(p.queue_free)
	p.abrir(titulo_, paginas_)
	return p


func _init() -> void:
	layer = CAPA
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	_montar()


func _montar() -> void:
	_raiz = Control.new()
	_raiz.theme = TemaInterfaz.tema()
	_raiz.mouse_filter = Control.MOUSE_FILTER_STOP     # los clics no llegan al juego de detrás
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_raiz)
	var velo := ColorRect.new()
	velo.color = FONDO_VELO
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(velo)
	var centro := CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(centro)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _caja())
	centro.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 12)
	caja.custom_minimum_size.x = minf(ANCHO_PANEL_PX, get_viewport().get_visible_rect().size.x - MARGEN_PANTALLA_PX)
	panel.add_child(caja)
	_lbl_titulo = Label.new()
	_lbl_titulo.add_theme_font_size_override("font_size", TAM_TITULO)
	_lbl_titulo.add_theme_color_override("font_color", TemaInterfaz.BORDE_CALIDO)
	_lbl_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(_lbl_titulo)
	caja.add_child(HSeparator.new())
	_lbl_texto = Label.new()
	_lbl_texto.add_theme_font_size_override("font_size", TAM_TEXTO)
	_lbl_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_texto.custom_minimum_size.y = ALTO_TEXTO_MIN_PX
	caja.add_child(_lbl_texto)
	var pie := HBoxContainer.new()
	caja.add_child(pie)
	_lbl_pie = Label.new()
	_lbl_pie.add_theme_font_size_override("font_size", TAM_PIE)
	_lbl_pie.add_theme_color_override("font_color", TemaInterfaz.TEXTO_SUAVE)
	_lbl_pie.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_pie.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pie.add_child(_lbl_pie)
	_boton = Button.new()
	_boton.focus_mode = Control.FOCUS_NONE        # las teclas las lee `_input`: así Intro no pulsa el botón dos veces
	_boton.custom_minimum_size = Vector2(150.0, 38.0)
	_boton.pressed.connect(siguiente)
	pie.add_child(_boton)


## Panel del juego (oscuro, borde dorado) con un poco más de aire que el de los avisos: se lee a 1152×648.
func _caja() -> StyleBoxFlat:
	var s: StyleBoxFlat = TemaInterfaz.caja_panel()
	s.content_margin_left = 28.0
	s.content_margin_right = 28.0
	s.content_margin_top = 20.0
	s.content_margin_bottom = 18.0
	return s


func abrir(titulo_: String, paginas_: Array) -> void:
	if esta_abierto or paginas_.is_empty():
		return
	titulo = titulo_
	paginas = paginas_.duplicate()
	pagina = 0
	if _raiz == null:
		_montar()
	var arbol: SceneTree = get_tree()
	_estaba_en_pausa = arbol.paused
	_raton_antes = Input.mouse_mode
	arbol.paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	esta_abierto = true
	visible = true
	_fotograma_abierto = Engine.get_process_frames()
	_pintar()
	abierto.emit()


func siguiente() -> void:
	if not esta_abierto:
		return
	if pagina < paginas.size() - 1:
		pagina += 1
		_pintar()
	else:
		cerrar()


func cerrar() -> void:
	if not esta_abierto:
		return
	esta_abierto = false
	visible = false
	_devolver_estado()
	cerrado.emit()


func _pintar() -> void:
	_lbl_titulo.text = titulo
	_lbl_texto.text = String(paginas[pagina])
	_lbl_pie.text = "%d / %d" % [pagina + 1, paginas.size()] if paginas.size() > 1 else ""
	_boton.text = TXT_CERRAR if pagina >= paginas.size() - 1 else TXT_SEGUIR


func _devolver_estado() -> void:
	if is_inside_tree():
		get_tree().paused = _estaba_en_pausa
	Input.mouse_mode = _raton_antes


## Si el nivel se descarga con el panel abierto (morir, viaje), no deja el juego en pausa.
func _exit_tree() -> void:
	if esta_abierto:
		esta_abierto = false
		get_tree().paused = _estaba_en_pausa
		Input.mouse_mode = _raton_antes


## `_input` y no `_unhandled_input`: se adelanta a quien escuche la E o Escape (la conversación de la Fraga, el menú de pausa).
func _input(event: InputEvent) -> void:
	if not esta_abierto or not (event is InputEventKey):
		return
	var k: InputEventKey = event as InputEventKey
	var sigue: bool = k.is_action("interactuar") or k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER or k.keycode == KEY_SPACE
	var sale: bool = k.keycode == KEY_ESCAPE
	if not sigue and not sale:
		return
	get_viewport().set_input_as_handled()             # se come también la tecla al soltarla y las repeticiones
	if not k.pressed or k.echo:
		return
	if Engine.get_process_frames() - _fotograma_abierto < GUARDA_ENTRADA_FOTOGRAMAS:
		return
	if sale:
		cerrar()
	else:
		siguiente()
