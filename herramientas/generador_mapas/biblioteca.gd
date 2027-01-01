extends VBoxContainer
## LA BIBLIOTECA (3/12, paso 2 de docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md: «una sola biblioteca con filtros»). Todo lo que se puede poner en un mapa sale de
## aquí: puzles y lugares del catálogo, jefes y campamento, enemigos, cofres y objetos, y salidas. Sustituye a las cinco listas del catálogo (pincel, «Añadir un
## puzle», caja de la receta, «Otro puzle», «Más…») y a las de «Añadir enemigo / cofre / barril / salida».
##
## Es un COMPONENTE: no sabe nada del mapa. Quien la usa (generador_mapas_ui.gd) le da el catálogo (`poner_catalogo`), el contexto (`poner_contexto`: las runas
## del kit y, si hay sala elegida, su tamaño y sus `alternativas_detalle`) y decide qué hacer con lo elegido (señal `elegida`). Así el inspector del paso 3 la puede
## reutilizar tal cual.
##
## Cómo se ve, de arriba abajo:
##   · cabecera: cuántas quedan de cuántas y el menú «⋯» (recargar el catálogo, nueva plantilla, comprobar plantillas, abrir una en el editor de plantillas)
##   · el aviso de lo que está «en la mano» o de para qué caja se elige (con su botón para soltar o cancelar)
##   · «Recientes»: los 8 últimos puestos (plegable)
##   · el buscador (título, id, lo que pide y lo que necesita; varias palabras = todas)
##   · CLASE en chips con su recuento (puzle, lugar, jefe o campamento, enemigo, cofre u objeto, salida; se pueden marcar varias); «solo los que se resuelven con el kit»
##   · las FACETAS, plegadas, solo las que tienen sentido para la clase marcada; cada valor es un chip «Fuego · 23» cuyo número dice cuántas quedarían con él
##     (cuenta todo lo demás que esté marcado, menos esa misma faceta). Dentro de una faceta, cualquiera de sus valores; entre facetas, todas.
##   · la LISTA: virtual (solo se dibujan las filas que se ven: con 500 plantillas no hay 500 controles), con miniatura o icono, título, marcas y, con sala, si cabe.
##     Ratón quieto encima = su ficha. Clic = `elegida`. Arrastrar = soltarla en el mapa (la vista acepta `{"biblioteca": entrada}`). Clic derecho = el menú «⋯».
##     10/12: si existe `docs/laminas_puzles/<id>.png` (la lámina que hace `herramientas/lamina_puzle.gd`), la ficha de esa plantilla la lleva ENCIMA del texto (`ruta_lamina`, `imagen_lamina`;
##     se carga al pedirla, reducida, y se guarda en una caché).
## Orden: sin sala, por título; con sala, el de `alternativas_detalle` (las libres, después las que usa otra sala) y luego el resto por título. Las «tres
## alternativas» del panel de la sala son `primeros_de_sala(3)`: la misma vista, con la misma función de orden.
## Recuerda el último filtro de facetas por combinación de clases. Los valores «sin indicar» (bioma, dificultad) siempre salen y nunca esconden nada por sí solos.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const EditorRecorrido = preload("res://herramientas/generador_mapas/editor_recorrido.gd")
const EditorPlantilla = preload("res://herramientas/generador_mapas/editor_plantilla.gd")
const Lamina = preload("res://herramientas/generador_mapas/lamina_puzle.gd")

signal elegida(entrada: Dictionary)                       ## clic en una fila (o `elegir`)
signal pide_catalogo(que: String, entrada: Dictionary)    ## «⋯»: recargar | nueva | comprobar | editar (entrada = la fila del menú)
signal cancelada                                          ## el botón del aviso: soltar lo de la mano o dejar de elegir para una caja

const CLASES: Array = [["puzle", "Puzle"], ["lugar", "Lugar"], ["jefe", "Jefe o campamento"], ["enemigo", "Enemigo"], ["objeto", "Cofre u objeto"], ["salida", "Salida"]]
## Las facetas que se ven para cada clase (las de varias clases marcadas se juntan).
const FACETAS_CLASE: Dictionary = {
	"puzle": ["tamano", "tipo", "familia", "elementos", "bioma", "dificultad", "validacion", "solo_mano"],
	"lugar": ["tamano", "familia", "bioma", "validacion"],
	"jefe": ["tamano"],
	"enemigo": ["familia", "bioma"],
	"objeto": [],
	"salida": [],
}
const ORDEN_FACETAS: Array[String] = ["tamano", "tipo", "familia", "elementos", "bioma", "dificultad", "validacion", "solo_mano"]
const NOMBRE_FACETA: Dictionary = {"tamano": "Tamaño", "tipo": "Tipo", "familia": "Familia", "elementos": "Elementos", "bioma": "Bioma", "dificultad": "Dificultad",
	"validacion": "Validación", "solo_mano": "Solo a mano"}
## Valores que salen aunque no los tenga nadie (Pablo: que se vea cuántas plantillas no dicen su dato).
const SIEMPRE_SIN_INDICAR: Array[String] = ["bioma", "dificultad"]
const CABE: String = "cabe en esta sala"
const NO_CABE: String = "no cabe en esta sala"
const TAMANOS: Array[String] = ["pequeño", "mediano", "grande"]
const LADO_PEQUENO: int = 7          ## el lado mayor del plano: hasta 7, pequeño; hasta 11, mediano; más, grande
const LADO_MEDIANO: int = 11
## Familia de cada enemigo (la de su icono: forma de la familia, ver ICONOS de la herramienta).
const FAMILIA_ENEMIGO: Dictionary = {
	"guerrero": "goblins", "arquero": "goblins", "hondero": "goblins", "chaman": "goblins", "asesino": "goblins", "goblin_escudo": "goblins", "goblin_coraza_barro": "goblins", "goblin_coraza_brasa": "goblins",
	"limo": "limos", "limo_fuego": "limos", "limo_agua": "limos", "limo_tierra": "limos", "limo_viento": "limos", "limo_hielo": "limos", "limo_rayo": "limos",
	"limo_sonido": "limos", "limo_naturaleza": "limos", "limo_grande": "limos", "limo_brasa": "limos", "limo_barro": "limos",
	"gatopedro": "bestias", "verraco_piedra": "bestias", "verraco_madera": "bestias", "loberno": "bestias",
	"mouro": "espíritus", "compana": "espíritus",
	"golem": "jefes y grandes", "elemental": "jefes y grandes", "elemental_jefe": "jefes y grandes", "dragon_jefe": "jefes y grandes", "coca": "jefes y grandes",
	"trampa_flechas": "trampas", "trampa_dragon": "trampas",
}
const MAX_RECIENTES: int = 8
const ALTO_FILA: float = 46.0
const C_TITULO: Color = Color(0.95, 0.75, 0.35)
const C_GRIS: Color = Color(0.72, 0.72, 0.7)


# =====================================================================================================================
#  La lista virtual: solo dibuja las filas que se ven
# =====================================================================================================================

