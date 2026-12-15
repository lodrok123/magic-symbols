class_name LabFisicas
extends CanvasLayer
## 15/12/2026 (Pablo: «prepara un laboratorio general de testeo de físicas, para no estar creando un laboratorio por cada caso»).
## El MENÚ del laboratorio general. Vive colgado de la raíz y no muere al cambiar de escena: desde cualquier caso,
##   F10 vuelve al menú · F7 caso anterior · F8 caso siguiente.
## Los casos están en `laboratorios/fisicas/casos.json`. Un caso nuevo es una línea: `mapa` (se monta solo con SalaFisica) o `escena`.
##   godot --path . res://laboratorios/LabFisicas.tscn [-- <id del caso>]

const CASOS: String = "res://laboratorios/fisicas/casos.json"
const ESCENA_MENU: String = "res://laboratorios/LabFisicas.tscn"
const ESCENA_SALA: String = "res://laboratorios/fisicas/SalaFisica.tscn"
const GRUPO: String = "lab_fisicas_menu"

## El caso abierto (lo lee SalaFisica al montarse). Vacío = ninguno.
static var caso_actual: Dictionary = {}

var casos: Array = []
var avisos: Array = []          ## casos mal escritos o que apuntan a algo que no existe
var indice: int = -1            ## caso abierto; -1 = en el menú
var _panel: Control = null
var _botones: Array = []
var _detalle: Label = null
var _barra: Label = null
var _marcado: int = 0


static func leer_casos() -> Array:
	var f := FileAccess.open(CASOS, FileAccess.READ)
	if f == null:
		return []
	var d: Variant = JSON.parse_string(f.get_as_text())
	return (d as Dictionary).get("casos", []) if d is Dictionary else []


## El menú vivo, o uno nuevo colgado de la raíz.
static func asegurar(arbol: SceneTree) -> LabFisicas:
	var ya: Node = arbol.get_first_node_in_group(GRUPO)
	if ya != null:
		return ya as LabFisicas
	var m := LabFisicas.new()
	m.name = "LabFisicasMenu"
	arbol.root.add_child(m)
	return m


func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GRUPO)
	casos = leer_casos()
	for c in casos:
		var d: Dictionary = c
		var destino: String = String(d.get("escena", ""))
		if d.has("mapa"):
			destino = "res://mundo/datos_nivel/mapas/%s.txt" % String(d["mapa"])
		if String(d.get("id", "")) == "" or destino == "" or not (ResourceLoader.exists(destino) or FileAccess.file_exists(destino)):
			avisos.append("caso «%s»: no existe %s" % [d.get("id", "?"), destino])


func _ready() -> void:
	_montar()
	mostrar_menu(true)


func _montar() -> void:
	_panel = ColorRect.new()
	(_panel as ColorRect).color = Color(0.07, 0.09, 0.11, 0.97)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 36)
	_panel.add_child(margen)
	var filas := VBoxContainer.new()
	filas.add_theme_constant_override("separation", 10)
	margen.add_child(filas)
	var titulo := Label.new()
	titulo.text = "LABORATORIO DE FÍSICAS"
	titulo.add_theme_font_size_override("font_size", 30)
	filas.add_child(titulo)
	var ayuda := Label.new()
	ayuda.text = "Clic o flechas y Enter para abrir un caso   ·   dentro de un caso: F10 menú · F7 anterior · F8 siguiente"
	ayuda.modulate = Color(1, 1, 1, 0.65)
	filas.add_child(ayuda)
	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 28)
	filas.add_child(cuerpo)
	var rollo := ScrollContainer.new()
	rollo.custom_minimum_size.x = 470
	rollo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(rollo)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollo.add_child(lista)
	var grupo: String = ""
	for i in range(casos.size()):
		var d: Dictionary = casos[i]
		if String(d.get("grupo", "")) != grupo:
			grupo = String(d.get("grupo", ""))
			var cab := Label.new()
			cab.text = grupo.to_upper()
			cab.modulate = Color(1.0, 0.78, 0.4)
			cab.add_theme_font_size_override("font_size", 14)
			if i > 0:
				lista.add_child(Control.new())
			lista.add_child(cab)
		var b := Button.new()
		b.text = "%d · %s" % [i + 1, String(d.get("titulo", d.get("id", "?")))]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(abrir.bind(i))
		b.mouse_entered.connect(_marcar.bind(i))
		lista.add_child(b)
		_botones.append(b)
	_detalle = Label.new()
	_detalle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detalle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detalle.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_detalle.add_theme_font_size_override("font_size", 18)
	cuerpo.add_child(_detalle)
	# La barra que queda a la vista dentro de un caso.
	_barra = Label.new()
	_barra.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_barra.offset_left = 12
	_barra.offset_top = -30
	_barra.offset_bottom = -8
	_barra.offset_right = 900
	_barra.add_theme_constant_override("outline_size", 5)
	_barra.add_theme_font_size_override("font_size", 13)
	_barra.modulate = Color(1, 1, 1, 0.8)
	add_child(_barra)
	_marcar(0)


