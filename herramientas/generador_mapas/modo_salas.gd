extends Node
## SALAS DE ENEMIGOS (29/12/2026): la interfaz del modo visual del editor de plantillas. A la izquierda, en vez del texto, una paleta de botones;
## en el centro, la sala dibujada casilla a casilla, donde se pone, se mueve y se borra con el ratón. Las operaciones sobre el texto están en
## `paleta_salas.gd`; el texto de `editor_plantilla.gd` sigue siendo la fuente de verdad. «Ver el texto» y «Ver en el mapa» enseñan lo de siempre.

const Paleta = preload("res://herramientas/generador_mapas/paleta_salas.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const UI_RUTA: String = "res://herramientas/generador_mapas/generador_mapas_ui.gd"      # con `load`: la herramienta precarga el editor
const MAX_PASOS: int = 100
const C_TITULO: Color = Color(0.95, 0.75, 0.35)
const C_AVISO: Color = Color(1.0, 0.72, 0.35)


## La sala dibujada: recibe el ratón y se lo pasa al modo.
class Lienzo extends Control:
	var modo: Node = null

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_ALL
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		modo.dibujar(self)

	func _gui_input(ev: InputEvent) -> void:
		modo.raton(ev)

	func _notification(que: int) -> void:
		if que == NOTIFICATION_MOUSE_EXIT and modo != null:
			modo.fuera()


## El dibujo de un elemento en un botón de la paleta.
class Icono extends Control:
	var modo: Node = null
	var pid: String = ""

	func _draw() -> void:
		modo.dibujar_elemento(self, Rect2(Vector2.ZERO, size), pid)


var editor: VBoxContainer = null
var activo: bool = false
var herramienta: String = "mover"
var sel: Vector2i = Vector2i(-1, -1)          ## la última casilla tocada (Supr)
var hondero_sel: String = ""                  ## el hondero cuyos puestos cambia «Puesto»
var lienzo: Lienzo = null
var _textos: Dictionary = {}                  ## clave → nodos del editor que este modo esconde o enseña
var _paleta: ScrollContainer = null
var _barra: VBoxContainer = null
var _pie: VBoxContainer = null
var _estado: Label = null
var _avisos: Label = null
var _botones: Dictionary = {}
var _cb_texto: CheckButton = null
var _cb_mapa: CheckButton = null
var _estilo: OptionButton = null
var _deshacer: Array = []
var _rehacer: Array = []
var _btn_deshacer: Button = null
var _btn_rehacer: Button = null
var _sobre: Vector2i = Vector2i(-1, -1)
var _gesto: String = ""                        ## "" | pintar | borrar | mover | puesto
var _antes: String = ""                        ## el texto al empezar el gesto (un paso de deshacer)
var _de: Vector2i = Vector2i(-1, -1)
var _dlg_nueva: ConfirmationDialog = null
var _le_nueva: LineEdit = null
var _op_base: OptionButton = null
var _dlg_abrir: ConfirmationDialog = null
var _lista_abrir: ItemList = null
var _dlg_confirmar: ConfirmationDialog = null
var _tras_confirmar: Callable = Callable()


## `partes`: {izq, cen: VBoxContainer, texto: [nodos del texto], vista: [nodos de la vista previa], abajo: [nodos que sobran en este modo]}.
func montar(ed: VBoxContainer, partes: Dictionary) -> void:
	editor = ed
	_textos = partes
	var izq: VBoxContainer = partes["izq"]
	var cen: VBoxContainer = partes["cen"]
	# --- la paleta ---
	_paleta = ScrollContainer.new()
	_paleta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_paleta.size_flags_stretch_ratio = 4.0
	_paleta.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var caja: VBoxContainer = VBoxContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paleta.add_child(caja)
	var grupo: ButtonGroup = ButtonGroup.new()
	var rejillas: Dictionary = {}
	for f in Paleta.PALETA:
		var g: String = String(f["grupo"])
		if not rejillas.has(g):
			caja.add_child(_rotulo(g.to_upper(), C_TITULO, 12))
			var rej: GridContainer = GridContainer.new()
			rej.columns = 3
			rej.add_theme_constant_override("h_separation", 4)
			rej.add_theme_constant_override("v_separation", 4)
			caja.add_child(rej)
			rejillas[g] = rej
		(rejillas[g] as GridContainer).add_child(_boton_paleta(f, grupo))
	izq.add_child(_paleta)
	izq.move_child(_paleta, 0)
	# --- arriba de la sala ---
	_barra = VBoxContainer.new()
	var f1: HFlowContainer = HFlowContainer.new()
	_boton(f1, "Nueva sala…", pedir_nueva, "Una sala de enemigos nueva: vacía o sobre la del hondero.")
	_boton(f1, "Abrir sala…", pedir_abrir, "Abrir una sala de combate ya guardada.")
	_btn_deshacer = _boton(f1, "↶ Deshacer", deshacer, "Ctrl+Z")
	_btn_rehacer = _boton(f1, "↷ Rehacer", rehacer, "Ctrl+Y")
	f1.add_child(_rotulo_fijo("  Estilo:"))
	_estilo = OptionButton.new()
	for s in Paleta.ESTILOS:
		_estilo.add_item(s.capitalize())
	_estilo.tooltip_text = "Cómo se ve la sala en «Ver en el mapa» y en «Probar esta plantilla»."
	_estilo.item_selected.connect(func(i: int) -> void: poner_estilo(Paleta.ESTILOS[i]))
	f1.add_child(_estilo)
	_cb_texto = CheckButton.new()
	_cb_texto.text = "Ver el texto"
	_cb_texto.toggled.connect(func(_si: bool) -> void: _repartir())
	f1.add_child(_cb_texto)
	_cb_mapa = CheckButton.new()
	_cb_mapa.text = "Ver en el mapa"
	_cb_mapa.tooltip_text = "La sala puesta en un mapa de prueba, como la verá el juego. Para cambiarla, apaga esto."
	_cb_mapa.toggled.connect(func(_si: bool) -> void:
		_repartir()
		if _si:
			editor.actualizar_vista()
			(editor.vista as Control).call("ajustar"))
	f1.add_child(_cb_mapa)
	_barra.add_child(f1)
	var f2: HFlowContainer = HFlowContainer.new()
	f2.add_child(_rotulo_fijo("Tamaño:"))
	for lado in [["arriba", "Arriba"], ["abajo", "Abajo"], ["izquierda", "Izquierda"], ["derecha", "Derecha"]]:
		var h: HBoxContainer = HBoxContainer.new()
		h.add_theme_constant_override("separation", 2)
		h.add_child(_rotulo_fijo("   " + String(lado[1])))
		var clave: String = String(lado[0])
		var que: String = "columna" if clave == "izquierda" or clave == "derecha" else "fila"
		_boton(h, " + ", func() -> void: crecer(clave), "Añadir una %s por %s." % [que, String(lado[1]).to_lower()])
		_boton(h, " − ", func() -> void: encoger(clave), "Quitar una %s por %s." % [que, String(lado[1]).to_lower()])
		f2.add_child(h)
	_barra.add_child(f2)
	cen.add_child(_barra)
	cen.move_child(_barra, 0)
	# --- la sala ---
	lienzo = Lienzo.new()
	lienzo.modo = self
	cen.add_child(lienzo)
	cen.move_child(lienzo, 1)
	_pie = VBoxContainer.new()
	_estado = _rotulo("", Color(0.85, 0.85, 0.85), 13)
	_pie.add_child(_estado)
	_avisos = _rotulo("", C_AVISO, 14)
	_avisos.custom_minimum_size = Vector2(0, 66)
	_pie.add_child(_avisos)
	cen.add_child(_pie)
	cen.move_child(_pie, 2)
	_montar_dialogos()
	_elegir("mover")
	for n in [_paleta, _barra, lienzo, _pie]:
		(n as Control).visible = false


func _montar_dialogos() -> void:
	_dlg_nueva = ConfirmationDialog.new()
	_dlg_nueva.title = "Nueva sala"
	_dlg_nueva.ok_button_text = "Crear"
	_dlg_nueva.cancel_button_text = "Cancelar"
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_child(_rotulo_fijo("Empezar desde:"))
	_op_base = OptionButton.new()
	_op_base.add_item("Sala vacía (13 × 9)")
	_op_base.add_item("El hondero tras la aspillera")
	_op_base.item_selected.connect(func(i: int) -> void: _le_nueva.text = id_libre("sala_hondero" if i == 1 else "sala"))
	caja.add_child(_op_base)
	caja.add_child(_rotulo_fijo("Nombre (sin acentos ni espacios):"))
	_le_nueva = LineEdit.new()
	_le_nueva.custom_minimum_size = Vector2(360, 0)
	caja.add_child(_le_nueva)
	_dlg_nueva.add_child(caja)
	_dlg_nueva.confirmed.connect(func() -> void:
		var mal: String = nueva(_le_nueva.text.strip_edges(), _op_base.selected == 1)
		if mal != "":
			editor.aviso.emit("No se crea: " + mal))
	add_child(_dlg_nueva)
	_dlg_abrir = ConfirmationDialog.new()
	_dlg_abrir.title = "Abrir sala"
	_dlg_abrir.ok_button_text = "Abrir"
	_dlg_abrir.cancel_button_text = "Cancelar"
	_lista_abrir = ItemList.new()
	_lista_abrir.custom_minimum_size = Vector2(460, 380)
	_lista_abrir.item_activated.connect(func(i: int) -> void:
		_dlg_abrir.hide()
		editor.abrir(String(_lista_abrir.get_item_metadata(i))))
	_dlg_abrir.add_child(_lista_abrir)
	_dlg_abrir.confirmed.connect(func() -> void:
		var s: PackedInt32Array = _lista_abrir.get_selected_items()
		if not s.is_empty():
			editor.abrir(String(_lista_abrir.get_item_metadata(s[0]))))
	add_child(_dlg_abrir)
	_dlg_confirmar = ConfirmationDialog.new()
	_dlg_confirmar.ok_button_text = "Sí, seguir"
	_dlg_confirmar.cancel_button_text = "No"
	_dlg_confirmar.confirmed.connect(func() -> void:
		if _tras_confirmar.is_valid():
			_tras_confirmar.call())
	add_child(_dlg_confirmar)


func _confirmar(titulo: String, texto: String, seguir: Callable) -> void:
	_dlg_confirmar.title = titulo
	_dlg_confirmar.dialog_text = texto
	_tras_confirmar = seguir
	_dlg_confirmar.popup_centered()


# --- Encender y apagar el modo --------------------------------------------------------------------------------------

func activar(si: bool) -> void:
	activo = si
	_cb_texto.set_pressed_no_signal(false)
	_cb_mapa.set_pressed_no_signal(false)
	if si:
		editor.elegir_pincel("")
	_repartir()
	if si:
		al_cambiar()
	else:
		editor.actualizar_vista()


func _repartir() -> void:
	var texto: bool = activo and _cb_texto.button_pressed
	var mapa: bool = activo and _cb_mapa.button_pressed
	(_textos["izq"] as Control).custom_minimum_size.x = 560.0 if not activo or texto else 450.0
	_paleta.visible = activo and not texto
	_barra.visible = activo
	_pie.visible = activo
	lienzo.visible = activo and not mapa
	for n in _textos["texto"]:
		(n as Control).visible = not activo or texto
	for n in _textos["vista"]:
		(n as Control).visible = not activo or mapa
	for n in _textos["abajo"]:
		(n as Control).visible = not activo
	# Los hallazgos siguen a la vista en este modo, en pequeño.
	var lista: ItemList = editor.lista_hall
	lista.visible = true
	lista.custom_minimum_size.y = 70.0 if activo else 120.0
	lista.size_flags_stretch_ratio = 0.6 if activo and not texto else 1.0
	lista.add_theme_font_size_override("font_size", 12 if activo else 14)
	lienzo.queue_redraw()


## El editor ha abierto otra plantilla: la pila de deshacer y la selección empiezan de cero.
func al_abrir() -> void:
	_deshacer.clear()
	_rehacer.clear()
	sel = Vector2i(-1, -1)
	hondero_sel = ""
	_gesto = ""
	if activo:
		_cb_mapa.set_pressed_no_signal(false)
		_repartir()


## El texto ha cambiado (o hay que volver a pintar).
func al_cambiar() -> void:
	if not activo:
		return
	var t: String = editor.codigo.text
	_estilo.select(maxi(0, Paleta.ESTILOS.find(Paleta.estilo_de(t))))
	var av: Array = Paleta.avisos(t)
	var lineas: PackedStringArray = PackedStringArray()
	for a in av.slice(0, 3):
		lineas.append("⚠ " + String(a))
	if av.size() > 3:
		lineas.append("… y %d avisos más." % (av.size() - 3))
	_avisos.text = "\n".join(lineas) if not av.is_empty() else "✔ Todo en orden."
	_avisos.tooltip_text = "\n".join(PackedStringArray(av))
	_avisos.add_theme_color_override("font_color", C_AVISO if not av.is_empty() else Color(0.6, 0.9, 0.6))
	_btn_deshacer.disabled = _deshacer.is_empty()
	_btn_rehacer.disabled = _rehacer.is_empty()
	_decir_estado()
	lienzo.queue_redraw()


## Los hallazgos del analizador, dichos para quien no lee el formato.
static func en_llano(texto: String) -> String:
	if texto.begins_with("R1 ("):
		return "Falta algo que puedas usar a tu favor (barril, brasero, jarrón, seto, agua…; en Cueva el seto no cuenta). Sin eso no se guarda ni se prueba."
	return texto


func _decir_estado() -> void:
	var f: Dictionary = Paleta.ficha(herramienta)
	var como: String = {"mover": "arrastra un elemento a otra casilla (o un puesto)", "borrar": "clic o arrastra para quitar", "puesto": "clic para añadir o quitar un puesto del hondero"}.get(herramienta,
		"arrastra para pintar" if bool(f.get("arrastra", false)) else "clic para ponerlo")
	var encima: String = ""
	if _sobre.x >= 0:
		var que: String = Paleta.elemento_en(editor.codigo.text, _sobre)
		if que != "":
			encima = "   ·   casilla %d,%d: %s" % [_sobre.x, _sobre.y, String(Paleta.ficha(que).get("nombre", que))]
	_estado.text = "%s: %s. Botón derecho: borrar. Abajo, por donde entra la jugadora.%s" % [String(f.get("nombre", herramienta)), como, encima]


func _elegir(pid: String) -> void:
	herramienta = pid
	for k in _botones:
		(_botones[k] as Button).set_pressed_no_signal(String(k) == pid)
	if activo:
		_decir_estado()
		lienzo.queue_redraw()


func elegir(pid: String) -> void:
	_elegir(pid)


# --- Cambiar el texto -------------------------------------------------------------------------------------------------

func _escribir(t: String) -> void:
	editor.cambiar_texto(t)


## Un cambio suelto (un botón): un paso de deshacer.
func _aplicar(t: String) -> bool:
	var antes: String = editor.codigo.text
	if t == antes:
		return false
	_apuntar(antes)
	_escribir(t)
	return true


func _apuntar(antes: String) -> void:
	_deshacer.append(antes)
	if _deshacer.size() > MAX_PASOS:
		_deshacer.pop_front()
	_rehacer.clear()


func deshacer() -> void:
	if _deshacer.is_empty():
		return
	_rehacer.append(editor.codigo.text)
	_escribir(_deshacer.pop_back())


func rehacer() -> void:
	if _rehacer.is_empty():
		return
	_deshacer.append(editor.codigo.text)
	_escribir(_rehacer.pop_back())


func poner_estilo(estilo: String) -> void:
	if _aplicar(Paleta.con_estilo(editor.codigo.text, estilo)) and _cb_mapa.button_pressed:
		editor.actualizar_vista()


func _es_franja() -> bool:
	return String(editor.analisis.get("estira", "")) == "x"


func crecer(lado: String) -> void:
	if _es_franja():
		editor.aviso.emit("Es una franja (`; estira x`): su tamaño se cambia en el texto.")
		return
	sel = Vector2i(-1, -1)
	_aplicar(Paleta.crecer(editor.codigo.text, lado))


## Quita una fila o columna; si tiene algo, pregunta antes.
func encoger(lado: String) -> void:
	var t: String = editor.codigo.text
	if _es_franja() or not Paleta.se_puede_encoger(t, lado):
		editor.aviso.emit("No se puede hacer más pequeña por ahí.")
		return
	var hay: Array = Paleta.contenido_de_linea(t, lado)
	var hacer: Callable = func() -> void:
		sel = Vector2i(-1, -1)
		_aplicar(Paleta.encoger(editor.codigo.text, lado))
	if hay.is_empty():
		hacer.call()
	else:
		_confirmar("Quitar una línea con cosas", "En esa línea hay: %s.\nSe perderá (se puede deshacer). ¿La quito?" % ", ".join(PackedStringArray(hay)), hacer)


func borrar_en(c: Vector2i) -> bool:
	return _aplicar(Paleta.borrar(editor.codigo.text, c))


# --- El ratón sobre la sala -------------------------------------------------------------------------------------------

## El lado de la casilla y la esquina de la sala en el lienzo.
func _medidas() -> Array:
	var tm: Vector2i = Paleta.tam(editor.codigo.text)
	if tm.x == 0:
		return [32.0, Vector2.ZERO, tm]
	var e: float = floorf(clampf(minf((lienzo.size.x - 16.0) / tm.x, (lienzo.size.y - 16.0) / tm.y), 16.0, 96.0))
	return [e, ((lienzo.size - Vector2(tm) * e) * 0.5).floor(), tm]


func casilla_en(pos: Vector2) -> Vector2i:
	var m: Array = _medidas()
	var c: Vector2i = Vector2i(((pos - (m[1] as Vector2)) / float(m[0])).floor())
	var tm: Vector2i = m[2]
	return c if c.x >= 0 and c.y >= 0 and c.x < tm.x and c.y < tm.y else Vector2i(-1, -1)


func centro_de(c: Vector2i) -> Vector2:
	var m: Array = _medidas()
	return (m[1] as Vector2) + (Vector2(c) + Vector2(0.5, 0.5)) * float(m[0])


func raton(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var b: InputEventMouseButton = ev
		if b.button_index != MOUSE_BUTTON_LEFT and b.button_index != MOUSE_BUTTON_RIGHT:
			return
		if b.pressed:
			lienzo.grab_focus()
			pulsar(casilla_en(b.position), b.button_index == MOUSE_BUTTON_RIGHT)
		else:
			soltar(casilla_en(b.position))
	elif ev is InputEventMouseMotion:
		arrastrar(casilla_en((ev as InputEventMouseMotion).position))


func fuera() -> void:
	_sobre = Vector2i(-1, -1)
	if activo:
		_decir_estado()
		lienzo.queue_redraw()


func pulsar(c: Vector2i, derecho: bool = false) -> void:
	if c.x < 0 or _gesto != "":
		return
	sel = c
	_antes = editor.codigo.text
	_de = c
	var que: String = Paleta.elemento_en(_antes, c)
	if derecho or herramienta == "borrar":
		_gesto = "borrar"
		_escribir(Paleta.borrar(_antes, c))
		return
	for h in Paleta.honderos(_antes):
		if h["c"] == c:
			hondero_sel = String(h["id"])
	if herramienta == "mover":
		# Un puesto sin hondero encima se arrastra solo.
		_gesto = "mover"
		if que == "suelo" or que == "":
			_gesto = ""
			for h in Paleta.honderos(_antes):
				if Paleta.puestos_de(h).has(c):
					hondero_sel = String(h["id"])
					_gesto = "puesto"
		lienzo.queue_redraw()
		return
	if herramienta == "puesto":
		if que == "hondero":
			lienzo.queue_redraw()
			return                           # clic sobre un hondero: elegirlo
		if Paleta.honderos(_antes).is_empty():
			editor.aviso.emit("Pon antes un hondero: los puestos son suyos.")
			return
		_aplicar(Paleta.alternar_puesto(_antes, c, hondero_sel))
		return
	_gesto = "pintar"
	_escribir(Paleta.poner(_antes, c, herramienta))
	for h in Paleta.honderos(editor.codigo.text):
		if h["c"] == c:
			hondero_sel = String(h["id"])


func arrastrar(c: Vector2i) -> void:
	_sobre = c
	if c.x >= 0 and _gesto == "borrar":
		_escribir(Paleta.borrar(editor.codigo.text, c))
	elif c.x >= 0 and _gesto == "pintar" and bool(Paleta.ficha(herramienta).get("arrastra", false)):
		_escribir(Paleta.poner(editor.codigo.text, c, herramienta))
	_decir_estado()
	lienzo.queue_redraw()


func soltar(c: Vector2i) -> void:
	var gesto: String = _gesto
	_gesto = ""
	if gesto == "":
		return
	if gesto == "mover" and c.x >= 0:
		_escribir(Paleta.mover(_antes, _de, c))
		sel = c
	elif gesto == "puesto" and c.x >= 0:
		_escribir(Paleta.mover_puesto(_antes, hondero_sel, _de, c))
	if editor.codigo.text != _antes:
		_apuntar(_antes)
	al_cambiar()


func _unhandled_key_input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if not activo or k == null or not k.pressed or not editor.is_visible_in_tree():
		return
	if (k.ctrl_pressed or k.meta_pressed) and k.keycode == KEY_Z:
		if k.shift_pressed:
			rehacer()
		else:
			deshacer()
	elif (k.ctrl_pressed or k.meta_pressed) and k.keycode == KEY_Y:
		rehacer()
	elif k.keycode == KEY_DELETE or k.keycode == KEY_BACKSPACE:
		var c: Vector2i = _sobre if _sobre.x >= 0 else sel
		if c.x >= 0:
			borrar_en(c)
	else:
		return
	get_viewport().set_input_as_handled()


# --- Salas nuevas y guardadas -------------------------------------------------------------------------------------------

func id_libre(pref: String) -> String:
	var k: int = 1
	while Catalogo.todos().has("%s_%d" % [pref, k]) or FileAccess.file_exists(Catalogo.carpeta + "%s_%d.txt" % [pref, k]):
		k += 1
	return "%s_%d" % [pref, k]


## Abre una sala nueva (sin guardar). "" si se puede; si no, por qué.
func nueva(cid: String, del_hondero: bool) -> String:
	var mal: String = editor.id_no_vale(cid)
	if mal != "":
		return mal
	editor.abrir_texto_nuevo(cid, Paleta.base_hondero(cid) if del_hondero else Paleta.base_vacia(cid))
	return ""


func pedir_nueva() -> void:
	var seguir: Callable = func() -> void:
		_le_nueva.text = id_libre("sala_hondero" if _op_base.selected == 1 else "sala")
		_dlg_nueva.popup_centered()
	_si_no_se_pierde(seguir)


func pedir_abrir() -> void:
	var seguir: Callable = func() -> void:
		_lista_abrir.clear()
		var cat: Dictionary = Catalogo.todos()
		var ids: Array = cat.keys().filter(func(i: Variant) -> bool: return Catalogo.es_combate(cat[i]))
		ids.sort()
		for cid in ids:
			_lista_abrir.add_item("%s   (%s)" % [String(cat[cid]["titulo"]), cid])
			_lista_abrir.set_item_metadata(_lista_abrir.item_count - 1, cid)
		_dlg_abrir.popup_centered()
	_si_no_se_pierde(seguir)


## Si la sala abierta tiene cambios que no estén recién creados, pregunta antes de tirarlos.
func _si_no_se_pierde(seguir: Callable) -> void:
	if editor.hay_cambios() and not (_deshacer.is_empty() and editor.nueva):
		_confirmar("Cambios sin guardar", "La sala «%s» tiene cambios sin guardar. Si sigues, se pierden." % editor.id, seguir)
	else:
		seguir.call()


# --- Dibujo -----------------------------------------------------------------------------------------------------------

func _boton_paleta(f: Dictionary, grupo: ButtonGroup) -> Button:
	var b: Button = Button.new()
	b.text = String(f["nombre"])
	b.toggle_mode = true
	b.button_group = grupo
	b.clip_text = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(143, 42)
	b.add_theme_font_size_override("font_size", 13)
	for estado in ["normal", "hover", "pressed", "focus"]:
		var caja: StyleBoxFlat = StyleBoxFlat.new()
		caja.bg_color = {"normal": Color(0.17, 0.18, 0.2), "hover": Color(0.25, 0.27, 0.3), "pressed": Color(0.45, 0.33, 0.12), "focus": Color(0, 0, 0, 0)}[estado]
		caja.set_corner_radius_all(5)
		caja.content_margin_left = 42.0
		caja.content_margin_right = 2.0
		if estado == "pressed":
			caja.set_border_width_all(2)
			caja.border_color = C_TITULO
		b.add_theme_stylebox_override(estado, caja)
	var ic: Icono = Icono.new()
	ic.modo = self
	ic.pid = String(f["id"])
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.position = Vector2(5, 4)
	ic.size = Vector2(34, 34)
	b.add_child(ic)
	var pid: String = String(f["id"])
	b.pressed.connect(func() -> void: _elegir(pid))
	_botones[pid] = b
	return b


## El dibujo de un elemento de la paleta dentro de `r`: los enemigos y objetos, con el icono del generador; el terreno y la cobertura, dibujados.
static func dibujar_elemento(ci: CanvasItem, r: Rect2, pid: String) -> void:
	var f: Dictionary = Paleta.ficha(pid)
	var u: float = minf(r.size.x, r.size.y)
	var o: Vector2 = r.position + (r.size - Vector2(u, u)) * 0.5
	var p: Callable = func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * u
	var caja: Callable = func(x: float, y: float, w: float, h: float, col: Color) -> void:
		ci.draw_rect(Rect2(o + Vector2(x, y) * u, Vector2(w, h) * u), col)
	match pid:
		"muro":
			caja.call(0.0, 0.0, 1.0, 1.0, Color(0.3, 0.26, 0.24))
			for i in range(1, 3):
				ci.draw_line(p.call(0.0, i / 3.0), p.call(1.0, i / 3.0), Color(0.12, 0.1, 0.09), maxf(1.0, u * 0.04))
			for par in [[0.5, 0.0], [0.25, 1.0 / 3.0], [0.75, 1.0 / 3.0], [0.5, 2.0 / 3.0]]:
				ci.draw_line(p.call(par[0], par[1]), p.call(par[0], par[1] + 1.0 / 3.0), Color(0.12, 0.1, 0.09), maxf(1.0, u * 0.04))
		"suelo":
			caja.call(0.0, 0.0, 1.0, 1.0, Color(0.87, 0.82, 0.7))
			ci.draw_rect(Rect2(o, Vector2(u, u)), Color(0.7, 0.64, 0.5), false, 1.0)
		"agua":
			caja.call(0.0, 0.0, 1.0, 1.0, Color(0.3, 0.55, 0.75))
			for y in [0.35, 0.68]:
				var pts: PackedVector2Array = PackedVector2Array()
				for i in range(13):
					pts.append(p.call(0.08 + i * 0.07, y + sin(i * TAU / 6.0) * 0.07))
				ci.draw_polyline(pts, Color(0.85, 0.95, 1.0), maxf(1.5, u * 0.05))
		"sima":
			caja.call(0.0, 0.0, 1.0, 1.0, Color(0.32, 0.25, 0.2))
			caja.call(0.1, 0.1, 0.8, 0.8, Color(0.08, 0.06, 0.07))
			caja.call(0.24, 0.24, 0.52, 0.52, Color(0.0, 0.0, 0.0))
		"seto":
			for par in [[0.3, 0.6, 0.27], [0.7, 0.6, 0.27], [0.5, 0.42, 0.32]]:
				ci.draw_circle(p.call(par[0], par[1]), u * par[2], Color(0.13, 0.3, 0.12))
				ci.draw_circle(p.call(par[0], par[1]), u * (par[2] - 0.05), Color(0.35, 0.62, 0.24))
			for par in [[0.4, 0.34], [0.66, 0.55], [0.28, 0.58]]:
				ci.draw_circle(p.call(par[0], par[1]), u * 0.05, Color(0.65, 0.85, 0.4))
		"parapeto":
			caja.call(0.04, 0.3, 0.92, 0.66, Color(0.1, 0.1, 0.11))
			caja.call(0.08, 0.34, 0.84, 0.58, Color(0.56, 0.57, 0.6))
			for x in [0.08, 0.4, 0.72]:
				caja.call(x, 0.12, 0.2, 0.24, Color(0.66, 0.67, 0.7))
			ci.draw_line(p.call(0.08, 0.62), p.call(0.92, 0.62), Color(0.3, 0.3, 0.33), maxf(1.0, u * 0.04))
		"murete":
			for par in [[0.04, 0.64, 0.3], [0.37, 0.72, 0.24], [0.64, 0.6, 0.32]]:
				caja.call(par[0], par[1], par[2], 0.94 - par[1], Color(0.1, 0.1, 0.11))
				caja.call(par[0] + 0.03, par[1] + 0.03, par[2] - 0.06, 0.88 - par[1], Color(0.6, 0.55, 0.47))
		"aspillera":
			# Dos trozos de muro con una rendija en medio y el seto delante: una sola pieza.
			caja.call(0.0, 0.02, 1.0, 0.96, Color(0.1, 0.1, 0.11))
			caja.call(0.43, 0.06, 0.14, 0.88, Color(0.02, 0.02, 0.03))
			for x in [0.04, 0.59]:
				caja.call(x, 0.06, 0.37, 0.88, Color(0.56, 0.57, 0.6))
				for y in [0.28, 0.5]:
					ci.draw_line(p.call(x, y), p.call(x + 0.37, y), Color(0.3, 0.3, 0.33), maxf(1.0, u * 0.04))
			for par in [[0.3, 0.76, 0.2], [0.7, 0.76, 0.2], [0.5, 0.68, 0.23]]:
				ci.draw_circle(p.call(par[0], par[1]), u * par[2], Color(0.13, 0.3, 0.12))
				ci.draw_circle(p.call(par[0], par[1]), u * (par[2] - 0.045), Color(0.35, 0.62, 0.24))
		"mover":
			var col: Color = Color(0.9, 0.9, 0.92)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				var punta: Vector2 = p.call(0.5, 0.5) + d * u * 0.42
				ci.draw_line(p.call(0.5, 0.5), punta, col, u * 0.08)
				ci.draw_colored_polygon(PackedVector2Array([punta + d * u * 0.08, punta - d * u * 0.1 + d.orthogonal() * u * 0.14, punta - d * u * 0.1 - d.orthogonal() * u * 0.14]), col)
		"borrar":
			ci.draw_line(p.call(0.2, 0.2), p.call(0.8, 0.8), Color(1.0, 0.45, 0.4), u * 0.14)
			ci.draw_line(p.call(0.8, 0.2), p.call(0.2, 0.8), Color(1.0, 0.45, 0.4), u * 0.14)
		"puesto":
			ci.draw_line(p.call(0.2, 0.75), p.call(0.8, 0.25), C_TITULO, u * 0.06)
			_chapa(ci, p.call(0.24, 0.72), u * 0.22, "1")
			_chapa(ci, p.call(0.76, 0.28), u * 0.22, "2")
		_:
			var clave: String = String(f.get("icono", "catalogo"))
			var ui: GDScript = load(UI_RUTA) as GDScript
			var ic: Array = ui.Vista.icono_de(clave)
			ui.Vista.dibujar_icono(ci, o + Vector2(u, u) * 0.5, u * 1.1, ic, String(ic[0]), ThemeDB.fallback_font, int(clampf(u * 0.45, 10.0, 28.0)))


static func _chapa(ci: CanvasItem, cen: Vector2, radio: float, num: String, col: Color = C_TITULO) -> void:
	ci.draw_circle(cen, radio + 1.5, Color(0.08, 0.07, 0.05))
	ci.draw_circle(cen, radio, col)
	var tam: int = int(clampf(radio * 1.4, 9.0, 24.0))
	ci.draw_string(ThemeDB.fallback_font, cen + Vector2(-radio, tam * 0.36), num, HORIZONTAL_ALIGNMENT_CENTER, radio * 2.0, tam, Color(0.08, 0.07, 0.05))


func dibujar(ci: Control) -> void:
	if editor == null or not activo:
		return
	var t: String = editor.codigo.text
	var m: Array = _medidas()
	var e: float = m[0]
	var o: Vector2 = m[1]
	var tm: Vector2i = m[2]
	dibujar_plano(ci, t, o, e, hondero_sel)
	if _sobre.x >= 0:
		ci.draw_rect(Rect2(o + Vector2(_sobre) * e, Vector2(e, e)), Color(1, 1, 1, 0.85), false, 2.0)
	if sel.x >= 0 and sel.x < tm.x and sel.y < tm.y:
		ci.draw_rect(Rect2(o + Vector2(sel) * e, Vector2(e, e)).grow(-2.0), Color(0.1, 0.85, 0.95), false, 2.0)
	if (_gesto == "mover" or _gesto == "puesto") and _sobre.x >= 0 and _sobre != _de:
		ci.draw_line(centro_de(_de), centro_de(_sobre), Color(0.1, 0.85, 0.95), 3.0)
		ci.draw_rect(Rect2(o + Vector2(_sobre) * e, Vector2(e, e)), Color(0.1, 0.85, 0.95, 0.35))


## La sala del texto `t` con la esquina en `o` y casillas de lado `e` (el editor y la lámina dibujan con esto): sin vigía ni ids.
static func dibujar_plano(ci: CanvasItem, t: String, o: Vector2, e: float, hondero: String = "") -> void:
	var tm: Vector2i = Paleta.tam(t)
	var fuente: Font = ThemeDB.fallback_font
	var filas: Array = Paleta.filas(t)
	var encima: Array = []                                    # los elementos van después de las líneas de los puestos, para que no los crucen
	for y in range(tm.y):
		for x in range(tm.x):
			var c: Vector2i = Vector2i(x, y)
			var r: Rect2 = Rect2(o + Vector2(c) * e, Vector2(e, e))
			var ch: String = String(filas[y])[x]
			if ch == " ":
				ci.draw_rect(r, Color(0.16, 0.16, 0.17))
				continue
			var base: String = {"#": "muro", "~": "agua", "_": "sima"}.get(ch, "suelo")
			dibujar_elemento(ci, r, base)
			var que: String = Paleta.elemento_en(t, c)
			if que == "muro" or que == "suelo" or que == "agua" or que == "sima":
				continue
			encima.append([r, que])
	for x in range(tm.x + 1):
		ci.draw_line(o + Vector2(x * e, 0), o + Vector2(x * e, tm.y * e), Color(0, 0, 0, 0.22), 1.0)
	for y in range(tm.y + 1):
		ci.draw_line(o + Vector2(0, y * e), o + Vector2(tm.x * e, y * e), Color(0, 0, 0, 0.22), 1.0)
	_dibujar_lineas_puestos(ci, t, o, e, hondero)
	for cosa in encima:
		var r: Rect2 = cosa[0]
		var que: String = cosa[1]
		var ficha: Dictionary = Paleta.ficha(que)
		if ficha.is_empty():
			# Algo que la paleta no tiene (una placa, una letra de puzle): se ve, se mueve y se borra.
			_chapa(ci, r.get_center(), e * 0.3, "?", Color(0.3, 0.7, 0.68))
			if e >= 56.0:
				ci.draw_string(fuente, r.position + Vector2(0, e - 4.0), que, HORIZONTAL_ALIGNMENT_CENTER, e, 11, Color(0.1, 0.1, 0.1))
			continue
		var con_nombre: bool = e >= 56.0 and ficha.has("icono")
		dibujar_elemento(ci, Rect2(r.position + Vector2(e * 0.13, e * (0.04 if con_nombre else 0.13)), Vector2(e, e) * 0.74), que)
		if con_nombre:
			var nombre: String = String(ficha["nombre"])
			var ancho: float = minf(e - 2.0, fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 6.0)
			ci.draw_rect(Rect2(r.position + Vector2((e - ancho) * 0.5, e - 15.0), Vector2(ancho, 14.0)), Color(0.08, 0.08, 0.1, 0.8))
			ci.draw_string(fuente, r.position + Vector2(1.0, e - 4.0), nombre, HORIZONTAL_ALIGNMENT_CENTER, e - 2.0, 11, Color.WHITE)
	_dibujar_puestos(ci, t, o, e, hondero)


## La línea que une los puestos de cada hondero (la del elegido, en amarillo).
static func _dibujar_lineas_puestos(ci: CanvasItem, t: String, o: Vector2, e: float, hondero: String) -> void:
	var elegido: Dictionary = _hondero_marcado(t, hondero)
	for h in Paleta.honderos(t):
		var col: Color = C_TITULO if h["n"] == elegido["n"] else Color(0.75, 0.75, 0.78)
		var ps: Array = Paleta.puestos_de(h)
		for i in range(ps.size() - 1):
			var a: Vector2 = o + (Vector2(ps[i]) + Vector2(0.5, 0.5)) * e
			var b: Vector2 = o + (Vector2(ps[i + 1]) + Vector2(0.5, 0.5)) * e
			ci.draw_line(a, b, Color(0.08, 0.07, 0.05, 0.7), 5.0)
			ci.draw_line(a, b, col, 2.5)


## El aro de cada puesto vacío y su número (en la esquina; con casillas pequeñas, fuera, para no tapar el dibujo).
static func _dibujar_puestos(ci: CanvasItem, t: String, o: Vector2, e: float, hondero: String) -> void:
	var elegido: Dictionary = _hondero_marcado(t, hondero)
	var esquina: float = 0.32 if e >= 56.0 else 0.5
	for h in Paleta.honderos(t):
		var col: Color = C_TITULO if h["n"] == elegido["n"] else Color(0.75, 0.75, 0.78)
		var ps: Array = Paleta.puestos_de(h)
		for i in range(ps.size()):
			var cen: Vector2 = o + (Vector2(ps[i]) + Vector2(0.5, 0.5)) * e
			if ps[i] != h["c"]:
				ci.draw_arc(cen, e * 0.3, 0.0, TAU, 28, col, 3.0)
			_chapa(ci, cen + Vector2(-e, -e) * esquina, clampf(e * 0.25, 8.0, 15.0), str(i + 1), col)


static func _hondero_marcado(t: String, hondero: String) -> Dictionary:
	var hs: Array = Paleta.honderos(t)
	for h in hs:
		if String(h["id"]) == hondero:
			return h
	return hs[-1] if not hs.is_empty() else {}


# --- Ayudas -------------------------------------------------------------------------------------------------------------

func _rotulo(texto: String, color: Color, tam: int) -> Label:
	var t: Label = Label.new()
	t.text = texto
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_color_override("font_color", color)
	t.add_theme_font_size_override("font_size", tam)
	return t


func _rotulo_fijo(texto: String) -> Label:
	var t: Label = Label.new()
	t.text = texto
	return t


func _boton(padre: Node, texto: String, al_pulsar: Callable, ayuda: String) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.tooltip_text = ayuda
	b.pressed.connect(al_pulsar)
	padre.add_child(b)
	return b
