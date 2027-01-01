extends VBoxContainer
## EDITOR DE PLANTILLAS del generador de mapas (3/12/2026, fase 3 de docs/ANALISIS_GENERADOR_2026-12-02.md, «plantillas que rinden más»). Lo abre la herramienta
## (generador_mapas_ui.gd) desde la pestaña Puzles («Editar plantilla…», «Nueva plantilla…», «Abrir en el editor» de «Comprobar plantillas») y desde el panel de
## una sala («Editar esta plantilla»); ocupa el sitio de las pestañas, la vista y el panel derecho hasta «Volver al mapa».
##   · Izquierda: el TEXTO de la plantilla (CodeEdit con números de línea y letra monoespaciada) y, debajo, los HALLAZGOS de `Catalogo.analizar_texto`, en vivo
##     (con cada pulsación, tras un pequeño retraso); un clic en uno lleva a su línea. Las líneas con error se pintan en rojo y llevan una marca en el margen.
##   · Centro: la VISTA PREVIA, `Generador.mapa_de_plantilla(id, {texto})` dibujada con la misma vista del mapa, que se rehace al cambiar el texto (con retraso);
##     «Reflejada» enseña la plantilla tal como se estampa en espejo (este ↔ oeste).
##   · PINCELES sobre la vista previa (pared, suelo, agua, cauce, borrar = espacio): cambian la letra de esa casilla en el PLANO del texto (en la casilla espejo si
##     se ve reflejada). Con «Elegir» un clic sobre una pieza selecciona su línea `; pieza` (sobre una letra del plano, su fila).
##   · Guardar (`Catalogo.guardar`: con errores no guarda y lo dice; copia la versión anterior en output/copias_plantillas/), «Guardar como nueva…», «Probar esta
##     plantilla» (exporta el mapa de la vista previa como el nivel temporal TmpPlantilla_<id>, que «Abrir» no lista, y lo abre en el juego) y «Volver al mapa»
##     (si hay cambios sin guardar, pregunta).
##   · 10/12, bajo la vista previa: la LÁMINA de la plantilla (`docs/laminas_puzles/<id>.png`, si existe) y «Hacer lámina», que lanza `herramientas/lamina_puzle.gd` en otro Godot
##     (con ventana; usa la plantilla GUARDADA) y recarga la imagen cuando el archivo cambia.
##   · 29/12, «Salas de enemigos (visual)»: en vez del texto, una paleta y la sala dibujada para montarla con el ratón (`modo_salas.gd` y `paleta_salas.gd`).
##     El texto sigue siendo la fuente de verdad. `tools\hacer_salas.cmd` abre la herramienta ya así.
## La vista la crea la herramienta (su clase `Vista`) y se la pasa a `montar`: así no se dibuja el mapa de dos maneras.

const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Lamina = preload("res://herramientas/generador_mapas/lamina_puzle.gd")
const ModoSalas = preload("res://herramientas/generador_mapas/modo_salas.gd")
const PREFIJO_PRUEBA: String = "TmpPlantilla"
const RETRASO_ANALISIS: float = 0.25          ## segundos sin escribir antes de volver a mirar el texto
const RETRASO_VISTA: float = 0.6              ## …y antes de rehacer la vista previa (generar tarda algo más)
const SEMILLAS_VISTA: int = 24                ## semillas que prueba la vista previa como mucho (si no cabe, lo dice)
const PINCELES: Array = [["", "Elegir", "Sin pincel: un clic sobre una pieza de la vista previa selecciona su línea `; pieza` en el texto\n(sobre una letra del plano, su fila). Rueda = zoom · botón derecho = mover la vista."],
	["#", "# Pared", "Pinta PARED (#) en el plano de la plantilla: cambia esa letra en el texto. Arrastra para pintar varias."],
	[".", ". Suelo", "Pinta SUELO (.) en el plano de la plantilla."],
	["~", "~ Agua", "Pinta AGUA honda (~) en el plano de la plantilla."],
	["c", "c Cauce", "Pinta CAUCE (c): el suelo que el puzle llena o vacía de agua con sus piezas `cuenca`."],
	["borrar", "Borrar", "Pone un ESPACIO: «no tocar» (lo que haya en la sala se queda como está)."]]
const C_MURO: Color = Color(0.23, 0.2, 0.19)
const C_SUELO: Color = Color(0.93, 0.89, 0.8)
const C_AGUA: Color = Color(0.45, 0.68, 0.82)
const C_CAUCE: Color = Color(0.45, 0.78, 0.95)

signal guardada(id: String)                   ## la herramienta recarga el catálogo y regenera el mapa
signal cerrar_pedido
signal aviso(texto: String)

var id: String = ""                           ## la plantilla abierta (su `; catalogo`)
var nueva: bool = false                       ## todavía no existe en el disco
var codigo: CodeEdit = null
var lista_hall: ItemList = null
var vista: Control = null                     ## la `Vista` de la herramienta (una instancia propia)
var cb_reflejada: CheckBox = null
var analisis: Dictionary = {}                 ## lo último de `analizar_texto`
var mapa: Dictionary = {}                     ## el mapa de la vista previa
var sitio: Vector2i = Vector2i(-1, -1)        ## dónde cae la casilla (0, 0) de la plantilla en la vista previa ((-1, -1) = no se sabe)
var pincel: String = ""
var _guardado: String = ""                    ## el texto tal como está en el disco
var _titulo: Label = null
var _estado: Label = null
var _info_vista: Label = null
var _botones_pincel: Dictionary = {}
var _gutter: int = -1
var _lineas_marcadas: Array = []
var _t_analisis: float = -1.0
var _t_vista: float = -1.0
var _poniendo: bool = false                   ## el texto lo cambia el código (no cuenta como pulsación)
var _dlg_salir: ConfirmationDialog = null
var btn_lamina: Button = null
var _img_lamina: TextureRect = null
var _pid_lamina: int = 0                      ## el Godot que está haciendo la lámina (0 = ninguno)
var _fecha_lamina: int = -1                   ## la fecha del PNG que se ve (para recargarlo cuando cambie)
var _t_lamina: float = 0.0
var _dlg_como: ConfirmationDialog = null
var _le_como: LineEdit = null
var btn_guardar: Button = null
var btn_como: Button = null
var btn_probar: Button = null
var btn_volver: Button = null
var salas: ModoSalas = null                   ## 29/12: el modo visual de salas de enemigos
var btn_salas: Button = null
var btn_lamina_sala: Button = null            ## 29/12: «Hacer lámina» del modo de salas (guarda, la hace y la abre)
var abrir_lamina: bool = true                 ## la abre al acabar (la captura lo apaga)
var _lamina_de: String = ""                   ## la sala cuya lámina se está haciendo desde ese botón ("" = ninguna)
var _lamina_antes: int = 0                    ## la fecha del PNG al empezar