func _marcar(i: int) -> void:
	if casos.is_empty():
		_detalle.text = "No hay casos en %s" % CASOS
		return
	_marcado = clampi(i, 0, casos.size() - 1)
	for k in range(_botones.size()):
		(_botones[k] as Button).modulate = Color(1.0, 0.85, 0.5) if k == _marcado else Color.WHITE
	var d: Dictionary = casos[_marcado]
	var t: String = String(d.get("titulo", ""))
	if d.has("pista"):
		t += "\n\n" + String(d["pista"])
	if d.has("teclas"):
		t += "\n\nTeclas: " + String(d["teclas"])
	t += "\n\n" + ("Sala montada desde el mapa «%s»" % d["mapa"] if d.has("mapa") else "Escena propia: %s" % String(d.get("escena", "")).get_file())
	if not avisos.is_empty():
		t += "\n\nAVISOS:\n" + "\n".join(avisos)
	_detalle.text = t


func mostrar_menu(si: bool) -> void:
	_panel.visible = si
	_barra.visible = not si
	if si:
		indice = -1
		caso_actual = {}


func indice_de(id: String) -> int:
	for i in range(casos.size()):
		if String((casos[i] as Dictionary).get("id", "")) == id:
			return i
	return -1


func abrir(i: int) -> bool:
	if i < 0 or i >= casos.size():
		return false
	var d: Dictionary = casos[i]
	indice = i
	_marcado = i
	caso_actual = d
	get_tree().paused = false
	mostrar_menu(false)
	indice = i
	caso_actual = d
	_barra.text = "F10 menú · F7 anterior · F8 siguiente      %d/%d  %s" % [i + 1, casos.size(), String(d.get("titulo", ""))]
	return get_tree().change_scene_to_file(ESCENA_SALA if d.has("mapa") else String(d.get("escena", ""))) == OK


func siguiente(paso: int = 1) -> bool:
	if casos.is_empty():
		return false
	return abrir(posmod((indice if indice >= 0 else _marcado - paso) + paso, casos.size()))


func al_menu() -> void:
	get_tree().paused = false
	mostrar_menu(true)
	_marcar(_marcado)
	get_tree().change_scene_to_file(ESCENA_MENU)


func _input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var tecla: int = (e as InputEventKey).keycode
	var usada := true
	if tecla == KEY_F10:
		if indice >= 0:
			al_menu()
	elif tecla == KEY_F8:
		siguiente(1)
	elif tecla == KEY_F7:
		siguiente(-1)
	elif _panel.visible and tecla == KEY_DOWN:
		_marcar(posmod(_marcado + 1, maxi(casos.size(), 1)))
	elif _panel.visible and tecla == KEY_UP:
		_marcar(posmod(_marcado - 1, maxi(casos.size(), 1)))
	elif _panel.visible and (tecla == KEY_ENTER or tecla == KEY_KP_ENTER):
		abrir(_marcado)
	else:
		usada = false
	if usada:
		get_viewport().set_input_as_handled()