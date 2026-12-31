extends CanvasLayer
## Herramientas exclusivas de --fraga. Permanecen durante los cambios de escena.
const T = preload("res://nucleo/tramos_fraga.gd")
const VERSION := "LA FRAGA   /   REVISIÓN  0.3"
var visor: Label
var marca: Label
var fondo: ColorRect
var lista: ItemList
var capitulo: OptionButton
var titulo: Label
var descripcion: Label
var detalle: Label
var boton: Button
var indice := 0
var visibles: Array[int] = []
var seleccion: Array = []
var archivos: Array = []
var pendiente := false
var medir := false
var arranque := 0
var inicio := 0
var ultima_carga := 0
var anterior := 0
var ultimo_informe := 0
var muestras: Array[float] = []
var pico := 0.0
var primer_tiro := 0
var tiron := 0.0
var sesion := 0
var menu: Node
var reloj_previo := 10.0

func _ready() -> void:
	layer = 93
	process_mode = Node.PROCESS_MODE_ALWAYS
	arranque = Time.get_ticks_msec()
	marca = _texto(self,"",15,"efd294")
	marca.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	marca.offset_left = 18
	marca.offset_top = -34
	marca.offset_bottom = -8
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marca.add_theme_constant_override("outline_size",5)
	visor = _texto(self,"",15,"f3e7cc")
	visor.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	visor.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	visor.offset_left = -304
	visor.offset_right = -12
	visor.offset_top = 12
	visor.add_theme_stylebox_override("normal",_caja("101d20ef",12))
	visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visor.hide()
	_montar()
	_refrescar_marca()

func en_menu(n: Node) -> void:
	menu = n
	if not archivos.is_empty():
		Partida.nueva()
		Partida.carpeta = archivos[0]
		Partida.ruta_flags_v1 = archivos[1]
		Partida.ruta_misiones_v1 = archivos[2]
		Partida.ranura_actual = archivos[3]
		archivos.clear()
		CicloDia3D.HORA = reloj_previo
	seleccion = []
	pendiente = false
	if marca: _refrescar_marca()

func _refrescar_marca() -> void:
	marca.text = VERSION + "    ·    F6  Rendimiento" if seleccion.is_empty() else "ENSAYO   /   "+String(seleccion[1])+"    ·    F6  Rendimiento"
	marca.visible = not seleccion.is_empty() or is_instance_valid(menu)

func _caja(color: String, margen: int) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = Color(color)
	c.set_corner_radius_all(8)
	c.set_content_margin_all(margen)
	return c

func _texto(p: Node, t: String, tam: int, color: String) -> Label:
	var et := Label.new()
	et.text = t
	et.add_theme_font_size_override("font_size",tam)
	et.add_theme_color_override("font_color",Color(color))
	p.add_child(et)
	return et