## Monta el editor con la vista que le da la herramienta (`Vista.new()`).
func montar(v: Control, mono: Font) -> void:
	add_theme_constant_override("separation", 6)
	var cab: HBoxContainer = HBoxContainer.new()
	_titulo = _rotulo("EDITOR DE PLANTILLAS", Color(0.95, 0.75, 0.35), 16)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(_titulo)
	_estado = _rotulo("", Color(0.9, 0.78, 0.4), 13)
	_estado.autowrap_mode = TextServer.AUTOWRAP_OFF          # (en una fila, un rótulo que parte líneas se queda de una letra de ancho)
	_titulo.autowrap_mode = TextServer.AUTOWRAP_OFF
	_titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cab.add_child(_estado)
	btn_salas = _boton(cab, "Salas de enemigos (visual)", func() -> void: modo_salas(not salas.activo),
		"Cambia entre el texto de siempre y el editor visual de salas: paleta de enemigos y coberturas, y la sala para montarla con el ratón.")
	add_child(cab)
	var cuerpo: HSplitContainer = HSplitContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.split_offset = 80
	add_child(cuerpo)
	# --- izquierda: el texto y los hallazgos ---
	var izq: VBoxContainer = VBoxContainer.new()
	izq.custom_minimum_size = Vector2(560, 0)
	cuerpo.add_child(izq)
	var r_texto: Label = _rotulo("TEXTO DE LA PLANTILLA (el plano son las filas sin «;»; # pared · . suelo · ~ agua · c cauce · espacio = no tocar)", Color(0.95, 0.75, 0.35), 12)
	izq.add_child(r_texto)
	codigo = CodeEdit.new()
	codigo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	codigo.size_flags_stretch_ratio = 2.0
	codigo.gutters_draw_line_numbers = true
	codigo.add_theme_font_override("font", mono)
	codigo.add_theme_font_size_override("font_size", 14)
	codigo.tooltip_text = "El .txt de la plantilla, tal cual. Cada cambio se comprueba al momento (abajo) y rehace la vista previa (a la derecha).\nEl formato entero está explicado al principio de herramientas/generador_mapas/catalogo_puzles.gd."
	codigo.add_gutter()
	_gutter = codigo.get_gutter_count() - 1
	codigo.set_gutter_type(_gutter, TextEdit.GUTTER_TYPE_STRING)
	codigo.set_gutter_width(_gutter, 22)
	codigo.text_changed.connect(_al_cambiar_texto)
	izq.add_child(codigo)
	var r_hall: Label = _rotulo("HALLAZGOS (✖ error: no se puede guardar así · ⚠ aviso: vale, pero míralo). Clic = ir a la línea.", Color(0.95, 0.75, 0.35), 12)
	izq.add_child(r_hall)
	lista_hall = ItemList.new()
	lista_hall.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lista_hall.custom_minimum_size = Vector2(0, 120)
	lista_hall.tooltip_text = "Lo que está mal (✖) o conviene mirar (⚠) en el texto, con su línea. Un clic lleva a esa línea."
	lista_hall.item_selected.connect(func(i: int) -> void: ir_a_linea(int(lista_hall.get_item_metadata(i))))
	izq.add_child(lista_hall)
	# --- centro: la vista previa y los pinceles ---
	var cen: VBoxContainer = VBoxContainer.new()
	cen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(cen)
	var fila_p: HBoxContainer = HBoxContainer.new()
	var r_p: Label = _rotulo("Pincel:", Color(0.85, 0.85, 0.85), 13)
	r_p.autowrap_mode = TextServer.AUTOWRAP_OFF
	fila_p.add_child(r_p)
	var grupo: ButtonGroup = ButtonGroup.new()
	for pp in PINCELES:
		var b: Button = Button.new()
		b.text = String(pp[1])
		b.toggle_mode = true
		b.button_group = grupo
		b.tooltip_text = String(pp[2])
		b.button_pressed = String(pp[0]) == ""
		var clave: String = String(pp[0])
		b.pressed.connect(func() -> void: elegir_pincel(clave))
		fila_p.add_child(b)
		_botones_pincel[clave] = b
	var hueco: Control = Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_p.add_child(hueco)
	cb_reflejada = CheckBox.new()
	cb_reflejada.text = "Reflejada (este ↔ oeste)"
	cb_reflejada.tooltip_text = "Enseña la plantilla como se estampa REFLEJADA de este a oeste (con `v: 2` el generador puede ponerla así).\nLos pinceles siguen pintando la casilla correcta del texto (la espejo)."
	cb_reflejada.toggled.connect(func(_si: bool) -> void: actualizar_vista())
	fila_p.add_child(cb_reflejada)
	var b_enc: Button = Button.new()
	b_enc.text = "Encajar"
	b_enc.tooltip_text = "Vuelve a ver la vista previa entera."
	b_enc.pressed.connect(func() -> void: vista.call("ajustar"))
	fila_p.add_child(b_enc)
	cen.add_child(fila_p)
	vista = v
	vista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.tooltip_text = ""
	vista.connect("pintada", pintar)
	vista.connect("sala_clicada", elegir_en)
	cen.add_child(vista)
	_info_vista = _rotulo("", Color(0.8, 0.8, 0.8), 12)
	cen.add_child(_info_vista)
	# --- la lámina del puzle (10/12) ---
	var fila_l: HBoxContainer = HBoxContainer.new()
	btn_lamina = _boton(fila_l, "Hacer lámina", hacer_lamina,
		"Hace la LÁMINA de esta plantilla (plano, pasos y una captura real del juego con Mid a la entrada) en docs/laminas_puzles/<id>.png: lanza `herramientas/lamina_puzle.gd` en otro Godot, con ventana (unos 30 s).\nUsa la plantilla GUARDADA (no el texto sin guardar). Los pasos salen de las líneas `; paso <n> <título> | <texto>` o, si no hay, de la solución.")
	var r_l: Label = _rotulo("  Lámina (docs/laminas_puzles/)", Color(0.8, 0.8, 0.8), 12)
	r_l.autowrap_mode = TextServer.AUTOWRAP_OFF          # (en una fila, un rótulo que parte líneas se queda de una letra de ancho)
	fila_l.add_child(r_l)
	cen.add_child(fila_l)
	_img_lamina = TextureRect.new()
	_img_lamina.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_lamina.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_img_lamina.custom_minimum_size = Vector2(0, 210)
	_img_lamina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_img_lamina.visible = false
	cen.add_child(_img_lamina)
	# --- abajo: guardar, probar, volver ---
	var pie: HBoxContainer = HBoxContainer.new()
	pie.add_theme_constant_override("separation", 8)
	btn_guardar = _boton(pie, "Guardar", func() -> void: _decir_resultado(guardar()),
		"Guarda la plantilla en herramientas/generador_mapas/catalogo/ (antes copia la versión anterior en output/copias_plantillas/).\nSi el texto tiene ERRORES no guarda y dice el primero. Al guardar, el catálogo se recarga y el mapa se regenera.")
	btn_como = _boton(pie, "Guardar como nueva…", pedir_guardar_como,
		"Guarda el texto como una plantilla NUEVA con otro id (el nombre del archivo). Cambia la línea `; catalogo` del texto. No sobrescribe ninguna que ya exista.")
	btn_probar = _boton(pie, "Probar esta plantilla", probar,
		"Exporta la vista previa como el nivel TEMPORAL «%s_<id>» y lo abre en el juego (como «Probar en el juego»).\nNo guarda la plantilla ni toca ningún otro nivel; «Abrir mapa generado» no lo lista y se borra al cerrar la herramienta." % PREFIJO_PRUEBA)
	btn_lamina_sala = _boton(pie, "Hacer lámina", lamina_de_sala,
		"Guarda la sala, hace su lámina (plano y una captura real del juego) en docs/laminas_puzles/ y la abre. Abre otra ventana de Godot unos segundos.")
	btn_lamina_sala.visible = false
	var hueco2: Control = Control.new()
	hueco2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(hueco2)
	btn_volver = _boton(pie, "Volver al mapa", pedir_cerrar, "Cierra el editor y vuelve al mapa. Si hay cambios sin guardar, pregunta antes.")
	add_child(pie)
	# Los diálogos: salir sin guardar y «Guardar como nueva…».
	_dlg_salir = ConfirmationDialog.new()
	_dlg_salir.title = "Cambios sin guardar"
	_dlg_salir.ok_button_text = "Salir sin guardar"
	_dlg_salir.cancel_button_text = "Seguir editando"
	_dlg_salir.confirmed.connect(func() -> void: cerrar_pedido.emit())
	add_child(_dlg_salir)
	_dlg_como = ConfirmationDialog.new()
	_dlg_como.title = "Guardar como plantilla nueva"
	_dlg_como.ok_button_text = "Guardar"
	_dlg_como.cancel_button_text = "Cancelar"
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_child(_rotulo("Id de la plantilla nueva (letras sin acento, cifras y «_»). Es el nombre del archivo en catalogo/ y lo que dice su línea `; catalogo`.\nNo puede ser el de una que ya exista.", Color(0.85, 0.85, 0.85), 13))
	_le_como = LineEdit.new()
	_le_como.custom_minimum_size = Vector2(420, 0)
	_le_como.text_submitted.connect(func(_t: String) -> void:
		_dlg_como.hide()
		_decir_resultado(guardar_como(_le_como.text)))
	caja.add_child(_le_como)
	_dlg_como.add_child(caja)
	_dlg_como.confirmed.connect(func() -> void: _decir_resultado(guardar_como(_le_como.text)))
	add_child(_dlg_como)
	salas = ModoSalas.new()
	add_child(salas)
	var sobra: Array = [r_p, fila_l, _img_lamina]
	sobra.append_array(_botones_pincel.values())
	salas.montar(self, {"izq": izq, "cen": cen, "texto": [r_texto, codigo, r_hall], "vista": [fila_p, vista, _info_vista], "abajo": sobra})


