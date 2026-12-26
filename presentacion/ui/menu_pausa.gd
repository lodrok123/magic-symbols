class_name MenuPausa
extends CanvasLayer

## EL MENÚ DE PAUSA (1/11, gamefeel tarea Pa). Escape con nada abierto lo abre; Escape o «Continuar» lo cierra. Pausa el árbol con el mismo patrón que `MenuPestanas`
## (`get_tree().paused`, `_pausado_por_mi`; no se abre si ya hay pausa ni con el libro abierto, ni mientras el lanzador está apuntando: ahí Escape cancela el apuntado).
## Prioridad de Escape: libro → mochila → pausa (el libro y la mochila siguen cerrándose como siempre; esto solo toma el Escape que nadie quería).
##
## Filas (flechas ↑↓ y Enter, ←→ ajustan un deslizador, o el ratón): Continuar · Volumen general / Mundo / Interfaz (−30 a +6 dB, en vivo con `Sfx.fijar_volumen_bus`) ·
## Sensación (interruptor de `Sensacion3D.ACTIVA`) · Reiniciar nivel (recarga la escena, pide confirmación) · Salir (cierra el juego, pide confirmación).
## Los volúmenes y la sensación se guardan en `user://ajustes.cfg` (`RUTA_AJUSTES`) al cambiarlos y se cargan al montar el primer menú de la sesión (`cargar_ajustes`).
## Entra y sale en `T_S` s con fundido y escala 0,96 → 1 como el grimorio (U1); con `Sensacion3D.ACTIVA = false` aparece y desaparece de golpe (los sonidos quedan).
## 2/11 (tercera tanda A1): fila nueva «Salir al menú principal» (con confirmación): autoguarda en la ranura «auto» (A2) y cambia a `RUTA_MENU_PRINCIPAL`. MODO `sin_partida`: lo usa el menú principal
## como «Ajustes» (sin Reiniciar ni Salir al menú; «Continuar» pasa a llamarse «Volver»; Escape no lo abre solo, se abre con `abrir()`; avisa con la señal `cerrada`).
## Para las pruebas: `abrir()`, `cerrar()`, `mover(dir)`, `ajustar(dir)`, `accion()`, `abierta`, `fila`, `confirmando`, `valor_de(id)`, `poner_volumen(id, db)`.

const FILAS: Array = [
	{"id": "continuar", "texto": "Continuar", "tipo": "boton"},
	{"id": "master", "texto": "Volumen general", "tipo": "volumen", "bus": "Master"},
	{"id": "mundo", "texto": "Volumen del mundo", "tipo": "volumen", "bus": "Mundo"},
	{"id": "interfaz", "texto": "Volumen de la interfaz", "tipo": "volumen", "bus": "Interfaz"},
	{"id": "sensacion", "texto": "Sensación", "tipo": "interruptor"},
	{"id": "pantalla", "texto": "Pantalla completa", "tipo": "interruptor"},      # 22/12/2026: la ventana sale pequeña (1152 × 648) y no había forma de agrandarla
	{"id": "controles", "texto": "Controles", "tipo": "submenu"},
	{"id":"hud","texto":"Información en pantalla","tipo":"submenu"},
	{"id": "creditos", "texto": "Créditos", "tipo": "submenu"},
	{"id": "reiniciar", "texto": "Reiniciar nivel", "tipo": "peligro"},
	{"id": "menu", "texto": "Salir al menú principal", "tipo": "peligro"},
	{"id": "salir", "texto": "Salir", "tipo": "peligro"},
]
## Filas que NO se ven con `sin_partida` (el menú principal no tiene nivel que reiniciar ni al que volver).
const FILAS_CON_PARTIDA: PackedStringArray = ["reiniciar", "menu"]

signal cerrada

static var RUTA_MENU_PRINCIPAL: String = "res://escenas/MenuPrincipal.tscn"
static var RUTA_AJUSTES: String = "user://ajustes.cfg"
static var T_S: float = 0.15                    ## duración de abrir y de cerrar
static var ESCALA_CERRADO: float = 0.96         ## escala de partida al abrir y de llegada al cerrar
static var ALFA_FONDO: float = 0.55             ## cuánto se oscurece el juego (sin desenfoque)
static var VOL_MIN_DB: float = -30.0
static var VOL_MAX_DB: float = 6.0
static var PASO_DB: float = 2.0                 ## lo que mueve ← → un deslizador
static var DB_SONIDO: float = -12.0             ## libro_abre / libro_cierra
const RUTA_CREDITOS: String = "res://nucleo/datos/creditos.txt"   ## 7/12 (MS-73): lo genera `tools/generar_creditos.py` desde `docs/CREDITOS.md`
const COLOR_TITULO: Color = Color("8a5a1c")     ## 2/12: el dorado oscuro que se lee sobre el pergamino (el dorado claro de antes era para el panel oscuro)

