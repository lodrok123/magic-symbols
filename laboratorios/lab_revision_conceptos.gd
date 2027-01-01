extends Control

## LABORATORIO DE REVISIÓN DE CONCEPTOS DE PUZLES (8/12/2026, Pablo: «segunda integración para bosque. Vamos a crear un laboratorio de revisión
## basándonos en el concepto de aceptado/cambiar/rechazado»). Sirve para decidir QUÉ conceptos de una tanda de láminas se montan, antes de montarlos
## (el panel de Intro de los niveles de playtest, escenas/revision_puzles.gd, es para puzles ya jugables; este es para las ideas).
## 8/12, Pablo: «Sí, mete también los ya montados en el laboratorio»: tanda docs/conceptos/montados (herramientas/tanda_conceptos_montados.py), con
## un esquema de cada plantilla; sus decisiones van además al registro del juego (ver `enlazar_juego`).
## 8/12, Pablo: «falta un segundo nivel de ver como queda en el juego». NIVEL 2 («en el juego», tecla J o el botón de la cabecera): si la tanda tiene
## la carpeta `juego/` (fotos de herramientas/captura_salas_montados.gd: <id>.jpg la sala entera, <id>_cerca.jpg la cámara normal; Z alterna),
## cada puzle se decide otra vez viéndolo montado. Las decisiones de cada nivel se guardan aparte: `puzles` (nivel 1) y `puzles_juego` (nivel 2).
##
## Lee de `carpeta` (por defecto la tanda 22-42 de fuego y agua; se puede pasar otra como argumento: `-- res://docs/conceptos/<tanda>`):
##   · conceptos.json  : el encargo de las láminas (`puzzles`: id, titulo, receta, objetivo, antes, solucion…).
##   · analisis.json   : el análisis de Claude por puzle (existe, falta, riesgo, mejora, coste, recomendacion) y `carpeta_laminas`.
##   · <n>.jpg         : la fila de la lámina de cada puzle (herramientas/recortar_laminas_conceptos.py) y <n>_lamina.txt (de qué lámina sale).
## Escribe `revision.json` ({id: {decision, comentario, fecha}}, lo que vale) y añade cada guardado a `revision_historial.jsonl`.
##
## Teclas: ↑/↓ o AvPág/RePág cambian de puzle · 1 / 2 / 3 eligen Aceptado / A cambiar / Rechazado · Tab entra y sale del comentario ·
## Ctrl+Intro guarda (y pasa al siguiente pendiente) · Z enseña la lámina entera · Esc suelta el foco. «A cambiar» pide comentario.

@export var carpeta: String = "res://docs/conceptos/fuego_agua_bosque_22_42"

const DECISIONES: Array[String] = ["aceptado", "cambiar", "rechazado"]
const NOMBRES: Dictionary = {"aceptado": "Aceptado", "cambiar": "A cambiar", "rechazado": "Rechazado", "": "Pendiente"}
const MARCAS: Dictionary = {"aceptado": "✔", "cambiar": "✎", "rechazado": "✖", "": "·"}
const COLORES: Dictionary = {
	"aceptado": Color(0.5, 0.85, 0.45), "cambiar": Color(0.98, 0.76, 0.3), "rechazado": Color(0.95, 0.45, 0.38), "": Color(0.78, 0.74, 0.66),
}
const REC: Dictionary = {"aceptar": "aceptado", "cambiar": "cambiar", "rechazar": "rechazado"}
const FONDO := Color(0.11, 0.095, 0.08)
const PANEL := Color(0.17, 0.145, 0.12)
const CREMA := Color(1.0, 0.93, 0.78)

var ids: Array[String] = []             ## en orden
var conceptos: Dictionary = {}          ## id -> el puzle de conceptos.json
var analisis: Dictionary = {}           ## id -> el análisis de Claude
var revision: Dictionary = {}           ## id -> {decision, comentario, fecha}
var actual: int = 0
var decision: String = ""               ## la elegida en el panel (sin guardar aún)
var titulo_tanda: String = ""
var carpeta_laminas: String = ""
## Tanda de puzles ya montados (analisis.json `"juego": true`, herramientas/tanda_conceptos_montados.py): cada guardado se añade también al registro
## de revisiones del juego, el mismo que escribe el panel de Intro, para que `python tools/validacion_puzles.py importar` lo lleve a la hoja y a la plantilla.
var enlazar_juego: bool = false
var ruta_revisiones_juego: String = "user://playtest_logs/revisiones.jsonl"
var etiqueta_rec: String = "Claude recomienda"
var nivel_revision: int = 1             ## 1 = concepto (esquema o lámina) · 2 = en el juego (capturas de juego/)
var revisiones: Dictionary = {1: {}, 2: {}}  ## nivel -> {id: {decision, comentario, fecha}}; `revision` es la del nivel actual
var hay_juego: bool = false             ## la tanda tiene capturas del juego (carpeta juego/)
var _boton_nivel: Button = null
var _ayuda: Label = null