func modo_salas(si: bool) -> void:
	if salas.activo == si:
		return
	salas.activar(si)
	btn_salas.text = "Volver al editor de texto" if si else "Salas de enemigos (visual)"
	btn_probar.text = "Jugar la sala" if si else "Probar esta plantilla"
	btn_lamina_sala.visible = si
	analizar()


## 29/12: el texto lo cambia el modo visual (se comprueba al momento; la vista previa, solo si se está viendo).
func cambiar_texto(t: String) -> void:
	if t == codigo.text:
		return
	_poniendo = true
	codigo.text = t
	_poniendo = false
	analizar()
	_t_vista = RETRASO_VISTA


## 29/12: una plantilla nueva (sin guardar) con este texto.
func abrir_texto_nuevo(cid: String, t: String) -> void:
	id = cid
	nueva = true
	_guardado = ""
	_poner_texto(t)
	cb_reflejada.button_pressed = false
	salas.al_abrir()
	refrescar_ya()
	_fecha_lamina = -1
	_vigilar_lamina()


## El estilo con que se genera la vista previa y la prueba: en el modo de salas, el de `; bioma`; en el editor de siempre, el de serie.
func _opciones_estilo(op: Dictionary) -> Dictionary:
	if salas != null and salas.activo:
		op["estilo"] = salas.Paleta.estilo_de(codigo.text)
	return op


