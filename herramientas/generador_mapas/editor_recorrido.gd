extends VBoxContainer
## EDITOR DEL RECORRIDO (3/12/2026, fase 2 del generador: «el recorrido lo dibuja Pablo»; docs/ANALISIS_GENERADOR_2026-12-02.md, apartado 3.4 y fase 2).
## Panel de la herramienta de mapas (generador_mapas_ui.gd lo pone encima de la vista del mapa con «Editar recorrido»). Pablo dibuja la RECETA del nivel como
## un grafo: cajas (nodos: inicio, lugar, puzle, combate…) unidas por líneas (uniones, con su cierre: llave, barrera, cerrojo o precipicio). Cada cambio:
##   · se comprueba en el momento con `Generador.analizar_receta` (sin generar): los errores salen en rojo junto a la caja o la línea culpable y en la lista de abajo;
##   · se avisa con la señal `cambiada` y la herramienta regenera el mapa (con el plano libre; si está fijado, los cambios de FORMA se rechazan: ver `firma_forma`).
## Lo único que el editor añade a la receta es `pos: [x, y]` en cada nodo (dónde está su caja en este lienzo); el generador no lo lee.
## Deshacer y rehacer propios (Ctrl+Z / Ctrl+Y con el foco en el lienzo), con el mismo tope que la herramienta (`max_pasos`).
## La prueba es herramientas/prueba_generador_ui.gd (sección «fase 2»).

signal cambiada(receta: Dictionary, forma: bool, pares: Dictionary)      ## pares: índice de nodo de antes → índice de ahora (para llevar lo de cada sala)
signal aviso(texto: String)
signal pide_soltar_plano
signal cerrar_pedido
## 3/12 (paso 2): «Elegir…» del puzle, el lugar o el jefe de una caja: la herramienta abre la BIBLIOTECA con esa clase y, al elegir, llama a
## `cambiar_nodo(id, "plantilla", …)`. Sin nadie que la escuche, el botón no hace nada.
signal pide_plantilla(id: String, tipo: String)

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Esqueleto = preload("res://herramientas/generador_mapas/esqueleto.gd")                  # 11/12: el esqueleto del nivel (§6 de la investigación de generación coherente)
const EsqueletoDibujo = preload("res://herramientas/generador_mapas/esqueleto_dibujo.gd")

const C_TINTA: Color = Color(0.12, 0.1, 0.09)
const C_LIENZO: Color = Color(0.15, 0.14, 0.13)
const C_ELEGIDO: Color = Color(0.1, 0.9, 1.0)
const C_MAL: Color = Color(1.0, 0.3, 0.25)
## [tipo, rótulo, ayuda]. El orden es el de los botones de «Añadir».
const TIPOS: Array = [
	["inicio", "Inicio", "Donde empieza la jugadora. Uno y solo uno por receta."],
	["lugar", "Lugar único", "Un sitio hecho a mano (la cárcel sumicia…): un lugar del catálogo (`; tipo lugar`), con su plano. Mide lo que mide su plano y no se repite."],
	["puzle", "Puzle", "Una sala con un puzle del catálogo: uno concreto (desplegable «Puzle») o uno que cumpla un filtro (runas que pide y tipo)."],
	["combate", "Combate", "Sala que se cierra al entrar hasta vencer a los goblins (dos como poco)."],
	["tesoro", "Tesoro", "Sala con el cofre del tesoro."],
	["jefe", "Jefe", "Arena de un enemigo grande (gólem o elemental) con cofre legendario."],
	["campamento", "Campamento", "Campamento goblin: empalizada, fogata, torre, tiendas, guardias y cofre épico."],
	["salida", "Salida", "Sala con la salida a otro nivel (hay que decir a cuál: «Nivel:entrada»)."],
	["libre", "Sala corriente", "Sala sin papel: el generador la llena con enemigos, jarrones y, si «Puzles repartidos solos» (pestaña Mapa) es más de 0, algún puzle."],
	["pasillo", "Pasillo", "Un pasillo de 2 casillas de ancho entre dos salas."],
]
## Los mismos colores de papel de sala que la vista del mapa (ROLES de generador_mapas_ui.gd); lugar, sala corriente («libre») y pasillo no tienen papel allí y llevan uno propio.
## 3/12 (paso 1b): «salida», el azul nuevo de ROLES; «lugar» era del mismo color que la «sala grande» del mapa: ahora rosa.
const COLOR_TIPO: Dictionary = {
	"inicio": Color(0.35, 0.75, 0.4), "tesoro": Color(0.95, 0.75, 0.2), "combate": Color(0.9, 0.35, 0.3), "salida": Color(0.2, 0.42, 0.8),
	"puzle": Color(0.1, 0.6, 0.55), "campamento": Color(0.85, 0.45, 0.1), "jefe": Color(0.8, 0.2, 0.6), "lugar": Color(0.95, 0.55, 0.75),
	"libre": Color(0.62, 0.6, 0.56), "pasillo": Color(0.5, 0.45, 0.4),
}
## [cierre, rótulo, ayuda]
const CIERRES: Array = [
	["", "Sin cierre", "Paso libre entre las dos salas."],
	["llave", "Llave", "Puerta con llave. El cofre de la llave va en la sala que elijas en «La abre» (una sala corriente, de combate o de tesoro, ANTES de la puerta).\nSolo una por receta."],
	["barrera", "Barrera (puerta con activador)", "Puerta que abre el activador de un puzle de tipo «salida» (braseros, placa…). En «La abre», ese puzle (ANTES de la puerta)."],
	["cerrojo", "Cerrojo (se cierra al entrar)", "La sala de detrás (o la que elijas en «La abre») se cierra al entrar hasta vencer a sus enemigos."],
	["precipicio", "Precipicio", "Un vacío que se cruza con el puente de tierra (tierra + suelo + flecha). No lo abre nadie."],
]
const COLOR_CIERRE: Dictionary = {"": Color(0.78, 0.75, 0.68), "llave": Color(0.65, 0.45, 0.9), "barrera": Color(0.95, 0.68, 0.2),
	"cerrojo": Color(0.9, 0.35, 0.3), "precipicio": Color(0.35, 0.33, 0.36)}
const TIPOS_FILTRO: Array = [["", "cualquiera (menos combate)"], ["premio", "premio (da algo)"], ["paso", "paso (hay que cruzarlo)"],
	["salida", "salida (acaba en activador: abre barreras)"], ["combate", "combate"]]
const SELLOS: Array[String] = ["fuego", "agua", "tierra", "viento", "rayo", "hielo"]
const TAM_CAJA: Vector2 = Vector2(188, 74)
const RADIO_ASA: float = 8.0

var receta: Dictionary = {}
var plano_fijado: bool = false:
	set(v):
		plano_fijado = v
		if _banner != null:
			_banner.visible = v
var max_pasos: int = 100
var modo_unir: bool = false
var sel_nodo: String = ""
var sel_union: int = -1
var orden: Array = []                              ## ids en el orden en que los alcanza la jugadora (del último mapa generado)
var errores_generacion: PackedStringArray = PackedStringArray()
var _analisis: Dictionary = {}
var _culpa: Dictionary = {"nodos": {}, "uniones": {}, "lista": []}
var _deshacer: Array = []
var _rehacer: Array = []
var _pos_auto: Dictionary = {}                     ## id → posición calculada para los nodos que aún no llevan `pos`
var _pos_arrastre: Dictionary = {}                 ## id → posición mientras se arrastra (no entra en la receta hasta soltar)
var _clave_texto: String = ""
var _t_texto: float = 0.0
var _cache_lugar: Dictionary = {}
var _lienzo: Lienzo = null
var _props: VBoxContainer = null
var _lista_err: ItemList = null
var _banner: HBoxContainer = null
var _btn_unir: Button = null
var _dlg_esq: AcceptDialog = null                ## 11/12: «Abrir esqueleto…»: el diagrama y los avisos de un esqueleto, y «Convertir en receta»
var _sel_esq: OptionButton = null
var _dib_esq: Control = null
var _avisos_esq: ItemList = null
var _esq_actual: Dictionary = {}
var _btn_deshacer: Button = null
var _btn_rehacer: Button = null
var _estado: Label = null
var _menu: PopupMenu = null
var _menu_que: String = ""
var _menu_id: String = ""
var _menu_k: int = -1
var _menu_pos: Vector2 = Vector2.ZERO
var _unir_desde: String = ""                       ## «Unir con…» del menú: el próximo clic en una caja la une con esta
var _sin_rehacer_props: bool = false               ## el cambio viene de un campo de propiedades: no se rehace el panel (perdería el foco)


# =====================================================================================================================
#  El lienzo
# =====================================================================================================================

class Lienzo extends Control:
	var ed: Variant = null                 ## el editor (sin tipo: el lienzo llama a sus funciones y lee su selección)
	var origen: Vector2 = Vector2(60, 60)
	var zoom: float = 1.0
	var _arrastra: String = ""
	var _arr_desde: Vector2 = Vector2.ZERO
	var _pos0: Vector2 = Vector2.ZERO
	var _movido: bool = false
	var _uniendo: String = ""
	var _raton: Vector2 = Vector2.ZERO
	var _paneando: bool = false
	var _der_desde: Vector2 = Vector2.ZERO
	var _der_lejos: bool = false
	var _der: bool = false
	var ficha: FichaFlotante = null        ## 3/12 (paso 1b): la ficha de la caja o la unión bajo el ratón

	func _init(editor: Variant) -> void:
		ed = editor
		clip_contents = true
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		ficha = FichaFlotante.new()
		ficha.pedir = func(p: Vector2) -> String: return String(ed.describir_lienzo(p))
		ficha.evitar = func(p: Vector2) -> Rect2: return ed.zona_lienzo(p)
		add_child(ficha)

	func a_pantalla(m: Vector2) -> Vector2:
		return origen + m * zoom

	func a_mundo(p: Vector2) -> Vector2:
		return (p - origen) / zoom

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventKey:
			var k: InputEventKey = ev
			if not k.pressed or k.echo:
				return
			var ctrl: bool = k.ctrl_pressed or k.meta_pressed
			if k.keycode == KEY_DELETE or k.keycode == KEY_BACKSPACE:
				ed.borrar_seleccion()
			elif ctrl and k.keycode == KEY_Z:
				if k.shift_pressed:
					ed.rehacer()
				else:
					ed.deshacer()
			elif ctrl and k.keycode == KEY_Y:
				ed.rehacer()
			elif ctrl and k.keycode == KEY_D:
				if ed.sel_nodo != "":
					ed.duplicar_nodo(ed.sel_nodo)
			elif k.keycode == KEY_ESCAPE:
				ed._unir_desde = ""
				_uniendo = ""
				queue_redraw()
			else:
				return
			accept_event()
			return
		if ev is InputEventMouseButton:
			var b: InputEventMouseButton = ev
			ficha.fuera()                         # 3/12 (paso 1b)
			if b.pressed and (b.button_index == MOUSE_BUTTON_WHEEL_UP or b.button_index == MOUSE_BUTTON_WHEEL_DOWN):
				var antes: Vector2 = a_mundo(b.position)
				zoom = clampf(zoom * (1.12 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12), 0.35, 2.2)
				origen = b.position - antes * zoom
				queue_redraw()
				accept_event()
			elif b.button_index == MOUSE_BUTTON_LEFT:
				if b.pressed:
					grab_focus()
					var t: Dictionary = ed.tocado(b.position)
					if ed._unir_desde != "":
						if String(t["que"]) == "nodo" or String(t["que"]) == "asa":
							ed.unir(ed._unir_desde, String(t["id"]))
						ed._unir_desde = ""
						queue_redraw()
						return
					match String(t["que"]):
						"asa":
							_uniendo = String(t["id"])
							_raton = b.position
						"nodo":
							if ed.modo_unir:
								_uniendo = String(t["id"])
								_raton = b.position
							else:
								ed.seleccionar_nodo(String(t["id"]))
								_arrastra = String(t["id"])
								_arr_desde = a_mundo(b.position)
								_pos0 = ed.pos_de(_arrastra)
								_movido = false
						"union":
							ed.seleccionar_union(int(t["k"]))
						_:
							ed.seleccionar_nada()
							_paneando = true
				else:
					if _uniendo != "":
						var t2: Dictionary = ed.tocado(b.position)
						if (String(t2["que"]) == "nodo" or String(t2["que"]) == "asa") and String(t2["id"]) != _uniendo:
							ed.unir(_uniendo, String(t2["id"]))
						_uniendo = ""
					elif _arrastra != "":
						if _movido:
							ed.mover_nodo(_arrastra, ed._pos_arrastre.get(_arrastra, _pos0))
						ed._pos_arrastre.erase(_arrastra)
						_arrastra = ""
					_paneando = false
					queue_redraw()
			elif b.button_index == MOUSE_BUTTON_RIGHT:
				_der = b.pressed
				if b.pressed:
					_der_desde = b.position
					_der_lejos = false
				elif not _der_lejos:
					ed.abrir_menu(b.position, b.global_position)
			elif b.button_index == MOUSE_BUTTON_MIDDLE:
				_paneando = b.pressed
		elif ev is InputEventMouseMotion:
			var mm: InputEventMouseMotion = ev
			if _paneando or _der:
				origen += mm.relative
				_der_lejos = _der_lejos or mm.position.distance_to(_der_desde) > 5.0
				queue_redraw()
			elif _arrastra != "":
				var p: Vector2 = _pos0 + a_mundo(mm.position) - _arr_desde
				ed._pos_arrastre[_arrastra] = p.round()
				_movido = _movido or mm.position.distance_to(a_pantalla(_arr_desde)) > 3.0
				queue_redraw()
			elif _uniendo != "" or ed._unir_desde != "":
				_raton = mm.position
				queue_redraw()
			# 3/12 (paso 1b): quieto ~250 ms sobre una caja o una unión, su ficha; arrastrando, uniendo o moviendo el lienzo, ninguna.
			if _paneando or _der or _arrastra != "" or _uniendo != "" or ed._unir_desde != "":
				ficha.fuera()
			else:
				var t: Dictionary = ed.tocado(mm.position)
				ficha.raton(mm.position, "%s|%s|%d" % [String(t["que"]), String(t["id"]), int(t["k"])])

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), C_LIENZO)
		# Una rejilla de puntos suave: que se vea que el lienzo se mueve y se acerca.
		var paso: float = 40.0 * zoom
		if paso >= 12.0:
			var x0: float = fposmod(origen.x, paso)
			var y0: float = fposmod(origen.y, paso)
			var y: float = y0
			while y < size.y:
				var x: float = x0
				while x < size.x:
					draw_rect(Rect2(Vector2(x, y), Vector2(1.5, 1.5)), Color(1, 1, 1, 0.07))
					x += paso
				y += paso
		ed.dibujar(self)
		if _uniendo != "" or ed._unir_desde != "":
			var de: String = _uniendo if _uniendo != "" else String(ed._unir_desde)
			var a: Vector2 = a_pantalla(ed.pos_de(de) + Vector2(TAM_CAJA.x * 0.5, 0.0))
			draw_dashed_line(a, _raton, C_ELEGIDO, 2.5, 7.0)
			draw_circle(_raton, 5.0, C_ELEGIDO)

	func _notification(que: int) -> void:
		if que == NOTIFICATION_MOUSE_EXIT and ficha != null:
			ficha.fuera()