var _lista: ItemList = null
var _imagen: TextureRect = null
var _cab: Label = null
var _cuenta: Label = null
var _texto: RichTextLabel = null
var _analisis: RichTextLabel = null
var _botones: Dictionary = {}           ## decision -> Button
var _caja: TextEdit = null
var _mensaje: Label = null
var _lamina_entera: bool = false
var _cache: Dictionary = {}             ## ruta -> Texture2D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("res://"):
			carpeta = a
		elif a == "nivel=2":
			nivel_revision = 2
	set_anchors_preset(Control.PRESET_FULL_RECT)
	leer()
	_montar()
	var primero: int = 0
	for i in range(ids.size()):
		if not revision.has(ids[i]):
			primero = i
			break
	mostrar(primero)


# ---------------------------------------------------------------------------------------------------------------------
#  Datos
# ---------------------------------------------------------------------------------------------------------------------

func _json(ruta: String) -> Variant:
	if not FileAccess.file_exists(ruta):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(ruta))


func leer() -> void:
	ids.clear()
	conceptos.clear()
	var c: Variant = _json(carpeta + "/conceptos.json")
	if c is Dictionary:
		for p in (c as Dictionary).get("puzzles", []):
			var v: Variant = (p as Dictionary).get("id", 0)
			var id: String = str(int(v)) if (v is float or v is int) else String(v)   # tanda «montados»: id = id de la plantilla
			ids.append(id)
			conceptos[id] = p
	var a: Variant = _json(carpeta + "/analisis.json")
	if a is Dictionary:
		analisis = (a as Dictionary).get("puzles", {})
		titulo_tanda = String((a as Dictionary).get("titulo", ""))
		carpeta_laminas = String((a as Dictionary).get("carpeta_laminas", ""))
		enlazar_juego = bool((a as Dictionary).get("juego", false))
		etiqueta_rec = String((a as Dictionary).get("etiqueta_recomendacion", "Claude recomienda"))
	var r: Variant = _json(carpeta + "/revision.json")
	revisiones[1] = (r as Dictionary).get("puzles", {}) if r is Dictionary else {}
	revisiones[2] = (r as Dictionary).get("puzles_juego", {}) if r is Dictionary else {}
	hay_juego = DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(carpeta + "/juego"))
	if not hay_juego:
		nivel_revision = 1
	revision = revisiones[nivel_revision]


func guardar() -> String:
	if ids.is_empty():
		return "no hay puzles"
	if decision == "":
		return "Elige Aceptado, A cambiar o Rechazado (1, 2, 3)."
	var com: String = _caja.text.strip_edges()
	if decision == "cambiar" and com == "":
		return "«A cambiar» necesita un comentario: qué cambiarías."
	var id: String = ids[actual]
	var fecha: String = Time.get_datetime_string_from_system(false, true)
	revision[id] = {"decision": decision, "comentario": com, "fecha": fecha}
	var datos: Dictionary = {"tanda": titulo_tanda, "actualizado": fecha, "puzles": revisiones[1]}
	if not (revisiones[2] as Dictionary).is_empty():
		datos["puzles_juego"] = revisiones[2]
	var f := FileAccess.open(carpeta + "/revision.json", FileAccess.WRITE)
	if f == null:
		return "No se pudo escribir revision.json (%s)" % error_string(FileAccess.get_open_error())
	f.store_string(JSON.stringify(datos, "  ", false))
	f.close()
	var h_ruta: String = carpeta + "/revision_historial.jsonl"
	var h := FileAccess.open(h_ruta, FileAccess.READ_WRITE if FileAccess.file_exists(h_ruta) else FileAccess.WRITE)
	if h != null:
		h.seek_end()
		h.store_line(JSON.stringify({"id": id, "nivel": nivel_revision, "decision": decision, "comentario": com, "fecha": fecha}))
		h.close()
	if enlazar_juego:
		var c: Dictionary = conceptos.get(id, {})
		DirAccess.make_dir_recursive_absolute(ruta_revisiones_juego.get_base_dir())
		var j := FileAccess.open(ruta_revisiones_juego, FileAccess.READ_WRITE if FileAccess.file_exists(ruta_revisiones_juego) else FileAccess.WRITE)
		if j == null:
			_pintar_lista()
			return "Guardado en revision.json, pero no en el registro del juego (%s)" % error_string(FileAccess.get_open_error())
		j.seek_end()
		j.store_line(JSON.stringify({"fecha": fecha, "nivel": String(c.get("nivel", "")), "sala": int(c.get("sala", 0)), "puzle": id,
			"titulo": String(c.get("titulo", id)), "decision": decision, "comentario": com, "celda": [], "captura": ProjectSettings.globalize_path(carpeta + "/juego/%s.jpg" % id) if nivel_revision == 2 else "",
			"origen": "laboratorio" if nivel_revision == 1 else "laboratorio_juego"}))
		j.close()
	_pintar_lista()
	return ""


