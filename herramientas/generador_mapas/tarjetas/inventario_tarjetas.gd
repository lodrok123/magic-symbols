extends VBoxContainer
## El inventario: SOLO lo que se puede resolver con los hechizos del nivel, por secciones (elemento que usa). Las runas de arriba son las del nivel: se encienden y apagan con un clic.

signal elegido(id: String)
signal runas_cambiadas(runas: Array)

const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const EditorPlantilla = preload("res://herramientas/generador_mapas/editor_plantilla.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Iconos = preload("res://herramientas/generador_mapas/tarjetas/iconos_tarjetas.gd")
const BotonIcono = preload("res://herramientas/generador_mapas/tarjetas/boton_icono.gd")
const CLASES: Array = ["puzle", "combate", "lugar", "jefe"]
const SECCIONES: Array = ["fuego", "agua", "tierra", "rayo", "hielo", "viento", "varios", "ninguno"]
const TITULO: Dictionary = {"fuego": "Fuego", "agua": "Agua", "tierra": "Tierra", "rayo": "Rayo", "hielo": "Hielo", "viento": "Viento", "varios": "Varios elementos", "ninguno": "Sin elemento"}

var clase: String = "puzle"
var runas: Array = []
var estilo: String = "cueva"
var usadas: Dictionary = {}            ## plantilla → true: ya está en el nivel
var abre_puerta: bool = false          ## la sala elegida abre una puerta: conviene un puzle con candado (los que acaban en activador)
var _runas_ui: HFlowContainer
var _clases_ui: HBoxContainer
var _busca: LineEdit
var _aviso: Label
var _lista: VBoxContainer
var _cuenta: Label
var _todas: bool = false
var _plegadas: Dictionary = {}
static var _minis: Dictionary = {}


## Una plantilla del inventario: miniatura y nombre. Se pulsa o se arrastra al grafo.
class Ficha extends Control:
	signal pulsada
	var id: String
	var titulo: String
	var mini: Texture2D
	var usada: bool
	var abre: bool
	var clase_i: String

	func _init() -> void:
		custom_minimum_size = Vector2(118, 112)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var sobre: bool = Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
		draw_rect(Rect2(Vector2.ZERO, size), Iconos.TARJETA.lightened(0.12) if sobre else Iconos.TARJETA)
		var r: Rect2 = Rect2(5, 5, size.x - 10, size.y - 42)
		draw_rect(r, Color("4b433b"))
		if mini != null:
			var e: float = minf((r.size.x - 6) / mini.get_width(), (r.size.y - 6) / mini.get_height())
			var t: Vector2 = Vector2(mini.get_width(), mini.get_height()) * e
			draw_texture_rect(mini, Rect2(r.get_center() - t * 0.5, t), false)
		else:
			Iconos.icono(self, clase_i, r.get_center(), 20.0, Iconos.TENUE)
		if usada:
			draw_circle(r.position + Vector2(10, 10), 6.0, Iconos.BIEN)
		if abre:
			Iconos.medallon(self, "barrera", Vector2(r.end.x - 11, r.position.y + 11), 9.0)
		draw_multiline_string(get_theme_default_font(), Vector2(4, size.y - 23), titulo, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 12, 2, Iconos.TEXTO)

	func _gui_input(ev: InputEvent) -> void:
		var b: InputEventMouseButton = ev as InputEventMouseButton
		if b != null and b.button_index == MOUSE_BUTTON_LEFT and not b.pressed and Rect2(Vector2.ZERO, size).has_point(b.position):
			pulsada.emit()

	func _get_drag_data(_at: Vector2) -> Variant:
		var v: Label = Label.new()
		v.text = titulo
		set_drag_preview(v)
		return {"plantilla": id}


func _init() -> void:
	add_theme_constant_override("separation", 8)
	custom_minimum_size.x = 276
	add_child(_rotulo("HECHIZOS DEL NIVEL"))
	_runas_ui = HFlowContainer.new()
	add_child(_runas_ui)
	_clases_ui = HBoxContainer.new()
	add_child(_clases_ui)
	_busca = LineEdit.new()
	_busca.placeholder_text = "Buscar"
	_busca.clear_button_enabled = true
	_busca.text_changed.connect(func(_t: String) -> void: refrescar())
	add_child(_busca)
	_aviso = _rotulo("")
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.add_theme_color_override("font_color", Iconos.AVISO)
	add_child(_aviso)
	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_lista)
	_cuenta = _rotulo("")
	add_child(_cuenta)