# =====================================================================================================================
#  La ficha al pasar el ratón (3/12, paso 1b)
# =====================================================================================================================

## 3/12 (paso 1b de docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md): la FICHA que sale junto al cursor al dejarlo quieto ~250 ms sobre algo. La usan la vista
## del mapa (generador_mapas_ui.gd) y el lienzo de este editor. Va DENTRO del control que la usa, que la recorta: se coloca al lado de lo señalado (`evitar`: el
## rectángulo que no debe tapar, la casilla o la caja) y, si no cabe por la derecha o por abajo, al otro lado; nunca se sale del control. El texto lo da `pedir`
## (posición → texto; "" = nada que contar) y su última línea va en gris y más pequeña (la casilla, el nombre corto…). No recoge el ratón.
class FichaFlotante extends PanelContainer:
	const ESPERA: float = 0.25                     ## segundos quieto antes de salir
	const APARTE: float = 10.0                     ## píxeles entre la ficha y lo señalado
	var pedir: Callable = Callable()               ## (pos: Vector2) -> String
	var evitar: Callable = Callable()              ## (pos: Vector2) -> Rect2: lo que no debe tapar (vacío = solo el cursor)
	var imagen: Callable = Callable()              ## 10/12 (opcional) (pos: Vector2) -> Texture2D: una imagen sobre el texto (la lámina de un puzle); null = sin imagen
	var _pos: Vector2 = Vector2(-1, -1)
	var _t: float = 0.0
	var _clave: String = ""
	var _txt: Label = Label.new()
	var _gris: Label = Label.new()
	var _img: TextureRect = TextureRect.new()

	func _init() -> void:
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 20
		var caja: StyleBoxFlat = StyleBoxFlat.new()
		caja.bg_color = Color(0.07, 0.07, 0.08, 0.95)
		caja.border_color = Color(0.95, 0.75, 0.35, 0.9)
		caja.set_border_width_all(1)
		caja.set_corner_radius_all(4)
		caja.set_content_margin_all(7)
		add_theme_stylebox_override("panel", caja)
		var v: VBoxContainer = VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 2)
		add_child(v)
		_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_img.visible = false
		v.add_child(_img)
		for l in [_txt, _gris]:
			(l as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)
		_txt.add_theme_color_override("font_color", Color(0.96, 0.95, 0.9))        # (la letra, la del tema: más grande en un monitor ancho)
		_gris.add_theme_font_size_override("font_size", 12)
		_gris.add_theme_color_override("font_color", Color(0.6, 0.6, 0.58))

	## El ratón se ha movido a `pos`, sobre `clave` (la casilla, la caja…): si es otra cosa, la ficha se va y vuelve a contar el tiempo.
	func raton(pos: Vector2, clave: Variant) -> void:
		var k: String = str(clave)
		if k != _clave:
			visible = false
		_clave = k
		_pos = pos
		_t = Time.get_ticks_msec() * 0.001

	## El ratón se ha ido (o arrastra, o ha pulsado): sin ficha hasta que vuelva a quedarse quieto.
	func fuera() -> void:
		_pos = Vector2(-1, -1)
		_clave = ""
		visible = false

	## Lo de debajo ha cambiado (se ha regenerado el mapa): la ficha se va y vuelve a salir al rato con lo de ahora.
	func refrescar() -> void:
		if visible:
			visible = false
			_t = Time.get_ticks_msec() * 0.001

	func _process(_d: float) -> void:
		if visible or _pos.x < 0.0 or not pedir.is_valid():
			return
		if Time.get_ticks_msec() * 0.001 - _t >= ESPERA:
			if not mostrar(_pos):
				_pos = Vector2(-1, -1)          # nada que contar ahí: no se vuelve a preguntar hasta que se mueva

	## Enseña la ficha de lo que hay en `pos` (sin esperar). false si no hay nada que contar.
	func mostrar(pos: Vector2) -> bool:
		var texto: String = String(pedir.call(pos)) if pedir.is_valid() else ""
		if texto.strip_edges() == "":
			visible = false
			return false
		var k: int = texto.rfind("\n")
		_txt.text = texto.substr(0, k) if k >= 0 else texto
		_gris.text = texto.substr(k + 1) if k >= 0 else ""
		_gris.visible = _gris.text != ""
		var tex: Texture2D = imagen.call(pos) as Texture2D if imagen.is_valid() else null
		_img.texture = tex
		_img.visible = tex != null
		if tex != null:
			_img.custom_minimum_size = tex.get_size()
		_pos = pos
		visible = true
		size = Vector2.ZERO
		reset_size()
		colocar(pos)
		return true

	## Al lado de lo señalado: a la derecha (o a la izquierda si no cabe), a la altura del cursor (o encima si no cabe abajo); dentro del control.
	func colocar(pos: Vector2) -> void:
		var padre: Control = get_parent() as Control
		var t: Vector2 = get_combined_minimum_size()
		size = t
		var lim: Vector2 = padre.size if padre != null else t
		var no: Rect2 = Rect2(pos, Vector2.ZERO)
		if evitar.is_valid():
			var r: Variant = evitar.call(pos)
			if r is Rect2 and (r as Rect2).has_area():
				no = r
		var p: Vector2 = Vector2(no.end.x + APARTE, pos.y + APARTE)
		if p.x + t.x > lim.x - 4.0:
			p.x = no.position.x - APARTE - t.x
		if p.y + t.y > lim.y - 4.0:
			p.y = pos.y - APARTE - t.y
		p.x = clampf(p.x, 4.0, maxf(4.0, lim.x - t.x - 4.0))
		p.y = clampf(p.y, 4.0, maxf(4.0, lim.y - t.y - 4.0))
		# Si al meterla dentro ha acabado encima de lo señalado (control estrecho), debajo o encima de ello.
		if Rect2(p, t).intersects(no):
			p.y = no.end.y + APARTE if no.end.y + APARTE + t.y <= lim.y - 4.0 else maxf(4.0, no.position.y - APARTE - t.y)
		position = p

	## Dónde está ahora (para la prueba): el rectángulo en coordenadas del control que la lleva.
	func rect() -> Rect2:
		return Rect2(position, size)

	func texto() -> String:
		return _txt.text + ("\n" + _gris.text if _gris.text != "" else "")


# =====================================================================================================================
#  Montaje
# =====================================================================================================================

