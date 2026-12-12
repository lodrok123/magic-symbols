extends Node

## REVISIÓN JUGABLE DE LOS REACTIVOS (12/12/2026, Pablo: «para los reactivos no vale una foto estática, tendría que ser interactuable»).
## Va en escenas/PruebaMuestrarioReactivos.tscn. Lleva a la jugadora de pieza en pieza por el muestrario, con el kit de pruebas, para que Pablo
## le lance lo que quiera y diga allí mismo qué le parece:
##   · AvPág / RePág      pieza siguiente / anterior (en el orden de la tanda: primero las que Claude propone cambiar)
##   · Inicio             la siguiente pieza sin veredicto
##   · F5                 reinicia el nivel y vuelve a esta pieza (para repetir una que ya se quemó o se rompió)
##   · Intro              panel de veredicto: 1 Aceptado · 2 A cambiar · 3 Rechazado, comentario (Tab), Ctrl+Intro guarda, Esc cancela
## El panel de la derecha dice qué pieza es y lo que MIDIÓ la matriz con fuego, agua, tierra, E y pulso (docs/MATRIZ_REACTIVOS.md).
## Guarda en docs/conceptos/reactivos/revision.json, clave `puzles_juego` (el nivel 2 «en el juego» del laboratorio de conceptos, que lee el mismo archivo).

const INDICE: String = "res://herramientas/matriz_reactivos/muestrario.json"
const TANDA: String = "res://docs/conceptos/reactivos"
const DECISIONES: Dictionary = {"aceptado": "Aceptado", "cambiar": "A cambiar", "rechazado": "Rechazado"}
const MARCAS: Dictionary = {"aceptado": "✔", "cambiar": "✎", "rechazado": "✖", "": "○"}
const CREMA := Color(1.0, 0.93, 0.72)

static var _volver_a: String = ""        ## id de la pieza a la que hay que volver tras F5

var ruta_revision: String = TANDA + "/revision.json"     ## redirigible (la prueba lo apunta a user://)
var piezas: Array = []                   ## [{id, titulo, medido, propone, obj: Vector2i, desde: Vector2i}] en el orden de la tanda
var revision: Dictionary = {}            ## id -> {decision, comentario, fecha}
var actual: int = -1
var _hud: RichTextLabel = null
var _panel: PanelContainer = null
var _raiz: Control = null
var _caja: TextEdit = null
var _botones: Dictionary = {}
var _cab: Label = null
var _mensaje: Label = null
var _decision: String = ""
var _abierto: bool = false
var _t: float = 0.0
var _listo: bool = false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_leer()
	_construir()
	_esperar_y_colocar.call_deferred()


func _leer() -> void:
	var sellos: Dictionary = {}
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDICE))
	if not (j is Dictionary):
		return
	for s in (j as Dictionary)["sellos"]:
		sellos[String(s["nombre"])] = s
	var fichas: Array = []
	var analisis: Dictionary = {}
	var c: Variant = JSON.parse_string(FileAccess.get_file_as_string(TANDA + "/conceptos.json")) if FileAccess.file_exists(TANDA + "/conceptos.json") else null
	if c is Dictionary:
		fichas = (c as Dictionary).get("puzzles", [])
	var a: Variant = JSON.parse_string(FileAccess.get_file_as_string(TANDA + "/analisis.json")) if FileAccess.file_exists(TANDA + "/analisis.json") else null
	if a is Dictionary:
		analisis = (a as Dictionary).get("puzles", {})
	if fichas.is_empty():          # sin tanda generada: el orden del muestrario, sin textos
		for n in sellos:
			fichas.append({"id": n, "titulo": n, "antes": ""})
	for f in fichas:
		var id: String = String(f["id"])
		if not sellos.has(id):
			continue
		var s: Dictionary = sellos[id]
		var an: Dictionary = analisis.get(id, {})
		piezas.append({"id": id, "titulo": String(f.get("titulo", id)), "medido": String(f.get("antes", "")), "propone": String(an.get("falta", "")),
			"obj": Vector2i(int(s["obj"][0]), int(s["obj"][1])), "desde": Vector2i(int(s["desde"][0]), int(s["desde"][1]))})
	_leer_revision()


func _leer_revision() -> void:
	revision = {}
	if FileAccess.file_exists(ruta_revision):
		var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_revision))
		if r is Dictionary and (r as Dictionary).get("puzles_juego") is Dictionary:
			revision = (r as Dictionary)["puzles_juego"]


func _esperar_y_colocar() -> void:
	var n: int = 0
	while _jugador() == null and n < 1200:
		await get_tree().process_frame
		n += 1
	for i in 30:
		await get_tree().process_frame
	_listo = true
	var destino: int = 0
	if _volver_a != "":
		for i in piezas.size():
			if String(piezas[i]["id"]) == _volver_a:
				destino = i
		_volver_a = ""
	ir_a(destino)


# ---------------------------------------------------------------------------------------------------------------------
#  Moverse por las piezas
# ---------------------------------------------------------------------------------------------------------------------

