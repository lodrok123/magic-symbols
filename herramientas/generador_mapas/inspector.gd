extends VBoxContainer
## INSPECTOR DE LA SELECCIÓN (3/12/2026, paso 3 de docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md: «seleccionar y luego actuar»).
## Va en la columna derecha de la herramienta, debajo del resumen, y enseña LO SELECCIONADO: nada → el nivel; una sala → la sala; un objeto, una pieza de un puzle o
## una puerta → eso. Es solo la VISTA: lo que se enseña y lo que hace cada botón lo decide la herramienta (generador_mapas_ui.gd, «PASO 3»), que también
## alimenta con la MISMA tabla de acciones (`acciones_de`) el menú de clic derecho. Aquí no se toca el mapa ni los retoques.
## Piezas que lo componen (todas devuelven el contenedor donde la herramienta puede añadir lo suyo):
##   cabecera (icono + nombre + chip de origen + «Volver a automático») · acciones (botones con su id en `meta("accion")`) · seccion · texto ·
##   enlaces (filas clicables) · contenido (grupos con chips numerados) · formulario (de una pieza, desde su esquema de claves) · lista filtrable (lo puesto a mano).
## Prueba: herramientas/prueba_generador_ui.gd (`_paso3`). Captura: herramientas/captura_generador_inspector.gd.

const C_TITULO: Color = Color(0.1, 0.9, 1.0)
const C_TEXTO: Color = Color(0.92, 0.92, 0.92)
const C_GRIS: Color = Color(0.72, 0.72, 0.72)
const C_MAL: Color = Color(1.0, 0.48, 0.42)
## Color del chip de origen según quién lo puso.
const C_ORIGEN: Dictionary = {"automático": Color(0.45, 0.5, 0.55), "receta": Color(0.25, 0.5, 0.75), "mano": Color(0.75, 0.45, 0.15)}

## Pinta el icono de una clave (lo pone la herramienta: el mismo dibujo que la vista). Sin él, no hay icono.
var pintor_icono: Callable = Callable()
## Los controles del último formulario de pieza: clave → {control, motivo (Label), clase}. Para la prueba y para enseñar el motivo de un rechazo.
var campos: Dictionary = {}
## Los botones de acción que se ven ahora: id → Button (la prueba compara sus ids con los del menú de clic derecho).
var botones_accion: Dictionary = {}
## El chip de origen que se ve («automático», «receta: caja …», «a mano: …»).
var origen_visto: String = ""


func _init() -> void:
	add_theme_constant_override("separation", 4)


func limpiar() -> void:
	for h in get_children():
		remove_child(h)
		h.queue_free()
	campos = {}
	botones_accion = {}
	origen_visto = ""


func texto(t: String, color: Color = C_TEXTO, tam: int = 13, padre: Control = null) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", tam)
	(padre if padre != null else self).add_child(l)
	return l


## Un título de sección (en ámbar, como los del resto de la herramienta) y la caja donde va su contenido.
func seccion(titulo: String) -> VBoxContainer:
	if titulo != "":
		texto(titulo, Color(0.95, 0.75, 0.35), 12)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 3)
	add_child(caja)
	return caja


## La cabecera común: icono, nombre legible (el mismo de la ficha del ratón), el chip con su ORIGEN y, si `volver` es válido, «Volver a automático».
## `cerrar` válido = un «✕» que deja de seleccionar.
func cabecera(icono: String, nombre: String, origen: String, volver: Callable, ayuda_volver: String, cerrar: Callable) -> void:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	if icono != "" and pintor_icono.is_valid():
		var ic: Icono = Icono.new()
		ic.clave = icono
		ic.pintor = pintor_icono
		fila.add_child(ic)
	var t: Label = texto(nombre, C_TITULO, 15, fila)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if cerrar.is_valid():
		var x: Button = Button.new()
		x.text = "✕"
		x.tooltip_text = "Deja de seleccionar (o Esc): el inspector vuelve a enseñar el nivel."
		x.pressed.connect(cerrar)
		fila.add_child(x)
	add_child(fila)
	if origen == "":
		return
	var f2: HBoxContainer = HBoxContainer.new()
	f2.add_theme_constant_override("separation", 6)
	origen_visto = origen
	var chip: PanelContainer = PanelContainer.new()
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	var tipo: String = "mano" if origen.begins_with("a mano") else ("receta" if origen.begins_with("receta") else "automático")
	estilo.bg_color = C_ORIGEN[tipo]
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 8
	estilo.content_margin_right = 8
	estilo.content_margin_top = 1
	estilo.content_margin_bottom = 1
	chip.add_theme_stylebox_override("panel", estilo)
	chip.tooltip_text = "Quién lo puso: automático (el generador), la receta (una caja del recorrido) o a mano (un retoque tuyo, que sobrevive a regenerar)."
	var tc: Label = Label.new()
	tc.text = origen
	tc.add_theme_font_size_override("font_size", 12)
	tc.add_theme_color_override("font_color", Color.WHITE)
	chip.add_child(tc)
	f2.add_child(chip)
	if volver.is_valid():
		var b: Button = Button.new()
		b.text = "Volver a automático"
		b.tooltip_text = ayuda_volver
		b.pressed.connect(volver)
		b.set_meta("accion", "volver_auto")
		f2.add_child(b)
		botones_accion["volver_auto"] = b
	add_child(f2)