func _init() -> void:
	add_theme_constant_override("separation", 4)
	var cab: HBoxContainer = HBoxContainer.new()
	add_child(cab)
	var tit: Label = Label.new()
	tit.text = "EDITOR DEL RECORRIDO"
	tit.add_theme_color_override("font_color", Color(0.95, 0.75, 0.35))
	cab.add_child(tit)
	var ayuda: Label = Label.new()
	ayuda.text = "   Arrastra una caja para moverla · desde su asa ● hasta otra caja para unirlas · clic en una línea = su cierre · clic derecho = menú · Supr = borrar"
	ayuda.add_theme_color_override("font_color", Color(0.72, 0.72, 0.7))
	ayuda.add_theme_font_size_override("font_size", 12)
	ayuda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ayuda.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cab.add_child(ayuda)
	# 3/12 (paso 1): el ÚNICO sitio desde el que se cierra el editor (el botón «Editar recorrido» de la pestaña Mapa solo lo abre).
	_boton(cab, "Cerrar editor", func() -> void: cerrar_pedido.emit(), "Oculta el editor (la receta no se pierde: vuelve a abrirlo con «Editar recorrido», pestaña Mapa).")
	# Añadir nodos: un botón por tipo, con su color.
	var anadir: HFlowContainer = HFlowContainer.new()
	add_child(anadir)
	var la: Label = Label.new()
	la.text = "Añadir:"
	anadir.add_child(la)
	for t in TIPOS:
		var tipo: String = String(t[0])
		var b: Button = _boton(anadir, "+ " + String(t[1]), func() -> void: anadir_nodo(tipo), String(t[2]) +
			"\n\nSi hay una caja elegida, la nueva sale a su lado y unida a ella; si no, suelta (únela tú).")
		var caja: StyleBoxFlat = StyleBoxFlat.new()
		caja.bg_color = Color(COLOR_TIPO[tipo], 0.35)
		caja.border_color = COLOR_TIPO[tipo]
		caja.set_border_width_all(2)
		caja.set_corner_radius_all(4)
		caja.set_content_margin_all(4)
		b.add_theme_stylebox_override("normal", caja)
		var caja_h: StyleBoxFlat = caja.duplicate()
		caja_h.bg_color = Color(COLOR_TIPO[tipo], 0.6)
		b.add_theme_stylebox_override("hover", caja_h)
		b.add_theme_stylebox_override("pressed", caja_h)
	# Acciones.
	var acc: HBoxContainer = HBoxContainer.new()
	add_child(acc)
	_btn_unir = _boton(acc, "Modo unir", func() -> void:
		modo_unir = _btn_unir.button_pressed
		_decir_estado(), "Encendido: arrastrar desde CUALQUIER sitio de una caja hasta otra las une (en vez de mover la caja).\nApagado: se une arrastrando desde el asa ● del lado derecho de la caja.")
	_btn_unir.toggle_mode = true
	_boton(acc, "Duplicar", func() -> void:
		if sel_nodo != "":
			duplicar_nodo(sel_nodo), "Copia la caja elegida (sin sus uniones). Ctrl+D con el foco en el lienzo.")
	_boton(acc, "Borrar", borrar_seleccion, "Borra la caja elegida (y sus uniones) o la línea elegida. Tecla Supr con el foco en el lienzo.")
	_btn_deshacer = _boton(acc, "Deshacer", deshacer, "")
	_btn_rehacer = _boton(acc, "Rehacer", rehacer, "")
	_boton(acc, "Encajar", encajar, "Mueve y acerca el lienzo para ver todas las cajas.")
	_boton(acc, "Abrir esqueleto…", abrir_esqueleto, "Abre un ESQUELETO de nivel (herramientas/generador_mapas/esqueletos/): lo obligatorio (lo que trae Mid, los hitos y los segundos de cada tramo) dibujado como bloques, con sus avisos. Desde ahí se convierte en receta.")
	_estado = Label.new()
	_estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_estado.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	acc.add_child(_estado)
	# El aviso del plano fijado.
	_banner = HBoxContainer.new()
	var tb: Label = Label.new()
	tb.text = "FORMA BLOQUEADA: puedes cambiar títulos, cierres, destinos y mover cajas. Para añadir, borrar o unir cajas, o cambiar su tipo, su puzle o su lugar, desbloquea la forma."
	tb.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3))
	tb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_banner.add_child(tb)
	_boton(_banner, "Desbloquear la forma", func() -> void: pide_soltar_plano.emit(), "Desbloquea la forma (el mismo botón «Forma bloqueada» de abajo): así el recorrido vuelve a cambiar el plano del mapa.")
	_banner.visible = false
	add_child(_banner)
	# Lienzo y propiedades.
	var medio: HBoxContainer = HBoxContainer.new()
	medio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(medio)
	_lienzo = Lienzo.new(self)
	_lienzo.tooltip_text = ""
	medio.add_child(_lienzo)
	var sc: ScrollContainer = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(320, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	medio.add_child(sc)
	_props = VBoxContainer.new()
	_props.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_props.add_theme_constant_override("separation", 4)
	sc.add_child(_props)
	# Errores y avisos.
	_lista_err = ItemList.new()
	_lista_err.custom_minimum_size = Vector2(0, 96)
	_lista_err.tooltip_text = "Lo que está mal en la receta (rojo) y los avisos (amarillo). Clic en una línea = elegir la caja o la unión culpable."
	_lista_err.item_selected.connect(_al_elegir_error)
	add_child(_lista_err)
	_menu = PopupMenu.new()
	_menu.id_pressed.connect(_al_menu)
	add_child(_menu)
	_actualizar_botones()


## 11/12 · «Abrir esqueleto…»: un panel con el desplegable de esqueletos guardados, su diagrama de bloques y los avisos de la comprobación previa. «Convertir en receta» carga la receta
## resultante en este editor (con deshacer; no se guarda hasta que se guarde como siempre).
func abrir_esqueleto() -> void:
	if _dlg_esq == null:
		_dlg_esq = AcceptDialog.new()
		_dlg_esq.title = "Esqueleto del nivel"
		_dlg_esq.ok_button_text = "Cerrar"
		_dlg_esq.min_size = Vector2i(1100, 640)
		var caja: VBoxContainer = VBoxContainer.new()
		_dlg_esq.add_child(caja)
		_sel_esq = OptionButton.new()
		_sel_esq.item_selected.connect(func(i: int) -> void: _mostrar_esqueleto(String(_sel_esq.get_item_text(i))))
		caja.add_child(_sel_esq)
		var sc: ScrollContainer = ScrollContainer.new()
		sc.custom_minimum_size = Vector2(1060, 400)
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		caja.add_child(sc)
		_dib_esq = EsqueletoDibujo.new()
		sc.add_child(_dib_esq)
		_avisos_esq = ItemList.new()
		_avisos_esq.custom_minimum_size = Vector2(0, 110)
		caja.add_child(_avisos_esq)
		_dlg_esq.add_button("Convertir en receta", false, "convertir")
		_dlg_esq.custom_action.connect(func(accion: StringName) -> void:
			if accion == &"convertir":
				convertir_esqueleto())
		add_child(_dlg_esq)
	_sel_esq.clear()
	for n in Esqueleto.lista():
		_sel_esq.add_item(n)
	if _sel_esq.item_count == 0:
		_avisar("No hay esqueletos en herramientas/generador_mapas/esqueletos/.")
		return
	_mostrar_esqueleto(String(_sel_esq.get_item_text(0)))
	_dlg_esq.popup_centered(Vector2i(1120, 660))


func _mostrar_esqueleto(nombre: String) -> void:
	_esq_actual = Esqueleto.leer(nombre)
	var comp: Dictionary = Esqueleto.comprobar(_esq_actual)
	_avisos_esq.clear()
	for e in (_esq_actual["errores"] as PackedStringArray):
		_avisos_esq.add_item("✖ " + String(e))
		_avisos_esq.set_item_custom_fg_color(_avisos_esq.item_count - 1, Color(1.0, 0.5, 0.42))
	for t in (comp["textos"] as PackedStringArray):
		_avisos_esq.add_item("● " + String(t))
		_avisos_esq.set_item_custom_fg_color(_avisos_esq.item_count - 1, Color(0.92, 0.78, 0.4))
	if _avisos_esq.item_count == 0:
		_avisos_esq.add_item("✔ El esqueleto está bien: hay plantillas para cada papel y los tramos suman la ruta.")
	if (_esq_actual["errores"] as PackedStringArray).is_empty():
		_dib_esq.call("preparar", _esq_actual, comp)
	else:
		_dib_esq.call("preparar", {}, {})


## Convierte el esqueleto abierto en receta y la carga en el editor. false si no se ha podido.
func convertir_esqueleto() -> bool:
	if _esq_actual.is_empty():
		return false
	var r: Dictionary = Esqueleto.a_receta(_esq_actual)
	if (r["receta"] as Dictionary).is_empty():
		_avisar("El esqueleto tiene errores: arréglalos antes de convertirlo.")
		return false
	if not _aplicar(r["receta"], "cargar la receta del esqueleto"):
		return false
	var texto: String = "Receta del esqueleto «%s» cargada (sin guardar)." % String(_esq_actual["nombre"])
	if (r["avisos"] as PackedStringArray).size() > 0:
		texto += " " + String(r["avisos"][0])
	_avisar(texto)
	if _dlg_esq != null:
		_dlg_esq.hide()
	return true


func _boton(padre: Node, texto: String, al_pulsar: Callable, ayuda: String) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.tooltip_text = ayuda
	b.pressed.connect(al_pulsar)
	padre.add_child(b)
	return b


# =====================================================================================================================
#  La receta: lectura
# =====================================================================================================================

func _nodos() -> Array:
	var n: Variant = receta.get("nodos", [])
	return n if n is Array else []


func _uniones() -> Array:
	var u: Variant = receta.get("uniones", [])
	return u if u is Array else []


func indice(id: String) -> int:
	var ns: Array = _nodos()
	for i in range(ns.size()):
		if ns[i] is Dictionary and String((ns[i] as Dictionary).get("id", "")) == id:
			return i
	return -1


func nodo(id: String) -> Dictionary:
	var i: int = indice(id)
	return _nodos()[i] if i >= 0 else {}


## Dónde está la caja de un nodo (su centro, en coordenadas del lienzo): la que se arrastra, su `pos` o la calculada.
func pos_de(id: String) -> Vector2:
	if _pos_arrastre.has(id):
		return _pos_arrastre[id]
	var n: Dictionary = nodo(id)
	var p: Variant = n.get("pos")
	if p is Array and (p as Array).size() >= 2:
		return Vector2(float(p[0]), float(p[1]))
	return _pos_auto.get(id, Vector2.ZERO)


## Posición para los nodos sin `pos` (recetas escritas a mano, como prueba_carcel): columnas por distancia al inicio, como se lee un recorrido.
func _calcular_pos_auto() -> void:
	_pos_auto = {}
	var ns: Array = _nodos()
	if ns.is_empty():
		return
	var ids: Array = []
	for n in ns:
		ids.append(String((n as Dictionary).get("id", "")) if n is Dictionary else "")
	var ini: int = 0
	for i in range(ns.size()):
		if ns[i] is Dictionary and String((ns[i] as Dictionary).get("tipo", "")) == "inicio":
			ini = i
			break
	var prof: Dictionary = {ini: 0}
	var cola: Array = [ini]
	var q: int = 0
	while q < cola.size():
		var x: int = int(cola[q])
		q += 1
		for u in _uniones():
			if not u is Dictionary:
				continue
			var de: int = ids.find(String(u.get("de", "")))
			var a: int = ids.find(String(u.get("a", "")))
			var y: int = a if de == x else (de if a == x else -1)
			if y >= 0 and not prof.has(y):
				prof[y] = int(prof[x]) + 1
				cola.append(y)
	var max_p: int = 0
	for v in prof.values():
		max_p = maxi(max_p, int(v))
	var filas: Dictionary = {}
	for i in range(ns.size()):
		var c: int = int(prof.get(i, max_p + 1))
		var f: int = int(filas.get(c, 0))
		filas[c] = f + 1
		_pos_auto[ids[i]] = Vector2(c * 250.0, f * 115.0)


## Una copia de la receta con `pos` en todos los nodos (la primera edición fija donde estaban las cajas, así no saltan al cambiar el grafo).
func _copia() -> Dictionary:
	var r: Dictionary = receta.duplicate(true)
	if not r.get("nodos") is Array:
		r["nodos"] = []
	if not r.get("uniones") is Array:
		r["uniones"] = []
	for n in r["nodos"]:
		if n is Dictionary and not ((n as Dictionary).get("pos") is Array):
			var p: Vector2 = pos_de(String((n as Dictionary).get("id", "")))
			n["pos"] = [int(p.x), int(p.y)]
	return r


## Lo que cambia la FORMA del mapa (el plano): los nodos (id, tipo, plantilla y filtro de puzles y lugares, tamaño) y qué está unido con qué.
## No la cambian: títulos, destinos de las salidas, posiciones en el lienzo, cierres y quién los abre, ni la plantilla de un jefe (lo comprueba la prueba
## con el plano fijado: `_rec_info_nodo` del generador mide las salas con eso y nada más).
static func firma_forma(r: Dictionary) -> String:
	var ns: Array = []
	for n in r.get("nodos", []):
		var d: Dictionary = n if n is Dictionary else {}
		var t: String = String(d.get("tipo", "libre"))
		var pl: String = String(d.get("plantilla", "")) if t == "lugar" or t == "puzle" else ""
		ns.append([String(d.get("id", "")), t, pl, d.get("filtro", {}) if t == "puzle" and pl == "" else {}, d.get("tam", [])])
	var us: Array = []
	for u in r.get("uniones", []):
		var du: Dictionary = u if u is Dictionary else {}
		us.append([String(du.get("de", "")), String(du.get("a", ""))])
	return var_to_str([ns, us])


## Índice de nodo de antes → índice de ahora, por id (`renombres`: id viejo → id nuevo).
static func pares_entre(vieja: Dictionary, nueva: Dictionary, renombres: Dictionary = {}) -> Dictionary:
	var donde: Dictionary = {}
	var nn: Array = nueva.get("nodos", [])
	for j in range(nn.size()):
		if nn[j] is Dictionary:
			donde[String((nn[j] as Dictionary).get("id", ""))] = j
	var res: Dictionary = {}
	var nv: Array = vieja.get("nodos", [])
	for i in range(nv.size()):
		if not nv[i] is Dictionary:
			continue
		var id: String = String((nv[i] as Dictionary).get("id", ""))
		id = String(renombres.get(id, id))
		if donde.has(id):
			res[i] = int(donde[id])
	return res


## La receta mínima de «Nueva»: un inicio unido a una sala libre.
static func receta_nueva() -> Dictionary:
	return {"nodos": [{"id": "inicio", "tipo": "inicio", "titulo": "Entrada", "pos": [0, 0]}, {"id": "sala1", "tipo": "libre", "pos": [250, 0]}],
		"uniones": [{"de": "inicio", "a": "sala1"}]}


# =====================================================================================================================
#  La receta: cambios (todos pasan por `_aplicar`)
# =====================================================================================================================

## Pone una receta desde fuera (abrir, elegir una guardada, deshacer de la herramienta). `historial`: lo de antes entra en el deshacer del editor.
## No avisa con `cambiada`.
func poner_receta(r: Dictionary, historial: bool = false) -> void:
	if historial and not receta.is_empty():
		_apilar(receta)
	receta = r.duplicate(true)
	if indice(sel_nodo) < 0:
		sel_nodo = ""
	if sel_union >= _uniones().size():
		sel_union = -1
	_calcular_pos_auto()
	_revalidar()
	_rehacer_props()


## Tras generar: el orden en que la jugadora alcanza cada nodo y los errores que da el generador (no caber, plantilla que no entra…).
func poner_resultado(ids_orden: Array, errores_gen: PackedStringArray) -> void:
	orden = ids_orden.duplicate()
	errores_generacion = errores_gen
	_revalidar()


func _apilar(r: Dictionary) -> void:
	_deshacer.append(r.duplicate(true))
	while _deshacer.size() > max_pasos:
		_deshacer.pop_front()


## Cambia la receta: comprueba el plano fijado, apunta el paso de deshacer (los cambios seguidos en un mismo campo de texto son un solo paso),
## vuelve a validar y avisa a la herramienta. false si no se ha hecho.
func _aplicar(nueva: Dictionary, que: String, clave_texto: String = "", renombres: Dictionary = {}) -> bool:
	var forma: bool = firma_forma(nueva) != firma_forma(receta)
	if forma and plano_fijado:
		_avisar("La forma está bloqueada: desbloquéala («Desbloquear la forma», arriba) para %s." % que)
		return false
	var ahora: float = Time.get_ticks_msec() * 0.001
	var seguido: bool = clave_texto != "" and clave_texto == _clave_texto and ahora - _t_texto < 1.5
	if not seguido:
		_apilar(receta)
		_rehacer.clear()
	_clave_texto = clave_texto
	_t_texto = ahora
	var pares: Dictionary = pares_entre(receta, nueva, renombres)
	receta = nueva
	_calcular_pos_auto()
	_revalidar()
	if not _sin_rehacer_props:
		_rehacer_props()
	_actualizar_botones()
	cambiada.emit(receta.duplicate(true), forma, pares)
	return true


func _avisar(t: String) -> void:
	if _estado != null:
		_estado.text = t
		_estado.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3))
	aviso.emit(t)