func _process(delta: float) -> void:
	if not visible:
		return
	_t_lamina += delta
	if _t_lamina >= 0.7:
		_t_lamina = 0.0
		_vigilar_lamina()
	if _t_analisis >= 0.0:
		_t_analisis -= delta
		if _t_analisis < 0.0:
			analizar()
	if _t_vista >= 0.0:
		_t_vista -= delta
		if _t_vista < 0.0:
			actualizar_vista()


# --- abrir ---------------------------------------------------------------------------------------------------------

## Abre la plantilla `cid` del catálogo. false si no existe.
func abrir(cid: String) -> bool:
	var t: String = Catalogo.texto_de(cid)
	if t == "":
		return false
	id = cid
	nueva = false
	_guardado = t
	_poner_texto(t)
	cb_reflejada.button_pressed = false
	salas.al_abrir()
	refrescar_ya()
	_fecha_lamina = -1
	_vigilar_lamina()
	return true


## Empieza una plantilla nueva con el id `cid` (el texto mínimo: cabecera correcta y un plano de 7 × 7). "" si se puede; si no, por qué.
func empezar_nueva(cid: String) -> String:
	var mal: String = id_no_vale(cid)
	if mal != "":
		return mal
	id = cid
	nueva = true
	_guardado = ""
	_poner_texto(texto_minimo(cid))
	cb_reflejada.button_pressed = false
	salas.al_abrir()
	refrescar_ya()
	_fecha_lamina = -1
	_vigilar_lamina()
	return ""


## El texto de una plantilla nueva: la cabecera que pide el catálogo y un plano de 7 × 7 de suelo.
static func texto_minimo(cid: String) -> String:
	var l: PackedStringArray = PackedStringArray(["; catalogo " + cid, "; titulo " + cid.replace("_", " ").capitalize(), "; tipo premio", "; validacion pendiente",
		"; necesita -", "; Escribe aquí qué hay que hacer (las líneas que empiezan por «;» y no son directivas son comentarios)."])
	for _y in range(7):
		l.append(".......")
	return "\n".join(l) + "\n"


## "" si `cid` vale como id de una plantilla NUEVA; si no, por qué.
static func id_no_vale(cid: String) -> String:
	var re: RegEx = RegEx.create_from_string("^[A-Za-z0-9_]+$")
	if cid == "" or re.search(cid) == null:
		return "el id «%s» no vale: solo letras sin acentos, cifras y «_» (es el nombre del archivo)." % cid
	if Catalogo.todos().has(cid) or FileAccess.file_exists(Catalogo.carpeta + cid + ".txt"):
		return "ya hay una plantilla «%s»: elige otro id." % cid
	return ""


func _poner_texto(t: String) -> void:
	_poniendo = true
	codigo.text = t
	codigo.clear_undo_history()
	_poniendo = false


func hay_cambios() -> bool:
	return nueva or codigo.text != _guardado


## Analiza y rehace la vista previa sin esperar (al abrir, y en la prueba).
func refrescar_ya() -> void:
	_t_analisis = -1.0
	_t_vista = -1.0
	analizar()
	actualizar_vista()


func _al_cambiar_texto() -> void:
	if _poniendo:
		return
	_t_analisis = RETRASO_ANALISIS
	_t_vista = RETRASO_VISTA
	_actualizar_estado()


# --- hallazgos -----------------------------------------------------------------------------------------------------

func analizar() -> void:
	analisis = Catalogo.analizar_texto(codigo.text)
	lista_hall.clear()
	for n in _lineas_marcadas:
		if int(n) < codigo.get_line_count():
			codigo.set_line_background_color(int(n), Color(0, 0, 0, 0))
			codigo.set_line_gutter_text(int(n), _gutter, "")
	_lineas_marcadas = []
	for h in analisis["hallazgos"]:
		var err: bool = String(h["gravedad"]) == "ERROR"
		var n: int = int(h["linea"])
		if salas != null and salas.activo:
			lista_hall.add_item("%s %s" % ["✖" if err else "⚠", ModoSalas.en_llano(String(h["texto"]))])
			lista_hall.set_item_tooltip(lista_hall.item_count - 1, ("línea %d: " % n if n > 0 else "") + String(h["texto"]))
		else:
			lista_hall.add_item("%s %s%s" % ["✖" if err else "⚠", ("línea %d: " % n) if n > 0 else "", String(h["texto"])])
		lista_hall.set_item_metadata(lista_hall.item_count - 1, n)
		lista_hall.set_item_custom_fg_color(lista_hall.item_count - 1, Color(1.0, 0.5, 0.45) if err else Color(0.95, 0.8, 0.4))
		if n > 0 and n - 1 < codigo.get_line_count():
			if err or codigo.get_line_gutter_text(n - 1, _gutter) == "":
				codigo.set_line_gutter_text(n - 1, _gutter, "✖" if err else "⚠")
				codigo.set_line_gutter_item_color(n - 1, _gutter, Color(1.0, 0.4, 0.35) if err else Color(0.95, 0.8, 0.4))
			if err:
				codigo.set_line_background_color(n - 1, Color(0.6, 0.1, 0.08, 0.35))
			_lineas_marcadas.append(n - 1)
	if lista_hall.item_count == 0:
		lista_hall.add_item("✔ Se puede guardar." if salas != null and salas.activo else "✔ Sin errores ni avisos.")   # 29/12: en salas, los avisos van aparte
		lista_hall.set_item_metadata(0, 0)
	_actualizar_estado()
	if salas != null:
		salas.al_cambiar()