var abierta: bool = false
var fila: int = 0                               ## la fila elegida
var confirmando: String = ""                    ## «reiniciar» o «salir» mientras espera el segundo Enter; "" si no
var reinicios: int = 0                          ## cuántas veces se confirmó «Reiniciar» (las pruebas lo miran)
var salidas_menu: int = 0                       ## cuántas veces se confirmó «Salir al menú principal» (las pruebas)
var sin_partida: bool = false                   ## A1: modo «Ajustes» del menú principal (ver arriba); ponerlo ANTES de añadirlo al árbol
var en_controles: bool = false                  ## B1: se ve la pantalla Controles (acción → tecla) en vez de la lista principal
var ctrl_fila: int = 0                          ## la fila elegida de Controles: 0..N-1 acciones, N «Restaurar», N+1 «Volver»
var capturando: bool = false                    ## esperando la tecla nueva de la acción `ctrl_fila` (Escape cancela)
var aviso_controles: String = ""                ## la línea de ayuda / aviso de la pantalla Controles
var en_creditos: bool = false                  ## MS-73: se ve la pantalla de Créditos (texto con scroll; Esc o Enter vuelven)
var _panel_cred: PanelContainer
var _cred_scroll: ScrollContainer
var _panel_ctrl: PanelContainer
var _ctrl_filas: Array = []                     ## por fila de Controles: {panel, nombre, tecla}
var _ctrl_aviso: Label
var _ctrl_scroll: ScrollContainer
var _pausado_por_mi: bool = false
var _velo: ColorRect
var _centro: CenterContainer
var _panel: PanelContainer
var _tw: Tween = null
var _filas: Array = []                          ## por fila: {panel, etiqueta, valor, deslizador, ctrl}
static var _cargado: bool = false
## 22/12/2026: pantalla completa. Se guarda en `ajustes.cfg` ([pantalla] completa) y `cargar_ajustes` la aplica al arrancar; NO va en project.godot, que también heredan las pruebas y las capturas con ventana.
static var PANTALLA_COMPLETA: bool = false


const HUD_FILAS := [
	["Vida y tinta", "Siempre visibles", "Según el contexto"],
	["Objetivo de misión", "Breve en combate", "Completo", "Oculto"],
	["Nombres de hechizos", "En cada página", "Solo la elegida"],          # 22/12/2026 (Pablo): cada página lleva su nombre siempre
	["Atajos del brazal", "Al alzar la guardia", "Siempre visibles"],
	["Nombre del consumible", "Al cambiar", "Siempre visible", "Oculto"],
	["Texto del HUD", "Normal", "Grande"]
]
const HUD_CLAVES := ["vida", "objetivo", "nombres_paginas", "brazal", "consumible", "texto"]
static var hud := [0,0,0,0,0,0]
var opciones := OpcionesHud.new()

class OpcionesHud extends Control:
	var fila := 0

	func _ready() -> void:
		size = Vector2(740,548)
		visible = false
		pivot_offset = size/2
		get_viewport().size_changed.connect(colocar)
		colocar()

	func colocar() -> void:
		var vista := get_viewport_rect().size
		position = (vista-size)/2
		scale = Vector2.ONE*minf(1.0,minf(vista.x/760,vista.y/568))

	func modificar(paso: int) -> void:
		MenuPausa.hud[fila] = posmod(MenuPausa.hud[fila]+paso,MenuPausa.HUD_FILAS[fila].size()-1)
		MenuPausa.guardar_ajustes()
		Sfx.clic_menu("ui_cambiar")
		queue_redraw()

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
			var indice := floori((ev.position.y-130)/48)
			if indice>=0 and indice<6:
				fila = indice
				modificar(-1 if ev.position.x<445 else 1)
			elif ev.position.y>465:
				tecla(KEY_R if ev.position.x<370 else KEY_ESCAPE)

	func tecla(k: Key) -> void:
		match k:
			KEY_DOWN, KEY_UP:
				fila = posmod(fila + (1 if k == KEY_DOWN else -1), MenuPausa.HUD_FILAS.size())
				Sfx.clic_menu("ui_tick", -23.0)
			KEY_LEFT: modificar(-1)
			KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: modificar(1)
			KEY_R:
				MenuPausa.hud.fill(0)
				MenuPausa.guardar_ajustes()
				Sfx.clic_menu("ui_cambiar")
			KEY_ESCAPE:
				if get_parent().abierta:
					Sfx.clic_menu("ui_volver")
				hide()
				get_parent()._panel.show()
		queue_redraw()

	func _draw() -> void:
		var f := TemaInterfaz.fuente()
		var luz := Color("f5ebd6")
		var oro := Color("efd4a0")
		draw_texture_rect_region(preload("res://art/ui/morral.png"),Rect2(Vector2.ZERO,size),Rect2(1,628,624,625))
		draw_string(f,Vector2(0,66),"OPCIONES    /    INTERFAZ",1,740,14,oro)
		draw_string(f,Vector2(0,105),"Información en pantalla",1,740,30,luz)
		for i in MenuPausa.HUD_FILAS.size():
			var d: Array = MenuPausa.HUD_FILAS[i]
			var y := 130+48*i
			if i==fila:
				BolsaUI._caja(Color("506454"),oro,1,7).draw(get_canvas_item(),Rect2(54,y,632,45))
			draw_string(f,Vector2(76,y+29),d[0],0,320,18,luz)
			draw_string(f,Vector2(373,y+29),"‹     "+str(d[1+MenuPausa.hud[i]])+"     ›",1,304,18,oro)
		draw_string(f,Vector2(0,445),"La vida crítica y la guardia rota se muestran siempre.",1,740,16,luz)
		draw_string(f,Vector2(0,493),"[R]   Restablecer                         [Esc]   Volver",1,740,17,oro)