# ---------------------------------------------------------------------------------------------------------------------
#  Interfaz
# ---------------------------------------------------------------------------------------------------------------------

func _etiqueta(texto: String, tam: int, color: Color = CREMA) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l


func _caja_panel(min_ancho: float = 0.0) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	sb.border_color = Color(0.55, 0.38, 0.22)
	sb.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size.x = min_ancho
	return p


func _rico() -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = false
	r.scroll_active = true
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_font_size_override("normal_font_size", 14)
	r.add_theme_font_size_override("bold_font_size", 14)
	r.add_theme_font_size_override("italics_font_size", 14)
	r.add_theme_color_override("default_color", CREMA)
	return r


func _montar() -> void:
	var fondo := ColorRect.new()
	fondo.color = FONDO
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margen.add_theme_constant_override(k, 12)
	add_child(margen)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margen.add_child(v)
	# cabecera
	var cab := HBoxContainer.new()
	_cab = _etiqueta("", 24)
	_cab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(_cab)
	_boton_nivel = Button.new()
	_boton_nivel.focus_mode = Control.FOCUS_NONE
	_boton_nivel.add_theme_font_size_override("font_size", 15)
	_boton_nivel.visible = hay_juego
	_boton_nivel.pressed.connect(func() -> void: cambiar_nivel(3 - nivel_revision))
	cab.add_child(_boton_nivel)
	_cuenta = _etiqueta("", 16, Color(0.85, 0.8, 0.7))
	cab.add_child(_cuenta)
	v.add_child(cab)
	# la fila de la lámina
	_imagen = TextureRect.new()
	_imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_imagen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_imagen.size_flags_stretch_ratio = 0.62
	_imagen.custom_minimum_size.y = 150
	_imagen.mouse_filter = Control.MOUSE_FILTER_STOP
	_imagen.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_alternar_lamina())
	v.add_child(_imagen)
	# abajo: lista · concepto · análisis y decisión
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	var pl := _caja_panel(250)
	_lista = ItemList.new()
	_lista.add_theme_font_size_override("font_size", 14)
	_lista.item_selected.connect(func(i: int) -> void: mostrar(i))
	pl.add_child(_lista)
	h.add_child(pl)
	var pt := _caja_panel()
	pt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texto = _rico()
	pt.add_child(_texto)
	h.add_child(pt)
	var pa := _caja_panel(600)
	var va := VBoxContainer.new()
	va.add_theme_constant_override("separation", 6)
	pa.add_child(va)
	_analisis = _rico()
	va.add_child(_analisis)
	var hb := HBoxContainer.new()
	for i in range(DECISIONES.size()):
		var d: String = DECISIONES[i]
		var b := Button.new()
		b.text = "%d · %s" % [i + 1, NOMBRES[d]]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_pressed_color", COLORES[d])
		b.add_theme_color_override("font_color", (COLORES[d] as Color).darkened(0.25))
		b.pressed.connect(func() -> void: elegir(d))
		hb.add_child(b)
		_botones[d] = b
	va.add_child(hb)
	_caja = TextEdit.new()
	_caja.placeholder_text = "Comentario (obligatorio en «A cambiar»). Tab para entrar y salir; Ctrl+Intro guarda."
	_caja.custom_minimum_size.y = 64
	_caja.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_caja.add_theme_font_size_override("font_size", 14)
	va.add_child(_caja)
	var hg := HBoxContainer.new()
	var bg := Button.new()
	bg.text = "Guardar (Ctrl+Intro)"
	bg.focus_mode = Control.FOCUS_NONE
	bg.add_theme_font_size_override("font_size", 17)
	bg.pressed.connect(_guardar_y_seguir)
	hg.add_child(bg)
	_mensaje = _etiqueta("", 15, Color(0.95, 0.8, 0.5))
	_mensaje.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hg.add_child(_mensaje)
	va.add_child(hg)
	h.add_child(pa)
	_ayuda = _etiqueta("", 14, Color(0.65, 0.6, 0.52))
	v.add_child(_ayuda)
	_pintar_lista()


