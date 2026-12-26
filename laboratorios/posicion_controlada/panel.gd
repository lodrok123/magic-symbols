extends CanvasLayer
## La interfaz: variante siempre visible, receta, coste, motivo o avisos, retos y la tabla de Tab.

signal variante_pedida(letra: String)
signal elemento_pedido(elemento: String)
signal glifo_cambiado(glifo: String, paso: int)
signal receta_pedida(indice: int)
signal limpiar_pedido
signal reiniciar_pedido
signal tabla_pedida

const Plan = preload("plan.gd")
const ANCHO: float = 300.0
const ORO := Color("f7db9d")
const VERDE := Color("75e3d1")
const ROJO := Color("ff8f7d")
const RECETAS: Array = [
	["Pilar", "tierra", {"altura": 1, "posicion": 1}],
	["Pilar alto", "tierra", {"altura": 2, "posicion": 1}],
	["Pilar delante", "tierra", {"altura": 1}],
	["Columna de fuego", "fuego", {"altura": 1, "posicion": 1}],
	["Muro de 3", "tierra", {"linea_z": 3}],
	["Muro de fuego", "fuego", {"linea_z": 2}],
	["Haz de agua", "agua", {"linea_x": 1}],
	["Flecha con rebote", "fuego", {"flecha": 1, "rebote": 1}],
	["Tramo de suelo", "tierra", {"suelo": 1, "flecha": 1}],
	["Trampa a distancia", "agua", {"suelo": 1, "posicion": 1}],
	["Toque", "agua", {}],
]
const REGLAS: Dictionary = {
	"A": "Posición: radio 3. No bajo tus pies. Altura ×1.",
	"B": "Como A, y además bajo tus pies.",
	"C": "Como B, pero cada Posición da 1 casilla.",
	"D": "Como B, y además Altura ×2.",
}
const RETOS: Dictionary = {"subir": "Subir a II", "caja": "Caja en la placa", "brasero": "Encender el brasero"}

var _variantes: Dictionary = {}
var _elementos: Dictionary = {}
var _cuentas: Dictionary = {}
var _nombre: Label
var _regla: Label
var _datos: Label
var _aviso: Label
var _recetas: OptionButton
var _retos: Dictionary = {}
var _estado: Label
var _tabla: PanelContainer
var _rejilla: GridContainer
var _abajo: Control


func _ready() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color("10242b")
	fondo.size = Vector2(ANCHO, 2000)
	add_child(fondo)
	var menu := VBoxContainer.new()
	menu.position = Vector2(12, 8)
	menu.custom_minimum_size.x = ANCHO - 24
	menu.add_theme_constant_override("separation", 2)
	add_child(menu)
	_texto(menu, "PUNTO DE ORIGEN", 17, ORO)
	var fila := _fila(menu)
	for letra: String in Plan.VARIANTES:
		_variantes[letra] = _boton(fila, "F%d  %s" % [_variantes.size() + 1, letra], 66, func() -> void: variante_pedida.emit(letra))
	_nombre = _texto(menu, "", 16, ORO)
	_regla = _texto(menu, "", 12, Color.WHITE)
	fila = _fila(menu)
	for e: String in ["agua", "fuego", "tierra"]:
		_elementos[e] = _boton(fila, "%d %s" % [_elementos.size() + 1, e.capitalize()], 89, func() -> void: elemento_pedido.emit(e))
	_recetas = OptionButton.new()
	_recetas.focus_mode = Control.FOCUS_NONE
	_recetas.add_theme_font_size_override("font_size", 13)
	for r: Array in RECETAS:
		_recetas.add_item(r[0])
	_recetas.item_selected.connect(func(i: int) -> void: receta_pedida.emit(i))
	menu.add_child(_recetas)
	for g: String in Plan.GLIFOS:
		fila = _fila(menu)
		_texto(fila, Plan.NOMBRES[g], 14, Color.WHITE).custom_minimum_size.x = 150
		_boton(fila, "−", 38, func() -> void: glifo_cambiado.emit(g, -1))
		var n := _texto(fila, "0", 15, Color.WHITE)
		n.custom_minimum_size.x = 30
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cuentas[g] = n
		_boton(fila, "+", 38, func() -> void: glifo_cambiado.emit(g, 1))
	fila = _fila(menu)
	_boton(fila, "Limpiar", 82, func() -> void: limpiar_pedido.emit())
	_boton(fila, "R Reiniciar", 100, func() -> void: reiniciar_pedido.emit())
	_boton(fila, "Tab Tabla", 86, func() -> void: tabla_pedida.emit())
	_datos = _texto(menu, "", 13, VERDE)
	_aviso = _texto(menu, "", 13, ROJO)
	_aviso.custom_minimum_size = Vector2(ANCHO - 24, 62)
	_aviso.clip_text = true
	_texto(menu, "WASD andar y empujar · Q/E girar\nEspacio o clic: mantener, apuntar\ny soltar. Flechas, Inicio, Esc.", 12, Color("a9c4c2"))
	_montar_arriba_y_abajo()
	_montar_tabla()
	get_viewport().size_changed.connect(_colocar)
	_colocar()