func _decir_estado() -> void:
	if _estado == null:
		return
	_estado.remove_theme_color_override("font_color")
	var n_err: int = 0
	for x in _culpa["lista"]:
		n_err += 1 if String(x["tipo"]) == "error" else 0
	_estado.text = "%d cajas · %d uniones · %s%s" % [_nodos().size(), _uniones().size(), "✔ receta válida" if n_err == 0 else "✖ %d errores" % n_err,
		" · MODO UNIR" if modo_unir else ""]


func _id_libre(base: String) -> String:
	var n: int = 1
	while indice("%s%d" % [base, n]) >= 0:
		n += 1
	return "%s%d" % [base, n]


## Añade una caja del tipo dado. Sin `pos`: junto a la caja elegida (y unida a ella) o en un hueco. Devuelve su id ("" si no se ha podido).
func anadir_nodo(tipo: String, pos: Variant = null) -> String:
	var r: Dictionary = _copia()
	var id: String = "inicio" if tipo == "inicio" and indice("inicio") < 0 else _id_libre(tipo)
	var p: Vector2
	var junto: String = sel_nodo if pos == null else ""
	if pos != null:
		p = pos
	elif junto != "":
		p = pos_de(junto) + Vector2(250, 0)
		var intento: int = 0
		while intento < 12 and _hay_caja_en(p):
			p += Vector2(0, 115)
			intento += 1
	else:
		var maxx: float = -250.0
		for n in _nodos():
			maxx = maxf(maxx, pos_de(String((n as Dictionary).get("id", ""))).x)
		p = Vector2(maxx + 250.0, 0.0)
	var nd: Dictionary = {"id": id, "tipo": tipo, "pos": [int(p.x), int(p.y)]}
	if tipo == "lugar":
		var lugares: Array = _plantillas_lugar()
		if not lugares.is_empty():
			nd["plantilla"] = String(lugares[0])       # el único lugar que hay (o el primero): así la caja nace sin error
	(r["nodos"] as Array).append(nd)
	if junto != "":
		(r["uniones"] as Array).append({"de": junto, "a": id})
	if not _aplicar(r, "añadir una caja"):
		return ""
	seleccionar_nodo(id)
	return id


func _hay_caja_en(p: Vector2) -> bool:
	for n in _nodos():
		if pos_de(String((n as Dictionary).get("id", ""))).distance_to(p) < 60.0:
			return true
	return false


## Borra la caja y sus uniones (y quita su nombre de los `abre` que lo citaban).
func borrar_nodo(id: String) -> bool:
	var i: int = indice(id)
	if i < 0:
		return false
	var r: Dictionary = _copia()
	(r["nodos"] as Array).remove_at(i)
	var quedan: Array = []
	for u in r["uniones"]:
		if String(u.get("de", "")) == id or String(u.get("a", "")) == id:
			continue
		if String(u.get("abre", "")) == id:
			u.erase("abre")
		quedan.append(u)
	r["uniones"] = quedan
	if not _aplicar(r, "borrar una caja"):
		return false
	sel_nodo = ""
	sel_union = -1
	_rehacer_props()
	return true


func duplicar_nodo(id: String) -> String:
	var i: int = indice(id)
	if i < 0:
		return ""
	var r: Dictionary = _copia()
	var copia: Dictionary = (r["nodos"][i] as Dictionary).duplicate(true)
	var nuevo: String = _id_libre(String(copia.get("tipo", "libre")))
	copia["id"] = nuevo
	var p: Vector2 = pos_de(id) + Vector2(30, 40)
	copia["pos"] = [int(p.x), int(p.y)]
	(r["nodos"] as Array).append(copia)
	if not _aplicar(r, "duplicar una caja"):
		return ""
	seleccionar_nodo(nuevo)
	return nuevo


## Une dos cajas (sin cierre). false si son la misma, si ya estaban unidas o si el plano está fijado.
func unir(de: String, a: String) -> bool:
	if de == a or indice(de) < 0 or indice(a) < 0:
		return false
	for u in _uniones():
		if (String(u.get("de", "")) == de and String(u.get("a", "")) == a) or (String(u.get("de", "")) == a and String(u.get("a", "")) == de):
			_avisar("«%s» y «%s» ya están unidas." % [_nombre(de), _nombre(a)])
			return false
	var r: Dictionary = _copia()
	(r["uniones"] as Array).append({"de": de, "a": a})
	if not _aplicar(r, "unir dos cajas"):
		return false
	seleccionar_union(_uniones().size() - 1)
	return true


func borrar_union(k: int) -> bool:
	if k < 0 or k >= _uniones().size():
		return false
	var r: Dictionary = _copia()
	(r["uniones"] as Array).remove_at(k)
	if not _aplicar(r, "borrar una unión"):
		return false
	sel_union = -1
	_rehacer_props()
	return true


## El cierre de una unión y quién la abre (`abre`: id de nodo, "" = lo elige el generador, null = no tocarlo).
func poner_cierre(k: int, cierre: String, abre: Variant = null) -> bool:
	if k < 0 or k >= _uniones().size():
		return false
	var r: Dictionary = _copia()
	var u: Dictionary = r["uniones"][k]
	if cierre == "":
		u.erase("cierre")
	else:
		u["cierre"] = cierre
	if cierre == "" or cierre == "precipicio":
		u.erase("abre")
	elif abre != null:
		if String(abre) == "":
			u.erase("abre")
		else:
			u["abre"] = String(abre)
	return _aplicar(r, "cambiar el cierre")


## Cambia un campo de un nodo (`valor` vacío = quitar el campo). El id se renombra también en las uniones. Al cambiar el tipo se quita lo que ya no vale.
func cambiar_nodo(id: String, clave: String, valor: Variant, clave_texto: String = "") -> bool:
	var i: int = indice(id)
	if i < 0:
		return false
	var r: Dictionary = _copia()
	var n: Dictionary = r["nodos"][i]
	var renombres: Dictionary = {}
	if clave == "id":
		var nuevo: String = String(valor).strip_edges().replace(" ", "_")
		if nuevo == "" or (nuevo != id and indice(nuevo) >= 0):
			_avisar("El nombre corto «%s» no vale: tiene que ser único y no estar vacío." % nuevo)
			return false
		n["id"] = nuevo
		for u in r["uniones"]:
			for campo in ["de", "a", "abre"]:
				if String(u.get(campo, "")) == id:
					u[campo] = nuevo
		renombres[id] = nuevo
	else:
		var vacio: bool = valor == null or (valor is String and String(valor).strip_edges() == "") or (valor is Dictionary and (valor as Dictionary).is_empty()) \
			or (valor is Array and (valor as Array).is_empty())
		if vacio:
			n.erase(clave)
		else:
			n[clave] = valor
		if clave == "tipo":
			var t: String = String(valor)
			var pl: String = String(n.get("plantilla", ""))
			var cat: Dictionary = Catalogo.todos()
			var vale_pl: bool = (t == "lugar" and cat.has(pl) and Catalogo.es_lugar(cat[pl])) or (t == "puzle" and cat.has(pl) and not Catalogo.es_lugar(cat[pl])) \
				or (t == "jefe" and Generador.JEFES.has(pl))
			if not vale_pl:
				n.erase("plantilla")
			if t != "puzle":
				n.erase("filtro")
			if t != "salida" and t != "inicio":
				n.erase("a")
				n.erase("llegada")
			if t == "lugar" and not n.has("plantilla"):
				var lugares: Array = _plantillas_lugar()
				if not lugares.is_empty():
					n["plantilla"] = String(lugares[0])
		if clave == "plantilla" and String(valor) != "":
			n.erase("filtro")
	var hecho: bool = _aplicar(r, "cambiar «%s» de una caja" % clave, clave_texto, renombres)
	if hecho and clave == "id":
		sel_nodo = String(renombres[id])
		_lienzo.queue_redraw()
	return hecho


## Mover una caja (solo cambia su `pos`: no cambia la forma del mapa).
func mover_nodo(id: String, p: Vector2) -> bool:
	var i: int = indice(id)
	if i < 0:
		return false
	var r: Dictionary = _copia()
	r["nodos"][i]["pos"] = [int(round(p.x)), int(round(p.y))]
	return _aplicar(r, "mover una caja")


func borrar_seleccion() -> void:
	if sel_nodo != "":
		borrar_nodo(sel_nodo)
	elif sel_union >= 0:
		borrar_union(sel_union)


func deshacer() -> bool:
	return _paso_pila(_deshacer, _rehacer, "Deshecho")


func rehacer() -> bool:
	return _paso_pila(_rehacer, _deshacer, "Rehecho")


func _paso_pila(de: Array, a: Array, que: String) -> bool:
	if de.is_empty():
		_avisar("No hay nada que %s en el recorrido." % ("deshacer" if que == "Deshecho" else "rehacer"))
		return false
	var r: Dictionary = de.back()
	var forma: bool = firma_forma(r) != firma_forma(receta)
	if forma and plano_fijado:
		_avisar("La forma está bloqueada: desbloquéala («Desbloquear la forma», arriba) para deshacer o rehacer un cambio del grafo.")
		return false
	de.pop_back()
	a.append(receta.duplicate(true))
	var pares: Dictionary = pares_entre(receta, r)
	receta = r.duplicate(true)
	_clave_texto = ""
	if indice(sel_nodo) < 0:
		sel_nodo = ""
	if sel_union >= _uniones().size():
		sel_union = -1
	_calcular_pos_auto()
	_revalidar()
	_rehacer_props()
	_actualizar_botones()
	cambiada.emit(receta.duplicate(true), forma, pares)
	_avisar("%s en el recorrido (quedan %d para deshacer, %d para rehacer)." % [que, _deshacer.size(), _rehacer.size()])
	return true


func _actualizar_botones() -> void:
	if _btn_deshacer == null:
		return
	_btn_deshacer.disabled = _deshacer.is_empty()
	_btn_rehacer.disabled = _rehacer.is_empty()
	_btn_deshacer.tooltip_text = "Deshace el último cambio del recorrido (Ctrl+Z con el foco en el lienzo). Pasos: %d." % _deshacer.size()
	_btn_rehacer.tooltip_text = "Rehace lo último que deshiciste en el recorrido (Ctrl+Y con el foco en el lienzo). Pasos: %d." % _rehacer.size()


# =====================================================================================================================
#  Validación en vivo
# =====================================================================================================================

func _revalidar() -> void:
	_analisis = Generador.analizar_receta(receta)
	_culpa = culpables(receta, _analisis, errores_generacion)
	if _lista_err != null:
		_lista_err.clear()
		for x in _culpa["lista"]:
			var mal: bool = String(x["tipo"]) == "error"
			# 3/12 (paso 1): lo que dice el motor, con las palabras del editor («caja», no «nodo»; «sala corriente», no «libre»).
			_lista_err.add_item(("✖ " if mal else "● ") + dicho_sin_nodo(String(x["texto"])))
			_lista_err.set_item_custom_fg_color(_lista_err.item_count - 1, Color(1.0, 0.5, 0.42) if mal else Color(0.92, 0.78, 0.4))
			_lista_err.set_item_tooltip(_lista_err.item_count - 1, dicho_sin_nodo(String(x["texto"])))
		if _lista_err.item_count == 0:
			_lista_err.add_item("✔ La receta está bien: todo se alcanza desde el inicio y cada cierre se puede abrir.")
			_lista_err.set_item_custom_fg_color(0, Color(0.5, 0.85, 0.55))
			_lista_err.set_item_selectable(0, false)
	_decir_estado()
	if _lienzo != null:
		_lienzo.queue_redraw()