func _rotulo(t: String) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Iconos.TENUE)
	return l


static func es_activador(e: Dictionary) -> bool:
	return String(e.get("tipo", "")) == "salida" and String(e.get("activa", "")).contains(".")


static func clase_de(e: Dictionary) -> String:
	return "lugar" if Catalogo.es_lugar(e) else ("combate" if Catalogo.es_combate(e) else "puzle")


## ¿Sale en el inventario? Se resuelve con las runas del nivel, vale en su bioma y no está rechazada.
func vale(e: Dictionary) -> bool:
	if not Catalogo.se_puede(e, runas) or String(e.get("validacion", "")) == "rechazado":
		return false
	if es_de_laboratorio(e):
		return false
	var b: Array = e.get("bioma", [])
	return b.is_empty() or b.has(estilo)


## Los ensayos (`lab_…`) y los muestrarios del catálogo no son puzles para un nivel.
static func es_de_laboratorio(e: Dictionary) -> bool:
	return String(e.get("id", "")).begins_with("lab_") or String(e.get("id", "")).begins_with("muestrario")


## La sección de una plantilla: el elemento de la PRIMERA manera de resolverla que se puede con las runas del nivel.
func seccion(e: Dictionary) -> String:
	for una in e.get("necesita", []):
		if not Catalogo.se_puede({"necesita": [una]}, runas):
			continue
		var el: Array = (una as Array).filter(func(r: Variant) -> bool: return GestureLibrary.ELEMENTS.has(String(r)))
		return "ninguno" if el.is_empty() else (String(el[0]) if el.size() == 1 else "varios")
	return "ninguno"


## Las plantillas de la clase `c` que valen, por sección: {sección: [ids]}. (Lo usa también la prueba.)
func por_secciones(c: String) -> Dictionary:
	var res: Dictionary = {}
	var cat: Dictionary = Catalogo.todos()
	var ids: Array = cat.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		var aa: bool = Catalogo.aceptado(cat[a])
		return aa if aa != Catalogo.aceptado(cat[b]) else String(cat[a]["titulo"]).naturalnocasecmp_to(String(cat[b]["titulo"])) < 0)
	for id in ids:
		var e: Dictionary = cat[id]
		if clase_de(e) != c or not vale(e):
			continue
		var s: String = seccion(e)
		if not res.has(s):
			res[s] = []
		(res[s] as Array).append(String(id))
	return res