func _ready() -> void:
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _cargado:
		cargar_ajustes()
	_velo = ColorRect.new()
	_velo.color = Color(0, 0, 0, 0)
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.visible = false
	add_child(_velo)
	_centro = CenterContainer.new()
	_centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_centro.theme = TemaInterfaz.tema_pergamino()     # 2/12 (revisión de interfaz A): pergamino y cuero como el resto de menús (antes, panel oscuro)
	_centro.visible = false
	add_child(_centro)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(460.0, 0.0)
	_centro.add_child(_panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 5)      # 22/12/2026: era 8; con la fila «Pantalla completa» la lista medía 662 px y la ventana de fábrica tiene 648
	_panel.add_child(caja)
	var titulo := Label.new()
	titulo.text = "Pausa"
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", COLOR_TITULO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	for i in range(FILAS.size()):
		caja.add_child(_crear_fila(i))
		if not _fila_visible(i):
			(_filas[i]["panel"] as Control).visible = false
	if sin_partida:
		(_filas[0]["etiqueta"] as Label).text = "Volver"
	var pie := Label.new()
	pie.text = TemaInterfaz.pie([["↑↓", "elegir"], ["←→", "ajustar"], ["Enter", "aceptar"], ["Esc", "volver" if sin_partida else "continuar"]])
	pie.add_theme_font_size_override("font_size", TemaInterfaz.TAM_FUENTE_PEQUENO)
	pie.add_theme_color_override("font_color", TemaInterfaz.TINTA_SUAVE)
	pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(pie)
	Controles.registrar()
	_construir_controles()
	_construir_creditos()
	add_child(opciones)
	_refrescar()


func _exit_tree() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	if _pausado_por_mi and is_inside_tree():
		get_tree().paused = false


func _crear_fila(i: int) -> Control:
	var d: Dictionary = FILAS[i]
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var et := Label.new()
	et.text = String(d["texto"])
	et.custom_minimum_size = Vector2(190.0, 0.0)
	et.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(et)
	var reg: Dictionary = {"panel": p, "etiqueta": et, "valor": null, "deslizador": null}
	if String(d["tipo"]) == "volumen":
		var s := HSlider.new()
		s.min_value = VOL_MIN_DB
		s.max_value = VOL_MAX_DB
		s.step = 1.0
		s.focus_mode = Control.FOCUS_NONE
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.custom_minimum_size = Vector2(150.0, 20.0)
		_estilo_deslizador(s)
		s.value_changed.connect(func(v: float) -> void: _al_mover_deslizador(i, v))
		h.add_child(s)
		var val := Label.new()
		val.custom_minimum_size = Vector2(64.0, 0.0)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(val)
		reg["valor"] = val
		reg["deslizador"] = s
	elif String(d["tipo"]) == "interruptor":
		var val := Label.new()
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(val)
		reg["valor"] = val
	else:
		et.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Ratón: pasar por encima elige la fila; un clic en una fila que no es deslizador actúa.
	p.mouse_entered.connect(func() -> void: _elegir(i))
	p.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and String(FILAS[i]["tipo"]) != "volumen":
			_elegir(i, false)
			accion())
	_filas.append(reg)
	return p


func _estilo_deslizador(s: HSlider) -> void:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = TemaInterfaz.PAPEL_SOMBRA.darkened(0.12)
	fondo.set_corner_radius_all(3)
	fondo.content_margin_top = 3.0
	fondo.content_margin_bottom = 3.0
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = TemaInterfaz.AMBAR_BORDE
	relleno.set_corner_radius_all(3)
	relleno.content_margin_top = 3.0
	relleno.content_margin_bottom = 3.0
	s.add_theme_stylebox_override("slider", fondo)
	s.add_theme_stylebox_override("grabber_area", relleno)
	s.add_theme_stylebox_override("grabber_area_highlight", relleno)


## --- Datos (y lo que usan las pruebas) ---

func id_fila(i: int) -> String:
	return String((FILAS[i] as Dictionary)["id"])


## ¿Se ve la fila `i` en el modo de ahora? (con `sin_partida` faltan Reiniciar y Salir al menú).
func _fila_visible(i: int) -> bool:
	return not (sin_partida and FILAS_CON_PARTIDA.has(id_fila(i)))


## Las ids de las filas que se ven, en orden (las pruebas).
func ids_visibles() -> Array:
	var r: Array = []
	for i in range(FILAS.size()):
		if _fila_visible(i):
			r.append(id_fila(i))
	return r


func _indice(id: String) -> int:
	for i in range(FILAS.size()):
		if String((FILAS[i] as Dictionary)["id"]) == id:
			return i
	return -1


## dB del bus de una fila de volumen.
func valor_de(id: String) -> float:
	var i: int = _indice(id)
	if i < 0 or String(FILAS[i]["tipo"]) != "volumen":
		return 0.0
	return volumen_bus_de(String(FILAS[i]["bus"]))


static func volumen_bus_de(bus: String) -> float:
	if bus == Sfx3D.BUS_MUNDO or bus == Sfx3D.BUS_OCLUIDO:
		Sfx3D._asegurar_buses()
	return Sfx.volumen_bus(bus) if AudioServer.get_bus_index(bus) >= 0 or bus == Sfx.BUS_INTERFAZ else 0.0


## Fija el volumen de la fila `id` ("master", "mundo", "interfaz") como si se moviera el deslizador (aplica, guarda y refresca).
func poner_volumen(id: String, db: float) -> void:
	var i: int = _indice(id)
	if i < 0 or _filas[i]["deslizador"] == null:
		return
	(_filas[i]["deslizador"] as HSlider).value = clampf(db, VOL_MIN_DB, VOL_MAX_DB)


func _al_mover_deslizador(i: int, v: float) -> void:
	_aplicar_bus(String(FILAS[i]["bus"]), v)
	_refrescar()
	guardar_ajustes()


static func _aplicar_bus(bus: String, db: float) -> void:
	if bus == Sfx3D.BUS_MUNDO or bus == Sfx3D.BUS_OCLUIDO:
		Sfx3D._asegurar_buses()
	Sfx.fijar_volumen_bus(bus, db)


## --- Ajustes en disco ---