## Lo que dice el análisis (y los errores de generar), repartido entre los nodos y las uniones culpables. {nodos: {id: [textos]}, uniones: {k: [textos]},
## lista: [{texto, tipo: error|aviso, nodo: id o "", union: k o -1}]}. Los textos del generador nombran los nodos «así» y las uniones «de»–«a».
static func culpables(r: Dictionary, analisis: Dictionary, extra: PackedStringArray = PackedStringArray()) -> Dictionary:
	var ids: Array = []
	var inicios: Array = []
	for n in r.get("nodos", []):
		var d: Dictionary = n if n is Dictionary else {}
		ids.append(String(d.get("id", "")))
		if String(d.get("tipo", "")) == "inicio":
			inicios.append(String(d.get("id", "")))
	var us: Array = r.get("uniones", [])
	var res: Dictionary = {"nodos": {}, "uniones": {}, "lista": []}
	var msgs: Array = []
	var vistos: Dictionary = {}
	for e in analisis.get("errores", PackedStringArray()):
		msgs.append([String(e), "error"])
		vistos[String(e)] = true
	for e in extra:
		if not vistos.has(String(e)):
			msgs.append([String(e), "error"])
			vistos[String(e)] = true
	for e in analisis.get("avisos", []):
		msgs.append([String(e), "aviso"])
	var re_par: RegEx = RegEx.create_from_string("«([^»]*)»\\s*[–-]\\s*«([^»]*)»")
	var re_uno: RegEx = RegEx.create_from_string("«([^»]*)»")
	var re_num: RegEx = RegEx.create_from_string("^La unión (\\d+) ")
	for m in msgs:
		var t: String = String(m[0])
		var nodo_c: String = ""
		var union_c: int = -1
		var mp: RegExMatch = re_par.search(t)
		if mp != null:
			for k in range(us.size()):
				var du: Dictionary = us[k] if us[k] is Dictionary else {}
				var de: String = String(du.get("de", ""))
				var a: String = String(du.get("a", ""))
				if (de == mp.get_string(1) and a == mp.get_string(2)) or (de == mp.get_string(2) and a == mp.get_string(1)):
					union_c = k
					break
		if union_c < 0:
			var mn: RegExMatch = re_num.search(t)
			if mn != null and mn.get_string(1).to_int() < us.size():
				union_c = mn.get_string(1).to_int()
		if union_c < 0:
			for mm in re_uno.search_all(t):
				if ids.has(mm.get_string(1)):
					nodo_c = mm.get_string(1)
					break
		var todos_inicio: bool = union_c < 0 and nodo_c == "" and t.contains("nodos de inicio")
		if todos_inicio and not inicios.is_empty():
			nodo_c = String(inicios[0])
		if String(m[1]) == "error":
			if union_c >= 0:
				if not (res["uniones"] as Dictionary).has(union_c):
					res["uniones"][union_c] = []
				(res["uniones"][union_c] as Array).append(t)
			elif nodo_c != "":
				for x in (inicios if todos_inicio else [nodo_c]):
					if not (res["nodos"] as Dictionary).has(String(x)):
						res["nodos"][String(x)] = []
					(res["nodos"][String(x)] as Array).append(t)
		(res["lista"] as Array).append({"texto": t, "tipo": String(m[1]), "nodo": nodo_c, "union": union_c})
	# Las uniones que el análisis da por malas aunque el texto no se haya podido atribuir.
	for u in analisis.get("uniones", []):
		if not bool(u.get("ok", true)) and String(u.get("motivo", "")) != "" and not (res["uniones"] as Dictionary).has(int(u["k"])):
			res["uniones"][int(u["k"])] = [String(u["motivo"])]
	return res


## Lo comprobado ahora mismo (para la prueba y la herramienta): {valida, errores, culpables}.
func validacion() -> Dictionary:
	return {"valida": bool(_analisis.get("valida", false)) and errores_generacion.is_empty(), "errores": _analisis.get("errores", PackedStringArray()), "culpables": _culpa}


func _al_elegir_error(i: int) -> void:
	if i < 0 or i >= (_culpa["lista"] as Array).size():
		return
	var x: Dictionary = _culpa["lista"][i]
	if int(x["union"]) >= 0:
		seleccionar_union(int(x["union"]))
		_centrar_en(_medio_union(int(x["union"])))
	elif String(x["nodo"]) != "":
		seleccionar_nodo(String(x["nodo"]))
		_centrar_en(pos_de(String(x["nodo"])))


func _centrar_en(m: Vector2) -> void:
	_lienzo.origen = _lienzo.size * 0.5 - m * _lienzo.zoom
	_lienzo.queue_redraw()


# =====================================================================================================================
#  Selección, menú y encajar
# =====================================================================================================================

func seleccionar_nodo(id: String) -> void:
	sel_nodo = id
	sel_union = -1
	_rehacer_props()
	_lienzo.queue_redraw()


func seleccionar_union(k: int) -> void:
	sel_union = k
	sel_nodo = ""
	_rehacer_props()
	_lienzo.queue_redraw()


func seleccionar_nada() -> void:
	if sel_nodo == "" and sel_union < 0:
		return
	sel_nodo = ""
	sel_union = -1
	_rehacer_props()
	_lienzo.queue_redraw()


func encajar() -> void:
	var ns: Array = _nodos()
	if ns.is_empty() or _lienzo.size.x < 20.0:
		return
	var caja: Rect2 = Rect2()
	var primera: bool = true
	for n in ns:
		var p: Vector2 = pos_de(String((n as Dictionary).get("id", "")))
		var r: Rect2 = Rect2(p - TAM_CAJA * 0.5, TAM_CAJA)
		caja = r if primera else caja.merge(r)
		primera = false
	caja = caja.grow(40.0)
	_lienzo.zoom = clampf(minf(_lienzo.size.x / caja.size.x, _lienzo.size.y / caja.size.y), 0.35, 1.3)
	_lienzo.origen = _lienzo.size * 0.5 - caja.get_center() * _lienzo.zoom
	_lienzo.queue_redraw()


## Qué hay en un punto del lienzo (en píxeles): {que: asa | nodo | union | "", id, k}. Las cajas tapan las líneas.
func tocado(p: Vector2) -> Dictionary:
	var m: Vector2 = _lienzo.a_mundo(p)
	var ns: Array = _nodos()
	for i in range(ns.size() - 1, -1, -1):
		var id: String = String((ns[i] as Dictionary).get("id", ""))
		var c: Vector2 = pos_de(id)
		if _lienzo.a_pantalla(c + Vector2(TAM_CAJA.x * 0.5, 0.0)).distance_to(p) <= RADIO_ASA + 3.0:
			return {"que": "asa", "id": id, "k": -1}
		if Rect2(c - TAM_CAJA * 0.5, TAM_CAJA).has_point(m):
			return {"que": "nodo", "id": id, "k": -1}
	var us: Array = _uniones()
	for k in range(us.size()):
		var ab: Array = _extremos_union(k)
		if ab.is_empty():
			continue
		var a: Vector2 = _lienzo.a_pantalla(ab[0])
		var b: Vector2 = _lienzo.a_pantalla(ab[1])
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, a, b)
		if q.distance_to(p) <= 7.0 or p.distance_to((a + b) * 0.5) <= 14.0:
			return {"que": "union", "id": "", "k": k}
	return {"que": "", "id": "", "k": -1}


func _extremos_union(k: int) -> Array:
	var u: Variant = _uniones()[k]
	if not u is Dictionary:
		return []
	var de: String = String((u as Dictionary).get("de", ""))
	var a: String = String((u as Dictionary).get("a", ""))
	if indice(de) < 0 or indice(a) < 0:
		return []
	return [pos_de(de), pos_de(a)]


func _medio_union(k: int) -> Vector2:
	var ab: Array = _extremos_union(k)
	return ((ab[0] as Vector2) + (ab[1] as Vector2)) * 0.5 if not ab.is_empty() else Vector2.ZERO


## Clic derecho sin arrastrar: el menú de lo que haya debajo (caja, línea o lienzo vacío).
func abrir_menu(p: Vector2, global: Vector2) -> void:
	var t: Dictionary = tocado(p)
	_menu.clear()
	_menu_que = String(t["que"])
	_menu_id = String(t["id"])
	_menu_k = int(t["k"])
	_menu_pos = _lienzo.a_mundo(p)
	match _menu_que:
		"nodo", "asa":
			_menu_que = "nodo"
			seleccionar_nodo(_menu_id)
			_menu.add_item("Unir con… (clic en otra caja)", 1)
			_menu.add_item("Duplicar", 2)
			_menu.add_item("Borrar", 3)
		"union":
			seleccionar_union(_menu_k)
			var actual: String = String((_uniones()[_menu_k] as Dictionary).get("cierre", ""))
			for i in range(CIERRES.size()):
				_menu.add_radio_check_item(String(CIERRES[i][1]), 10 + i)
				_menu.set_item_checked(_menu.item_count - 1, String(CIERRES[i][0]) == actual)
				_menu.set_item_tooltip(_menu.item_count - 1, String(CIERRES[i][2]))
			_menu.add_separator()
			_menu.add_item("Borrar la unión", 4)
		_:
			for i in range(TIPOS.size()):
				_menu.add_item("Añadir aquí: " + String(TIPOS[i][1]), 100 + i)
				_menu.set_item_tooltip(_menu.item_count - 1, String(TIPOS[i][2]))
	_menu.position = Vector2i(global)
	_menu.reset_size()
	_menu.popup()


func _al_menu(i: int) -> void:
	if i >= 100:
		var prev: String = sel_nodo
		sel_nodo = ""                               # (en un sitio concreto: suelta, sin unir a la elegida)
		if anadir_nodo(String(TIPOS[i - 100][0]), _menu_pos.round()) == "":
			sel_nodo = prev
	elif i >= 10:
		poner_cierre(_menu_k, String(CIERRES[i - 10][0]))
	else:
		match i:
			1:
				_unir_desde = _menu_id
				_avisar("Haz clic en la caja con la que unir «%s» (Esc para dejarlo)." % _nombre(_menu_id))
			2:
				duplicar_nodo(_menu_id)
			3:
				borrar_nodo(_menu_id)
			4:
				borrar_union(_menu_k)


# =====================================================================================================================
#  Dibujo
# =====================================================================================================================

func _nombre(id: String) -> String:
	var n: Dictionary = nodo(id)
	var t: String = String(n.get("titulo", ""))
	return t if t != "" else id


func _plantillas_lugar() -> Array:
	var cat: Dictionary = Catalogo.todos()
	var res: Array = []
	for cid in cat:
		if Catalogo.es_lugar(cat[cid]):
			res.append(String(cid))
	res.sort()
	return res


## El tamaño de un lugar (los que toman su plano de un mapa a mano miden 0 × 0 hasta resolverlos; se resuelve una vez por plantilla).
func tam_lugar(cid: String) -> Vector2i:
	if not _cache_lugar.has(cid):
		var cat: Dictionary = Catalogo.todos()
		var e: Dictionary = Catalogo.resolver_lugar(cat[cid]) if cat.has(cid) else {"error": "no está"}
		_cache_lugar[cid] = Vector2i(int(e.get("ancho", 0)), int(e.get("alto", 0))) if String(e.get("error", "")) == "" else Vector2i.ZERO
	return _cache_lugar[cid]