func errores() -> PackedStringArray:
	return analisis.get("errores", PackedStringArray())


## Lleva el cursor a la línea `n` (contada desde 1) y la selecciona.
func ir_a_linea(n: int) -> void:
	if n <= 0 or n > codigo.get_line_count():
		return
	codigo.set_caret_line(n - 1)
	codigo.set_caret_column(0)
	codigo.select(n - 1, 0, n - 1, codigo.get_line(n - 1).length())
	codigo.center_viewport_to_caret()
	if is_inside_tree() and codigo.is_visible_in_tree():
		codigo.grab_focus()


func _actualizar_estado() -> void:
	if _titulo == null:
		return
	var e: Dictionary = analisis
	_titulo.text = "%s «%s»%s%s" % ["SALA" if salas != null and salas.activo else "PLANTILLA", id, (" — " + String(e.get("titulo", ""))) if not e.is_empty() else "", "  (nueva: aún no está en el disco)" if nueva else ""]
	var partes: PackedStringArray = PackedStringArray()
	if hay_cambios():
		partes.append("● cambios sin guardar")
	var ne: int = errores().size()
	if ne > 0:
		partes.append("%d error%s" % [ne, "" if ne == 1 else "es"])
	_estado.text = "   ".join(partes)


# --- vista previa --------------------------------------------------------------------------------------------------

func actualizar_vista() -> void:
	if salas != null and salas.activo and not vista.visible:
		return                                # 29/12: en el modo de salas la vista previa solo se genera cuando se mira
	var g: RefCounted = Generador.new()
	var refl: bool = cb_reflejada.button_pressed
	var puede: bool = analisis.is_empty() or Catalogo.se_puede_reflejar(analisis)
	cb_reflejada.disabled = not puede and not refl
	cb_reflejada.tooltip_text = ("Enseña la plantilla como se estampa REFLEJADA de este a oeste (con `v: 2` el generador puede ponerla así).\nLos pinceles siguen pintando la casilla correcta del texto (la espejo)."
		if puede else "Esta plantilla NO se refleja: %s" % ("`; espejo no`" if String(analisis.get("espejo", "")) == "no" else "; ".join(PackedStringArray(analisis.get("espejo_motivos", [])))))
	mapa = g.mapa_de_plantilla(id, _opciones_estilo({"texto": codigo.text, "espejo": refl, "semillas": SEMILLAS_VISTA}))
	vista.call("poner", mapa)
	var info: Dictionary = mapa.get("plantilla", {})
	_buscar_sitio()
	if String(info.get("error", "")) != "":
		_info_vista.text = "✖ " + String(info["error"])
		_info_vista.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45))
	else:
		var franja: bool = String(analisis.get("estira", "")) == "x"
		_info_vista.text = "Vista previa: la plantilla en la sala %d de un mapa de prueba%s. %s" % [int(info.get("sala", -1)), " (reflejada)" if bool(info.get("espejo", false)) else "",
			"Es una franja (`; estira x`): los pinceles no pintan en ella, edita el texto." if franja else ("Los pinceles pintan sobre la plantilla (el resto del mapa es la antesala)." if sitio.x >= 0 else "")]
		_info_vista.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))


## El plano de la plantilla como se ve (reflejado si la vista lo está): sus filas, ya rellenas a lo ancho.
func _filas_vistas() -> Array:
	var filas: Array = (analisis.get("filas", []) as Array).duplicate()
	if bool((mapa.get("plantilla", {}) as Dictionary).get("espejo", false)):
		for i in range(filas.size()):
			var fr: String = ""
			for k in range(String(filas[i]).length() - 1, -1, -1):
				fr += String(filas[i])[k]
			filas[i] = fr
	return filas


## Dónde cayó la plantilla en la vista previa: el sitio de la sala donde más letras de su plano coinciden con las del mapa (el generador no lo devuelve).
func _buscar_sitio() -> void:
	sitio = Vector2i(-1, -1)
	var info: Dictionary = mapa.get("plantilla", {})
	if String(info.get("error", "")) != "" or int(info.get("sala", -1)) < 0 or String(analisis.get("estira", "")) == "x":
		return
	var r: Rect2i = Rect2i()
	for s in mapa["salas"]:
		if int(s["id"]) == int(info["sala"]):
			r = s["rect"]
	var filas: Array = _filas_vistas()
	var tw: int = int(analisis["ancho"])
	var th: int = int(analisis["alto"])
	var mf: PackedStringArray = mapa["filas"]
	# Cada letra que coincide suma; las que no son suelo, más (un plano casi todo de suelo encaja en cualquier sitio de la sala).
	var cuenta: int = 0
	for f in filas:
		for ch in String(f):
			cuenta += 0 if ch == " " else (1 if ch == "." else 4)
	var mejor: int = -1
	for y in range(r.position.y - th, r.end.y + 1):
		for x in range(r.position.x - tw, r.end.x + 1):
			if x < 0 or y < 0 or x + tw > int(mapa["ancho"]) or y + th > int(mapa["alto"]):
				continue
			var n: int = 0
			for ty in range(th):
				var fila: String = filas[ty]
				var mfila: String = mf[y + ty]
				for tx in range(tw):
					var ch: String = fila[tx]
					if ch != " " and mfila[x + tx] == ch:
						n += 1 if ch == "." else 4
			if n > mejor:
				mejor = n
				sitio = Vector2i(x, y)
	if mejor < int(cuenta * 0.6):
		sitio = Vector2i(-1, -1)