func refrescar() -> void:
	for ch in _runas_ui.get_children() + _clases_ui.get_children() + _lista.get_children():
		ch.get_parent().remove_child(ch)
		ch.queue_free()
	var todas: Array = Array(GestureLibrary.ELEMENTS) + Array(GestureLibrary.SIGILS)
	for r in todas:
		if not runas.has(r) and not _todas:
			continue
		var b: Button = BotonIcono.crear("libre", "plano", Sigils.nombre_visible(r) + (" (el nivel la tiene; clic para quitarla)" if runas.has(r) else " (clic para añadirla al nivel)"), _al_runa.bind(r), 34.0)
		b.textura = _textura_runa(r)
		b.color = Color.WHITE if runas.has(r) else Color(1, 1, 1, 0.3)
		b.elegido = runas.has(r) and _todas
		b.giro = PI / 2.0 if r == "haz" else 0.0              # el mismo PNG que el muro: el haz es la raya tumbada
		_runas_ui.add_child(b)
	_runas_ui.add_child(BotonIcono.crear("menos" if _todas else "mas", "plano", "Ver solo las del nivel" if _todas else "Cambiar los hechizos del nivel", func() -> void:
		_todas = not _todas
		refrescar(), 34.0))
	for c in CLASES:
		var bc: Button = BotonIcono.crear(c, "medallon", Iconos.NOMBRE[c], func() -> void:
			clase = c
			refrescar(), 42.0, Iconos.CORTO[c])
		bc.custom_minimum_size.x = 64
		bc.elegido = c == clase
		_clases_ui.add_child(bc)
	_aviso.visible = abre_puerta and clase == "puzle"
	_aviso.text = "Esta sala abre una puerta: elige uno con candado. Con otro, el paso queda libre."
	var n: int = 0
	if clase == "jefe":
		var g0: HFlowContainer = _seccion("Jefes", Generador.JEFES.size(), "jefe", null)
		for j in Generador.JEFES:
			_ficha(g0, String(j), String(Generador.JEFES[j]["titulo"]).trim_prefix("Sala del jefe: ").capitalize(), null)
		return
	var cat: Dictionary = Catalogo.todos()
	var sec: Dictionary = por_secciones(clase)
	var busca: String = _busca.text.strip_edges().to_lower()
	for s in SECCIONES:
		var ids: Array = (sec.get(s, []) as Array).filter(func(id: Variant) -> bool: return busca == "" or (String(cat[id]["titulo"]) + " " + String(id)).to_lower().contains(busca))
		if ids.is_empty():
			continue
		n += ids.size()
		var g: HFlowContainer = _seccion(TITULO[s], ids.size(), s, _textura_runa(s) if GestureLibrary.ELEMENTS.has(s) else null)
		if g == null:
			continue
		for id in ids:
			_ficha(g, String(id), String(cat[id]["titulo"]), _mini(cat[id]))
	_cuenta.text = "%d que se resuelven con estos hechizos" % n


## La cabecera plegable de una sección y su rejilla (null si está plegada).
func _seccion(titulo: String, cuantas: int, clave: String, tex: Texture2D) -> HFlowContainer:
	var cerrada: bool = _plegadas.get(clave, false)
	var b: Button = Button.new()
	b.text = "%s  %s · %d" % ["▸" if cerrada else "▾", titulo, cuantas]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	if tex != null:
		b.icon = tex
		b.add_theme_constant_override("icon_max_width", 22)
	b.pressed.connect(func() -> void:
		_plegadas[clave] = not cerrada
		refrescar())
	_lista.add_child(b)
	if cerrada:
		return null
	var g: HFlowContainer = HFlowContainer.new()
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_child(g)
	return g


func _ficha(g: HFlowContainer, id: String, titulo: String, mini: Texture2D) -> void:
	if g == null:
		return
	var f: Ficha = Ficha.new()
	f.id = id
	f.titulo = titulo
	f.mini = mini
	f.usada = usadas.has(id)
	f.clase_i = clase
	f.abre = Catalogo.todos().has(id) and es_activador(Catalogo.todos()[id])
	f.tooltip_text = titulo + ("\nYa está en el nivel" if f.usada else "") + ("\nPuede abrir una puerta" if f.abre else "") + (("\nPide: " + Catalogo.necesita_dicho(Catalogo.todos()[id])) if Catalogo.todos().has(id) and Catalogo.necesita_dicho(Catalogo.todos()[id]) != "" else "")
	f.pulsada.connect(func() -> void: elegido.emit(id))
	g.add_child(f)


static func _textura_runa(r: String) -> Texture2D:
	if Sigils.GLYPHS.has(r):
		return Sigils.GLYPHS[r]
	var ruta: String = "res://art/ui/glyphs/%s.png" % r
	return load(ruta) if ResourceLoader.exists(ruta) else null


static func _mini(e: Dictionary) -> Texture2D:
	var id: String = String(e["id"])
	if not _minis.has(id):
		_minis[id] = EditorPlantilla.miniatura(e, false, 84) if not (e.get("filas", []) as Array).is_empty() else null
	return _minis[id]


func _al_runa(r: String) -> void:
	if not _todas:
		return
	var nuevas: Array = runas.duplicate()
	if nuevas.has(r):
		nuevas.erase(r)
	else:
		nuevas.append(r)
	runas_cambiadas.emit(nuevas)