## Lo que dice la caja debajo del título: la plantilla, el filtro o el jefe, y el tamaño.
func _detalle(n: Dictionary) -> String:
	var tipo: String = String(n.get("tipo", "libre"))
	var pl: String = String(n.get("plantilla", ""))
	var cat: Dictionary = Catalogo.todos()
	var t: String = ""
	match tipo:
		"lugar":
			if cat.has(pl):
				var tl: Vector2i = tam_lugar(pl)
				t = "%s · %d × %d" % [String(cat[pl]["titulo"]), tl.x, tl.y]
			else:
				t = "sin lugar elegido"
		"puzle":
			if cat.has(pl):
				t = "%s %s · %d × %d" % [String(Catalogo.MARCA_VALIDACION.get(String(cat[pl].get("validacion", "pendiente")), "○")), String(cat[pl]["titulo"]),
					int(cat[pl]["ancho"]), int(cat[pl]["alto"])]
			else:
				var f: Dictionary = n.get("filtro", {}) if n.get("filtro") is Dictionary else {}
				var nec: Variant = f.get("necesita", "")
				var nec_t: String = "+".join(PackedStringArray(nec)) if nec is Array else String(nec)
				t = "filtro: %s · %s" % [nec_t if nec_t != "" else "cualquier runa", String(f.get("tipo", "")) if String(f.get("tipo", "")) != "" else "cualquier tipo"]
		"jefe":
			t = String(Generador.JEFES[pl]["titulo"]) if Generador.JEFES.has(pl) else "jefe según el estilo"
		"salida":
			t = "→ " + (String(n.get("a", "")) if String(n.get("a", "")) != "" else "¿a dónde?")
	var tam: Variant = n.get("tam")
	if tam is Array and (tam as Array).size() >= 2 and tipo != "lugar":
		t += (" · " if t != "" else "") + "%d × %d" % [int(tam[0]), int(tam[1])]
	return t


## Todo el dibujo del lienzo (lo llama `Lienzo._draw`).
func dibujar(l: Lienzo) -> void:
	var fuente: Font = l.get_theme_default_font()
	var z: float = l.zoom
	var us: Array = _uniones()
	var an_us: Array = _analisis.get("uniones", [])
	# Las uniones: la línea (gruesa si está elegida, roja si está mal) y el icono del cierre en medio.
	for k in range(us.size()):
		var ab: Array = _extremos_union(k)
		if ab.is_empty():
			continue
		var a: Vector2 = l.a_pantalla(ab[0])
		var b: Vector2 = l.a_pantalla(ab[1])
		var cierre: String = String((us[k] as Dictionary).get("cierre", ""))
		var col: Color = COLOR_CIERRE.get(cierre, COLOR_CIERRE[""])
		var mal: bool = (_culpa["uniones"] as Dictionary).has(k)
		if k == sel_union:
			l.draw_line(a, b, C_ELEGIDO, 9.0 * maxf(z, 0.6))
		l.draw_line(a, b, C_TINTA, 6.0 * maxf(z, 0.6))
		l.draw_line(a, b, C_MAL if mal else col, 3.0 * maxf(z, 0.6))
		var medio: Vector2 = (a + b) * 0.5
		if cierre != "":
			dibujar_cierre(l, cierre, medio, 26.0 * maxf(z, 0.6), mal)
		elif mal:
			l.draw_circle(medio, 9.0, C_MAL)
		if mal:
			l.draw_string(fuente, medio + Vector2(16, -12) * maxf(z, 0.6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * maxf(z, 0.6)), C_MAL)
	# Flechas punteadas: de la caja que ABRE cada cierre a su unión (las que elige el generador, más tenues).
	for u in an_us:
		var cierre2: String = String(u.get("cierre", ""))
		if (cierre2 != "llave" and cierre2 != "barrera") or int(u.get("i_abre", -1)) < 0 or int(u["k"]) >= us.size():
			continue
		var ab2: Array = _extremos_union(int(u["k"]))
		if ab2.is_empty():
			continue
		var de_id: String = String(u.get("abre", ""))
		if indice(de_id) < 0:
			continue
		var p0: Vector2 = l.a_pantalla(pos_de(de_id))
		var p1: Vector2 = l.a_pantalla(((ab2[0] as Vector2) + (ab2[1] as Vector2)) * 0.5)
		var auto: bool = bool(u.get("abre_auto", false))
		var cf: Color = Color(COLOR_CIERRE[cierre2], 0.55 if auto else 1.0)
		_flecha_punteada(l, p0, p1, cf, z)
		if auto:
			l.draw_string(fuente, (p0 + p1) * 0.5 + Vector2(6, -4), "lo elige el generador", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11 * maxf(z, 0.8)), cf)
	# Las cajas.
	var num: Dictionary = {}
	for i in range(orden.size()):
		num[String(orden[i])] = i + 1
	for n in _nodos():
		if not n is Dictionary:
			continue
		var id: String = String((n as Dictionary).get("id", ""))
		var tipo: String = String((n as Dictionary).get("tipo", "libre"))
		var col2: Color = COLOR_TIPO.get(tipo, Color.MAGENTA)
		var c: Vector2 = l.a_pantalla(pos_de(id))
		var t: Vector2 = TAM_CAJA * z
		var r: Rect2 = Rect2(c - t * 0.5, t)
		var mal2: bool = (_culpa["nodos"] as Dictionary).has(id)
		if id == sel_nodo:
			l.draw_rect(r.grow(5.0), C_ELEGIDO, false, 4.0)
		l.draw_rect(r.grow(1.5), C_TINTA)
		l.draw_rect(r, Color(0.2, 0.19, 0.18))
		l.draw_rect(r, Color(col2, 0.32))
		l.draw_rect(Rect2(r.position, Vector2(t.x, 18.0 * z)), Color(col2, 0.85))
		l.draw_rect(r, C_MAL if mal2 else col2, false, 3.0 if mal2 else 2.0)
		var fs: int = maxi(8, int(12 * z))
		var tipo_txt: String = ""
		for x in TIPOS:
			if String(x[0]) == tipo:
				tipo_txt = String(x[1]).to_upper()
		l.draw_string(fuente, r.position + Vector2(6, 14 * z), tipo_txt, HORIZONTAL_ALIGNMENT_LEFT, t.x - 12, fs, C_TINTA)
		var titulo: String = String((n as Dictionary).get("titulo", ""))
		l.draw_string(fuente, r.position + Vector2(6, 36 * z), titulo if titulo != "" else id, HORIZONTAL_ALIGNMENT_LEFT, t.x - 12, maxi(9, int(15 * z)), Color.WHITE)
		var det: String = _detalle(n)
		if det != "":
			l.draw_string(fuente, r.position + Vector2(6, 54 * z), det, HORIZONTAL_ALIGNMENT_LEFT, t.x - 12, fs, Color(0.85, 0.85, 0.82))
		if titulo != "":
			l.draw_string(fuente, r.position + Vector2(6, 69 * z), id, HORIZONTAL_ALIGNMENT_LEFT, t.x - 12, maxi(8, int(10 * z)), Color(0.65, 0.65, 0.62))
		# El asa para unir, a la derecha.
		var asa: Vector2 = c + Vector2(t.x * 0.5, 0.0)
		l.draw_circle(asa, RADIO_ASA + 1.5, C_TINTA)
		l.draw_circle(asa, RADIO_ASA, C_ELEGIDO if modo_unir else Color(0.85, 0.82, 0.75))
		# El orden del recorrido: 1º, 2º… (del último mapa generado).
		if num.has(id):
			var chapa: Vector2 = r.position + Vector2(-4, -4)
			l.draw_circle(chapa, 13.0 * maxf(z, 0.7), C_TINTA)
			l.draw_circle(chapa, 11.0 * maxf(z, 0.7), Color(0.95, 0.85, 0.55))
			l.draw_string(fuente, chapa + Vector2(-11, 5) * maxf(z, 0.7), "%dº" % int(num[id]), HORIZONTAL_ALIGNMENT_CENTER, 22.0 * maxf(z, 0.7),
				maxi(9, int(12 * maxf(z, 0.7))), C_TINTA)
		if mal2:
			var esq: Vector2 = Vector2(r.end.x - 4, r.position.y + 4)
			l.draw_circle(esq, 11.0, C_MAL)
			l.draw_string(fuente, esq + Vector2(-11, 6), "!", HORIZONTAL_ALIGNMENT_CENTER, 22, 16, Color.WHITE)


static func _flecha_punteada(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, z: float) -> void:
	var d: Vector2 = (b - a)
	if d.length() < 4.0:
		return
	d = d.normalized()
	var fin: Vector2 = b - d * 14.0
	ci.draw_dashed_line(a, fin, C_TINTA, 4.5, 8.0)
	ci.draw_dashed_line(a, fin, col, 2.5, 8.0)
	var n: Vector2 = d.orthogonal()
	ci.draw_colored_polygon(PackedVector2Array([b - d * 2.0, fin + n * 6.0, fin - n * 6.0]), col)
	ci.draw_circle(a, 4.0 * maxf(z, 0.7), col)


## El icono de un cierre en un círculo claro (lo usan este lienzo y la vista «Ver recorrido» del mapa). `k` = diámetro aproximado en píxeles.
static func dibujar_cierre(ci: CanvasItem, cierre: String, c: Vector2, k: float, mal: bool = false) -> void:
	var col: Color = COLOR_CIERRE.get(cierre, Color.WHITE)
	ci.draw_circle(c, k * 0.62, C_TINTA)
	ci.draw_circle(c, k * 0.54, Color(0.96, 0.93, 0.85))
	var g: float = maxf(2.0, k * 0.09)
	match cierre:
		"llave":                     # un candado
			ci.draw_arc(c + Vector2(0, -k * 0.06), k * 0.17, PI, TAU, 12, col, g)
			ci.draw_line(c + Vector2(-k * 0.17, -k * 0.06), c + Vector2(-k * 0.17, k * 0.02), col, g)
			ci.draw_line(c + Vector2(k * 0.17, -k * 0.06), c + Vector2(k * 0.17, k * 0.02), col, g)
			ci.draw_rect(Rect2(c + Vector2(-k * 0.27, 0.0), Vector2(k * 0.54, k * 0.34)), col)
		"barrera":                   # una puerta con barrotes
			var r: Rect2 = Rect2(c + Vector2(-k * 0.25, -k * 0.32), Vector2(k * 0.5, k * 0.62))
			ci.draw_rect(r, col)
			for i in range(1, 3):
				var x: float = r.position.x + r.size.x * i / 3.0
				ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), C_TINTA, 1.5)
			ci.draw_rect(r, C_TINTA, false, 1.5)
		"cerrojo":                   # una cruz roja: se cierra hasta vencer
			ci.draw_line(c + Vector2(-k, -k) * 0.26, c + Vector2(k, k) * 0.26, col, g * 1.4)
			ci.draw_line(c + Vector2(k, -k) * 0.26, c + Vector2(-k, k) * 0.26, col, g * 1.4)
		"precipicio":                # el abismo: un hueco negro con un borde quebrado
			ci.draw_rect(Rect2(c + Vector2(-k * 0.3, -k * 0.2), Vector2(k * 0.6, k * 0.4)), Color(0.08, 0.07, 0.08))
			ci.draw_polyline(PackedVector2Array([c + Vector2(-k * 0.3, -k * 0.2), c + Vector2(-k * 0.15, -k * 0.3), c + Vector2(0, -k * 0.2),
				c + Vector2(k * 0.15, -k * 0.3), c + Vector2(k * 0.3, -k * 0.2)]), Color(0.55, 0.5, 0.45), 1.5)
	if mal:
		ci.draw_arc(c, k * 0.7, 0.0, TAU, 24, C_MAL, 3.0)


# =====================================================================================================================
#  Panel de propiedades
# =====================================================================================================================

func _vaciar_props() -> void:
	for h in _props.get_children():
		_props.remove_child(h)
		h.queue_free()


func _rotulo(texto: String, color: Color = Color(0.95, 0.75, 0.35), tam: int = 13) -> Label:
	var t: Label = Label.new()
	t.text = texto
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_color_override("font_color", color)
	t.add_theme_font_size_override("font_size", tam)
	return t


func _fila(rotulo: String, c: Control, ayuda: String) -> void:
	var f: HBoxContainer = HBoxContainer.new()
	var r: Label = Label.new()
	r.text = rotulo
	r.custom_minimum_size = Vector2(96, 0)
	r.tooltip_text = ayuda
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	f.add_child(r)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.tooltip_text = ayuda
	if c is OptionButton:
		# 3/12: un desplegable con títulos largos (los puzles del catálogo) ensanchaba el panel de propiedades hasta dejar el lienzo en nada: se recorta.
		(c as OptionButton).fit_to_longest_item = false
		(c as OptionButton).clip_text = true
	f.add_child(c)
	_props.add_child(f)


