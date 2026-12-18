extends CanvasLayer

## LA PANTALLA DE SÍNTESIS (hoguera y alquimista; la lógica es `Sintesis`).
## 2/12 (revisión de interfaz A, docs/propuesta_interfaz_2026-12-02/): pasa al MISMO pergamino y cuero que el menú, la tienda y el cofre (antes era el tema
## por defecto de Godot sobre fondo negro, y 5 de cada 7 objetos salían sin icono). Ahora:
##   · cada ingrediente lleva su dibujo (`BolsaUI.dibujar_objeto`, el mismo del inventario) y dice cuántos hay en la mochila y cuántos en el cofre mágico
##     (la síntesis tira de los dos: `Sintesis.USA_ALMACEN`);
##   · «Rellenar» pone sola la mezcla más barata (`Sintesis.sugerir`), como el autoañadir de Atelier Ryza;
##   · el pie de controles es el común (`TemaInterfaz.pie`).
## Teclado: ↑↓ eligen receta (la lista tiene el foco), R rellena, Enter sintetiza, Esc cierra. Ratón: clic en un ingrediente lo pone, clic en la mesa lo quita
## (también se pueden arrastrar a la mesa).

const ANCHO: float = 940.0
const ALTO: float = 560.0
const NOMBRES_LUGAR: Dictionary = {"hoguera": "Junto a la hoguera", "alquimista": "En la mesa del alquimista"}

var _lugar := ""
var _receta := ""
var _mezcla: Dictionary = {}
var _pausa_propia := false
var _fondo: ColorRect
var _panel: PanelContainer
var _subtitulo: Label
var _recetas: ItemList
var _ids: Array[String] = []
var _bolsa: VBoxContainer
var _mesa: VBoxContainer
var _icono_resultado: IconoObjeto
var _resultado: Label
var _requisitos: Label
var _aviso: Label
var _crear: Button
var _rellenar: Button


func _ready() -> void:
	layer = 65
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar()
	Sintesis.i().sintesis_abierta.connect(abrir)
	Sintesis.i().aviso.connect(_mostrar_aviso)


func abrir(lugar: String) -> void:
	if _fondo.visible or get_tree().paused:
		return
	_lugar = lugar
	_pausa_propia = true
	Sfx.play_ui("bolsa")     # 13/11 (inventario SFX): antes no sonaba
	get_tree().paused = true
	_fondo.show()
	_subtitulo.text = String(NOMBRES_LUGAR.get(lugar, lugar.capitalize()))
	_ids = Sintesis.conocidas(lugar)
	_recetas.clear()
	for id in _ids:
		_recetas.add_item(Sintesis.nombre_receta(id))
	_receta = ""
	_mezcla.clear()
	_aviso.text = ""
	if not _ids.is_empty():
		_recetas.select(0)
		_receta = _ids[0]
	_recetas.grab_focus()
	_actualizar()


func cerrar() -> void:
	if _fondo.visible:
		Sfx.play_ui("bolsa", INF, 0.85)
	_fondo.hide()
	_mezcla.clear()
	if _pausa_propia:
		get_tree().paused = false
		_pausa_propia = false


func _exit_tree() -> void:
	if _pausa_propia:
		get_tree().paused = false


func _input(evento: InputEvent) -> void:
	if not is_instance_valid(_fondo) or not _fondo.visible:
		return
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cerrar()
		return
	var k := evento as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_R:
		get_viewport().set_input_as_handled()
		_auto_rellenar()
	elif k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		get_viewport().set_input_as_handled()
		if not _crear.disabled:
			_sintetizar()
		else:
			Sfx.play_ui("no_puedes_ui")


func _elegir(indice: int) -> void:
	_receta = _ids[indice]
	_mezcla.clear()
	_aviso.text = ""
	Sfx.play_ui("ui_tick")
	_actualizar()


func _poner(id: String) -> void:
	if _receta.is_empty() or Sintesis.disponible(id) <= int(_mezcla.get(id, 0)):
		Sfx.play_ui("no_puedes_ui")
		return
	_mezcla[id] = int(_mezcla.get(id, 0)) + 1
	Sfx.play_ui("ui_tick")     # 13/11 (inventario SFX): antes no sonaba
	_aviso.text = ""
	_actualizar()


func _quitar(id: String) -> void:
	var quedan := int(_mezcla[id]) - 1
	if quedan == 0:
		_mezcla.erase(id)
	else:
		_mezcla[id] = quedan
	Sfx.play_ui("ui_tick")     # 13/11 (inventario SFX): antes no sonaba
	_aviso.text = ""
	_actualizar()