## Los botones de acción (la tabla de la herramienta: [{id, texto, ayuda, apagado, hacer}]). «volver_auto» va en la cabecera, no aquí.
func acciones(lista: Array) -> void:
	var flujo: HFlowContainer = HFlowContainer.new()
	flujo.add_theme_constant_override("h_separation", 4)
	flujo.add_theme_constant_override("v_separation", 4)
	for a in lista:
		if String(a["id"]) == "volver_auto":
			continue
		var b: Button = Button.new()
		b.text = String(a["texto"])
		b.tooltip_text = String(a.get("ayuda", ""))
		b.disabled = bool(a.get("apagado", false))
		b.set_meta("accion", String(a["id"]))
		var hacer: Callable = a["hacer"]
		b.pressed.connect(func() -> void: hacer.call())
		flujo.add_child(b)
		botones_accion[String(a["id"])] = b
	if flujo.get_child_count() > 0:
		add_child(flujo)
	else:
		flujo.queue_free()


## Los ids de las acciones que ofrece ahora (con «volver_auto» si está).
func ids_acciones() -> Array:
	var r: Array = botones_accion.keys()
	r.sort()
	return r


## Las relaciones con otras cosas: filas clicables «la abre: contador de la sala 4» → `ir` selecciona el otro extremo.
func enlaces(filas: Array) -> void:
	if filas.is_empty():
		return
	var caja: VBoxContainer = seccion("ENLACES")
	for f in filas:
		if (f.get("ir", Callable()) as Callable).is_valid():
			var b: Button = Button.new()
			b.text = "→ " + String(f["texto"])
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.flat = true
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.tooltip_text = "Clic: selecciona lo que hay al otro lado."
			b.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
			var ir: Callable = f["ir"]
			b.pressed.connect(func() -> void: ir.call())
			caja.add_child(b)
		else:
			texto("→ " + String(f["texto"]), C_GRIS, 12, caja)


## Lo que hay en una sala, agrupado: [{nombre, items: [{ayuda, ir}]}]. Cada grupo es una fila «Goblin guerrero ×3» con un chip por cosa (clic = seleccionarla).
func contenido(grupos: Array, titulo: String = "LO QUE HAY EN LA SALA") -> void:
	var caja: VBoxContainer = seccion(titulo)
	if grupos.is_empty():
		texto("Nada (ni enemigos, ni objetos, ni puzle).", C_GRIS, 12, caja)
		return
	for g in grupos:
		var flujo: HFlowContainer = HFlowContainer.new()
		flujo.add_theme_constant_override("h_separation", 3)
		var items: Array = g["items"]
		var rot: Label = texto("%s ×%d" % [String(g["nombre"]), items.size()] if items.size() > 1 else String(g["nombre"]), C_TEXTO, 13, flujo)
		rot.autowrap_mode = TextServer.AUTOWRAP_OFF
		for i in range(items.size()):
			var b: Button = Button.new()
			b.text = str(i + 1) if items.size() > 1 else "ver"
			b.tooltip_text = String(items[i].get("ayuda", "")) + "\nClic: lo selecciona."
			var ir: Callable = items[i]["ir"]
			b.pressed.connect(func() -> void: ir.call())
			flujo.add_child(b)
		caja.add_child(flujo)