static func guardar_ajustes() -> bool:
	var c := ConfigFile.new()
	for d in FILAS:
		if String(d["tipo"]) == "volumen":
			c.set_value("volumen", String(d["id"]), volumen_bus_de(String(d["bus"])))
	c.set_value("sensacion", "activa", Sensacion3D.ACTIVA)
	c.set_value("pantalla", "completa", PANTALLA_COMPLETA)
	Controles.escribir(c)                          # B1: [controles] (solo lo que difiere de fábrica)
	for i in HUD_CLAVES.size():
		c.set_value("hud",HUD_CLAVES[i],hud[i])
	return c.save(RUTA_AJUSTES) == OK


## Lee `RUTA_AJUSTES` y lo aplica (buses y Sensacion3D.ACTIVA). Sin archivo no toca nada. Devuelve true si había.
static func cargar_ajustes() -> bool:
	_cargado = true
	hud.fill(0)
	var c := ConfigFile.new()
	if c.load(RUTA_AJUSTES) != OK:
		return false
	for d in FILAS:
		if String(d["tipo"]) == "volumen" and c.has_section_key("volumen", String(d["id"])):
			_aplicar_bus(String(d["bus"]), clampf(float(c.get_value("volumen", String(d["id"]))), VOL_MIN_DB, VOL_MAX_DB))
	if c.has_section_key("sensacion", "activa"):
		Sensacion3D.ACTIVA = bool(c.get_value("sensacion", "activa"))
	if c.has_section_key("pantalla", "completa"):
		PANTALLA_COMPLETA = bool(c.get_value("pantalla", "completa"))
		# Solo si hay que agrandar (en «no», la ventana se queda como esté: maximizada, por ejemplo) y nunca en las herramientas (`--script`): Pablo con pantalla completa
		# puesta no debe cambiar el tamaño de las capturas.
		if PANTALLA_COMPLETA and Engine.get_main_loop().get_script() == null:
			aplicar_pantalla()
	for i in HUD_CLAVES.size():
		hud[i] = clampi(int(c.get_value("hud",HUD_CLAVES[i],0)),0,HUD_FILAS[i].size()-2)
	Controles.leer(c)                              # B1: las teclas remapeadas valen desde el arranque
	return true


## 22/12/2026: pone la ventana en pantalla completa o en ventana según `PANTALLA_COMPLETA`. Sin ventana de verdad (headless: pruebas) no hace nada.
static func aplicar_pantalla() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if PANTALLA_COMPLETA else DisplayServer.WINDOW_MODE_WINDOWED)


## --- Abrir y cerrar ---

func abrir() -> void:
	if abierta:
		return
	if not _puede_abrir():
		return
	abierta = true
	confirmando = ""
	fila = 0
	_salir_de_controles()
	_refrescar()
	if is_inside_tree():
		get_tree().paused = true
		_pausado_por_mi = true
		Sfx.play_ui("libro_abre", DB_SONIDO)
	_animar(true)


func cerrar() -> void:
	if not abierta:
		return
	abierta = false
	confirmando = ""
	if opciones.visible:
		opciones.tecla(KEY_ESCAPE)
	_salir_de_controles()
	if _pausado_por_mi and is_inside_tree():
		get_tree().paused = false
	_pausado_por_mi = false
	if is_inside_tree():
		Sfx.play_ui("libro_cierra", DB_SONIDO)
	_animar(false)
	cerrada.emit()


## Sin otra pantalla que ya pause, sin el libro abierto y sin el lanzador apuntando (ahí Escape cancela el apuntado).
func _puede_abrir() -> bool:
	if not is_inside_tree():
		return true
	if get_tree().paused:
		return false
	if Niveles.en_curso or Niveles.entrando:
		return false                                    # 22/12/2026: pausar a mitad del fundido lo dejaba parado en negro
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	if lanz != null:
		if lanz.has_method("libro_abierto") and bool(lanz.call("libro_abierto")):
			return false
		if bool(lanz.get("modo_lanzar")):
			return false
	return true


func _animar(abre: bool) -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = null
	if not Sensacion3D.ACTIVA or not is_inside_tree():
		_velo.visible = abre
		_velo.color.a = ALFA_FONDO if abre else 0.0
		_velo.mouse_filter = Control.MOUSE_FILTER_STOP if abre else Control.MOUSE_FILTER_IGNORE
		_centro.visible = abre
		_panel.modulate.a = 1.0
		_panel.scale = Vector2.ONE
		return
	_panel.pivot_offset = _panel.size * 0.5
	if abre:
		_velo.visible = true
		_velo.mouse_filter = Control.MOUSE_FILTER_STOP
		_centro.visible = true
		_velo.color.a = 0.0
		_panel.modulate.a = 0.0
		_panel.scale = Vector2.ONE * ESCALA_CERRADO
	else:
		_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tw = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	_tw.tween_property(_panel, "scale", Vector2.ONE if abre else Vector2.ONE * ESCALA_CERRADO, T_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_panel, "modulate:a", 1.0 if abre else 0.0, T_S)
	_tw.tween_property(_velo, "color:a", ALFA_FONDO if abre else 0.0, T_S)
	if not abre:
		_tw.chain().tween_callback(_ocultar)


func _ocultar() -> void:
	if abierta:
		return
	_velo.visible = false
	_centro.visible = false
	_panel.modulate.a = 1.0
	_panel.scale = Vector2.ONE


## ¿Se ve el menú (aunque sea a medio fundido)?
func visible_ahora() -> bool:
	return _centro != null and _centro.visible


## ¿Está el tween de entrada o salida en marcha?
func animando() -> bool:
	return _tw != null and _tw.is_valid() and _tw.is_running()


## --- Elegir y actuar ---

func _elegir(i: int, sonar: bool = true) -> void:
	i = clampi(i, 0, FILAS.size() - 1)
	if i != fila:
		confirmando = ""
		fila = i
		if sonar and abierta:
			Sfx.clic_menu("ui_tick")
	_refrescar()