class Lista extends Control:
	signal clic(i: int)
	signal clic_derecho(i: int, pos_global: Vector2)
	var filas: Array = []
	var pintar_fila: Callable = Callable()          ## (ci, rect: Rect2, entrada, sobre: bool) -> void
	var texto_ficha: Callable = Callable()          ## (entrada) -> String
	var imagen_ficha: Callable = Callable()         ## 10/12 (entrada) -> Texture2D: la lámina del puzle sobre el texto de la ficha (null = sin)
	var marcada: String = ""                        ## id de la fila resaltada (la que está en la mano)
	var ficha: EditorRecorrido.FichaFlotante = null
	var barra: VScrollBar = VScrollBar.new()
	var _sobre: int = -1
	var _pulsado: Vector2 = Vector2(-1, -1)
	var _arrastrando: bool = false

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		barra.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		barra.offset_left = -12.0
		barra.value_changed.connect(func(_v: float) -> void:
			ficha.fuera()
			queue_redraw())
		add_child(barra)
		ficha = EditorRecorrido.FichaFlotante.new()
		ficha.pedir = func(p: Vector2) -> String:
			var i: int = fila_en(p)
			return String(texto_ficha.call(filas[i])) if i >= 0 and texto_ficha.is_valid() else ""
		ficha.imagen = func(p: Vector2) -> Texture2D:
			var i: int = fila_en(p)
			return imagen_ficha.call(filas[i]) as Texture2D if i >= 0 and imagen_ficha.is_valid() else null
		ficha.evitar = func(p: Vector2) -> Rect2:
			var i: int = fila_en(p)
			return rect_de_fila(i) if i >= 0 else Rect2(p, Vector2.ZERO)
		add_child(ficha)

	func poner(f: Array) -> void:
		filas = f
		_ajustar_barra()
		ficha.fuera()
		queue_redraw()

	func _ajustar_barra() -> void:
		barra.max_value = filas.size() * ALTO_FILA
		barra.page = size.y
		barra.visible = filas.size() * ALTO_FILA > size.y + 0.5
		if not barra.visible:
			barra.value = 0.0

	func _notification(que: int) -> void:
		if que == NOTIFICATION_RESIZED:
			_ajustar_barra()
		elif que == NOTIFICATION_MOUSE_EXIT:
			_sobre = -1
			ficha.fuera()
			queue_redraw()
		elif que == NOTIFICATION_DRAG_BEGIN:
			_pulsado = Vector2(-1, -1)
		elif que == NOTIFICATION_DRAG_END:
			_arrastrando = false

	## La fila que hay en `pos` (-1 si ninguna).
	func fila_en(pos: Vector2) -> int:
		if pos.x < 0.0 or pos.x > size.x - (12.0 if barra.visible else 0.0) or pos.y < 0.0 or pos.y > size.y:
			return -1
		var i: int = int(floor((pos.y + barra.value) / ALTO_FILA))
		return i if i >= 0 and i < filas.size() else -1

	func rect_de_fila(i: int) -> Rect2:
		return Rect2(Vector2(0.0, i * ALTO_FILA - barra.value), Vector2(size.x - (12.0 if barra.visible else 0.0), ALTO_FILA))

	## Las filas que se ven ahora (para dibujarlas y para medir cuánto cuesta pintar).
	func visibles() -> Vector2i:
		var desde: int = maxi(0, int(floor(barra.value / ALTO_FILA)))
		var hasta: int = mini(filas.size(), int(ceil((barra.value + maxf(size.y, ALTO_FILA)) / ALTO_FILA)))
		return Vector2i(desde, hasta)

	## Que se vea la fila `i` (y su ficha, como si el ratón llevara un rato quieto encima): la captura.
	func mostrar_ficha(i: int) -> bool:
		if i < 0 or i >= filas.size():
			return false
		var r: Rect2 = rect_de_fila(i)
		if r.position.y < 0.0 or r.end.y > size.y:
			barra.value = i * ALTO_FILA
			r = rect_de_fila(i)
		_sobre = i
		queue_redraw()
		var p: Vector2 = r.get_center()
		ficha.raton(p, i)
		return ficha.mostrar(p)

	func _draw() -> void:
		var v: Vector2i = visibles()
		for i in range(v.x, v.y):
			if pintar_fila.is_valid():
				pintar_fila.call(self, rect_de_fila(i), filas[i], i == _sobre or String(filas[i].get("id", "")) == marcada)

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var b: InputEventMouseButton = ev
			ficha.fuera()
			if b.pressed and (b.button_index == MOUSE_BUTTON_WHEEL_UP or b.button_index == MOUSE_BUTTON_WHEEL_DOWN):
				barra.value = clampf(barra.value + (ALTO_FILA * 1.5 if b.button_index == MOUSE_BUTTON_WHEEL_DOWN else -ALTO_FILA * 1.5), 0.0, maxf(0.0, barra.max_value - barra.page))
				accept_event()
			elif b.button_index == MOUSE_BUTTON_LEFT:
				if b.pressed:
					_pulsado = b.position
				elif _pulsado.x >= 0.0 and b.position.distance_to(_pulsado) < 6.0:
					_pulsado = Vector2(-1, -1)
					var i: int = fila_en(b.position)
					if i >= 0:
						clic.emit(i)
			elif b.button_index == MOUSE_BUTTON_RIGHT and b.pressed:
				var j: int = fila_en(b.position)
				if j >= 0:
					clic_derecho.emit(j, b.global_position)
		elif ev is InputEventMouseMotion:
			var mm: InputEventMouseMotion = ev
			var i2: int = fila_en(mm.position)
			if i2 != _sobre:
				_sobre = i2
				queue_redraw()
			if i2 >= 0 and not _arrastrando:
				ficha.raton(mm.position, i2)
			else:
				ficha.fuera()

	## Arrastrar una fila al mapa: la vista de la herramienta acepta `{"biblioteca": entrada}` (Vista._can_drop_data).
	func _get_drag_data(pos: Vector2) -> Variant:
		var i: int = fila_en(pos)
		if i < 0:
			return null
		_arrastrando = true
		ficha.fuera()
		var l: Label = Label.new()
		l.text = "  " + String(filas[i].get("titulo", "")) + "  "
		var caja: StyleBoxFlat = StyleBoxFlat.new()
		caja.bg_color = Color(0.07, 0.07, 0.08, 0.9)
		caja.border_color = C_TITULO
		caja.set_border_width_all(1)
		l.add_theme_stylebox_override("normal", caja)
		set_drag_preview(l)
		return {"biblioteca": filas[i]}


# =====================================================================================================================
#  Estado
# =====================================================================================================================