func _boton(p: Node, t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size.y = 42
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal",_caja("285246",8))
	b.add_theme_stylebox_override("hover",_caja("396e59",8))
	b.pressed.connect(cb)
	p.add_child(b)
	return b

func _montar() -> void:
	fondo = ColorRect.new()
	fondo.color = Color("10191a")
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	fondo.hide()
	var margen := MarginContainer.new()
	fondo.add_child(margen)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left","right","top","bottom"]: margen.add_theme_constant_override("margin_"+lado,25)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",14)
	margen.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var cab := _texto(h,"Selector de tramos",29,"f5e5c4")
	cab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boton(h,"  Volver   ·   Esc  ",cerrar)
	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation",20)
	columnas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(columnas)
	var izq := VBoxContainer.new()
	izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	izq.size_flags_stretch_ratio = 1.15
	columnas.add_child(izq)
	capitulo = OptionButton.new()
	for i in T.GRUPOS.size(): capitulo.add_item("%02d   /   %s"%[i+1,T.GRUPOS[i]])
	capitulo.custom_minimum_size.y = 44
	capitulo.add_theme_font_size_override("font_size",19)
	capitulo.item_selected.connect(_grupo)
	izq.add_child(capitulo)
	lista = ItemList.new()
	lista.add_theme_stylebox_override("panel",_caja("152828",8))
	lista.add_theme_stylebox_override("selected",_caja("34614e",3))
	lista.add_theme_stylebox_override("selected_focus",_caja("34614e",3))
	lista.add_theme_constant_override("v_separation",12)
	lista.add_theme_font_size_override("font_size",16)
	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lista.item_selected.connect(_seleccionar)
	lista.item_activated.connect(func(i:int): _seleccionar(i); iniciar())
	izq.add_child(lista)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",_caja("1b3331",20))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columnas.add_child(panel)
	var der := VBoxContainer.new()
	der.add_theme_constant_override("separation",12)
	panel.add_child(der)
	detalle = _texto(der,"",15,"cdb57c")
	titulo = _texto(der,"",24,"fff2d6")
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto(der,"GRIMORIO AL ENTRAR",14,"9bd4b2")
	descripcion = _texto(der,"",17,"f1ecd9")
	descripcion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	descripcion.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var aviso := _texto(der,"Cada ensayo empieza de cero. Tu partida de revisión queda aparte. Para cambiar de tramo, vuelve al menú principal.",15,"c1d5c6")
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boton = _boton(der,"Iniciar ensayo   →",iniciar)
	_texto(v,"←  →   Cambiar mapa      ↑  ↓   Elegir sala      Enter   Jugar      Esc   Volver",14,"c6b994")

func abrir() -> void:
	if not is_instance_valid(menu) or Niveles.entrando: return
	menu.set_process_input(false)
	fondo.show()
	visor.hide()
	_grupo(T.SALAS[indice][0],indice)

func cerrar() -> void:
	fondo.hide()
	visor.visible = medir
	lista.release_focus()
	if is_instance_valid(menu): menu.set_process_input(true)

func _grupo(g: int, mantener := -1) -> void:
	capitulo.select(g)
	visibles.clear()
	lista.clear()
	for i in T.SALAS.size():
		if T.SALAS[i][0]==g:
			visibles.append(i)
			lista.add_item("  %02d   %s"%[visibles.size(),T.SALAS[i][1]])
	var fila := maxi(0,visibles.find(mantener))
	lista.select(fila)
	_seleccionar(fila)
	lista.grab_focus()
	lista.ensure_current_is_visible.call_deferred()

func _seleccionar(i: int) -> void:
	indice = visibles[i]
	var s: Array = T.SALAS[indice]
	detalle.text = "%s    /    %02d de %02d"%[T.GRUPOS[s[0]].to_upper(),i+1,visibles.size()]
	titulo.text = s[1]
	var extra := ""
	var notas := {
		"esclusa":"El farol está en movimiento. El puente empieza recogido.",
		"peso":"Junto a la roca. El puente y la placa están sin activar.",
		"noria":"La línea de piedra y la vía llegan al mismo freno.",
		"ritual":"Saco y encargo de los guardias",
		"jefe0":"Presentación completa antes del combate",
		"jefe1":"Primer asalto sin repetir la presentación",
		"jefe2":"Reintento desde la segunda fase",
		"jefe3":"Reintento desde la tercera fase"
	}
	extra = notas.get(s[5],"")
	if s[4]>=11: extra = "Grimorio y Brazal"+(" · Permiso" if s[4]==12 else "")
	elif s[4]==10: extra = "Canouro vencido · Legado sin recoger"
	elif String(s[5]).begins_with("hoja"): extra = "Hojas anteriores leídas"
	elif String(s[1]).contains("cofre") or s[1] in ["Cofre de Muro","Tintero de Haz"]: extra = "Recompensa sin recoger"
	elif String(s[1]).contains("prueba"): extra = "Glifo aprendido · Puzle por resolver"
	descripcion.text = "Fuego   /   %d huecos\n%s\n\n%s"%[3 if s[4]>=3 else 2,T.libro(s),extra]