func _titulo(id: String) -> String:
	var t: String = String((conceptos.get(id, {}) as Dictionary).get("titulo", id)).to_lower()
	return t.substr(0, 1).to_upper() + t.substr(1) if t != "" else id


func _pintar_lista() -> void:
	if _lista == null:
		return
	_lista.clear()
	var n: Dictionary = {"aceptado": 0, "cambiar": 0, "rechazado": 0, "": 0}
	for id in ids:
		var d: String = String((revision.get(id, {}) as Dictionary).get("decision", ""))
		n[d] = int(n.get(d, 0)) + 1
		var i: int = _lista.add_item("%s  %s · %s" % [MARCAS.get(d, "·"), id, _titulo(id)])
		_lista.set_item_custom_fg_color(i, COLORES.get(d, CREMA))
		_lista.set_item_tooltip(i, NOMBRES.get(d, ""))
	if actual < _lista.item_count:
		_lista.select(actual)
		_lista.ensure_current_is_visible()
	_cab.text = titulo_tanda if titulo_tanda != "" else carpeta.get_file()
	if hay_juego:
		_cab.text = ("Nivel 1 · concepto — " if nivel_revision == 1 else "Nivel 2 · en el juego — ") + _cab.text
		_boton_nivel.text = "Ver nivel 2 · en el juego (J)" if nivel_revision == 1 else "Ver nivel 1 · concepto (J)"
	_ayuda.text = "↑↓ puzle · 1 2 3 decisión · Tab comentario · Ctrl+Intro guardar · Z o clic en la imagen: %s%s" % [
		"vista de cerca" if nivel_revision == 2 else "lámina entera", " · J nivel 1 / 2" if hay_juego else ""]
	_cuenta.text = "✔ %d   ✎ %d   ✖ %d   · %d pendientes" % [n["aceptado"], n["cambiar"], n["rechazado"], n[""]]


func _textura(ruta: String) -> Texture2D:
	if _cache.has(ruta):
		return _cache[ruta]
	var img := Image.load_from_file(ProjectSettings.globalize_path(ruta)) if FileAccess.file_exists(ruta) else null
	var t: Texture2D = ImageTexture.create_from_image(img) if img != null else null
	_cache[ruta] = t
	return t


func _ruta_imagen(id: String) -> String:
	if nivel_revision == 2:
		return carpeta + "/juego/%s%s.jpg" % [id, "_cerca" if _lamina_entera else ""]
	if _lamina_entera and carpeta_laminas != "":
		var nombre: String = FileAccess.get_file_as_string(carpeta + "/%s_lamina.txt" % id).strip_edges()
		if nombre != "" and FileAccess.file_exists(carpeta_laminas + "/" + nombre):
			return carpeta_laminas + "/" + nombre
	return carpeta + "/%s.jpg" % id