var entradas: Array = []                 ## todas: {id, clase, titulo, busca, v: {faceta: [valores]}, tam: Vector2i, e: plantilla o {}, icono, icono_alt, nota}
var _por_id: Dictionary = {}
var _por_titulo: Array = []              ## `entradas`, ya ordenadas por título (sin sala, el orden de la lista)
var _orden: Array = []                   ## el orden de ahora (con sala, el de la sala)
var clases: Array = ["puzle"]            ## las clases marcadas ([] = todas)
var filtro: Dictionary = {}              ## faceta → [valores marcados]
var busca: String = ""
var solo_kit: bool = true                ## «Solo los que se resuelven con el kit» (de serie, sí)
var runas: Array = []
var sala: int = -1                       ## la sala elegida en el mapa (-1 = ninguna)
var sala_tam: Vector2i = Vector2i.ZERO
var sala_admite: bool = true             ## si la sala puede llevar puzle (las de papel propio, no)
var _detalle: Dictionary = {}            ## id → su `alternativas_detalle` en esta sala
var _pos_sala: Dictionary = {}           ## id → su puesto en el orden de la sala
var recientes: Array = []                ## ids, el último primero
var _memoria: Dictionary = {}            ## clases (texto) → el filtro de facetas que tenían
var _visibles: Array = []
var _recuento: Dictionary = {}           ## faceta → {valor: n}; "clase" → {clase: n}
var _minis: Dictionary = {}              ## id → miniatura (se dibujan al verse la fila)
var pintor_icono: Callable = Callable()  ## (ci, cen: Vector2, lado: float, clave: String, alternativa: String) -> void: el icono de la herramienta
var _objetivo: Dictionary = {}           ## la fila del menú «⋯» (la del clic derecho o la última elegida)

var lista: Lista = null
var lista_recientes: Lista = null
var _plegable_recientes: FoldableContainer = null
var _le_busca: LineEdit = null
var _chips_clase: Dictionary = {}
var _cb_kit: CheckBox = null
var _plegables: Dictionary = {}          ## faceta → FoldableContainer
var _chips: Dictionary = {}              ## faceta → {valor → Button}
var _flujos: Dictionary = {}             ## faceta → HFlowContainer
var _lbl_cuenta: Label = null
var _menu: MenuButton = null
var _aviso: HBoxContainer = null
var _lbl_aviso: Label = null
var _btn_aviso: Button = null
var _lbl_pie: Label = null
var _arriba: ScrollContainer = null
var _arriba_dentro: VBoxContainer = null
var _poniendo: bool = false              ## se están poniendo los controles desde el estado: sus señales no cuentan


func _init() -> void:
	add_theme_constant_override("separation", 4)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Cabecera: recuento y «⋯».
	var cab: HBoxContainer = HBoxContainer.new()
	var t: Label = _rotulo("BIBLIOTECA", C_TITULO, 15)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	cab.add_child(t)
	_lbl_cuenta = _rotulo("", C_GRIS, 12)
	_lbl_cuenta.autowrap_mode = TextServer.AUTOWRAP_OFF
	_lbl_cuenta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_cuenta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cab.add_child(_lbl_cuenta)
	_menu = MenuButton.new()
	_menu.text = "⋯"
	_menu.flat = false
	_menu.tooltip_text = "Acciones del catálogo: recargarlo desde el disco, crear una plantilla nueva, comprobarlas todas o abrir una en el editor de plantillas."
	var pm: PopupMenu = _menu.get_popup()
	pm.add_item("Recargar catálogo", 0)
	pm.add_item("Nueva plantilla…", 1)
	pm.add_item("Comprobar plantillas", 2)
	pm.add_separator()
	pm.add_item("Abrir en el editor de plantillas", 3)
	pm.id_pressed.connect(_al_menu)
	_menu.about_to_popup.connect(_preparar_menu)
	cab.add_child(_menu)
	add_child(cab)
	# El aviso de lo que está en la mano (o de la caja para la que se elige).
	_aviso = HBoxContainer.new()
	_lbl_aviso = _rotulo("", Color(0.4, 0.9, 1.0), 13)
	_lbl_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso.add_child(_lbl_aviso)
	_btn_aviso = Button.new()
	_btn_aviso.text = "Soltar (Esc)"
	_btn_aviso.pressed.connect(func() -> void: cancelada.emit())
	_aviso.add_child(_btn_aviso)
	_aviso.visible = false
	add_child(_aviso)
	# Lo de arriba (recientes, buscador, clases y facetas) se desplaza si no cabe; la lista se queda con el resto.
	_arriba = ScrollContainer.new()
	_arriba.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_arriba)
	_arriba_dentro = VBoxContainer.new()
	_arriba_dentro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arriba_dentro.add_theme_constant_override("separation", 4)
	_arriba.add_child(_arriba_dentro)
	_plegable_recientes = FoldableContainer.new()
	_plegable_recientes.title = "Recientes"
	lista_recientes = Lista.new()
	lista_recientes.custom_minimum_size = Vector2(0, ALTO_FILA)
	lista_recientes.pintar_fila = _pintar_fila
	lista_recientes.texto_ficha = texto_ficha
	lista_recientes.imagen_ficha = imagen_lamina
	lista_recientes.clic.connect(func(i: int) -> void: elegir(lista_recientes.filas[i]))
	lista_recientes.clic_derecho.connect(func(i: int, p: Vector2) -> void: _abrir_menu_en(lista_recientes.filas[i], p))
	_plegable_recientes.add_child(lista_recientes)
	_plegable_recientes.folding_changed.connect(func(_f: bool) -> void: _ajustar_alto.call_deferred())
	_plegable_recientes.visible = false
	_arriba_dentro.add_child(_plegable_recientes)
	_le_busca = LineEdit.new()
	_le_busca.placeholder_text = "Buscar (braseros, vagoneta, fuego, goblin…)"
	_le_busca.clear_button_enabled = true
	_le_busca.tooltip_text = "Busca en el título, el id, lo que pide y lo que necesita. Varias palabras: tienen que salir todas."
	_le_busca.text_changed.connect(func(s: String) -> void:
		if not _poniendo:
			busca = s
			filtrar())
	_arriba_dentro.add_child(_le_busca)
	var fc: HFlowContainer = HFlowContainer.new()
	fc.add_theme_constant_override("h_separation", 4)
	fc.add_theme_constant_override("v_separation", 4)
	for par in CLASES:
		var cl: String = String(par[0])
		var b: Button = _chip("")
		b.tooltip_text = "Clase: %s. Marca una o varias (ninguna = todas)." % String(par[1]).to_lower()
		b.toggled.connect(func(si: bool) -> void:
			if _poniendo:
				return
			var nuevas: Array = clases.duplicate()
			if si and not nuevas.has(cl):
				nuevas.append(cl)
			elif not si:
				nuevas.erase(cl)
			poner_clases(nuevas))
		fc.add_child(b)
		_chips_clase[cl] = b
	_arriba_dentro.add_child(fc)
	_cb_kit = CheckBox.new()
	_cb_kit.text = "Solo los que se resuelven con el kit"
	_cb_kit.button_pressed = solo_kit
	_cb_kit.tooltip_text = "Marcado (de serie): solo los puzles que se pueden resolver con las runas de la jugadora (el kit de la pestaña Mapa).\nDesmarcado: también los que piden runas que aún no tiene (el generador los pone, pero avisa)."
	_cb_kit.toggled.connect(func(si: bool) -> void:
		if not _poniendo:
			solo_kit = si
			filtrar())
	_arriba_dentro.add_child(_cb_kit)
	for f in ORDEN_FACETAS:
		var pl: FoldableContainer = FoldableContainer.new()
		pl.folded = true
		pl.title = String(NOMBRE_FACETA[f])
		var flujo: HFlowContainer = HFlowContainer.new()
		flujo.add_theme_constant_override("h_separation", 4)
		flujo.add_theme_constant_override("v_separation", 4)
		pl.add_child(flujo)
		pl.folding_changed.connect(func(_f: bool) -> void: _ajustar_alto.call_deferred())
		_arriba_dentro.add_child(pl)
		_plegables[f] = pl
		_flujos[f] = flujo
		_chips[f] = {}
	# La lista.
	lista = Lista.new()
	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lista.custom_minimum_size = Vector2(0, ALTO_FILA * 4)
	lista.pintar_fila = _pintar_fila
	lista.texto_ficha = texto_ficha
	lista.imagen_ficha = imagen_lamina
	lista.clic.connect(func(i: int) -> void: elegir(lista.filas[i]))
	lista.clic_derecho.connect(func(i: int, p: Vector2) -> void: _abrir_menu_en(lista.filas[i], p))
	add_child(lista)
	_lbl_pie = _rotulo("", C_GRIS, 11)
	add_child(_lbl_pie)