## El FORMULARIO de una pieza de puzle, generado desde su esquema (`claves_de_pieza`: lo que admite cada clave según escenas/puzle.gd):
##   «s:a|b» y «decorado:…» → desplegable · «f» → número · «b» → casilla · «celdas» → texto + «elegir en el mapa» · lo demás → texto.
## Las claves que ya lleva van arriba; las demás, plegadas en «Más claves (N)» (una lista larga no se ve entera de entrada).
## `al_cambiar(clave, valor) -> String` guarda el retoque y devuelve "" o el motivo del rechazo, que sale en rojo junto al campo. `retocadas`: las claves con retoque
## (llevan «↺», que llama a `al_restaurar(clave)`). `al_elegir(clave)`: empieza a elegir casillas en el mapa para una clave de casillas.
func formulario(info: Dictionary, retocadas: Dictionary, al_cambiar: Callable, al_restaurar: Callable, al_elegir: Callable) -> void:
	var esquema: Dictionary = info.get("esquema", {})
	var claves: Dictionary = info.get("claves", {})
	if esquema.is_empty():
		texto("Este tipo de pieza («%s») no tiene claves que se puedan cambiar." % String(info.get("tipo", "?")), C_GRIS, 12)
		return
	var caja: VBoxContainer = seccion("CLAVES DE LA PIEZA «%s» (%s)" % [String(info.get("id", "")), String(info.get("tipo", ""))])
	var puestas: Array = []
	var otras: Array = []
	for k in esquema:
		(puestas if claves.has(k) or retocadas.has(k) else otras).append(String(k))
	for k in puestas:
		_campo(caja, String(k), String(esquema[k]), String(claves.get(k, "")), retocadas.has(k), al_cambiar, al_restaurar, al_elegir)
	if otras.is_empty():
		return
	var plegado: FoldableContainer = FoldableContainer.new()
	plegado.title = "Más claves (%d)" % otras.size()
	plegado.folded = true
	var caja2: VBoxContainer = VBoxContainer.new()
	caja2.add_theme_constant_override("separation", 3)
	plegado.add_child(caja2)
	add_child(plegado)
	for k in otras:
		_campo(caja2, String(k), String(esquema[k]), "", false, al_cambiar, al_restaurar, al_elegir)


func _campo(padre: VBoxContainer, k: String, clase: String, valor: String, retocada: bool, al_cambiar: Callable, al_restaurar: Callable, al_elegir: Callable) -> void:
	var fila: HBoxContainer = HBoxContainer.new()
	var r: Label = texto(k, Color(0.95, 0.85, 0.6) if retocada else C_TEXTO, 13, fila)
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.custom_minimum_size = Vector2(110, 0)
	r.tooltip_text = "Clave «%s» · admite: %s%s" % [k, _clase_dicha(clase), "\nRetocada a mano (↺ la devuelve a lo que dice la plantilla)." if retocada else ""]
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	var motivo: Label = Label.new()
	motivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	motivo.add_theme_color_override("font_color", C_MAL)
	motivo.add_theme_font_size_override("font_size", 12)
	motivo.visible = false
	var probar: Callable = func(v: String) -> void:
		var mal: String = String(al_cambiar.call(k, v))
		motivo.text = ("✖ " + mal) if mal != "" else ""
		motivo.visible = mal != ""
	var control: Control = null
	if clase.begins_with("s:") or clase.begins_with("decorado:"):
		var ob: OptionButton = OptionButton.new()
		ob.add_item("(de la plantilla)")
		ob.set_item_metadata(0, "")
		for op in clase.split(":", true, 1)[1].split("|", false):
			ob.add_item(String(op))
			ob.set_item_metadata(ob.item_count - 1, String(op))
			if String(op) == valor:
				ob.select(ob.item_count - 1)
		ob.item_selected.connect(func(i: int) -> void: probar.call(String(ob.get_item_metadata(i))))
		control = ob
	elif clase == "f":
		var sb: SpinBox = SpinBox.new()
		sb.allow_greater = true
		sb.allow_lesser = true
		sb.step = 0.01
		sb.custom_arrow_step = 1.0
		sb.value = valor.to_float() if valor.is_valid_float() else 0.0
		if valor == "":
			sb.prefix = "(plantilla)"
		sb.value_changed.connect(func(v: float) -> void: probar.call(str(int(v)) if v == floorf(v) else str(snappedf(v, 0.01))))
		control = sb
	elif clase == "b":
		var cb: CheckBox = CheckBox.new()
		cb.button_pressed = ["si", "sí", "true", "1"].has(valor.to_lower())
		cb.text = "sí" if valor != "" else "(plantilla: no)"
		cb.toggled.connect(func(si: bool) -> void: probar.call("si" if si else "no"))
		control = cb
	else:
		var le: LineEdit = LineEdit.new()
		le.text = valor
		le.placeholder_text = "(de la plantilla)"
		var enviar: Callable = func() -> void:
			if le.text != valor:
				probar.call(le.text.strip_edges())
		le.text_submitted.connect(func(_t: String) -> void: enviar.call())
		le.focus_exited.connect(enviar)
		control = le
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.tooltip_text = r.tooltip_text
	fila.add_child(control)
	if clase == "celdas":
		var b_m: Button = Button.new()
		b_m.text = "elegir en el mapa"
		b_m.tooltip_text = "Clic en las casillas del mapa para marcarlas o desmarcarlas; luego «Listo» (o Esc para dejarlo)."
		b_m.pressed.connect(func() -> void: al_elegir.call(k))
		fila.add_child(b_m)
	if retocada:
		var b_r: Button = Button.new()
		b_r.text = "↺"
		b_r.tooltip_text = "Quita el retoque de esta clave: vuelve a lo que dice la plantilla."
		b_r.pressed.connect(func() -> void: al_restaurar.call(k))
		fila.add_child(b_r)
	padre.add_child(fila)
	padre.add_child(motivo)
	campos[k] = {"control": control, "motivo": motivo, "clase": clase, "probar": probar}