func mover(dir: int) -> void:
	var paso: int = 1 if dir >= 0 else -1
	var i: int = fila
	for _k in range(absi(dir)):
		i = (i + paso + FILAS.size()) % FILAS.size()
		while not _fila_visible(i):                # salta las filas ocultas del modo sin partida
			i = (i + paso + FILAS.size()) % FILAS.size()
	_elegir(i)


## ← → en un deslizador: ±PASO_DB. En una fila que no es deslizador: «no puedes». En el límite también.
func ajustar(dir: int) -> void:
	var d: Dictionary = FILAS[fila]
	if String(d["tipo"]) == "interruptor" and abierta:
		_alternar(String(d["id"]))
		return
	if String(d["tipo"]) != "volumen":
		Sfx.play_ui("no_puedes_ui")
		return
	var s: HSlider = _filas[fila]["deslizador"]
	var nuevo: float = clampf(s.value + float(dir) * PASO_DB, VOL_MIN_DB, VOL_MAX_DB)
	if is_equal_approx(nuevo, s.value):
		Sfx.play_ui("no_puedes_ui")
		return
	s.value = nuevo
	Sfx.clic_menu("ui_tick")


## Enter / clic: Continuar cierra, el interruptor se invierte, Reiniciar y Salir piden confirmación (un segundo Enter confirma), el deslizador no se acciona («no puedes»).
func accion() -> void:
	var d: Dictionary = FILAS[fila]
	match String(d["tipo"]):
		"boton":
			Sfx.play_ui("ui_equipar")
			cerrar()
		"interruptor":
			_alternar(String(d["id"]))
		"submenu":
			Sfx.play_ui("ui_equipar")
			if d.id == "hud":
				_panel.hide()
				opciones.show()
			elif String(d["id"]) == "creditos":
				abrir_creditos()
			else:
				abrir_controles()
		"volumen":
			Sfx.play_ui("no_puedes_ui")
		"peligro":
			var id: String = String(d["id"])
			if confirmando != id:
				confirmando = id
				Sfx.clic_menu("ui_tick")
				_refrescar()
				return
			Sfx.play_ui("ui_equipar")
			confirmando = ""
			if id == "reiniciar":
				_reiniciar()
			elif id == "menu":
				_salir_al_menu()
			else:
				_salir()


## Los interruptores de la lista: «sensacion» y «pantalla» (22/12/2026: antes la fila de interruptor era siempre la sensación).
func _alternar(id: String) -> void:
	if id == "pantalla":
		PANTALLA_COMPLETA = not PANTALLA_COMPLETA
		aplicar_pantalla()
	else:
		Sensacion3D.ACTIVA = not Sensacion3D.ACTIVA
	Sfx.play_ui("ui_equipar")
	guardar_ajustes()
	_refrescar()


## 22/12/2026: «Reiniciar nivel» pasa por `Niveles.entrar` (fundido y cartel «Cargando…», y espera a que el nivel sea jugable) en vez de `reload_current_scene`, que dejaba el último
## fotograma congelado 10-15 s. La escena vieja se congela y su jugadora se bloquea mientras dura el fundido. Si `entrar` no puede (otro viaje en marcha) no hace nada.
func _reiniciar() -> void:
	reinicios += 1
	if not is_inside_tree():
		return
	var arbol: SceneTree = get_tree()
	if Niveles.entrando or Niveles.en_curso:
		return
	abierta = false
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_velo.visible = false
	_centro.visible = false
	_pausado_por_mi = false
	arbol.paused = false
	var ruta: String = arbol.current_scene.scene_file_path if arbol.current_scene != null else ""
	if ruta == "":
		arbol.reload_current_scene()                  # una escena sin archivo (pruebas): como siempre
		return
	Niveles.entrar(arbol, ruta, true)


## 22/12/2026: «Salir» cierra el juego por la salida única (`PlayLog3D.cerrar_juego`): guarda antes en la ranura «auto» y escribe el resumen, igual que la X de la ventana.
func _salir() -> void:
	if is_inside_tree():
		PlayLog3D.cerrar_juego(get_tree())


## A1/A2: despausa, AUTOGUARDA en la ranura «auto» (con el árbol ya reanudado, o se difiere) y cambia a la escena del menú principal.
## 22/12/2026: con el fundido y el cartel «Cargando…» (`Niveles.entrar`, sin esperar a ninguna jugadora) y con el guardado seguro (no en el aire, nadando ni ante un jefe).
func _salir_al_menu() -> void:
	salidas_menu += 1
	if not is_inside_tree():
		return
	var arbol: SceneTree = get_tree()
	abierta = false
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_velo.visible = false
	_centro.visible = false
	_pausado_por_mi = false
	arbol.paused = false
	Partida.autoguardar_seguro(arbol, "menu")
	if Niveles.entrando or Niveles.en_curso:
		return
	Niveles.entrar(arbol, RUTA_MENU_PRINCIPAL, true, false)


## Escape con una confirmación pendiente la cancela; si no, cierra el menú.
func _escape() -> void:
	if en_creditos:
		cerrar_creditos()
		return
	if en_controles:
		if capturando:
			capturando = false
			Sfx.clic_menu("ui_tick")
			_refrescar_controles()
		else:
			cerrar_controles()
		return
	if confirmando != "":
		confirmando = ""
		Sfx.clic_menu("ui_tick")
		_refrescar()
	else:
		cerrar()


## --- B1 · Pantalla Controles: acción → tecla, Enter y pulsar una tecla para remapear, Escape cancela / vuelve, «Restaurar» las de fábrica ---