func _notification(que: int) -> void:
	if que == NOTIFICATION_RESIZED:
		_ajustar_alto.call_deferred()


## Lo de arriba ocupa lo que necesita, hasta la mitad del alto (y se desplaza); la lista, el resto.
func _ajustar_alto() -> void:
	if _arriba == null:
		return
	var quiere: float = _arriba_dentro.get_combined_minimum_size().y
	_arriba.custom_minimum_size.y = minf(quiere, maxf(120.0, size.y * 0.5))


func _rotulo(texto: String, color: Color, tam: int) -> Label:
	var l: Label = Label.new()
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", tam)
	return l


func _chip(texto: String) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	return b


# =====================================================================================================================
#  Las entradas
# =====================================================================================================================

## Lo que hay en la biblioteca: el catálogo `cat` (id → plantilla), los jefes y el campamento, los enemigos, los cofres y el barril, y una salida por nivel de
## `niveles`. Rehace la lista (las miniaturas se vuelven a dibujar). La prueba de rendimiento le da un catálogo falso de 500.
func poner_catalogo(cat: Dictionary, niveles: Array = []) -> void:
	entradas = entradas_de(cat, niveles)
	_por_id = {}
	for en in entradas:
		_por_id[String(en["id"])] = en
	_por_titulo = entradas.duplicate()
	_por_titulo.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var c: int = String(a["titulo"]).naturalnocasecmp_to(String(b["titulo"]))
		return c < 0 or (c == 0 and String(a["id"]) < String(b["id"])))
	_minis = {}
	recientes = recientes.filter(func(id: Variant) -> bool: return _por_id.has(String(id)))
	_ordenar()
	filtrar()


static func entradas_de(cat: Dictionary, niveles: Array = []) -> Array:
	var res: Array = []
	for cid in cat:
		var e: Dictionary = cat[cid]
		var fc: Dictionary = Catalogo.facetas(e)
		var v: Dictionary = {}
		for f in Catalogo.FACETAS:
			if f != "tamano" and f != "lugar":
				v[f] = Catalogo._valores_de(fc, f)
		var lugar: bool = Catalogo.es_lugar(e)
		var tam: Array = fc.get("tamano", [0, 0])
		res.append({"id": String(cid), "clase": "lugar" if lugar else "puzle", "titulo": String(e.get("titulo", cid)), "e": e, "v": v, "tam": Vector2i(int(tam[0]), int(tam[1])),
			"busca": ("%s %s %s %s" % [String(cid), String(e.get("titulo", "")), String(e.get("pide", "")), Catalogo.necesita_dicho(e)]).to_lower(),
			"icono": "catalogo", "icono_alt": "catalogo", "espejo": Catalogo.se_puede_reflejar(e), "combate": Catalogo.es_combate(e)})
	# Jefes y campamento: salas de enemigos temáticas, se ponen como un puzle.
	res.append({"id": Generador.CAMPAMENTO, "clase": "jefe", "titulo": Generador.CAMPAMENTO_TITULO, "e": {}, "v": {}, "tam": Generador.CAMP_LADO_MIN,
		"busca": ("%s %s goblin empalizada" % [Generador.CAMPAMENTO, Generador.CAMPAMENTO_TITULO]).to_lower(), "icono": "tienda_goblin", "icono_alt": "tienda_goblin",
		"nota": "Empalizada con puerta que arde, fogata, torre, tiendas, guardias (y chamán si es grande), vigía y cofre épico al limpiarlo."})
	for jid in Generador.JEFES:
		res.append({"id": String(jid), "clase": "jefe", "titulo": String(Generador.JEFES[jid]["titulo"]), "e": {}, "v": {}, "tam": Generador.JEFE_LADO_MIN,
			"busca": ("%s %s jefe" % [String(jid), String(Generador.JEFES[jid]["titulo"])]).to_lower(), "icono": "golem" if String(jid).contains("golem") else "elemental",
			"icono_alt": "golem", "nota": "Arena de un enemigo grande con vigía y cofre legendario al vencerlo%s." % (" (se cierra con cerrojo)" if bool(Generador.JEFES[jid]["cerrojo"]) else "")})
	# Enemigos: bioma (los de ENEMIGOS_POR_BIOMA; «goblin» = guerrero o arquero) y familia.
	var biomas: Dictionary = {}
	for b in Generador.ENEMIGOS_POR_BIOMA:
		for fila in Generador.ENEMIGOS_POR_BIOMA[b]:
			for k in (["guerrero", "arquero"] if String(fila[0]) == "goblin" else [String(fila[0])]):
				if not biomas.has(k):
					biomas[k] = []
				if not (biomas[k] as Array).has(String(b)):
					(biomas[k] as Array).append(String(b))
	for id in Generador.ORDEN_ENEMIGOS:
		var d: Dictionary = Generador.ENEMIGOS[id]
		var bi: Array = (biomas.get(String(id), []) as Array).duplicate()
		if bi.is_empty():
			bi.append(Catalogo.SIN_INDICAR)
		res.append({"id": String(id), "clase": "enemigo", "titulo": String(d["titulo"]), "e": {}, "tam": Vector2i.ZERO,
			"v": {"familia": [String(FAMILIA_ENEMIGO.get(String(id), "otra"))], "bioma": bi},
			"busca": ("%s %s enemigo %s" % [String(id), String(d["titulo"]), String(FAMILIA_ENEMIGO.get(String(id), ""))]).to_lower(), "icono": String(id), "icono_alt": String(d["icono"]),
			"nota": ("Va metida en el muro más cercano y mira a la sala." if bool(d.get("pared", false)) else "")})
	# Cofres (por calidad: la recompensa se elige después, en la pestaña Cofres) y el barril de pólvora.
	for cal in Generador.ORDEN_COFRES:
		var co: Dictionary = Generador.COFRES[cal]
		var nota: String = "La recompensa se sortea (oro, pociones, algún objeto); para el mismo mapa sale siempre la misma."
		if co["premios"] is Dictionary:
			nota = "Recompensa de serie: %s. Se cambia en la pestaña Cofres, en la fila del cofre." % String((co["premios"] as Dictionary).values()[0])
		res.append({"id": "cofre_" + String(cal), "clase": "objeto", "titulo": "Cofre " + String(co["titulo"]).to_lower(), "e": {}, "v": {}, "tam": Vector2i.ZERO, "calidad": String(cal),
			"busca": ("cofre %s %s" % [String(cal), String(co["titulo"])]).to_lower(), "icono": "cofre_" + String(cal), "icono_alt": "cofre_comun", "nota": nota})
	res.append({"id": "barril", "clase": "objeto", "titulo": "Barril de pólvora", "e": {}, "v": {}, "tam": Vector2i.ZERO, "busca": "barril polvora pólvora explota muro",
		"icono": "barril", "icono_alt": "barril", "nota": "El fuego lo prende y a los 1,2 s explota: rompe muros agrietados y columnas de al lado (pegado a ellos, no en diagonal) y hiere a quien esté pegado."})
	# Salidas: una por nivel del juego.
	for n in niveles:
		res.append({"id": "salida:" + String(n), "clase": "salida", "titulo": "Salida a " + String(n), "nivel": String(n), "e": {}, "v": {}, "tam": Vector2i.ZERO,
			"busca": ("salida %s" % String(n)).to_lower(), "icono": "salida", "icono_alt": "salida",
			"nota": "Entra allí por su primera llegada. Cómo se activa, el ancho, el acceso y la marca: pestaña Salidas."})
	return res