func ir_a(i: int) -> bool:
	var j: Node3D = _jugador()
	if piezas.is_empty() or j == null:
		return false
	actual = posmod(i, piezas.size())
	var c: Vector2i = sitio_de(actual)
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var pj: Node3D = j.get("pj") as Node3D
	if pj != null:
		pj.position = p
	j.position = p
	_pintar()
	return true


## Dónde se deja a la jugadora: pegada a la pieza por el lado desde el que se le lanza (así la pieza queda en pantalla); si esa casilla no se pisa, en `desde`.
func sitio_de(i: int) -> Vector2i:
	var obj: Vector2i = piezas[i]["obj"]
	var desde: Vector2i = piezas[i]["desde"]
	var cerca: Vector2i = obj + Vector2i(signi(desde.x - obj.x), signi(desde.y - obj.y))
	if cerca != obj and not Terreno3D.bloqueada(cerca) and Terreno3D.pisable(cerca, 0, true, 1, false):
		return cerca
	return desde


func siguiente_pendiente() -> bool:
	for paso in range(1, piezas.size() + 1):
		var i: int = posmod(actual + paso, piezas.size())
		if decision_de(String(piezas[i]["id"])) == "":
			return ir_a(i)
	return false


func decision_de(id: String) -> String:
	return String((revision.get(id, {}) as Dictionary).get("decision", ""))


func reiniciar() -> void:
	if actual >= 0:
		_volver_a = String(piezas[actual]["id"])
	Flags.nuevo()
	Estado.nuevo()
	get_tree().paused = false
	get_tree().reload_current_scene()


## La pieza más cercana a la jugadora pasa a ser la actual (por si llega andando a otro sello).
func _seguir() -> void:
	var j: Node3D = _jugador()
	if j == null or piezas.is_empty():
		return
	var aqui: Vector2i = Terreno3D.celda_de(j.global_position)
	var mejor: int = actual
	var md: int = 999999
	for i in piezas.size():
		var d: Vector2i = (piezas[i]["obj"] as Vector2i) - aqui
		var dist: int = maxi(absi(d.x), absi(d.y))
		if dist < md:
			md = dist
			mejor = i
	if md <= 3 and mejor != actual:
		actual = mejor
		_pintar()


func _process(delta: float) -> void:
	if not _listo or _abierto:
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.4
		_seguir()


func _input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.pressed or ev.echo or not _listo:
		return
	var k: InputEventKey = ev
	if _abierto:
		if k.keycode == KEY_ESCAPE:
			_cerrar()
		elif (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER) and k.ctrl_pressed:
			guardar()
		elif not _caja.has_focus() and k.keycode in [KEY_1, KEY_2, KEY_3]:
			elegir(["aceptado", "cambiar", "rechazado"][k.keycode - KEY_1])
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if get_tree().paused:
		return
	match k.keycode:
		KEY_PAGEDOWN:
			ir_a(actual + 1)
		KEY_PAGEUP:
			ir_a(actual - 1)
		KEY_HOME:
			siguiente_pendiente()
		KEY_F5:
			reiniciar()
		KEY_ENTER, KEY_KP_ENTER:
			abrir()
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------------------------------------------------
#  Veredicto
# ---------------------------------------------------------------------------------------------------------------------

func abrir() -> bool:
	if _abierto or actual < 0:
		return false
	var id: String = String(piezas[actual]["id"])
	var r: Dictionary = revision.get(id, {})
	_cab.text = "%d / %d · %s" % [actual + 1, piezas.size(), String(piezas[actual]["titulo"])]
	_caja.text = String(r.get("comentario", ""))
	_decision = ""
	for b in _botones.values():
		(b as Button).button_pressed = false
	elegir(String(r.get("decision", "")))
	_mensaje.text = ""
	get_tree().paused = true
	_raiz.visible = true
	_abierto = true
	return true


func elegir(decision: String) -> void:
	if not DECISIONES.has(decision):
		return
	_decision = decision
	for d in _botones:
		(_botones[d] as Button).button_pressed = d == decision
	_mensaje.text = ""


func poner_comentario(t: String) -> void:
	_caja.text = t


func guardar() -> bool:
	if not _abierto:
		return false
	if _decision == "":
		_mensaje.text = "Elige Aceptado, A cambiar o Rechazado."
		return false
	var comentario: String = _caja.text.strip_edges()
	if _decision == "cambiar" and comentario == "":
		_mensaje.text = "«A cambiar» necesita un comentario: qué hay que cambiar."
		return false
	var fecha: String = Time.get_datetime_string_from_system(false, true)
	# Se relee el archivo antes de escribir: el laboratorio de conceptos guarda en el mismo (clave `puzles`).
	var todo: Dictionary = {}
	if FileAccess.file_exists(ruta_revision):
		var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_revision))
		if r is Dictionary:
			todo = r
	if not (todo.get("puzles") is Dictionary):
		todo["puzles"] = {}
	if not (todo.get("puzles_juego") is Dictionary):
		todo["puzles_juego"] = {}
	todo["tanda"] = "Elementos reactivos (muestrario medido)"
	todo["actualizado"] = fecha
	(todo["puzles_juego"] as Dictionary)[String(piezas[actual]["id"])] = {"decision": _decision, "comentario": comentario, "fecha": fecha, "origen": "muestrario jugable"}
	var fa: FileAccess = FileAccess.open(ruta_revision, FileAccess.WRITE)
	if fa == null:
		_mensaje.text = "No se pudo escribir %s" % ruta_revision
		return false
	fa.store_string(JSON.stringify(todo, " "))
	fa.close()
	revision = todo["puzles_juego"]
	_cerrar()
	_pintar()
	return true