func _construir_controles() -> void:
	_panel_ctrl = PanelContainer.new()
	_panel_ctrl.custom_minimum_size = Vector2(520.0, 0.0)
	_panel_ctrl.visible = false
	_centro.add_child(_panel_ctrl)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	_panel_ctrl.add_child(caja)
	var titulo := Label.new()
	titulo.text = "Controles"
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", COLOR_TITULO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	_ctrl_scroll = ScrollContainer.new()
	_ctrl_scroll.custom_minimum_size = Vector2(0.0, 340.0)
	_ctrl_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	caja.add_child(_ctrl_scroll)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 2)
	_ctrl_scroll.add_child(lista)
	var n: int = Controles.ACCIONES.size()
	for i in range(n + 2):
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		var h := HBoxContainer.new()
		p.add_child(h)
		var nombre := Label.new()
		nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(nombre)
		var tecla := Label.new()
		tecla.custom_minimum_size = Vector2(170.0, 0.0)
		tecla.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tecla.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(tecla)
		if i < n:
			nombre.text = Controles.texto(String(Controles.ACCIONES[i]["id"]))
		elif i == n:
			nombre.text = "Restaurar teclas de fábrica"
		else:
			nombre.text = "Volver"
		p.mouse_entered.connect(func() -> void: ctrl_elegir(i))
		p.gui_input.connect(func(ev: InputEvent) -> void:
			var mb := ev as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				ctrl_elegir(i, false)
				ctrl_accion())
		lista.add_child(p)
		_ctrl_filas.append({"panel": p, "nombre": nombre, "tecla": tecla})
	_ctrl_aviso = Label.new()
	_ctrl_aviso.add_theme_font_size_override("font_size", TemaInterfaz.TAM_FUENTE_PEQUENO)
	_ctrl_aviso.add_theme_color_override("font_color", TemaInterfaz.TINTA_SUAVE)
	_ctrl_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ctrl_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ctrl_aviso.custom_minimum_size = Vector2(480.0, 36.0)
	caja.add_child(_ctrl_aviso)
	_refrescar_controles()


func abrir_controles() -> void:
	en_controles = true
	capturando = false
	ctrl_fila = 0
	aviso_controles = ""
	_panel.visible = false
	_panel_ctrl.visible = true
	_panel_ctrl.modulate.a = 1.0
	_refrescar_controles()


func cerrar_controles() -> void:
	if not en_controles:
		return
	_salir_de_controles()
	Sfx.clic_menu("ui_tick")
	_refrescar()


## Vuelve a la lista principal sin sonar (lo usan abrir, cerrar y «Volver»).
func _salir_de_controles() -> void:
	en_controles = false
	capturando = false
	en_creditos = false
	if _panel_cred != null:
		_panel_cred.visible = false
	if _panel != null:
		_panel.visible = true
	if _panel_ctrl != null:
		_panel_ctrl.visible = false


## Las acciones remapeables, N; las filas de Controles son N + «Restaurar» + «Volver».
func ctrl_total() -> int:
	return Controles.ACCIONES.size() + 2


func ctrl_elegir(i: int, sonar: bool = true) -> void:
	if capturando:
		return
	i = clampi(i, 0, ctrl_total() - 1)
	if i != ctrl_fila:
		ctrl_fila = i
		if sonar and abierta:
			Sfx.clic_menu("ui_tick")
	_refrescar_controles()


func ctrl_mover(dir: int) -> void:
	ctrl_elegir((ctrl_fila + (1 if dir >= 0 else -1) + ctrl_total()) % ctrl_total())


## Enter / clic en una fila de Controles: una acción empieza a esperar la tecla, «Restaurar» vuelve a las de fábrica, «Volver» sale.
func ctrl_accion() -> void:
	var n: int = Controles.ACCIONES.size()
	if ctrl_fila < n:
		capturando = true
		var id_c: String = String(Controles.ACCIONES[ctrl_fila]["id"])
		if Controles.admite_raton(id_c):          # 7/12: la guardia admite también un botón de ratón
			aviso_controles = "Pulsa la tecla o el botón del ratón nuevo para «%s» (Esc cancela)" % Controles.texto(id_c)
		else:
			aviso_controles = "Pulsa la tecla nueva para «%s» (Esc cancela)" % Controles.texto(id_c)
		Sfx.clic_menu("ui_tick")
	elif ctrl_fila == n:
		Controles.restaurar()
		guardar_ajustes()
		aviso_controles = "Teclas de fábrica restauradas"
		Sfx.play_ui("ui_equipar")
	else:
		Sfx.play_ui("ui_equipar")
		cerrar_controles()
		return
	_refrescar_controles()


## Llega la tecla elegida para la acción `ctrl_fila`. Una tecla que no se puede usar no la asigna y sigue esperando; una ocupada se INTERCAMBIA y suena «no_puedes».
func ctrl_asignar(codigo: int) -> void:
	var n: int = Controles.ACCIONES.size()
	if ctrl_fila >= n:
		return
	var id: String = String(Controles.ACCIONES[ctrl_fila]["id"])
	var r: Dictionary = Controles.remapear(id, codigo)
	if not bool(r["ok"]):
		Sfx.play_ui("no_puedes_ui")
		aviso_controles = "Esa tecla no se puede usar. Pulsa otra (Esc cancela)"
		_refrescar_controles()
		return
	capturando = false
	guardar_ajustes()
	if String(r["intercambio"]) != "":
		Sfx.play_ui("no_puedes_ui")
		aviso_controles = "«%s» usaba esa tecla: se han intercambiado" % Controles.texto(String(r["intercambio"]))
	else:
		Sfx.play_ui("ui_equipar")
		aviso_controles = "%s: %s" % [Controles.texto(id), Controles.nombre_tecla(codigo)]
	_refrescar_controles()