func entrada(id: String) -> Dictionary:
	return _por_id.get(id, {})


# =====================================================================================================================
#  El contexto: kit y sala elegida
# =====================================================================================================================

## Las runas de la jugadora y la sala elegida (-1 = ninguna): su tamaño, si admite puzle y sus `alternativas_detalle` (en su orden).
func poner_contexto(runas_kit: Array, id_sala: int = -1, tam: Vector2i = Vector2i.ZERO, admite: bool = true, detalle: Array = []) -> void:
	runas = runas_kit.duplicate()
	var antes: int = sala
	sala = id_sala
	sala_tam = tam
	sala_admite = admite
	_detalle = {}
	_pos_sala = {}
	if sala >= 0:
		var orden: Array = orden_de_sala(detalle)
		for i in range(orden.size()):
			var d: Dictionary = orden[i]
			_detalle[String(d["id"])] = d
			_pos_sala[String(d["id"])] = i
	if antes != sala:
		_limpiar_tamano()
	_ordenar()
	filtrar()


## EL ORDEN DE UNA SALA (la misma función para la lista y para las tres alternativas): el de `alternativas_detalle`, primero las que no usa otra sala.
static func orden_de_sala(detalle: Array) -> Array:
	var libres: Array = []
	var usadas: Array = []
	for d in detalle:
		if int(d.get("usada_en", -1)) < 0:
			libres.append(d)
		else:
			usadas.append(d)
	return libres + usadas


## Con sala, el valor «cabe» de la faceta tamaño; sin ella, pequeño / mediano / grande. Lo marcado que ya no tiene sentido se quita.
func _limpiar_tamano() -> void:
	var dominio: Array = [CABE, NO_CABE] if sala >= 0 else TAMANOS
	if filtro.has("tamano"):
		filtro["tamano"] = (filtro["tamano"] as Array).filter(func(x: Variant) -> bool: return dominio.has(String(x)))
		if (filtro["tamano"] as Array).is_empty():
			filtro.erase("tamano")


func _ordenar() -> void:
	if sala < 0:
		_orden = _por_titulo
		return
	var dentro: Array = []
	var resto: Array = []
	for en in _por_titulo:
		if _pos_sala.has(String(en["id"])) and String(en["clase"]) == "puzle":
			dentro.append(en)
		else:
			resto.append(en)
	dentro.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(_pos_sala[String(a["id"])]) < int(_pos_sala[String(b["id"])]))
	# Del resto, primero lo que cabe (lugares y jefes por tamaño; enemigos, cofres y salidas siempre), por título.
	var cabe: Array = resto.filter(func(en: Dictionary) -> bool: return cabe_en_sala(en))
	var no: Array = resto.filter(func(en: Dictionary) -> bool: return not cabe_en_sala(en))
	_orden = dentro + cabe + no


## ¿Cabe la entrada en la sala elegida? Puzle: está en sus `alternativas_detalle`. Lugar y jefe: su plano o su sala mínima entran. Lo demás, siempre.
func cabe_en_sala(en: Dictionary) -> bool:
	if sala < 0:
		return true
	match String(en["clase"]):
		"puzle":
			return _detalle.has(String(en["id"]))
		"lugar", "jefe":
			var t: Vector2i = en["tam"]
			return sala_admite and t.x <= sala_tam.x and t.y <= sala_tam.y
	return true


## Las de la sala que usa otra sala (-1 = ninguna).
func usada_en(en: Dictionary) -> int:
	return int((_detalle.get(String(en["id"]), {}) as Dictionary).get("usada_en", -1))


# =====================================================================================================================
#  Filtrar y contar
# =====================================================================================================================

## Los valores de la faceta `f` de una entrada; null si esa entrada no tiene esa faceta (un enemigo no tiene «tipo»).
func valores(en: Dictionary, f: String) -> Variant:
	if f == "tamano":
		if not ["puzle", "lugar", "jefe"].has(String(en["clase"])):
			return null
		if sala >= 0:
			return [CABE if cabe_en_sala(en) else NO_CABE]
		var t: Vector2i = en["tam"]
		var lado: int = maxi(t.x, t.y)
		return ["pequeño" if lado <= LADO_PEQUENO else ("mediano" if lado <= LADO_MEDIANO else "grande")]
	var v: Dictionary = en["v"]
	return v[f] if v.has(f) else null


func _pasa_base(en: Dictionary, palabras: PackedStringArray, cls: Array, kit: bool) -> bool:
	if not cls.is_empty() and not cls.has(String(en["clase"])):
		return false
	var e: Dictionary = en["e"]
	if kit and not e.is_empty() and not Catalogo.se_puede(e, runas):
		return false
	for p in palabras:
		if not String(en["busca"]).contains(p):
			return false
	return true


## Qué facetas del filtro NO pasa la entrada (para contar: con 0 entra en la lista y cuenta en todas; con 1, solo cuenta en esa).
func _falla(en: Dictionary, fil: Dictionary) -> Array:
	var mal: Array = []
	for f in fil:
		var acc: Array = fil[f]
		if acc.is_empty():
			continue
		var vs: Variant = valores(en, String(f))
		var alguno: bool = false
		if vs != null:
			for x in vs:
				if acc.has(String(x)):
					alguno = true
					break
		if not alguno:
			mal.append(String(f))
	return mal


## Filtra con lo marcado, cuenta y repinta. Es lo que se mide con 500 plantillas (prueba_generador_ui.gd).
func filtrar() -> void:
	var res: Dictionary = _calcular(clases, filtro, busca, solo_kit, true)
	_visibles = res["lista"]
	_recuento = res["recuento"]
	lista.poner(_visibles)
	_pintar_controles()