func mostrar(i: int) -> void:
	if ids.is_empty():
		return
	actual = clampi(i, 0, ids.size() - 1)
	var id: String = ids[actual]
	var c: Dictionary = conceptos.get(id, {})
	var a: Dictionary = analisis.get(id, {})
	var r: Dictionary = revision.get(id, {})
	_imagen.texture = _textura(_ruta_imagen(id))
	_texto.text = "[font_size=18][b]%s · %s[/b][/font_size]\n[color=#f0b060]%s[/color]\n[i]%s[/i]\n\n[b]Antes[/b]\n%s\n\n[b]Solución[/b]\n%s\n\n[color=#a89a80][b]Trabajo que anota la lámina[/b]\n%s[/color]" % [
		id, _titulo(id), String(c.get("receta", "")), String(c.get("objetivo", "")), String(c.get("antes", "")), String(c.get("solucion", "")),
		String(c.get("reutilizacion_y_trabajo_pendiente", ""))]
	var rec: String = String(a.get("recomendacion", ""))
	var col: Color = COLORES.get(REC.get(rec, ""), CREMA)
	_analisis.text = "[b]" + etiqueta_rec + ":[/b] [color=#%s][b]%s[/b][/color]   ·   coste %s\n\n[b]Ya existe[/b]\n%s\n\n[b]Falta[/b]\n%s\n\n[b]Riesgos y atajos[/b]\n%s\n\n[b]Mejora propuesta[/b]\n%s" % [
		col.to_html(false), NOMBRES[REC[rec]] if REC.has(rec) else (rec.capitalize() if rec != "" else "—"), String(a.get("coste", "?")), String(a.get("existe", "—")), String(a.get("falta", "—")),
		String(a.get("riesgo", "—")), String(a.get("mejora", "—"))]
	if nivel_revision == 2:
		var r1: Dictionary = (revisiones[1] as Dictionary).get(id, {})
		var d1: String = String(r1.get("decision", ""))
		_analisis.text = "[b]Nivel 1 (concepto):[/b] [color=#%s][b]%s[/b][/color]%s\n%s\n\n" % [(COLORES.get(d1, CREMA) as Color).to_html(false), NOMBRES.get(d1, "Pendiente"),
			("  · " + String(r1.get("comentario", ""))) if String(r1.get("comentario", "")) != "" else "",
			"" if FileAccess.file_exists(carpeta + "/juego/%s.jpg" % id) else "[color=#e07060]Sin captura del juego (no está en un nivel Pt* o falta pasar captura_salas_montados).[/color]"] + _analisis.text
	_caja.text = String(r.get("comentario", ""))
	elegir(String(r.get("decision", "")))
	_mensaje.text = ("Guardado: %s (%s)" % [NOMBRES.get(String(r.get("decision", "")), ""), String(r.get("fecha", ""))]) if not r.is_empty() else ""
	if _lista.item_count > actual:
		_lista.select(actual)
		_lista.ensure_current_is_visible()


func elegir(d: String) -> void:
	decision = d
	for k in _botones:
		(_botones[k] as Button).set_pressed_no_signal(k == d)


## Pasa del nivel 1 (concepto) al 2 (en el juego) o al revés; cada nivel tiene sus decisiones.
func cambiar_nivel(n: int) -> void:
	if not hay_juego or n == nivel_revision:
		return
	nivel_revision = n
	revision = revisiones[n]
	_lamina_entera = false
	_pintar_lista()
	mostrar(actual)


func _alternar_lamina() -> void:
	_lamina_entera = not _lamina_entera
	if not ids.is_empty():
		_imagen.texture = _textura(_ruta_imagen(ids[actual]))


func _guardar_y_seguir() -> void:
	var err: String = guardar()
	if err != "":
		_mensaje.text = err
		return
	_caja.release_focus()
	var guardado: int = actual
	for k in range(1, ids.size() + 1):
		var j: int = (guardado + k) % ids.size()
		if not revision.has(ids[j]):
			mostrar(j)
			_mensaje.text = "Guardado %s. Siguiente pendiente." % ids[guardado]
			return
	mostrar(guardado)
	_mensaje.text = "Guardado %s. No quedan pendientes." % ids[guardado]


func _unhandled_input(e: InputEvent) -> void:
	_tecla(e)


func _input(e: InputEvent) -> void:
	# Con el comentario con foco, solo Tab, Esc y Ctrl+Intro (el resto escribe).
	if not (e is InputEventKey) or not (e as InputEventKey).pressed or not _caja.has_focus():
		return
	var k := e as InputEventKey
	if k.keycode == KEY_TAB or k.keycode == KEY_ESCAPE:
		_caja.release_focus()
		get_viewport().set_input_as_handled()
	elif (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER) and k.ctrl_pressed:
		_guardar_y_seguir()
		get_viewport().set_input_as_handled()


func _tecla(e: InputEvent) -> void:
	if not (e is InputEventKey) or not (e as InputEventKey).pressed or _caja.has_focus():
		return
	var k := e as InputEventKey
	match k.keycode:
		KEY_DOWN, KEY_PAGEDOWN:
			mostrar(actual + 1)
		KEY_UP, KEY_PAGEUP:
			mostrar(actual - 1)
		KEY_J:
			cambiar_nivel(3 - nivel_revision)
		KEY_1, KEY_KP_1:
			elegir("aceptado")
		KEY_2, KEY_KP_2:
			elegir("cambiar")
		KEY_3, KEY_KP_3:
			elegir("rechazado")
		KEY_TAB:
			_caja.grab_focus()
		KEY_Z:
			_alternar_lamina()
		KEY_ENTER, KEY_KP_ENTER:
			if k.ctrl_pressed:
				_guardar_y_seguir()
		_:
			return
	get_viewport().set_input_as_handled()