## 7/12: llega un botón de ratón mientras se espera la tecla de `ctrl_fila`. Solo lo toman las acciones que admiten ratón (la guardia); el izquierdo y la rueda no se pueden usar.
## Devuelve true si el botón se ha tomado (asignado o rechazado con aviso); false si esta acción no admite ratón (el clic sigue su camino, como antes).
func ctrl_asignar_raton(boton: int) -> bool:
	var n: int = Controles.ACCIONES.size()
	if ctrl_fila >= n:
		return false
	var id: String = String(Controles.ACCIONES[ctrl_fila]["id"])
	if not Controles.admite_raton(id) or (boton >= MOUSE_BUTTON_WHEEL_UP and boton <= MOUSE_BUTTON_WHEEL_RIGHT):
		return false                              # la rueda sigue moviendo la lista
	var r: Dictionary = Controles.remapear_raton(id, boton)
	if not bool(r["ok"]):
		Sfx.play_ui("no_puedes_ui")
		aviso_controles = "Ese botón no se puede usar (el izquierdo lanza). Pulsa otro (Esc cancela)"
		_refrescar_controles()
		return true
	capturando = false
	guardar_ajustes()
	if String(r["intercambio"]) != "":
		Sfx.play_ui("no_puedes_ui")
		aviso_controles = "«%s» usaba ese botón: se han intercambiado" % Controles.texto(String(r["intercambio"]))
	else:
		Sfx.play_ui("ui_equipar")
		aviso_controles = "%s: %s" % [Controles.texto(id), Controles.nombre_boton(boton)]
	_refrescar_controles()
	return true


## Teclas de la pantalla Controles cuando NO se espera una tecla (↑↓ eligen, Enter actúa). Devuelve true si la tecla se tomó.
func _controles_input(k: InputEventKey) -> bool:
	if not en_controles:
		return false
	match k.keycode:
		KEY_UP:
			get_viewport().set_input_as_handled()
			ctrl_mover(-1)
		KEY_DOWN:
			get_viewport().set_input_as_handled()
			ctrl_mover(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			get_viewport().set_input_as_handled()
			ctrl_accion()
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_escape()
		_:
			get_viewport().set_input_as_handled()      # el resto no hace nada aquí, pero tampoco llega al juego
	return true


func _refrescar_controles() -> void:
	if _ctrl_filas.is_empty():
		return
	var n: int = Controles.ACCIONES.size()
	for i in range(_ctrl_filas.size()):
		var reg: Dictionary = _ctrl_filas[i]
		var p: PanelContainer = reg["panel"]
		p.add_theme_stylebox_override("panel", _caja_fila(i == ctrl_fila))
		var tecla: Label = reg["tecla"]
		if i < n:
			var id: String = String(Controles.ACCIONES[i]["id"])
			tecla.text = "…" if (capturando and i == ctrl_fila) else Controles.texto_teclas(id)
			tecla.add_theme_color_override("font_color", COLOR_TITULO if (capturando and i == ctrl_fila) else (TemaInterfaz.TINTA_PERGAMINO if Controles.modificada(id) else TemaInterfaz.TINTA_SUAVE))
		else:
			tecla.text = ""
	if _ctrl_aviso != null:
		_ctrl_aviso.text = aviso_controles if aviso_controles != "" else TemaInterfaz.pie([["↑↓", "elegir"], ["Enter", "cambiar la tecla"], ["Esc", "volver"]])
	if _ctrl_scroll != null and ctrl_fila >= 0 and ctrl_fila < _ctrl_filas.size() and is_inside_tree():
		_ctrl_scroll.ensure_control_visible(_ctrl_filas[ctrl_fila]["panel"])


## --- MS-73 · Pantalla de Créditos: el texto de `RUTA_CREDITOS` con scroll (↑↓ y RePág/AvPág o la rueda), Esc o Enter vuelven ---

func _construir_creditos() -> void:
	_panel_cred = PanelContainer.new()
	_panel_cred.custom_minimum_size = Vector2(620.0, 0.0)
	_panel_cred.visible = false
	_centro.add_child(_panel_cred)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	_panel_cred.add_child(caja)
	var titulo := Label.new()
	titulo.text = "Créditos"
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", COLOR_TITULO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	_cred_scroll = ScrollContainer.new()
	_cred_scroll.custom_minimum_size = Vector2(0.0, 360.0)
	_cred_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	caja.add_child(_cred_scroll)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 4)
	_cred_scroll.add_child(lista)
	for par in lineas_creditos():
		var et := Label.new()
		et.text = String(par["texto"])
		et.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		et.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		et.custom_minimum_size = Vector2(580.0, 0.0)
		et.mouse_filter = Control.MOUSE_FILTER_PASS
		if String(par["tipo"]) == "titulo":
			et.add_theme_font_size_override("font_size", 20)
			et.add_theme_color_override("font_color", COLOR_TITULO)
		else:
			et.add_theme_font_size_override("font_size", TemaInterfaz.TAM_FUENTE_PEQUENO)
		lista.add_child(et)
	var pie := Label.new()
	pie.text = TemaInterfaz.pie([["↑↓", "desplazar"], ["Esc", "volver"]])
	pie.add_theme_font_size_override("font_size", TemaInterfaz.TAM_FUENTE_PEQUENO)
	pie.add_theme_color_override("font_color", TemaInterfaz.TINTA_SUAVE)
	pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(pie)