## 3/12 (paso 2): la plantilla de la caja: lo elegido (recortado), «Elegir…» (pide la biblioteca: `pide_plantilla`) y, si `quitar` no está vacío, un botón con ese
## texto que la deja sin plantilla (por filtro o según el estilo).
func _fila_plantilla(id: String, tipo: String, rotulo: String, actual: String, quitar: String, ayuda: String) -> void:
	var l: Label = Label.new()
	l.text = actual
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	_fila(rotulo, l, ayuda)
	var acc: HBoxContainer = HBoxContainer.new()
	var hueco: Control = Control.new()
	hueco.custom_minimum_size = Vector2(96, 0)
	acc.add_child(hueco)
	_boton(acc, "Elegir…", func() -> void: pide_plantilla.emit(id, tipo), ayuda)
	if quitar != "":
		_boton(acc, quitar, func() -> void: cambiar_nodo(id, "plantilla", ""), "Deja la caja sin %s concreto: %s." % [rotulo.to_lower(),
			"el generador elige uno que cumpla el filtro" if tipo == "puzle" else "el jefe sale según el estilo (cueva gólem, bosque elemental)"])
	_props.add_child(acc)


## Un cambio desde un campo del panel: no se rehace el panel (el campo perdería el foco mientras se escribe).
func _desde_props(f: Callable) -> void:
	_sin_rehacer_props = true
	f.call()
	_sin_rehacer_props = false


func _rehacer_props() -> void:
	if _props == null:
		return
	_vaciar_props()
	if sel_nodo != "" and indice(sel_nodo) >= 0:
		_props_nodo(nodo(sel_nodo))
	elif sel_union >= 0 and sel_union < _uniones().size():
		_props_union(sel_union)
	else:
		_props.add_child(_rotulo("NADA ELEGIDO"))
		_props.add_child(_rotulo("Haz clic en una caja para ver y cambiar lo que es (tipo, título, puzle…) o en una línea para elegir su cierre. Con el ratón quieto encima, su ficha.\n\n" +
			"Para unir dos cajas, arrastra desde el asa ● de una hasta la otra.\n\nLos números 1º, 2º… son el orden en que la jugadora llega a cada sala en el mapa generado.",
			Color(0.8, 0.8, 0.78), 12))


func _props_nodo(n: Dictionary) -> void:
	var id: String = String(n.get("id", ""))
	var tipo: String = String(n.get("tipo", "libre"))
	_props.add_child(_rotulo("CAJA «%s»" % _nombre(id)))
	for t in (_culpa["nodos"] as Dictionary).get(id, []):
		_props.add_child(_rotulo("✖ " + dicho_sin_nodo(String(t)), Color(1.0, 0.5, 0.42), 12))
	# Tipo.
	var ob: OptionButton = OptionButton.new()
	for x in TIPOS:
		ob.add_item(String(x[1]))
		ob.set_item_metadata(ob.item_count - 1, String(x[0]))
		ob.set_item_tooltip(ob.item_count - 1, String(x[2]))
		if String(x[0]) == tipo:
			ob.select(ob.item_count - 1)
	ob.item_selected.connect(func(i: int) -> void: cambiar_nodo(id, "tipo", String(ob.get_item_metadata(i))))
	var ayuda_tipo: String = ""
	for x in TIPOS:
		if String(x[0]) == tipo:
			ayuda_tipo = String(x[2])
	_fila("Tipo", ob, "Qué es esta sala en el recorrido. " + ayuda_tipo)
	# Título y nombre corto.
	var tit: LineEdit = LineEdit.new()
	tit.text = String(n.get("titulo", ""))
	tit.placeholder_text = "(sin título)"
	tit.text_changed.connect(func(s: String) -> void: _desde_props(func() -> void: cambiar_nodo(id, "titulo", s, "titulo:" + id)))
	_fila("Título", tit, "El nombre de la sala (sale en el rótulo de la sala en el mapa). Opcional.")
	var nid: LineEdit = LineEdit.new()
	nid.text = id
	nid.text_submitted.connect(func(s: String) -> void: cambiar_nodo(id, "id", s))
	_fila("Nombre corto", nid, "El nombre con que la receta y los errores citan esta caja (sin espacios). Se cambia al pulsar Intro.")
	var cat: Dictionary = Catalogo.todos()
	var pl: String = String(n.get("plantilla", ""))
	# 3/12 (paso 2): el puzle, el lugar o el jefe de la caja ya no es un desplegable de todo el catálogo: «Elegir…» abre la BIBLIOTECA (pestaña de la izquierda)
	# con la clase de la caja, sus filtros y su ficha; el clic en una fila se la pone a la caja.
	match tipo:
		"lugar":
			var tl: Vector2i = tam_lugar(pl) if cat.has(pl) else Vector2i.ZERO
			_fila_plantilla(id, tipo, "Lugar", ("%s %s · %d × %d" % [String(Catalogo.MARCA_VALIDACION.get(String(cat[pl].get("validacion", "pendiente")), "○")), String(cat[pl]["titulo"]), tl.x, tl.y])
				if cat.has(pl) else "(ninguno: elige uno)", "",
				"Qué lugar único va en esta sala (plantillas `; tipo lugar` del catálogo). Mide lo que mide su plano: su tamaño no se elige.\n«Elegir…» abre la Biblioteca con los lugares.")
		"puzle":
			var e: Dictionary = cat.get(pl, {})
			_fila_plantilla(id, tipo, "Puzle", ("%s %s%s · %s" % [String(Catalogo.MARCA_VALIDACION.get(String(e.get("validacion", "pendiente")), "○")), "⚔ " if Catalogo.es_combate(e) else "",
				String(e["titulo"]), String(e["tipo"])]) if not e.is_empty() else "(por filtro: el generador elige)", "Por filtro" if not e.is_empty() else "",
				"Un puzle concreto del catálogo (✔ aceptado en playtest · ✎ con ajustes · ○ pendiente · ✖ rechazado · ⚔ sala de combate): «Elegir…» abre la Biblioteca\ncon los puzles. «Por filtro»: el generador elige uno que cumpla el filtro de abajo, sin repetir.")
			if pl == "":
				_props_filtro(id, n)
		"jefe":
			_fila_plantilla(id, tipo, "Jefe", String(Generador.JEFES[pl]["titulo"]) if Generador.JEFES.has(pl) else "(según el estilo: cueva gólem, bosque elemental)",
				"Según el estilo" if Generador.JEFES.has(pl) else "", "Qué enemigo grande espera en la arena. «Elegir…» abre la Biblioteca con los jefes.")
		"salida", "inicio":
			var la: LineEdit = LineEdit.new()
			la.text = String(n.get("a", ""))
			la.placeholder_text = "Nivel:entrada (p. ej. MonteSumicio:inicio)"
			la.text_changed.connect(func(s: String) -> void: _desde_props(func() -> void: cambiar_nodo(id, "a", s.strip_edges(), "a:" + id)))
			_fila("Lleva a" if tipo == "salida" else "Vuelta a", la, ("A qué nivel lleva la salida: Nivel:entrada, con el nombre del nivel como en Niveles.ESCENAS. Obligatorio." if tipo == "salida" else
				"Opcional: la salida de vuelta que va en la sala del inicio (Nivel:entrada)."))
			if tipo == "salida":
				var ll: LineEdit = LineEdit.new()
				ll.text = String(n.get("llegada", ""))
				ll.placeholder_text = "(automático)"
				ll.text_changed.connect(func(s: String) -> void: _desde_props(func() -> void: cambiar_nodo(id, "llegada", s.strip_edges(), "llegada:" + id)))
				_fila("Llegada", ll, "Cómo se llama el punto por el que se entra AQUÍ viniendo de aquel nivel. Vacío = automático (entrada_N).")
	# Tamaño (los lugares miden lo que su plano).
	if tipo == "lugar":
		if cat.has(pl):
			var tl2: Vector2i = tam_lugar(pl)
			_props.add_child(_rotulo("Mide %d × %d casillas (su plano)." % [tl2.x, tl2.y], Color(0.8, 0.8, 0.78), 12))
	else:
		var tam: Variant = n.get("tam")
		var con_tam: bool = tam is Array and (tam as Array).size() >= 2
		var cb: CheckBox = CheckBox.new()
		cb.text = "Tamaño a mano" if tipo != "pasillo" else "Largo a mano"
		cb.button_pressed = con_tam
		cb.tooltip_text = ("Sin marcar, el generador elige el tamaño (entre «Lado mínimo» y «Lado máximo» de la pestaña Mapa; un puzle, el de su plantilla más 1 casilla por lado).\nMarcado: este tamaño (en un puzle, como mínimo)." if tipo != "pasillo" else
			"Sin marcar, el pasillo mide entre 3 y 6 casillas de largo. Marcado: este largo.")
		var fila_t: HBoxContainer = HBoxContainer.new()
		fila_t.add_child(cb)
		var sx: SpinBox = SpinBox.new()
		var sy: SpinBox = SpinBox.new()
		for s in [sx, sy]:
			(s as SpinBox).min_value = 2
			(s as SpinBox).max_value = 40
			(s as SpinBox).editable = con_tam
			(s as SpinBox).tooltip_text = cb.tooltip_text
		sx.value = float(tam[0]) if con_tam else 6.0
		sy.value = float(tam[1]) if con_tam else 6.0
		fila_t.add_child(sx)
		if tipo != "pasillo":
			fila_t.add_child(_rotulo("×", Color.WHITE, 14))
			fila_t.add_child(sy)
		var poner_tam: Callable = func() -> void:
			if cb.button_pressed:
				cambiar_nodo(id, "tam", [int(sx.value), int(sy.value if tipo != "pasillo" else sx.value)])
			else:
				cambiar_nodo(id, "tam", null)
		cb.toggled.connect(func(_si: bool) -> void: poner_tam.call())
		sx.value_changed.connect(func(_v: float) -> void:
			if cb.button_pressed:
				poner_tam.call())
		sy.value_changed.connect(func(_v: float) -> void:
			if cb.button_pressed:
				poner_tam.call())
		_props.add_child(fila_t)
	# Acciones.
	var acc: HBoxContainer = HBoxContainer.new()
	_boton(acc, "Duplicar", func() -> void: duplicar_nodo(id), "Copia esta caja (sin sus uniones).")
	_boton(acc, "Borrar caja", func() -> void: borrar_nodo(id), "Borra esta caja y sus uniones.")
	_props.add_child(acc)
	# Sus uniones, para llegar a ellas sin buscarlas.
	var us: Array = _uniones()
	for k in range(us.size()):
		var u: Dictionary = us[k]
		if String(u.get("de", "")) != id and String(u.get("a", "")) != id:
			continue
		var otro: String = String(u.get("a", "")) if String(u.get("de", "")) == id else String(u.get("de", ""))
		var kk: int = k
		_boton(_props, "— %s · %s" % [_nombre(otro), _rotulo_cierre(String(u.get("cierre", "")))], func() -> void: seleccionar_union(kk),
			"Elige esta unión para cambiar su cierre.")


func _rotulo_cierre(c: String) -> String:
	for x in CIERRES:
		if String(x[0]) == c:
			return String(x[1])
	return c


func _props_filtro(id: String, n: Dictionary) -> void:
	var f: Dictionary = (n.get("filtro", {}) as Dictionary).duplicate() if n.get("filtro") is Dictionary else {}
	_props.add_child(_rotulo("FILTRO (qué puzle vale)", Color(0.95, 0.75, 0.35), 12))
	var pide: Array = []
	var nec: Variant = f.get("necesita", "")
	if nec is Array:
		for r in nec:
			pide.append(String(r))
	else:
		for r in String(nec).replace(",", "+").split("+", false):
			pide.append(String(r).strip_edges())
	var runas: Array = []
	for s in SELLOS:
		runas.append(s)
	for kit in Lanzador3D.PROGRESIONES:
		for gl in (Lanzador3D.PROGRESIONES[kit] as Dictionary).get("glifos", []):
			if not runas.has(String(gl)):
				runas.append(String(gl))
	var rejilla: GridContainer = GridContainer.new()
	rejilla.columns = 3
	rejilla.tooltip_text = "Runas que el puzle TIENE que pedir (todas las marcadas). Sin ninguna, vale cualquiera."
	for r in runas:
		var cb: CheckBox = CheckBox.new()
		cb.text = String(r)
		cb.button_pressed = pide.has(String(r))
		cb.tooltip_text = rejilla.tooltip_text
		cb.toggled.connect(func(si: bool) -> void:
			var p2: Array = pide.duplicate()
			if si and not p2.has(String(r)):
				p2.append(String(r))
			elif not si:
				p2.erase(String(r))
			var f2: Dictionary = f.duplicate()
			if p2.is_empty():
				f2.erase("necesita")
			else:
				f2["necesita"] = "+".join(PackedStringArray(p2))
			cambiar_nodo(id, "filtro", f2))
		rejilla.add_child(cb)
	_props.add_child(rejilla)
	var ot: OptionButton = OptionButton.new()
	for x in TIPOS_FILTRO:
		ot.add_item(String(x[1]))
		ot.set_item_metadata(ot.item_count - 1, String(x[0]))
		if String(x[0]) == String(f.get("tipo", "")):
			ot.select(ot.item_count - 1)
	ot.item_selected.connect(func(i: int) -> void:
		var f3: Dictionary = f.duplicate()
		if String(ot.get_item_metadata(i)) == "":
			f3.erase("tipo")
		else:
			f3["tipo"] = String(ot.get_item_metadata(i))
		cambiar_nodo(id, "filtro", f3))
	_fila("Tipo de puzle", ot, "Qué clase de puzle vale. «salida» acaba en un activador: es el que puede abrir una BARRERA.")
	_props.add_child(_rotulo("Cumplen el filtro: %d puzles del catálogo (antes de mirar las runas del kit y «solo aceptados»)." % _cuantas_cumplen(f), Color(0.8, 0.8, 0.78), 12))