## «Rellenar» (R): la mezcla más barata que propone `Sintesis.sugerir`.
func _auto_rellenar() -> void:
	if _receta.is_empty():
		return
	var sug: Dictionary = Sintesis.sugerir(_receta)
	if sug.is_empty():
		Sfx.play_ui("no_puedes_ui")
		_aviso.text = "No llevas nada que sirva para esta receta."
		return
	_mezcla = sug
	Sfx.play_ui("ui_equipar")
	_aviso.text = ""
	_actualizar()


func _sintetizar() -> void:
	var producto := _resultado.text
	if not Sintesis.hacer(_receta, _mezcla, _lugar):
		Sfx.play_ui("no_puedes_ui")
		return
	_mezcla.clear()
	Sfx.play_ui("sintetizar")     # 13/11 (inventario SFX): antes no sonaba
	_aviso.text = "Síntesis completada · " + producto
	_actualizar()
	Partida.autoguardar(get_tree(), "sintesis", {}, true)


func _mostrar_aviso(texto: String) -> void:
	if _fondo.visible:
		_aviso.text = texto


func _actualizar() -> void:
	for lista in [_bolsa, _mesa]:
		for hijo in lista.get_children():
			lista.remove_child(hijo)
			hijo.queue_free()
	var e: Estado = Estado.i()
	var requisitos := Sintesis.requisitos(_receta)
	var ancla := Sintesis.ancla(_receta)
	# Ingredientes: lo de la mochila y lo del cofre, por nombre; primero los que sirven para la receta elegida.
	var ids: Array = e.items.keys()
	if Sintesis.USA_ALMACEN:
		for k in e.almacen.keys():
			if not ids.has(k):
				ids.append(k)
	var filas: Array = []
	for objeto in ids:
		var id := String(objeto)
		if not Objetos.es_ingrediente(id) and id != ancla:
			continue
		var disponibles := Sintesis.disponible(id) - int(_mezcla.get(id, 0))
		if disponibles <= 0:
			continue
		var admite := id == ancla or (_receta in Sintesis.Grados.BASES and Objetos.potencia(id) > 0)
		for etiqueta in Objetos.etiquetas(id):
			admite = admite or requisitos.has(etiqueta)
		filas.append({"id": id, "admite": admite})
	filas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["admite"]) != bool(b["admite"]):
			return bool(a["admite"])
		return Objetos.nombre(String(a["id"])) < Objetos.nombre(String(b["id"])))
	for f in filas:
		var id := String(f["id"])
		var en_mochila := maxi(0, e.cuenta(id) - int(_mezcla.get(id, 0)))
		var en_cofre := Sintesis.disponible(id) - int(_mezcla.get(id, 0)) - en_mochila
		var fila := Ingrediente.new()
		fila.id = id
		fila.text = Objetos.nombre(id)
		fila.detalle = ("×%d" % en_mochila if en_mochila > 0 else "") + ("   cofre ×%d" % en_cofre if en_cofre > 0 else "")
		var aportes := PackedStringArray()
		for etiqueta in Objetos.etiquetas(id):
			aportes.append("%s +%d" % [String(etiqueta).capitalize(), Objetos.potencia(id)])
		fila.disabled = not bool(f["admite"])
		fila.tooltip_text = ", ".join(aportes) if not aportes.is_empty() else "No aporta a esta receta"
		fila.tooltip_text += "\n" + Sintesis.Afinidades.describir(Sintesis.Afinidades.aporte(id))
		fila.pressed.connect(_poner.bind(id))
		_bolsa.add_child(fila)
	if filas.is_empty():
		_nota(_bolsa, "No llevas materiales. Recoge por el mundo o saca del cofre mágico.")
	for objeto in _mezcla:
		var quitar := Ingrediente.new()
		quitar.id = String(objeto)
		quitar.text = Objetos.nombre(String(objeto))
		quitar.detalle = "×%d   quitar" % int(_mezcla[objeto])
		quitar.mouse_filter = Control.MOUSE_FILTER_PASS
		quitar.pressed.connect(_quitar.bind(objeto))
		_mesa.add_child(quitar)
	if _mezcla.is_empty():
		_nota(_mesa, "Pon aquí los ingredientes: clic en uno de la izquierda, arrástralo, o pulsa Rellenar.")
	if _receta.is_empty():
		_resultado.text = "Aún no conoces recetas aquí"
		_icono_resultado.id = ""
		_icono_resultado.queue_redraw()
		_requisitos.text = ""
		_crear.disabled = true
		_rellenar.disabled = true
		return
	var receta := BD.receta(_receta)
	var salida := Sintesis.resultado(_receta, _mezcla).split(":")
	_resultado.tooltip_text = String(BD.objeto(salida[0]).get("desc", "")) if _receta in Sintesis.Grados.BASES else ""
	_resultado.mouse_filter = Control.MOUSE_FILTER_PASS
	var es_mejora: bool = salida.size() > 1 and salida[0] == "mejora"
	var nombre := "Mejora · " + salida[1].capitalize() if es_mejora else Objetos.nombre(salida[0])
	var cantidad := " ×" + salida[1] if salida.size() > 1 and not es_mejora else ""
	_resultado.text = nombre + cantidad
	_icono_resultado.id = "" if es_mejora else String(salida[0])
	_icono_resultado.queue_redraw()
	var totales := Sintesis.totales(_mezcla)
	var lineas := PackedStringArray()
	for etiqueta in requisitos:
		var actual := int(totales.get(etiqueta, 0))
		var meta := int(requisitos[etiqueta])
		var estado := "listo" if actual >= meta else "faltan %d" % (meta - actual)
		lineas.append("%s  %d/%d  ·  %s" % [String(etiqueta).capitalize(), actual, meta, estado])
	if not ancla.is_empty():
		lineas.append("Base: %s  %d/1" % [Objetos.nombre(ancla), mini(1, int(_mezcla.get(ancla, 0)))])
	var oro := int(receta.get("oro", 0))
	if oro > 0:
		lineas.append("Coste: %d de oro (tienes %d)" % [oro, e.oro])
	_requisitos.tooltip_text = ""
	if not _mezcla.is_empty():
		var mezcla := Sintesis.afinidad(_mezcla)
		var afinidad := String(mezcla.elemento).capitalize()
		var neto: Vector4i = mezcla.neto
		var puntos := neto.x + neto.y + neto.z + neto.w
		lineas.append("%s · %d puntos netos" % [afinidad if afinidad != "" else "Neutra", puntos])
		_requisitos.tooltip_text = "Aporte total\n" + Sintesis.Afinidades.describir(mezcla.bruto) + "\nTras cancelar opuestos\n" + Sintesis.Afinidades.describir(mezcla.neto)
		if _receta in Sintesis.Grados.BASES:
			_requisitos.tooltip_text += "\nGrado II desde 24 puntos · III desde 40\n" + _resultado.tooltip_text
	_requisitos.text = "\n".join(lineas)
	_crear.disabled = not bool(Sintesis.puede(_receta, _mezcla, _lugar)["ok"])
	_rellenar.disabled = false