## La casilla de la vista previa de la casilla (x, y) del TEXTO de la plantilla ((-1, -1) si no se sabe). Reflejada, la espejo.
func casilla_en_mapa(local: Vector2i) -> Vector2i:
	if sitio.x < 0:
		return Vector2i(-1, -1)
	var x: int = local.x
	if bool((mapa.get("plantilla", {}) as Dictionary).get("espejo", false)):
		x = int(analisis["ancho"]) - 1 - x
	return sitio + Vector2i(x, local.y)


## La casilla del TEXTO bajo la casilla `c` de la vista previa ((-1, -1) si cae fuera de la plantilla).
func casilla_en_texto(c: Vector2i) -> Vector2i:
	if sitio.x < 0:
		return Vector2i(-1, -1)
	var l: Vector2i = c - sitio
	var tw: int = int(analisis["ancho"])
	if l.x < 0 or l.y < 0 or l.x >= tw or l.y >= int(analisis["alto"]):
		return Vector2i(-1, -1)
	if bool((mapa.get("plantilla", {}) as Dictionary).get("espejo", false)):
		l.x = tw - 1 - l.x
	return l


# --- pinceles ------------------------------------------------------------------------------------------------------

func elegir_pincel(clave: String) -> void:
	pincel = clave
	vista.set("pincel", clave)
	if _botones_pincel.has(clave):
		(_botones_pincel[clave] as Button).set_pressed_no_signal(true)


## Las líneas del texto (índice desde 0) que son filas del plano, en orden.
func lineas_del_plano() -> Array:
	var res: Array = []
	for i in range(codigo.get_line_count()):
		var l: String = codigo.get_line(i)
		if l.strip_edges() != "" and not l.begins_with(";"):
			res.append(i)
	return res


## El pincel sobre la casilla `c` de la vista previa: cambia esa letra del plano en el texto. true si ha cambiado algo.
func pintar(c: Vector2i) -> bool:
	if pincel == "":
		return false
	if String(analisis.get("estira", "")) == "x":
		aviso.emit("Es una franja (`; estira x`): los pinceles no pintan en ella. Edita las filas en el texto.")
		return false
	var l: Vector2i = casilla_en_texto(c)
	if l.x < 0:
		aviso.emit("Esa casilla no es de la plantilla (es la antesala del mapa de prueba): pinta dentro de la plantilla." if sitio.x >= 0 else
			"No se sabe dónde ha caído la plantilla en la vista previa (¿tiene errores o no cabe?): edita el texto.")
		return false
	var letra: String = " " if pincel == "borrar" else pincel
	var filas: Array = lineas_del_plano()
	if l.y >= filas.size():
		return false
	var n: int = int(filas[l.y])
	var fila: String = codigo.get_line(n)
	if fila.length() <= l.x:
		fila += " ".repeat(l.x + 1 - fila.length())
	if fila[l.x] == letra:
		return false
	fila = fila.substr(0, l.x) + letra + fila.substr(l.x + 1)
	codigo.begin_complex_operation()
	codigo.set_line(n, fila)
	codigo.end_complex_operation()
	# Se ve al momento en la vista previa (el mapa entero se rehace después, con el retraso).
	var mf: PackedStringArray = (mapa["filas"] as PackedStringArray).duplicate()
	if c.y >= 0 and c.y < mf.size() and c.x >= 0 and c.x < mf[c.y].length():
		mf[c.y] = mf[c.y].substr(0, c.x) + ("." if letra == " " else letra) + mf[c.y].substr(c.x + 1)
		mapa["filas"] = mf
		vista.call("poner", mapa)
	_t_analisis = RETRASO_ANALISIS
	_t_vista = RETRASO_VISTA
	_actualizar_estado()
	return true


## Sin pincel: un clic sobre una pieza de la vista previa selecciona su línea `; pieza`; sobre una letra del plano, su fila. Devuelve la línea (desde 1), o 0.
func elegir_en(c: Vector2i) -> int:
	if pincel != "":
		return 0
	var n: int = linea_de_casilla(c)
	if n > 0:
		ir_a_linea(n)
	return n


func linea_de_casilla(c: Vector2i) -> int:
	var l: Vector2i = casilla_en_texto(c)
	if l.x < 0:
		return 0
	# Una pieza en esa casilla: su id en el mapa es «<instancia>_<id de la plantilla>».
	for o in mapa.get("objetos", []):
		if (o["c"] as Vector2i) != c:
			continue
		var oid: String = String(o.get("id", ""))
		var k: int = oid.find("_")
		if k < 0:
			continue
		var local_id: String = oid.substr(k + 1)
		for i in range(codigo.get_line_count()):
			var t: PackedStringArray = codigo.get_line(i).substr(1).strip_edges().split(" ", false) if codigo.get_line(i).begins_with(";") else PackedStringArray()
			if t.size() >= 2 and (t[0] == "pieza" and t[1] == local_id or t.size() >= 3 and t[0] == "cueva" and t[1] == "pieza" and t[2] == local_id):
				return i + 1
	# Si no, la fila del plano.
	var filas: Array = lineas_del_plano()
	return int(filas[l.y]) + 1 if l.y < filas.size() else 0


# --- guardar, probar, volver ---------------------------------------------------------------------------------------

## Guarda con `Catalogo.guardar`. "" si se ha guardado; si no, por qué (con errores, no escribe nada).
func guardar() -> String:
	analizar()
	if not errores().is_empty():
		return "NO se guarda: el texto tiene %d error%s. El primero: %s" % [errores().size(), "" if errores().size() == 1 else "es", String(errores()[0])]
	var r: String = Catalogo.guardar(id, codigo.text)
	if r != "":
		return "NO se guarda: " + r
	_guardado = codigo.text
	nueva = false
	_actualizar_estado()
	guardada.emit(id)
	return ""