## El corazón: la lista (en el orden de ahora) y, si `contar`, el recuento de cada valor de cada faceta y de cada clase.
func _calcular(cls: Array, fil: Dictionary, texto: String, kit: bool, contar: bool) -> Dictionary:
	var palabras: PackedStringArray = texto.strip_edges().to_lower().split(" ", false)
	var res_lista: Array = []
	var rec: Dictionary = {"clase": {}}
	var visibles_f: Array = facetas_visibles(cls) if contar else []
	for f in visibles_f:
		rec[f] = {}
	for en in _orden:
		var base_sin_clase: bool = _pasa_base(en, palabras, [], kit)
		if not base_sin_clase:
			continue
		var mal: Array = _falla(en, fil)
		var en_clase: bool = cls.is_empty() or cls.has(String(en["clase"]))
		if contar and mal.is_empty():
			rec["clase"][String(en["clase"])] = int(rec["clase"].get(String(en["clase"]), 0)) + 1
		if not en_clase:
			continue
		if mal.is_empty():
			res_lista.append(en)
		if contar:
			for f in visibles_f:
				if mal.is_empty() or (mal.size() == 1 and String(mal[0]) == f):
					var vs: Variant = valores(en, f)
					if vs != null:
						for x in vs:
							rec[f][String(x)] = int(rec[f].get(String(x), 0)) + 1
	return {"lista": res_lista, "recuento": rec}


## Las facetas que se ven con estas clases (ninguna marcada = todas).
func facetas_visibles(cls: Variant = null) -> Array:
	var de: Array = (cls as Array) if cls is Array else clases
	var res: Array = []
	for f in ORDEN_FACETAS:
		for cl in (de if not de.is_empty() else FACETAS_CLASE.keys()):
			if (FACETAS_CLASE.get(cl, []) as Array).has(f) and not res.has(f):
				res.append(f)
	return res


## Lo que se ve en la lista ahora (en su orden).
func visibles() -> Array:
	return _visibles


## {faceta: {valor: n}} y {"clase": {clase: n}} de ahora.
func recuentos() -> Dictionary:
	return _recuento


## Los `n` primeros de la sala elegida: la vista «puzle + cabe en esta sala» sin búsqueda ni otras facetas, sin las que usa otra sala. Son las «tres
## alternativas» del panel de la sala (misma lista, mismo orden).
func primeros_de_sala(n: int) -> Array:
	if sala < 0:
		return []
	var res: Array = []
	for en in (_calcular(["puzle"], {"tamano": [CABE]}, "", solo_kit, false)["lista"] as Array):
		if usada_en(en) < 0 and res.size() < n:
			res.append(en)
	return res


# =====================================================================================================================
#  Lo que toca una persona (y la prueba)
# =====================================================================================================================

func poner_clases(nuevas: Array) -> void:
	var antes: String = ",".join(PackedStringArray(clases.map(func(x: Variant) -> String: return String(x))))
	_memoria[antes] = filtro.duplicate(true)
	var orden: Array = []
	for par in CLASES:
		if nuevas.has(String(par[0])):
			orden.append(String(par[0]))
	clases = orden
	var ahora: String = ",".join(PackedStringArray(clases.map(func(x: Variant) -> String: return String(x))))
	filtro = (_memoria.get(ahora, {}) as Dictionary).duplicate(true)
	_limpiar_tamano()
	filtrar()


## Marca (`si`) o desmarca un valor de una faceta.
func marcar(f: String, valor: String, si: bool) -> void:
	var acc: Array = (filtro.get(f, []) as Array).duplicate()
	if si and not acc.has(valor):
		acc.append(valor)
	elif not si:
		acc.erase(valor)
	if acc.is_empty():
		filtro.erase(f)
	else:
		filtro[f] = acc
	filtrar()


func poner_filtro(f: String, valores_f: Array) -> void:
	if valores_f.is_empty():
		filtro.erase(f)
	else:
		filtro[f] = valores_f.duplicate()
	filtrar()


func poner_busca(t: String) -> void:
	busca = t
	filtrar()


func poner_solo_kit(si: bool) -> void:
	solo_kit = si
	filtrar()


## Abre (o pliega) una faceta.
func abrir_faceta(f: String, si: bool = true) -> void:
	if _plegables.has(f):
		(_plegables[f] as FoldableContainer).folded = not si
		_ajustar_alto.call_deferred()


## «Elegir puzle…» del panel de la sala: solo puzles, solo los que caben en la sala (lo demás que estuviera marcado para los puzles, se queda).
func elegir_para_sala() -> void:
	poner_clases(["puzle"])
	if sala >= 0:
		filtro["tamano"] = [CABE]
	filtrar()


## Elegir para una caja del editor del recorrido: la clase de la caja y el aviso con «Cancelar».
func elegir_para(texto: String, clase: String) -> void:
	poner_clases([clase])
	mostrar_aviso(texto, "Cancelar")


func mostrar_aviso(texto: String, boton: String = "Soltar (Esc)") -> void:
	_lbl_aviso.text = texto
	_btn_aviso.text = boton
	_aviso.visible = texto != ""


func quitar_aviso() -> void:
	_aviso.visible = false
	lista.marcada = ""
	lista.queue_redraw()


## Resalta la fila que está en la mano.
func marcar_mano(id: String) -> void:
	lista.marcada = id
	lista.queue_redraw()


func elegir(en: Dictionary) -> void:
	_objetivo = en
	elegida.emit(en)


func anotar_reciente(id: String) -> void:
	recientes.erase(id)
	recientes.push_front(id)
	if recientes.size() > MAX_RECIENTES:
		recientes.resize(MAX_RECIENTES)
	_pintar_recientes()


func _pintar_recientes() -> void:
	var filas: Array = []
	for id in recientes:
		if _por_id.has(String(id)):
			filas.append(_por_id[String(id)])
	_plegable_recientes.visible = not filas.is_empty()
	_plegable_recientes.title = "Recientes (%d)" % filas.size()
	lista_recientes.custom_minimum_size.y = ALTO_FILA * maxi(1, filas.size())
	lista_recientes.poner(filas)
	_ajustar_alto.call_deferred()


func _preparar_menu() -> void:
	var pm: PopupMenu = _menu.get_popup()
	var i: int = pm.get_item_index(3)
	var e: Dictionary = _objetivo.get("e", {}) if not _objetivo.is_empty() else {}
	pm.set_item_text(i, ("Abrir «%s» en el editor de plantillas" % String(_objetivo["titulo"])) if not e.is_empty() else "Abrir en el editor de plantillas (elige antes una fila: clic derecho)")
	pm.set_item_disabled(i, e.is_empty())


func _abrir_menu_en(en: Dictionary, pos_global: Vector2) -> void:
	_objetivo = en
	_preparar_menu()
	var pm: PopupMenu = _menu.get_popup()
	pm.popup(Rect2i(Vector2i(pos_global), Vector2i.ZERO))


func _al_menu(i: int) -> void:
	match i:
		0:
			pide_catalogo.emit("recargar", {})
		1:
			pide_catalogo.emit("nueva", {})
		2:
			pide_catalogo.emit("comprobar", {})
		3:
			if not _objetivo.is_empty() and not (_objetivo.get("e", {}) as Dictionary).is_empty():
				pide_catalogo.emit("editar", _objetivo)


# =====================================================================================================================
#  Pintar los controles (chips, recuentos, pie)
# =====================================================================================================================