func iniciar() -> void:
	if not fondo.visible or Niveles.entrando or Niveles.en_curso or not is_instance_valid(menu):return
	var s: Array = T.SALAS[indice]
	var ruta := Niveles.escena_de(T.mapa(s))
	if not ResourceLoader.exists(ruta):
		descripcion.text = "No se encuentra el mapa de esta sala."
		return
	archivos = [Partida.carpeta,Partida.ruta_flags_v1,Partida.ruta_misiones_v1,Partida.ranura_actual]
	reloj_previo = CicloDia3D.HORA
	CicloDia3D.HORA = 10.0 if s[4]<9 else (7.0 if s[4]>=10 else 22.0)
	sesion += 1
	Partida.carpeta = "user://ensayos_fraga/%d_%d_%d/"%[OS.get_process_id(),Time.get_ticks_usec(),sesion]
	Partida.ruta_flags_v1 = Partida.carpeta+"flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta+"misiones.json"
	T.preparar(s)
	seleccion = s
	pendiente = true
	cerrar()
	_refrescar_marca()
	menu.call("_ir_a",ruta)

func colocar_si_procede(mundo: Node) -> void:
	if not pendiente or not is_instance_valid(mundo) or mundo.get("nivel")!=T.mapa(seleccion):return
	pendiente = false
	T.colocar(mundo,seleccion)
	PlayLog.event("ensayo_fraga",{"tramo":seleccion[1],"indice":indice})

func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo or e.alt_pressed or e.ctrl_pressed:return
	if e.keycode == KEY_F6 and not fondo.visible:
		medir = not medir
		ultimo_informe = -1000
		visor.visible = medir and not fondo.visible
	elif fondo.visible and e.keycode==KEY_ESCAPE: cerrar()
	elif fondo.visible and e.keycode in [KEY_LEFT,KEY_RIGHT]:
		_grupo(posmod(capitulo.selected+(1 if e.keycode==KEY_RIGHT else -1),T.GRUPOS.size()))
	else: return
	get_viewport().set_input_as_handled()

func _tiro(_elemento: String,_forma: String,_cantidad: int) -> void:
	if primer_tiro==0: primer_tiro = Time.get_ticks_usec()

func _process(_dt: float) -> void:
	var ahora := Time.get_ticks_usec()
	var ms := ahora/1000
	if Niveles.entrando or Niveles.en_curso:
		if inicio==0: inicio=ms
		anterior=0
		return
	if inicio>0:
		ultima_carga = ms-inicio
		inicio=0
		pico=0
		tiron=0
		primer_tiro=0
		muestras.clear()
		_refrescar_marca()
		var l := get_tree().get_first_node_in_group("spellcaster")
		if l and not l.is_connected("lanzado",_tiro): l.connect("lanzado",_tiro)
		if get_tree().get_first_node_in_group("spellcaster") != null:
			PlayLog.event("revision_carga",{"ms":ultima_carga,"menu_ms":arranque,"version":VERSION,"ensayo":not seleccion.is_empty()})
		print("FRAGA ",VERSION," · transición ",ultima_carga," ms")
	if anterior>0 and not get_tree().paused:
		var dt := (ahora-anterior)/1000.0
		muestras.append(dt)
		pico=maxf(pico,dt)
		if primer_tiro>0 and ahora-primer_tiro<1000000: tiron=maxf(tiron,dt)
	anterior=ahora
	if ms-ultimo_informe<500:return
	ultimo_informe=ms
	if muestras.size()>0 and medir:
		muestras.sort()
		visor.text = "%s   ·   F6\n%d FPS     P95  %.1f ms\nPico del mapa   %.1f ms\nPrimer hechizo   %s\nMenú   %.1f s    Carga   %.1f s"%[VERSION,Engine.get_frames_per_second(),muestras[int(.95*muestras.size())],pico,"%.1f ms"%tiron if primer_tiro else "—",arranque/1000.0,ultima_carga/1000.0]
	muestras.clear()