## «s:a|b» → «una de: a, b»; «f» → «un número»…
static func _clase_dicha(clase: String) -> String:
	if clase.begins_with("s:") or clase.begins_with("decorado:"):
		return "una de: " + ", ".join(clase.split(":", true, 1)[1].split("|", false))
	return {"f": "un número", "b": "sí o no", "fijo": "un número o «si»", "celdas": "casillas «x,y» unidas con «+» (o «x0,y0..x1,y1»)", "flag": "un nombre de flag (nivel.sala.hecho)",
		"expr": "una condición", "id": "el id de otra pieza del mapa", "da": "premio «objeto:n» unidos con «+» (u «oro:n», «tabla:id»)", "glifo": "un glifo del libro",
		"sello": "un sello (elemento)", "botin": "oro, pocion, nada u objeto", "secuencia": "elementos separados por comas", "nombre": "un nombre"}.get(clase, clase)


## La lista FILTRABLE de lo puesto a mano (inspector del nivel): [{grupo, texto, ir (Callable o vacío), boton, hacer}]. Un buscador y un desplegable de grupo.
func lista_filtrable(filas: Array, titulo: String) -> void:
	var caja: VBoxContainer = seccion("%s (%d)" % [titulo, filas.size()])
	if filas.is_empty():
		texto("Nada todavía: todo es del generador o de la receta.", C_GRIS, 12, caja)
		return
	var f: HBoxContainer = HBoxContainer.new()
	var busca: LineEdit = LineEdit.new()
	busca.placeholder_text = "Buscar…"
	busca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	busca.clear_button_enabled = true
	f.add_child(busca)
	var grupo: OptionButton = OptionButton.new()
	grupo.add_item("Todo")
	grupo.set_item_metadata(0, "")
	var vistos: Dictionary = {}
	for fl in filas:
		if not vistos.has(String(fl["grupo"])):
			vistos[String(fl["grupo"])] = 0
		vistos[String(fl["grupo"])] = int(vistos[String(fl["grupo"])]) + 1
	for g in vistos:
		grupo.add_item("%s · %d" % [String(g), int(vistos[g])])
		grupo.set_item_metadata(grupo.item_count - 1, String(g))
	f.add_child(grupo)
	caja.add_child(f)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 2)
	var marco: ScrollContainer = ScrollContainer.new()
	marco.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	marco.custom_minimum_size = Vector2(0, mini(260, 34 * filas.size() + 8))
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marco.add_child(lista)
	caja.add_child(marco)
	var nodos: Array = []
	for fl in filas:
		var fila: HBoxContainer = HBoxContainer.new()
		var ir: Callable = fl.get("ir", Callable())
		if ir.is_valid():
			var b: Button = Button.new()
			b.text = String(fl["texto"])
			b.flat = true
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.tooltip_text = "Clic: lo selecciona en el mapa."
			b.pressed.connect(func() -> void: ir.call())
			fila.add_child(b)
		else:
			var l: Label = texto(String(fl["texto"]), C_TEXTO, 12, fila)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hacer: Callable = fl.get("hacer", Callable())
		if hacer.is_valid():
			var bh: Button = Button.new()
			bh.text = String(fl.get("boton", "Quitar"))
			bh.tooltip_text = String(fl.get("ayuda", ""))
			bh.pressed.connect(func() -> void: hacer.call())
			fila.add_child(bh)
		lista.add_child(fila)
		nodos.append([fila, String(fl["grupo"]), String(fl["texto"]).to_lower()])
	var filtrar: Callable = func() -> void:
		var q: String = busca.text.strip_edges().to_lower()
		var g: String = String(grupo.get_item_metadata(grupo.selected))
		for nd in nodos:
			(nd[0] as Control).visible = (g == "" or String(nd[1]) == g) and (q == "" or String(nd[2]).contains(q))
	busca.text_changed.connect(func(_t: String) -> void: filtrar.call())
	grupo.item_selected.connect(func(_i: int) -> void: filtrar.call())


## El icono de la cabecera: lo dibuja la herramienta con el mismo pintor que la vista.
class Icono extends Control:
	var clave: String = ""
	var pintor: Callable = Callable()

	func _init() -> void:
		custom_minimum_size = Vector2(28, 28)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if pintor.is_valid():
			pintor.call(self, size * 0.5, minf(size.x, size.y), clave)