func _nombre_valor(f: String, v: String) -> String:
	if f == "dificultad" and v.is_valid_int():
		return "dificultad " + v
	if f == "solo_mano":
		return "solo a mano" if v == "si" else "también reparto"
	if f == "validacion":
		return "%s %s" % [String(Catalogo.MARCA_VALIDACION.get(v, "")), v]
	return v.substr(0, 1).to_upper() + v.substr(1)


## Los valores de una faceta en el orden en que se enseñan.
func _orden_valores(f: String, vs: Array) -> Array:
	var r: Array = vs.duplicate()
	if f == "tamano":
		return ([CABE, NO_CABE] if sala >= 0 else (TAMANOS as Array)).duplicate()      # siempre todos, en su orden
	if f == "validacion":
		var dv: Array = ["aceptado", "ajustes", "pendiente", "rechazado"]
		r.sort_custom(func(a: Variant, b: Variant) -> bool: return dv.find(String(a)) < dv.find(String(b)))
		return r
	r.sort_custom(func(a: Variant, b: Variant) -> bool:
		if String(a) == Catalogo.SIN_INDICAR:
			return false
		if String(b) == Catalogo.SIN_INDICAR:
			return true
		return String(a).naturalnocasecmp_to(String(b)) < 0)
	return r


func _pintar_controles() -> void:
	_poniendo = true
	if _le_busca.text != busca:
		_le_busca.text = busca
	_cb_kit.button_pressed = solo_kit
	var hay_catalogo: bool = clases.is_empty() or clases.has("puzle") or clases.has("lugar")
	_cb_kit.visible = hay_catalogo
	# (las runas, en la ayuda: en el texto ensanchaban la pestaña entera)
	_cb_kit.text = "Solo los que se resuelven con el kit (%d runas)" % runas.size()
	_cb_kit.tooltip_text = "Marcado (de serie): solo los puzles que se pueden resolver con las runas del kit de la pestaña Mapa: %s.\nDesmarcado: también los que piden runas que aún no tiene (el generador los pone, pero avisa)." % (", ".join(PackedStringArray(runas)) if not runas.is_empty() else "ninguna")
	var rc: Dictionary = _recuento.get("clase", {})
	for par in CLASES:
		var cl: String = String(par[0])
		var b: Button = _chips_clase[cl]
		b.button_pressed = clases.has(cl)
		b.text = "%s · %d" % [String(par[1]), int(rc.get(cl, 0))]
	var vis: Array = facetas_visibles()
	for f in ORDEN_FACETAS:
		var pl: FoldableContainer = _plegables[f]
		pl.visible = vis.has(f)
		if not vis.has(f):
			continue
		var cuenta: Dictionary = _recuento.get(f, {})
		var marcados: Array = filtro.get(f, [])
		var todos: Array = cuenta.keys()
		for m in marcados:
			if not todos.has(m):
				todos.append(m)
		if SIEMPRE_SIN_INDICAR.has(f) and not todos.has(Catalogo.SIN_INDICAR):
			todos.append(Catalogo.SIN_INDICAR)
		todos = _orden_valores(f, todos)
		var chips: Dictionary = _chips[f]
		var flujo: HFlowContainer = _flujos[f]
		# Los chips que ya no tocan, fuera; los nuevos, dentro; todos, en su orden y con su número.
		for v in chips.keys():
			if not todos.has(v):
				(chips[v] as Button).queue_free()
				flujo.remove_child(chips[v])
				chips.erase(v)
		var k: int = 0
		for v in todos:
			var b2: Button = chips.get(v)
			if b2 == null:
				b2 = _chip("")
				var fv: String = f
				var vv: String = String(v)
				b2.toggled.connect(func(si: bool) -> void:
					if not _poniendo:
						marcar(fv, vv, si))
				flujo.add_child(b2)
				chips[v] = b2
			flujo.move_child(b2, k)
			k += 1
			var n: int = int(cuenta.get(v, 0))
			b2.text = "%s · %d" % [_nombre_valor(f, String(v)), n]
			b2.button_pressed = marcados.has(v)
			b2.disabled = n == 0 and not marcados.has(v)
			b2.tooltip_text = "%s: %s. Quedarían %d con este valor (contando lo demás que está marcado)." % [String(NOMBRE_FACETA[f]), _nombre_valor(f, String(v)), n]
		var t: String = String(NOMBRE_FACETA[f])
		if not marcados.is_empty():
			t += " · " + ", ".join(PackedStringArray(marcados.map(func(x: Variant) -> String: return _nombre_valor(f, String(x)))))
		pl.title = t
	_lbl_cuenta.text = "%d de %d" % [_visibles.size(), entradas.size()]
	if sala >= 0:
		_lbl_pie.text = "Sala %d elegida: clic = ponerlo en ella (un enemigo, un cofre o una salida, en su centro o la casilla válida más cercana). Arrastrar = soltarlo donde quieras." % sala
	else:
		_lbl_pie.text = "Sin sala elegida: clic = tomarlo en la mano (el siguiente clic en el mapa lo pone; Esc lo suelta). Arrastrar = soltarlo en el mapa."
	_poniendo = false
	_ajustar_alto.call_deferred()


# =====================================================================================================================
#  Una fila y su ficha
# =====================================================================================================================

func _mini(en: Dictionary) -> Texture2D:
	var id: String = String(en["id"])
	if not _minis.has(id):
		var e: Dictionary = en["e"]
		_minis[id] = EditorPlantilla.miniatura(e, false, 36) if not e.is_empty() and not (e.get("filas", []) as Array).is_empty() else null
	return _minis[id]


## Las marcas de una fila: validación, dificultad, ↔ si se puede reflejar, ⚔ si es de combate y el tamaño.
func marcas(en: Dictionary) -> String:
	var e: Dictionary = en["e"]
	var p: PackedStringArray = PackedStringArray()
	if not e.is_empty():
		p.append(String(Catalogo.MARCA_VALIDACION.get(String(e.get("validacion", "pendiente")), "○")))
		if int(e.get("dificultad", 0)) > 0:
			p.append("dif. %d" % int(e["dificultad"]))
		if bool(en.get("espejo", false)):
			p.append("↔")
		if bool(en.get("combate", false)):
			p.append("⚔")
	var t: Vector2i = en["tam"]
	if t.x > 0:
		p.append(("%d×%d" % [t.x, t.y]) if String(en["clase"]) != "jefe" else ("sala de %d×%d o más" % [t.x, t.y]))
	match String(en["clase"]):
		"enemigo":
			p.append(", ".join(PackedStringArray((en["v"] as Dictionary).get("familia", []))))
		"salida":
			p.append("a otro nivel")
	return "  ".join(p)