func _cerrar() -> void:
	_abierto = false
	_raiz.visible = false
	get_tree().paused = false


# ---------------------------------------------------------------------------------------------------------------------
#  Pantalla
# ---------------------------------------------------------------------------------------------------------------------

func _construir() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 6
	add_child(capa)
	_panel = PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.04, 0.04, 0.78)
	fondo.set_corner_radius_all(6)
	fondo.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", fondo)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_panel)
	_hud = RichTextLabel.new()
	_hud.bbcode_enabled = true
	_hud.fit_content = true
	_hud.scroll_active = false
	_hud.custom_minimum_size = Vector2(430, 0)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_theme_font_size_override("normal_font_size", 14)
	_hud.add_theme_font_size_override("bold_font_size", 16)
	_hud.add_theme_color_override("default_color", CREMA)
	_panel.add_child(_hud)
	# Panel de veredicto
	var capa2 := CanvasLayer.new()
	capa2.layer = 20
	add_child(capa2)
	_raiz = ColorRect.new()
	(_raiz as ColorRect).color = Color(0, 0, 0, 0.45)
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.visible = false
	capa2.add_child(_raiz)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(centro)
	var marco := PanelContainer.new()
	var f2 := StyleBoxFlat.new()
	f2.bg_color = Color(0.13, 0.11, 0.09, 0.97)
	f2.set_corner_radius_all(8)
	f2.set_content_margin_all(18)
	marco.add_theme_stylebox_override("panel", f2)
	centro.add_child(marco)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = Vector2(560, 0)
	marco.add_child(col)
	_cab = Label.new()
	_cab.add_theme_font_size_override("font_size", 19)
	_cab.add_theme_color_override("font_color", CREMA)
	col.add_child(_cab)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	col.add_child(fila)
	var grupo := ButtonGroup.new()
	var n: int = 1
	for d in DECISIONES:
		var b := Button.new()
		b.text = "%d · %s" % [n, DECISIONES[d]]
		b.toggle_mode = true
		b.button_group = grupo
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(elegir.bind(d))
		fila.add_child(b)
		_botones[d] = b
		n += 1
	_caja = TextEdit.new()
	_caja.placeholder_text = "Comentario (Tab para escribir; obligatorio en «A cambiar»)"
	_caja.custom_minimum_size = Vector2(0, 130)
	_caja.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	col.add_child(_caja)
	_mensaje = Label.new()
	_mensaje.add_theme_color_override("font_color", Color(0.95, 0.5, 0.4))
	col.add_child(_mensaje)
	var pie := Label.new()
	pie.text = "1 / 2 / 3 eligen · Ctrl+Intro guarda · Esc cancela"
	pie.add_theme_color_override("font_color", Color(0.75, 0.7, 0.6))
	col.add_child(pie)


func _pintar() -> void:
	if _hud == null or actual < 0 or piezas.is_empty():
		return
	var p: Dictionary = piezas[actual]
	var hechas: int = 0
	for q in piezas:
		hechas += int(decision_de(String(q["id"])) != "")
	var dec: String = decision_de(String(p["id"]))
	var t: String = "[b]REACTIVOS %d / %d[/b]   (revisadas %d)\n" % [actual + 1, piezas.size(), hechas]
	t += "[b]%s[/b]  %s %s\n" % [String(p["titulo"]), String(MARCAS.get(dec, "○")), String(DECISIONES.get(dec, "sin veredicto"))]
	var com: String = String((revision.get(String(p["id"]), {}) as Dictionary).get("comentario", ""))
	if com != "":
		t += "[i]%s[/i]\n" % com
	if String(p["medido"]) != "":
		var medido: String = String(p["medido"])
		medido = "MEDIDO con una flecha, una E o un pulso:\n" + medido.substr(medido.find("\n") + 1)      # la primera línea de la ficha habla de las fotos del lab
		t += "\n[color=#c8b890]%s[/color]\n" % medido.replace("[", "(").replace("]", ")")
	if String(p["propone"]) != "":
		t += "\n[color=#e8c070]Claude: %s[/color]\n" % String(p["propone"])
	t += "\n[color=#a09880]AvPág/RePág pieza · Inicio siguiente sin veredicto\nF5 reiniciar esta pieza · Intro veredicto[/color]"
	_hud.text = t
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_panel.reset_size()
	_panel.position = Vector2(vp.x - _panel.size.x - 16.0, 90.0)


func _jugador() -> Node3D:
	var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
	return lz.get("jugador") as Node3D if lz != null and lz.get("jugador") != null else null