func _montar() -> void:
	_fondo = ColorRect.new()
	_fondo.color = Color(0, 0, 0, 0.45)
	add_child(_fondo)
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.theme = TemaInterfaz.tema_pergamino()
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.add_child(centro)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(ANCHO, ALTO)
	centro.add_child(_panel)
	var pagina := VBoxContainer.new()
	pagina.add_theme_constant_override("separation", 10)
	_panel.add_child(pagina)
	var cabecera := VBoxContainer.new()
	cabecera.add_theme_constant_override("separation", 0)
	pagina.add_child(cabecera)
	_etiqueta(cabecera, "Síntesis", 30)
	_subtitulo = _etiqueta(cabecera, "", 14)
	_subtitulo.add_theme_color_override("font_color", TemaInterfaz.TINTA_SUAVE)
	pagina.add_child(HSeparator.new())
	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 18)
	columnas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pagina.add_child(columnas)
	var libro := _columna(columnas, "Recetas", 0.8)
	_recetas = ItemList.new()
	_recetas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_recetas.item_selected.connect(_elegir)
	libro.add_child(_recetas)
	_bolsa = _lista(_columna(columnas, "Ingredientes", 1.1))
	var trabajo := _columna(columnas, "Mesa", 1.1)
	var cab_res := HBoxContainer.new()
	cab_res.add_theme_constant_override("separation", 10)
	trabajo.add_child(cab_res)
	_icono_resultado = IconoObjeto.new()
	_icono_resultado.custom_minimum_size = Vector2(56, 56)
	cab_res.add_child(_icono_resultado)
	_resultado = _etiqueta(cab_res, "", 21)
	_resultado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resultado.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_requisitos = _etiqueta(trabajo, "", 15)
	_requisitos.mouse_filter = Control.MOUSE_FILTER_PASS
	var destino := Bandeja.new()
	destino.recibir = _poner
	destino.size_flags_vertical = Control.SIZE_EXPAND_FILL
	destino.add_theme_stylebox_override("panel", TemaInterfaz.caja_papel(Color(TemaInterfaz.PAPEL_SOMBRA, 0.7), Color(TemaInterfaz.PAPEL_LINEA, 0.6), 1, 10, 8.0))
	trabajo.add_child(destino)
	_mesa = _lista(destino)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 8)
	trabajo.add_child(botones)
	_rellenar = Button.new()
	_rellenar.text = "Rellenar"
	_rellenar.focus_mode = Control.FOCUS_NONE
	_rellenar.pressed.connect(_auto_rellenar)
	botones.add_child(_rellenar)
	_crear = Button.new()
	_crear.text = "Sintetizar"
	_crear.focus_mode = Control.FOCUS_NONE
	_crear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_crear.add_theme_stylebox_override("normal", TemaInterfaz.caja_papel(Color("c36a43"), Color("8e4428"), 2, 10, 10.0))
	_crear.add_theme_stylebox_override("hover", TemaInterfaz.caja_papel(Color("cf7a52"), Color("8e4428"), 2, 10, 10.0))
	_crear.add_theme_color_override("font_color", Color("fff6e6"))
	_crear.add_theme_color_override("font_hover_color", Color("fff6e6"))
	_crear.pressed.connect(_sintetizar)
	botones.add_child(_crear)
	_aviso = _etiqueta(pagina, "", 15)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pie := _etiqueta(pagina, TemaInterfaz.pie([["↑↓", "receta"], ["Clic", "poner / quitar"], ["R", "rellenar"], ["Enter", "sintetizar"], ["Esc", "cerrar"]]), 13)
	pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pie.add_theme_color_override("font_color", TemaInterfaz.TINTA_SUAVE)
	_fondo.hide()