func pedir_guardar_como() -> void:
	_le_como.text = id + "_b"
	_dlg_como.popup_centered()
	_le_como.grab_focus()


## Guarda el texto como la plantilla nueva `cid` (cambia su `; catalogo`). "" si se ha guardado; si no, por qué.
func guardar_como(cid: String) -> String:
	cid = cid.strip_edges()
	var mal: String = id_no_vale(cid)
	if mal != "":
		return "NO se guarda: " + mal
	var lineas: PackedStringArray = codigo.text.split("\n")
	var puesta: bool = false
	for i in range(lineas.size()):
		if String(lineas[i]).begins_with("; catalogo ") or String(lineas[i]).begins_with(";catalogo "):
			lineas[i] = "; catalogo " + cid
			puesta = true
	if not puesta:
		lineas.insert(0, "; catalogo " + cid)
	var antes_id: String = id
	var antes_nueva: bool = nueva
	var antes_texto: String = codigo.text
	id = cid
	nueva = true
	_poner_texto("\n".join(lineas))
	analizar()
	var r: String = guardar()
	if r != "":
		id = antes_id                                 # no se ha guardado: todo como estaba
		nueva = antes_nueva
		_poner_texto(antes_texto)
		analizar()
	return r


func _decir_resultado(r: String) -> void:
	aviso.emit(r if r != "" else "Plantilla «%s» guardada (copia de la versión anterior en output/copias_plantillas/). Catálogo recargado y mapa regenerado." % id)


func nombre_prueba() -> String:
	return (PREFIJO_PRUEBA + "_" + id).substr(0, 40)


## Borra los niveles temporales de «Probar esta plantilla» (mapa, escena y sus .uid).
static func borrar_temporales() -> void:
	for carpeta in [[Exportador.DIR_MAPAS, PREFIJO_PRUEBA], [Exportador.DIR_ESCENAS, "Prueba" + PREFIJO_PRUEBA]]:
		var d: DirAccess = DirAccess.open(String(carpeta[0]))
		if d == null:
			continue
		for f in d.get_files():
			if f.begins_with(String(carpeta[1])):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(String(carpeta[0]) + f))


## Escribe el nivel temporal con el mapa de la vista previa (texto sin guardar incluido). No lanza nada. {ok, error, nombre, mapa, escena}.
func preparar_prueba() -> Dictionary:
	analizar()
	if not errores().is_empty():
		return {"ok": false, "error": "el texto tiene errores (%s)." % String(errores()[0])}
	borrar_temporales()
	var m: Dictionary = Generador.new().mapa_de_plantilla(id, _opciones_estilo({"texto": codigo.text, "espejo": cb_reflejada.button_pressed}))
	var info: Dictionary = m.get("plantilla", {})
	if String(info.get("error", "")) != "":
		return {"ok": false, "error": String(info["error"])}
	var par: Dictionary = (m["parametros"] as Dictionary).duplicate(true)
	par["nombre"] = nombre_prueba()
	if salas != null and salas.activo:
		par["camara_a"] = true              # 29/12: la sala se prueba con la cámara de juego (A), como PtHondero; con la de serie el hondero queda fuera de pantalla y no tira
	m["parametros"] = par
	var res: Dictionary = Exportador.exportar(m)
	if not bool(res["ok"]):
		return {"ok": false, "error": String(res["error"])}
	return {"ok": true, "error": "", "nombre": nombre_prueba(), "mapa": Exportador.ruta_mapa(nombre_prueba()), "escena": Exportador.ruta_escena(nombre_prueba())}


func probar() -> void:
	var r: Dictionary = preparar_prueba()
	if not bool(r["ok"]):
		aviso.emit("No se puede probar: " + String(r["error"]))
		return
	var pid: int = OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), String(r["escena"])])
	if pid <= 0:
		aviso.emit("Nivel temporal escrito, pero no se pudo abrir el juego. Ábrelo a mano: " + String(r["escena"]))
		return
	aviso.emit("Probando la plantilla «%s» en el nivel temporal «%s» (no se ha guardado nada; se borra al volver a probar o al cerrar la herramienta)." % [id, String(r["nombre"])])


## 10/12: «Hacer lámina». Lanza la captura (otro Godot, con ventana) para esta plantilla; hay que tenerla guardada (la captura lee el catálogo del disco).
func hacer_lamina() -> void:
	if nueva or not Catalogo.todos().has(id):
		aviso.emit("La lámina se hace con la plantilla GUARDADA: guarda «%s» primero." % id)
		return
	if _pid_lamina > 0 and OS.is_process_running(_pid_lamina):
		aviso.emit("Ya se está haciendo la lámina de «%s»…" % id)
		return
	var pid: int = OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), "--script", "res://herramientas/lamina_puzle.gd", "--", id])
	if pid <= 0:
		aviso.emit("No se pudo lanzar Godot. Hazla a mano: godot --path . --script res://herramientas/lamina_puzle.gd -- %s" % id)
		return
	_pid_lamina = pid
	btn_lamina.disabled = true
	aviso.emit("Haciendo la lámina de «%s» en otro Godot (con ventana, unos 30 s)%s. Aparece aquí cuando acabe." % [id, " (con el texto sin guardar NO: usa el guardado)" if hay_cambios() else ""])