func _pintar_fila(ci: CanvasItem, r: Rect2, en: Dictionary, sobre: bool) -> void:
	var fuente: Font = ci.get_theme_default_font()
	var tam: int = ci.get_theme_default_font_size()
	if sobre:
		ci.draw_rect(r, Color(0.3, 0.6, 0.75, 0.25))
	ci.draw_line(Vector2(r.position.x, r.end.y - 0.5), Vector2(r.end.x, r.end.y - 0.5), Color(1, 1, 1, 0.06))
	var caja: Rect2 = Rect2(r.position + Vector2(4, 4), Vector2(r.size.y - 8, r.size.y - 8))
	var mini: Texture2D = _mini(en) if not (en["e"] as Dictionary).is_empty() else null
	if mini != null:
		var ts: Vector2 = mini.get_size()
		var k: float = minf(caja.size.x / ts.x, caja.size.y / ts.y)
		ci.draw_texture_rect(mini, Rect2(caja.get_center() - ts * k * 0.5, ts * k), false)
	elif pintor_icono.is_valid():
		pintor_icono.call(ci, caja.get_center(), caja.size.x * 0.8, String(en["icono"]), String(en["icono_alt"]))
	var x: float = caja.end.x + 8.0
	var ancho: float = r.end.x - x - 6.0
	var der: String = ""
	var col_der: Color = C_GRIS
	if sala >= 0:
		if usada_en(en) >= 0:
			der = "la usa la sala %d" % usada_en(en)
			col_der = Color(0.95, 0.75, 0.35)
		elif cabe_en_sala(en):
			der = "✔ cabe"
			col_der = Color(0.5, 0.88, 0.55)
		else:
			der = "no cabe"
	var w_der: float = fuente.get_string_size(der, HORIZONTAL_ALIGNMENT_LEFT, -1, tam - 2).x if der != "" else 0.0
	ci.draw_string(fuente, Vector2(x, r.position.y + tam + 4), String(en["titulo"]), HORIZONTAL_ALIGNMENT_LEFT, maxf(10.0, ancho - w_der - 6.0), tam,
		Color(0.95, 0.94, 0.9) if (sala < 0 or cabe_en_sala(en)) else Color(0.62, 0.62, 0.6))
	ci.draw_string(fuente, Vector2(x, r.end.y - 7), marcas(en), HORIZONTAL_ALIGNMENT_LEFT, maxf(10.0, ancho), tam - 3, C_GRIS)
	if der != "":
		ci.draw_string(fuente, Vector2(r.end.x - w_der - 6.0, r.position.y + tam + 4), der, HORIZONTAL_ALIGNMENT_LEFT, -1, tam - 2, col_der)


## La ficha de una fila (la misma ficha flotante del mapa): qué es, descripción, lo que necesita, tamaño, familia, validación y nota de playtest; la última línea
## (en gris) dice qué hace un clic.
func texto_ficha(en: Dictionary) -> String:
	var l: PackedStringArray = PackedStringArray()
	var e: Dictionary = en["e"]
	var cl: String = String(en["clase"])
	var nombre_clase: String = {"puzle": "Puzle", "lugar": "Lugar", "jefe": "Sala de enemigos", "enemigo": "Enemigo", "objeto": "Objeto", "salida": "Salida"}.get(cl, cl)
	l.append("%s: %s" % [nombre_clase, String(en["titulo"])])
	if not e.is_empty():
		if String(e.get("pide", "")) != "":
			l.append(String(e["pide"]))
		var nec: String = Catalogo.necesita_dicho(e)
		var t: Vector2i = en["tam"]
		l.append("Necesita: %s · %d × %d casillas" % [nec if nec != "" else "ninguna runa (empujar)", t.x, t.y])
		l.append("Familia: %s · tipo %s · bioma: %s" % [", ".join(PackedStringArray((en["v"] as Dictionary).get("familia", []))), String(e.get("tipo", "")),
			", ".join(PackedStringArray((en["v"] as Dictionary).get("bioma", [])))])
		var val: String = String(e.get("validacion", "pendiente"))
		l.append("Validación: %s %s · %s%s%s" % [String(Catalogo.MARCA_VALIDACION.get(val, "○")), val, ("dificultad %d" % int(e["dificultad"])) if int(e.get("dificultad", 0)) > 0 else "sin dificultad",
			" · se puede reflejar ↔" if bool(en.get("espejo", false)) else "", " · sala de combate ⚔" if bool(en.get("combate", false)) else ""])
		for n in e.get("notas", []):
			l.append("Playtest: " + String(n))
		if not runas.is_empty() and not Catalogo.se_puede(e, runas):
			l.append("⚠ No se resuelve con las runas del kit: el generador lo pone, pero avisa.")
	else:
		if cl == "enemigo":
			l.append("Familia: %s · bioma: %s" % [", ".join(PackedStringArray((en["v"] as Dictionary).get("familia", []))), ", ".join(PackedStringArray((en["v"] as Dictionary).get("bioma", [])))])
		elif cl == "jefe":
			var tj: Vector2i = en["tam"]
			l.append("Necesita una sala de %d × %d o más." % [tj.x, tj.y])
		if String(en.get("nota", "")) != "":
			l.append(String(en["nota"]))
	if sala >= 0:
		if usada_en(en) >= 0:
			l.append("La usa la sala %d: un puzle no se repite en el nivel (quítalo de allí primero)." % usada_en(en))
		elif not cabe_en_sala(en):
			l.append("No cabe en la sala %d (o no pasa los filtros del mapa: runas, bioma, «solo aceptados», dificultad)." % sala)
	var accion: String = ("clic = ponerlo en la sala %d" % sala) if sala >= 0 else "clic = tomarlo en la mano"
	# (la ficha vive dentro de la lista, que es estrecha: las líneas largas se parten; la última, la gris, se deja entera)
	var partidas: PackedStringArray = PackedStringArray()
	for linea in l:
		partidas.append_array(_partir(linea, ANCHO_FICHA))
	partidas.append("%s · %s" % [String(en["id"]), accion])
	return "\n".join(partidas)


const ANCHO_LAMINA: int = 480         ## 10/12: ancho (px) de la lámina de un puzle en su ficha


## 10/12: la ruta de la LÁMINA del puzle de esta fila (`docs/laminas_puzles/<id>.png`, la que hace `herramientas/lamina_puzle.gd`) SOLO si el archivo existe; "" si no.
func ruta_lamina(en: Dictionary) -> String:
	if (en.get("e", {}) as Dictionary).is_empty():
		return ""
	return Lamina.lamina_si_existe(String(en.get("id", "")))


## La lámina de la fila, reducida a `ANCHO_LAMINA` (se carga al pedirla y se guarda en una caché; una lámina rehecha se recarga sola). null si no hay.
func imagen_lamina(en: Dictionary) -> Texture2D:
	var id: String = String(en.get("id", ""))
	return Lamina.textura(id, ANCHO_LAMINA) if ruta_lamina(en) != "" else null


const ANCHO_FICHA: int = 58           ## letras por línea de la ficha de una fila


static func _partir(t: String, ancho: int) -> PackedStringArray:
	var res: PackedStringArray = PackedStringArray()
	var actual: String = ""
	for p in t.split(" ", false):
		if actual != "" and actual.length() + 1 + p.length() > ancho:
			res.append(actual)
			actual = "   " + p
		else:
			actual = p if actual == "" else actual + " " + p
	if actual != "":
		res.append(actual)
	return res


## Enseña la ficha de la fila `i` de la lista (la captura y la prueba).
func mostrar_ficha_fila(i: int) -> bool:
	return lista.mostrar_ficha(i)