func _columna(padre: Container, titulo: String, peso: float) -> VBoxContainer:
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 8)
	contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenido.size_flags_stretch_ratio = peso
	padre.add_child(contenido)
	var t := _etiqueta(contenido, titulo, 18)
	t.add_theme_color_override("font_color", Color("8a5a1c"))
	return contenido


func _lista(padre: Container) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	padre.add_child(scroll)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 6)
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	lista.mouse_filter = Control.MOUSE_FILTER_PASS
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lista)
	return lista


func _etiqueta(padre: Container, texto: String, tam := 16) -> Label:
	var nodo := Label.new()
	nodo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodo.text = texto
	nodo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodo.add_theme_font_size_override("font_size", tam)
	padre.add_child(nodo)
	return nodo


func _nota(padre: Container, texto: String) -> void:
	var l := _etiqueta(padre, texto, 14)
	l.add_theme_color_override("font_color", TemaInterfaz.TINTA_SUAVE)


## Una fila de ingrediente: su dibujo a la izquierda (el mismo del inventario), el nombre, y a la derecha cuántos hay (mochila y cofre) o «quitar».
class Ingrediente extends Button:
	const LADO: float = 34.0
	var id := ""
	var detalle := ""

	func _init() -> void:
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		custom_minimum_size = Vector2(0, LADO + 8.0)
		focus_mode = Control.FOCUS_NONE
		add_theme_font_size_override("font_size", 15)
		for estado in ["normal", "hover", "pressed", "disabled"]:
			var base: StyleBox = TemaInterfaz.tema_pergamino().get_stylebox(estado, "Button")
			var s: StyleBoxFlat = (base as StyleBoxFlat).duplicate() as StyleBoxFlat
			s.content_margin_left = LADO + 16.0
			add_theme_stylebox_override(estado, s)

	func _draw() -> void:
		var a: float = 0.45 if disabled else 1.0
		var c := Vector2(8.0 + LADO * 0.5, size.y * 0.5)
		BolsaUI.dibujar_objeto(self, id, c, LADO / 0.62)
		if detalle != "":
			var f: Font = TemaInterfaz.fuente()
			draw_string(f, Vector2(0.0, size.y * 0.5 + 5.0), detalle, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 12.0, 13, Color(TemaInterfaz.TINTA_PERGAMINO, 0.75 * a))
		if disabled:
			draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color(TemaInterfaz.PAPEL, 0.45), true)

	func _get_drag_data(_pos: Vector2) -> Variant:
		if disabled:
			return null
		var vista := Label.new()
		vista.text = Objetos.nombre(id)
		set_drag_preview(vista)
		return {"ingrediente_sintesis": id}


## El dibujo grande del resultado de la receta.
class IconoObjeto extends Control:
	var id := ""

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		TemaInterfaz.caja_papel(TemaInterfaz.PAPEL_SOMBRA, TemaInterfaz.PAPEL_LINEA, 2, 10, 0.0).draw(get_canvas_item(), r)
		if id != "":
			BolsaUI.dibujar_objeto(self, id, size * 0.5, size.x)


class Bandeja extends PanelContainer:
	var recibir: Callable

	func _can_drop_data(_pos: Vector2, datos: Variant) -> bool:
		return datos is Dictionary and datos.has("ingrediente_sintesis")

	func _drop_data(_pos: Vector2, datos: Variant) -> void:
		recibir.call_deferred(String(datos["ingrediente_sintesis"]))