func _cuantas_cumplen(f: Dictionary) -> int:
	var cat: Dictionary = Catalogo.todos()
	var tipo_f: String = String(f.get("tipo", ""))
	var pide: Array = []
	var nec: Variant = f.get("necesita", "")
	if nec is Array:
		pide = (nec as Array).duplicate()
	else:
		for r in String(nec).replace(",", "+").split("+", false):
			pide.append(String(r).strip_edges())
	var n: int = 0
	for cid in cat:
		var e: Dictionary = cat[cid]
		if Catalogo.es_lugar(e) or String(e.get("estira", "")) != "":
			continue
		if (tipo_f != "" and String(e["tipo"]) != tipo_f) or (tipo_f == "" and Catalogo.es_combate(e)):
			continue
		var cumple: bool = true
		for r in pide:
			var en_alguna: bool = false
			for alt in e["necesita"]:
				en_alguna = en_alguna or (alt as Array).has(r) or (r == "linea" and ((alt as Array).has("haz") or (alt as Array).has("muro")))       # 10/12: `linea` (antiguo) vale por haz o muro
			cumple = cumple and en_alguna
		n += 1 if cumple else 0
	return n


func _props_union(k: int) -> void:
	var u: Dictionary = _uniones()[k]
	var de: String = String(u.get("de", ""))
	var a: String = String(u.get("a", ""))
	var cierre: String = String(u.get("cierre", ""))
	_props.add_child(_rotulo("UNIÓN «%s» — «%s»" % [_nombre(de), _nombre(a)]))
	for t in (_culpa["uniones"] as Dictionary).get(k, []):
		_props.add_child(_rotulo("✖ " + dicho_sin_nodo(String(t)), Color(1.0, 0.5, 0.42), 12))
	var oc: OptionButton = OptionButton.new()
	for x in CIERRES:
		oc.add_item(String(x[1]))
		oc.set_item_metadata(oc.item_count - 1, String(x[0]))
		oc.set_item_tooltip(oc.item_count - 1, String(x[2]))
		if String(x[0]) == cierre:
			oc.select(oc.item_count - 1)
	oc.item_selected.connect(func(i: int) -> void: poner_cierre(k, String(oc.get_item_metadata(i))))
	var ayuda: String = ""
	for x in CIERRES:
		if String(x[0]) == cierre:
			ayuda = String(x[2])
	_fila("Cierre", oc, "Qué cierra el paso entre las dos salas.\n" + ayuda)
	if cierre in ["llave", "barrera", "cerrojo"]:
		var ab: OptionButton = OptionButton.new()
		ab.add_item("(lo elige el generador)")
		ab.set_item_metadata(0, "")
		var auto_id: String = ""
		for au in _analisis.get("uniones", []):
			if int(au["k"]) == k and bool(au.get("abre_auto", false)):
				auto_id = String(au["abre"])
		if auto_id != "":
			ab.set_item_text(0, "(lo elige el generador: ahora «%s»)" % _nombre(auto_id))
		for n in _nodos():
			var nid: String = String((n as Dictionary).get("id", ""))
			ab.add_item("%s (%s)" % [_nombre(nid), _rotulo_tipo(String((n as Dictionary).get("tipo", ""))).to_lower()])
			ab.set_item_metadata(ab.item_count - 1, nid)
			if nid == String(u.get("abre", "")):
				ab.select(ab.item_count - 1)
		ab.item_selected.connect(func(i: int) -> void: poner_cierre(k, cierre, String(ab.get_item_metadata(i))))
		var ayuda_abre: String = {"llave": "La sala donde está el cofre de la llave (sala corriente, de combate o de tesoro; ANTES de esta puerta).",
			"barrera": "El puzle cuyo activador abre la puerta (un puzle de tipo «salida»; ANTES de esta puerta).",
			"cerrojo": "La sala que se cierra al entrar hasta vencer (de combate, corriente o de tesoro). Sin elegir, la de detrás de la unión."}[cierre]
		_fila("La abre", ab, ayuda_abre + "\nLa flecha punteada del lienzo va de esa caja a esta unión.")
	var acc: HBoxContainer = HBoxContainer.new()
	_boton(acc, "Borrar unión", func() -> void: borrar_union(k), "Quita esta unión (las cajas se quedan).")
	_props.add_child(acc)


# =====================================================================================================================
#  Paso 1b (3/12): la ficha del lienzo y las palabras del motor
# =====================================================================================================================

## 3/12 (paso 1): lo que dice el motor con las palabras de la interfaz, sin tocar el motor: «nodo» → «caja» (este editor) o «sala» (el mapa: `como` = "sala"),
## con su artículo en femenino; y «libre» ya no se dice de una sala: «sala corriente». Lo usan la lista de errores, las propiedades, la ficha y el resumen del mapa.
static func dicho_sin_nodo(t: String, como: String = "caja") -> String:
	var pl: String = como + "s"
	var cm: String = como.substr(0, 1).to_upper() + como.substr(1)
	var pares: Array = [
		["La sala del nodo", "La " + como], ["la sala del nodo", "la " + como],
		["Los nodos", "Las " + pl], ["los nodos", "las " + pl], ["unos nodos", "unas " + pl], ["dos nodos", "dos " + pl], ["nodos", pl],
		["Del nodo", "De la " + como], ["del nodo", "de la " + como], ["al nodo", "a la " + como], ["El nodo", "La " + como], ["el nodo", "la " + como],
		["Un nodo", "Una " + como], ["un nodo", "una " + como], ["Ningún nodo", "Ninguna " + como], ["ningún nodo", "ninguna " + como],
		["este nodo", "esta " + como], ["ese nodo", "esa " + como], ["otro nodo", "otra " + como], ["Nodo", cm], ["nodo", como],
		["Salas libres", "Salas corrientes"], ["salas libres", "salas corrientes"], ["Sala libre", "Sala corriente"], ["sala libre", "sala corriente"],
		["un libre", "una sala corriente"], ["«libre»", "«sala corriente»"],
	]
	for p in pares:
		t = t.replace(String(p[0]), String(p[1]))
	return t


## El rótulo de un tipo de caja («Sala corriente» para `libre`).
func _rotulo_tipo(tipo: String) -> String:
	for x in TIPOS:
		if String(x[0]) == tipo:
			return String(x[1])
	return tipo


## 3/12 (paso 1b): el texto de la ficha de lo que hay en `p` (píxeles del lienzo): una caja (tipo, puzle o filtro o lugar, tamaño, orden, sus uniones con su
## cierre y quién lo abre, sus errores) o una unión (cierre y quién lo abre, errores). La última línea, en gris: el nombre corto. "" = nada.
func describir_lienzo(p: Vector2) -> String:
	var t: Dictionary = tocado(p)
	match String(t["que"]):
		"nodo", "asa":
			return _ficha_caja(String(t["id"]))
		"union":
			return _ficha_union(int(t["k"]))
	return ""


## Lo que la ficha no debe tapar: la caja entera o el centro de la línea.
func zona_lienzo(p: Vector2) -> Rect2:
	var t: Dictionary = tocado(p)
	match String(t["que"]):
		"nodo", "asa":
			var z: float = _lienzo.zoom
			return Rect2(_lienzo.a_pantalla(pos_de(String(t["id"]))) - TAM_CAJA * z * 0.5, TAM_CAJA * z)
		"union":
			return Rect2(p - Vector2(14, 14), Vector2(28, 28))
	return Rect2()


func _ficha_caja(id: String) -> String:
	var n: Dictionary = nodo(id)
	if n.is_empty():
		return ""
	var tipo: String = String(n.get("tipo", "libre"))
	var l: PackedStringArray = PackedStringArray()
	l.append("%s · %s" % [_nombre(id), _rotulo_tipo(tipo)])
	var cat: Dictionary = Catalogo.todos()
	var pl: String = String(n.get("plantilla", ""))
	match tipo:
		"puzle":
			if cat.has(pl):
				l.append("puzle: %s %s (%d × %d)" % [String(Catalogo.MARCA_VALIDACION.get(String(cat[pl].get("validacion", "pendiente")), "○")), String(cat[pl]["titulo"]),
					int(cat[pl]["ancho"]), int(cat[pl]["alto"])])
			else:
				l.append("puzle por " + _detalle(n).split(" · ")[0] + " · " + "lo elige el generador")
		"lugar":
			l.append(("lugar: " + _detalle(n)) if cat.has(pl) else "lugar: ninguno elegido")
		"jefe", "salida":
			l.append(_detalle(n))
		"libre":
			l.append("el generador la llena (enemigos, jarrones y quizá un puzle)")
	var tam: Variant = n.get("tam")
	if tipo != "lugar":
		l.append(("tamaño a mano: %d × %d" % [int(tam[0]), int(tam[1])]) if tam is Array and (tam as Array).size() >= 2 else "tamaño: lo elige el generador")
	var i_orden: int = orden.find(id)
	if i_orden >= 0:
		l.append("%dº en el recorrido" % (i_orden + 1))
	var us: Array = _uniones()
	for k in range(us.size()):
		var u: Dictionary = us[k] if us[k] is Dictionary else {}
		if String(u.get("de", "")) != id and String(u.get("a", "")) != id:
			continue
		var otro: String = String(u.get("a", "")) if String(u.get("de", "")) == id else String(u.get("de", ""))
		l.append("— «%s» · %s%s" % [_nombre(otro), _rotulo_cierre(String(u.get("cierre", ""))).to_lower(), _quien_abre(k)])
	# Lo que esta caja abre (el cofre de una llave, el activador de una barrera, la sala que se cierra).
	for au in _analisis.get("uniones", []):
		if String(au.get("abre", "")) == id and int(au.get("k", -1)) >= 0 and int(au["k"]) < us.size():
			var u2: Dictionary = us[int(au["k"])]
			l.append("abre: %s de «%s» — «%s»" % [_rotulo_cierre(String(u2.get("cierre", ""))).to_lower(), _nombre(String(u2.get("de", ""))), _nombre(String(u2.get("a", "")))])
	for e in (_culpa["nodos"] as Dictionary).get(id, []):
		l.append("✖ " + dicho_sin_nodo(String(e)))
	l.append("caja «%s»" % id)
	return "\n".join(l)


## « · la abre: «X»» (o «la elige el generador: ahora «Y»»), para las uniones con llave, barrera o cerrojo.
func _quien_abre(k: int) -> String:
	var u: Dictionary = _uniones()[k] if _uniones()[k] is Dictionary else {}
	var cierre: String = String(u.get("cierre", ""))
	if not ["llave", "barrera", "cerrojo"].has(cierre):
		return ""
	if String(u.get("abre", "")) != "":
		return " · la abre: «%s»" % _nombre(String(u["abre"]))
	for au in _analisis.get("uniones", []):
		if int(au.get("k", -1)) == k and String(au.get("abre", "")) != "":
			return " · la abre: «%s» (lo elige el generador)" % _nombre(String(au["abre"]))
	return " · la abre: lo elige el generador"


func _ficha_union(k: int) -> String:
	var us: Array = _uniones()
	if k < 0 or k >= us.size() or not us[k] is Dictionary:
		return ""
	var u: Dictionary = us[k]
	var cierre: String = String(u.get("cierre", ""))
	var l: PackedStringArray = PackedStringArray()
	l.append("Unión «%s» — «%s»" % [_nombre(String(u.get("de", ""))), _nombre(String(u.get("a", "")))])
	l.append("cierre: " + _rotulo_cierre(cierre).to_lower() + _quien_abre(k))
	if cierre == "precipicio":
		l.append("se cruza con el puente de tierra (no lo abre nadie)")
	for e in (_culpa["uniones"] as Dictionary).get(k, []):
		l.append("✖ " + dicho_sin_nodo(String(e)))
	l.append("unión %d" % (k + 1))
	return "\n".join(l)