## Las líneas de `RUTA_CREDITOS` como [{tipo: "titulo" | "texto", texto}], sin el primer título («Créditos», ya está arriba) y sin líneas vacías.
## Sin archivo devuelve un aviso (el juego no se rompe).
static func lineas_creditos() -> Array:
	var r: Array = []
	var f := FileAccess.open(RUTA_CREDITOS, FileAccess.READ)
	if f == null:
		r.append({"tipo": "texto", "texto": "No se encuentra el archivo de créditos (nucleo/datos/creditos.txt). Se genera con tools/generar_creditos.py."})
		return r
	var primera: bool = true
	while not f.eof_reached():
		var l: String = f.get_line().strip_edges()
		if l == "":
			continue
		if l.begins_with("# "):
			if primera:
				primera = false
				continue
			r.append({"tipo": "titulo", "texto": l.substr(2)})
		else:
			primera = false
			r.append({"tipo": "texto", "texto": l})
	return r


func abrir_creditos() -> void:
	en_creditos = true
	en_controles = false
	capturando = false
	_panel.visible = false
	_panel_ctrl.visible = false
	_panel_cred.visible = true
	_panel_cred.modulate.a = 1.0
	_cred_scroll.scroll_vertical = 0


func cerrar_creditos() -> void:
	if not en_creditos:
		return
	_salir_de_controles()
	Sfx.clic_menu("ui_tick")
	_refrescar()


## Teclas de Créditos: ↑↓ y RePág/AvPág desplazan, Esc o Enter vuelven; el resto no llega al juego.
func _creditos_input(k: InputEventKey) -> void:
	get_viewport().set_input_as_handled()
	match k.keycode:
		KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER:
			cerrar_creditos()
		KEY_UP:
			_cred_scroll.scroll_vertical -= 48
		KEY_DOWN:
			_cred_scroll.scroll_vertical += 48
		KEY_PAGEUP:
			_cred_scroll.scroll_vertical -= 300
		KEY_PAGEDOWN:
			_cred_scroll.scroll_vertical += 300
		_:
			if k.is_action("pausa"):
				cerrar_creditos()


## --- Dibujo de las filas ---

func _refrescar() -> void:
	if _filas.is_empty():
		return
	for i in range(FILAS.size()):
		var d: Dictionary = FILAS[i]
		var reg: Dictionary = _filas[i]
		var elegida: bool = i == fila
		var p: PanelContainer = reg["panel"]
		p.add_theme_stylebox_override("panel", _caja_fila(elegida))
		var et: Label = reg["etiqueta"]
		match String(d["tipo"]):
			"volumen":
				var s: HSlider = reg["deslizador"]
				var db: float = volumen_bus_de(String(d["bus"]))
				s.set_value_no_signal(clampf(db, VOL_MIN_DB, VOL_MAX_DB))
				(reg["valor"] as Label).text = "%+d dB" % int(round(db))
			"interruptor":
				var activo: bool = PANTALLA_COMPLETA if String(d["id"]) == "pantalla" else Sensacion3D.ACTIVA
				(reg["valor"] as Label).text = "sí" if activo else "no"
			"peligro":
				et.text = ("¿Seguro? Enter confirma, Esc cancela" if confirmando == String(d["id"]) else String(d["texto"]))
				et.add_theme_color_override("font_color", TemaInterfaz.TINTA_PELIGRO if confirmando == String(d["id"]) else TemaInterfaz.TINTA_PERGAMINO)


## 2/12: la fila elegida en ámbar con filete (como la tienda); las demás, sin caja. Mismos márgenes en las dos para que nada salte.
func _caja_fila(elegida: bool) -> StyleBoxFlat:
	if elegida:
		return TemaInterfaz.caja_papel(TemaInterfaz.AMBAR, TemaInterfaz.AMBAR_BORDE, 2, 10, TemaInterfaz.MARGEN_X_PX)
	return TemaInterfaz.caja_papel(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 2, 10, TemaInterfaz.MARGEN_X_PX)


## --- Teclado ---

func _input(event: InputEvent) -> void:
	var mbc := event as InputEventMouseButton
	if mbc != null and mbc.pressed and abierta and en_controles and capturando:      # 7/12: un botón de ratón para la acción que lo admite (la guardia)
		if ctrl_asignar_raton(int(mbc.button_index)):
			get_viewport().set_input_as_handled()
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if abierta and opciones.visible:
		get_viewport().set_input_as_handled()
		opciones.tecla(KEY_ESCAPE if k.is_action("pausa") else k.keycode)
		return
	if abierta and en_controles and capturando:        # B1: la tecla que se pulsa es la nueva (con Ctrl o Alt puestos también: Ctrl solo se puede asignar así)
		get_viewport().set_input_as_handled()
		if k.keycode == KEY_ESCAPE:
			_escape()
		else:
			ctrl_asignar(int(k.keycode) if k.keycode != KEY_NONE else int(k.physical_keycode))
		return
	if k.alt_pressed or k.ctrl_pressed or k.meta_pressed:
		return
	if abierta and en_creditos:
		_creditos_input(k)
		return
	if not abierta:
		if k.is_action("pausa") and not sin_partida and _puede_abrir():
			get_viewport().set_input_as_handled()
			abrir()
		return
	if _controles_input(k):
		return
	if k.is_action("pausa"):
		get_viewport().set_input_as_handled()
		_escape()
		return
	match k.keycode:
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_escape()
		KEY_UP:
			get_viewport().set_input_as_handled()
			mover(-1)
		KEY_DOWN:
			get_viewport().set_input_as_handled()
			mover(1)
		KEY_LEFT:
			get_viewport().set_input_as_handled()
			ajustar(-1)
		KEY_RIGHT:
			get_viewport().set_input_as_handled()
			ajustar(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			get_viewport().set_input_as_handled()
			accion()