func _montar_arriba_y_abajo() -> void:
	_abajo = Control.new()
	_abajo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_abajo)
	for clave: String in RETOS:
		var l := Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_contorno(l, 16)
		_abajo.add_child(l)
		_retos[clave] = l
	_estado = Label.new()
	_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contorno(_estado, 16)
	_abajo.add_child(_estado)


func _colocar() -> void:
	var tam: Vector2 = get_viewport().get_visible_rect().size
	var ancho: float = tam.x - ANCHO
	var i: int = 0
	for clave: String in _retos:
		var l: Label = _retos[clave]
		l.position = Vector2(ANCHO + ancho / 3.0 * i, 8)
		l.size = Vector2(ancho / 3.0, 44)
		i += 1
	_estado.position = Vector2(ANCHO, tam.y - 34)
	_estado.size = Vector2(ancho, 26)
	_tabla.position = Vector2(ANCHO + 14, 70)
	_tabla.custom_minimum_size = Vector2(ancho - 28, 0)


func _montar_tabla() -> void:
	_tabla = PanelContainer.new()
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color("0f2229f6")
	caja.set_content_margin_all(14)
	_tabla.add_theme_stylebox_override("panel", caja)
	_tabla.visible = false
	add_child(_tabla)
	_rejilla = GridContainer.new()
	_rejilla.columns = 5
	_rejilla.add_theme_constant_override("h_separation", 12)
	_rejilla.add_theme_constant_override("v_separation", 14)
	_tabla.add_child(_rejilla)


func _fila(padre: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	padre.add_child(h)
	return h


func _texto(padre: Control, texto: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if padre is VBoxContainer else TextServer.AUTOWRAP_OFF
	padre.add_child(l)
	return l


func _boton(padre: Control, texto: String, ancho: float, al_pulsar: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho, 24)
	b.add_theme_font_size_override("font_size", 13)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(al_pulsar)
	padre.add_child(b)
	return b


func _contorno(l: Label, tam: int) -> void:
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color("0c1920"))


func poner_receta(indice: int) -> void:
	_recetas.select(indice)


func pintar(d: Dictionary) -> void:
	for letra: String in _variantes:
		_variantes[letra].modulate = Color.WHITE if letra == d["variante"] else Color("6f8584")
	_nombre.text = "%s · %s" % [d["variante"], Plan.VARIANTES[d["variante"]]["nombre"]]
	_regla.text = REGLAS[d["variante"]]
	for e: String in _elementos:
		_elementos[e].modulate = Color.WHITE if e == d["elemento"] else Color("6f8584")
	for g: String in _cuentas:
		var n: int = int((d["glifos"] as Dictionary).get(g, 0))
		_cuentas[g].text = str(n)
		_cuentas[g].modulate = ORO if n > 0 else Color("73928e")
	var p: Dictionary = d["plan"]
	_datos.text = "Tinta %d · Coste %d · %d/%d glifos\n%s · %d casilla(s) · %.0f s" % [floori(d["tinta"]), roundi(p["tinta"]),
		Plan.total(d["glifos"]), Hechizo.MAX_GLIFOS, Plan.TIPOS[p["tipo"]]["nombre"], (p["casillas"] as Array).size(), p["dura"]]
	var lineas := PackedStringArray()
	if String(p["motivo"]) != "":
		lineas.append(p["motivo"])
	lineas.append_array(PackedStringArray(p["avisos"]))
	_aviso.text = "\n".join(lineas)
	_aviso.add_theme_color_override("font_color", ROJO if String(p["motivo"]) != "" else ORO)
	for clave: String in _retos:
		var hecho: bool = (d["hechos"] as Array).has(clave)
		var posible: bool = d["posibles"][clave]["se_puede"]
		var l: Label = _retos[clave]
		l.text = "%s %s%s" % ["✓" if hecho else "○", RETOS[clave], "" if posible else "\nno se puede en esta variante"]
		l.modulate = VERDE if hecho else (ORO if posible else ROJO)
	_estado.text = d["estado"]


func tabla_visible() -> bool:
	return _tabla.visible


func ocultar_tabla() -> void:
	_tabla.visible = false


## `celdas[reto][letra]` = texto ya montado.
func ver_tabla(celdas: Dictionary) -> void:
	for h in _rejilla.get_children():
		_rejilla.remove_child(h)
		h.queue_free()
	_celda("Reto", ORO, 110)
	for letra: String in Plan.VARIANTES:
		_celda("%s · %s" % [letra, Plan.VARIANTES[letra]["nombre"]], ORO, 188)
	for clave: String in RETOS:
		_celda(RETOS[clave], VERDE, 110)
		for letra: String in Plan.VARIANTES:
			_celda(celdas[clave][letra], Color.WHITE, 188)
	_tabla.visible = true


func _celda(texto: String, color: Color, ancho: float) -> void:
	var l := Label.new()
	l.text = texto
	l.custom_minimum_size.x = ancho
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", color)
	_rejilla.add_child(l)