## 29/12, modo de salas: guarda si hace falta, lanza la lámina y la abre cuando acabe (`_vigilar_lamina`).
func lamina_de_sala() -> void:
	if hay_cambios():
		var mal: String = guardar()
		if mal != "":
			aviso.emit(mal)
			return
	if _pid_lamina > 0 and OS.is_process_running(_pid_lamina):
		aviso.emit("Ya se está haciendo una lámina: espera a que acabe.")
		return
	var ya: String = Lamina.lamina_si_existe(id)
	_lamina_antes = FileAccess.get_modified_time(ya) if ya != "" else 0
	hacer_lamina()
	if _pid_lamina > 0:
		_lamina_de = id
		btn_lamina_sala.disabled = true
		aviso.emit("Sala «%s» guardada. Haciendo su lámina en otra ventana de Godot; se abre sola al acabar." % id)


func _acabar_lamina_de_sala() -> void:
	var cid: String = _lamina_de
	_lamina_de = ""
	btn_lamina_sala.disabled = false
	var r: String = Lamina.lamina_si_existe(cid)
	if r == "" or FileAccess.get_modified_time(r) <= _lamina_antes:
		aviso.emit("La lámina de «%s» no ha salido." % cid)
		return
	aviso.emit("Lámina de «%s» hecha: %s" % [cid, r])
	if abrir_lamina:
		OS.shell_open(ProjectSettings.globalize_path(r))


## Cada poco: ¿ha acabado el Godot de la lámina?, ¿ha cambiado el PNG? (entonces se vuelve a cargar, reducido, y se enseña bajo la vista previa).
func _vigilar_lamina() -> void:
	if _pid_lamina > 0 and not OS.is_process_running(_pid_lamina):
		_pid_lamina = 0
		btn_lamina.disabled = false
		if _lamina_de != "":
			_acabar_lamina_de_sala()
	var r: String = Lamina.lamina_si_existe(id)
	if r == "":
		_img_lamina.visible = false
		_fecha_lamina = -1
		return
	var f: int = FileAccess.get_modified_time(r)
	if f != _fecha_lamina or not _img_lamina.visible:
		_fecha_lamina = f
		_img_lamina.texture = Lamina.textura(id, 900)
		_img_lamina.visible = _img_lamina.texture != null
	if salas != null and salas.activo:
		_img_lamina.visible = false


## «Volver al mapa»: si hay cambios sin guardar, pregunta.
func pedir_cerrar() -> void:
	if hay_cambios():
		_dlg_salir.dialog_text = "La plantilla «%s» tiene cambios sin guardar.\nSi sales ahora, se pierden." % id
		_dlg_salir.popup_centered()
		return
	cerrar_pedido.emit()


# --- miniaturas (panel de sala, menú «Otro puzle») ------------------------------------------------------------------

## Un dibujo pequeño del plano de la plantilla `e`: pared, suelo, agua y cauce por casilla; letras y piezas, como puntos de color. Reflejado si `espejo`.
static func miniatura(e: Dictionary, espejo: bool = false, lado: int = 84) -> ImageTexture:
	var tw: int = maxi(1, Catalogo.ancho_de_prueba(e)) if not e.is_empty() else 1
	var th: int = maxi(1, int(e.get("alto", 1)))
	var filas: Array = Catalogo._filas_estiradas(e, tw) if not e.is_empty() else []
	var k: int = clampi(int(floor(float(lado) / float(maxi(tw, th)))), 2, 10)
	var img: Image = Image.create(tw * k, th * k, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var celda: Callable = func(x: int, y: int, col: Color, punto: bool) -> void:
		var xx: int = (tw - 1 - x) if espejo else x
		if punto:
			var m: int = maxi(1, int(k * 0.2))
			img.fill_rect(Rect2i(xx * k + m, y * k + m, maxi(1, k - 2 * m), maxi(1, k - 2 * m)), col)
		else:
			img.fill_rect(Rect2i(xx * k, y * k, k, k), col)
	for y in range(mini(th, filas.size())):
		var f: String = filas[y]
		for x in range(mini(tw, f.length())):
			var ch: String = f[x]
			match ch:
				" ":
					pass
				"#":
					celda.call(x, y, C_MURO, false)
				".":
					celda.call(x, y, C_SUELO, false)
				"~":
					celda.call(x, y, C_AGUA, false)
				"c":
					celda.call(x, y, C_CAUCE, false)
				_:
					celda.call(x, y, C_SUELO, false)
					celda.call(x, y, _color_de(ch), true)
	for l in e.get("lineas", []):
		var t: PackedStringArray = Catalogo._con_comodines(String(l), tw, th, false).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			var x2: int = t[3].to_int()
			var y2: int = t[4].to_int()
			if x2 >= 0 and y2 >= 0 and x2 < tw and y2 < th:
				celda.call(x2, y2, _color_de(t[2]), true)
	return ImageTexture.create_from_image(img)


## Un color estable para una letra o un tipo de pieza.
static func _color_de(que: String) -> Color:
	var fijos: Dictionary = {"T": Color(0.95, 0.55, 0.1), "brasero": Color(0.95, 0.55, 0.1), "W": Color(0.85, 0.25, 0.2), "A": Color(0.9, 0.45, 0.15),
		"bloque": Color(0.4, 0.38, 0.36), "pulsador": Color(0.55, 0.55, 0.6), "contador": Color(0.95, 0.7, 0.2), "cofre": Color(0.85, 0.65, 0.15)}
	if fijos.has(que):
		return fijos[que]
	return Color.from_hsv(float(que.hash() % 1000) / 1000.0, 0.65, 0.8)


# --- ayudas ---------------------------------------------------------------------------------------------------------

func _rotulo(texto: String, color: Color, tam: int) -> Label:
	var t: Label = Label.new()
	t.text = texto
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_color_override("font_color", color)
	t.add_theme_font_size_override("font_size", tam)
	return t


func _boton(padre: Node, texto: String, al_pulsar: Callable, ayuda: String) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.tooltip_text = ayuda
	b.pressed.connect(al_pulsar)
	padre.add_child(b)
	return b
