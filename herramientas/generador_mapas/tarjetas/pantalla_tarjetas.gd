extends Control
## La pantalla de TARJETAS del generador (la abre abrir_nivel.gd): arriba el grafo del nivel, abajo la sala elegida y las notas, a la izquierda el inventario de lo que
## se puede resolver con los hechizos del nivel. Es otra cara de la herramienta de siempre: todo lo guarda en la receta y los retoques de `ui` (generador_mapas_ui.gd),
## con su mismo deshacer, su mismo «Exportar» y su mismo mapa. El icono de ajustes enseña la herramienta completa.
##
## Un cambio que dejaría el mapa con errores no se hace: se prueba antes en un generador aparte y se dice por qué.
## Las notas viven en la receta (`nota` en la sala, `notas` en el nivel): el generador ignora esas claves y viajan dentro del .txt del mapa.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const EditorRecorrido = preload("res://herramientas/generador_mapas/editor_recorrido.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Niveles_ = preload("res://nucleo/niveles.gd")
const Objetos_ = preload("res://nucleo/objetos.gd")
const Iconos = preload("res://herramientas/generador_mapas/tarjetas/iconos_tarjetas.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Recompensas = preload("res://herramientas/generador_mapas/tarjetas/recompensas.gd")
const BotonIcono = preload("res://herramientas/generador_mapas/tarjetas/boton_icono.gd")
const Lienzo = preload("res://herramientas/generador_mapas/tarjetas/lienzo_tarjetas.gd")
const DibujoSala = preload("res://herramientas/generador_mapas/tarjetas/dibujo_sala.gd")
const Inventario = preload("res://herramientas/generador_mapas/tarjetas/inventario_tarjetas.gd")
const TIPOS_NUEVOS: Array = ["puzle", "combate", "tesoro", "lugar", "jefe", "libre"]
const TOPE_RECOLOCAR_MS: int = 6000
const CLAVE_RUNAS: String = "runas_inventario"
const TURQUESA: Color = Color("3fb8a5")
const VIOLETA: Color = Color("9a6fd0")

var ui: Control = null
var ed: Control = null
var lienzo: Lienzo
var inventario: Inventario
var dibujo: DibujoSala
var cofre_sel: String = ""            ## id de la pieza cofre elegida ("nuevo" = se está añadiendo otro)
var mano_sel: int = -1                ## el enemigo elegido en el dibujo (número en `ui._anadidos`; -1 = ninguno)
var _todos_enemigos: bool = false
var _info: Dictionary = {}            ## id de nodo → datos de su tarjeta
var _visto: Dictionary = {}           ## el último `ui._mapa` enseñado
var _detalle: VBoxContainer
var _nota: TextEdit
var _nota_de: String = ""
var _notas: TextEdit
var _guardado: Variant = null          ## el mapa tal como está en disco (o recién abierto)
var _avisos: VBoxContainer
var _titulo: Label
var _estado: Label
var _punto: Control
var _color_punto: Color = Iconos.BIEN
var _b_deshacer: Button
var _b_rehacer: Button
var _menu: PopupPanel
var _t_nota: Timer


func montar(p_ui: Control) -> void:
	ui = p_ui
	ed = ui._editor
	ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_construir()
	ui._deshacer.clear()                                       # deshacer no va más atrás del nivel recién abierto
	ui._rehacer.clear()
	ui._ref = ui._foto()
	inventario.estilo = String(ui._par.get("estilo", ""))
	inventario.runas = _runas_nivel()
	var volver: Button = Button.new()
	volver.text = "◂ Tarjetas"
	volver.pressed.connect(func() -> void: visible = true)
	ui._pie.add_child(volver)
	ui._pie.move_child(volver, 0)
	refrescar()
	_guardado = ui._mapa
	lienzo.encajar.call_deferred()


## Los hechizos con que se filtra el inventario: los elegidos aquí; si no, los que se tienen al llegar en la ruta de la demo; si no, los del mapa.
func _runas_nivel() -> Array:
	var r: Variant = _receta().get(CLAVE_RUNAS)
	if r is Array:
		return (r as Array).duplicate()
	var nivel: String = String(ui._par.get("nombre", ""))
	if Niveles_.en_ruta(nivel):
		var h: Dictionary = Niveles_.hechizos_ruta(nivel)
		return Array(h["sellos"]) + Array(h["glifos"])
	return Array(Generador.runas_de(ui._par))


# =====================================================================================================================
#  Construcción
# =====================================================================================================================

func _panel(color: Color, titulo: String, cuerpo: Control) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Iconos.PANEL
	s.border_color = color
	s.border_width_top = 3
	s.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if titulo == "":
		p.add_child(cuerpo)
		return p
	var v: VBoxContainer = VBoxContainer.new()
	v.add_child(_texto(titulo, 12, Iconos.TENUE))
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cuerpo)
	p.add_child(v)
	return p


func _texto(t: String, tam: int, col: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", col)
	return l


func _construir() -> void:
	var fondo: ColorRect = ColorRect.new()
	fondo.color = Iconos.FONDO
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var todo: VBoxContainer = VBoxContainer.new()
	todo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	todo.add_theme_constant_override("separation", 8)
	add_child(todo)
	# --- barra
	var barra: HBoxContainer = HBoxContainer.new()
	todo.add_child(barra)
	_titulo = _texto("", 20, Iconos.TEXTO)
	barra.add_child(_titulo)
	_punto = Control.new()
	_punto.custom_minimum_size = Vector2(26, 26)
	_punto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_punto.draw.connect(func() -> void: _punto.draw_circle(Vector2(13, 13), 7.0, _color_punto, true, -1.0, true))
	barra.add_child(_punto)
	_estado = _texto("", 14, Iconos.TENUE)
	_estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estado.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_estado.mouse_filter = Control.MOUSE_FILTER_PASS
	barra.add_child(_estado)
	_b_deshacer = BotonIcono.crear("deshacer", "plano", "Deshacer (Ctrl+Z)", _deshacer.bind(false))
	_b_rehacer = BotonIcono.crear("rehacer", "plano", "Rehacer (Ctrl+Y)", _deshacer.bind(true))
	barra.add_child(_b_deshacer)
	barra.add_child(_b_rehacer)
	barra.add_child(BotonIcono.crear("encajar", "plano", "Ver el nivel entero", func() -> void: lienzo.encajar()))
	barra.add_child(BotonIcono.crear("guardar", "plano", "Guardar (en Resultados/conceptos; no toca el nivel del juego)", guardar))
	barra.add_child(BotonIcono.crear("compartir", "plano", "Guardar y abrir la carpeta, para enviarlo", compartir))
	var pr: Button = BotonIcono.crear("probar", "plano", "Guardar y jugarlo (en una copia: el nivel del juego no se toca)", _probar)
	pr.color = Iconos.BIEN
	barra.add_child(pr)
	barra.add_child(BotonIcono.crear("ajustes", "plano", "La herramienta completa, con todas sus opciones", func() -> void: visible = false))
	# --- cuerpo: inventario | (grafo / (detalle | notas))
	var cuerpo: HBoxContainer = HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 8)
	todo.add_child(cuerpo)
	inventario = Inventario.new()
	inventario.elegido.connect(_del_inventario)
	inventario.runas_cambiadas.connect(_cambiar_runas)
	var pi: PanelContainer = _panel(Iconos.COLOR["puzle"], "", inventario)
	pi.size_flags_horizontal = Control.SIZE_FILL
	cuerpo.add_child(pi)
	var der: VSplitContainer = VSplitContainer.new()
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(der)
	lienzo = Lienzo.new()
	lienzo.custom_minimum_size.y = 200
	lienzo.tarjeta.connect(elegir)
	lienzo.enlace.connect(elegir_enlace)
	lienzo.mas_en_enlace.connect(func(i: int) -> void: _menu_tipo(func(t: String) -> void: anadir("enlace", i, t, "")))
	lienzo.mas_en_tarjeta.connect(func(id: String) -> void: _menu_tipo(func(t: String) -> void: anadir("rama", id, t, "")))
	lienzo.soltado.connect(_soltado)
	lienzo.a_sala.connect(func(id: String, que: Dictionary) -> void:
		if que.has("mueve"):
			mover_a_sala(int(que["mueve"]), id)
		else:
			anadir_enemigo(id, String(que["enemigo"])))
	lienzo.sala_soltada.connect(func(id: String, donde: String, que: Variant) -> void:
		if donde == "tarjeta":
			intercambiar(id, String(que))
		else:
			mover_sala(id, donde, que))
	lienzo.nada.connect(func() -> void: elegir(""))
	var pg: PanelContainer = _panel(Iconos.MAL, "", lienzo)
	pg.size_flags_stretch_ratio = 1.15
	der.add_child(pg)
	var abajo: HBoxContainer = HBoxContainer.new()
	abajo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	abajo.add_theme_constant_override("separation", 8)
	der.add_child(abajo)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	dibujo = DibujoSala.new()
	dibujo.custom_minimum_size = Vector2(240, 160)
	dibujo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dibujo.cofre_tocado.connect(func(id: String) -> void:
		cofre_sel = id
		mano_sel = -1
		_rehacer_detalle())
	dibujo.tocado.connect(func(i: int) -> void:
		mano_sel = i
		_rehacer_detalle())
	dibujo.soltado.connect(func(que: Dictionary, c: Vector2i) -> void:
		if que.has("mueve"):
			mover(int(que["mueve"]), c)
		else:
			anadir_enemigo(lienzo.sel, String(que["enemigo"]), c))
	fila.add_child(dibujo)
	var sc: ScrollContainer = ScrollContainer.new()
	sc.custom_minimum_size.x = 430
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fila.add_child(sc)
	_detalle = VBoxContainer.new()
	_detalle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_detalle)
	var pd: PanelContainer = _panel(VIOLETA, "", fila)
	pd.size_flags_stretch_ratio = 2.2
	abajo.add_child(pd)
	var sn: ScrollContainer = ScrollContainer.new()
	sn.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var vn: VBoxContainer = VBoxContainer.new()
	vn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sn.add_child(vn)
	_nota = _caja_nota("Nota de esta sala…")
	vn.add_child(_nota)
	_notas = _caja_nota("Apuntes del nivel…")
	vn.add_child(_notas)
	_avisos = VBoxContainer.new()
	vn.add_child(_avisos)
	abajo.add_child(_panel(TURQUESA, "COMENTARIOS Y APUNTES", sn))
	_t_nota = Timer.new()
	_t_nota.one_shot = true
	_t_nota.wait_time = 1.0
	_t_nota.timeout.connect(guardar_notas)
	add_child(_t_nota)
	_menu = PopupPanel.new()
	var sm: StyleBoxFlat = StyleBoxFlat.new()
	sm.bg_color = Iconos.TARJETA
	sm.border_color = Iconos.TENUE
	sm.set_border_width_all(1)
	sm.set_corner_radius_all(6)
	sm.set_content_margin_all(8)
	_menu.add_theme_stylebox_override("panel", sm)
	add_child(_menu)


func _caja_nota(hueco: String) -> TextEdit:
	var t: TextEdit = TextEdit.new()
	t.placeholder_text = hueco
	t.custom_minimum_size.y = 72
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.text_changed.connect(func() -> void: _t_nota.start())
	t.focus_exited.connect(guardar_notas)
	return t


# =====================================================================================================================
#  Refrescar
# =====================================================================================================================

func _process(_d: float) -> void:
	if ui != null and visible and not ui._sucio and not is_same(_visto, ui._mapa):
		refrescar()


func _receta() -> Dictionary:
	return ui._receta_actual()


func nodo(id: String) -> Dictionary:
	for n in _receta().get("nodos", []):
		if String(n["id"]) == id:
			return n
	return {}


## La sala del mapa de un nodo ({} si el mapa no la tiene: con errores no se levanta entero).
static func sala_de(m: Dictionary, id: String) -> Dictionary:
	for s in m.get("salas", []):
		if String(s.get("nodo", "")) == id:
			return s
	return {}


## Los cofres de una sala: [{id, calidad, claves, c}].
func cofres_de(id: String) -> Array:
	var s: Dictionary = sala_de(ui._mapa, id)
	var res: Array = []
	if s.is_empty():
		return res
	for pid in ui._lineas_id:
		var l: Dictionary = ui._lineas_id[pid]
		if String(l["pieza"]) == "cofre" and (s["rect"] as Rect2i).has_point(l["c"]):
			res.append({"id": String(pid), "calidad": DibujoSala.calidad(l["claves"]), "claves": l["claves"], "c": l["c"]})
	return res


## Los cofres puestos a mano de una sala, en orden (para `Recompensas.clave`).
func _puestos(cofres: Array) -> Array:
	return cofres.map(func(c: Dictionary) -> String: return c["id"]).filter(func(c: String) -> bool: return c.begins_with("cofre_m"))


## Lo elegido para cada cofre del mapa: {id de pieza: {cal, da}}.
func _pedidos() -> Dictionary:
	var res: Dictionary = (ui._mapa.get("sin_cofre", {}) as Dictionary).duplicate()        # los que ya se han borrado de este mapa (la copia para jugar aún los trae)
	for n in _receta()["nodos"]:
		var ped: Dictionary = n.get("cofres", {})
		if ped.is_empty():
			continue
		var cofres: Array = cofres_de(String(n["id"]))
		for c in cofres:
			var k: String = Recompensas.clave(c["id"], _puestos(cofres))
			if ped.has(k):
				res[c["id"]] = ped[k]
	return res


## Escribe en el mapa recién generado las recompensas elegidas (ver recompensas.gd).
func _aplicar_recompensas() -> void:
	var ped: Dictionary = _pedidos()
	var cie: Array = _cierres_jefe(ui._mapa["lineas"])
	if ped.is_empty() and cie.is_empty():
		return
	var l: Array = Recompensas.en_lineas(ui._mapa["lineas"], ped) + cie
	ui._mapa["lineas"] = PackedStringArray(l) if ui._mapa["lineas"] is PackedStringArray else l
	var sin: Dictionary = {}
	for cid in ped:
		if String(ped[cid]["da"]) == Recompensas.QUITADO:
			sin[cid] = ped[cid]
	if not sin.is_empty():
		ui._mapa["sin_cofre"] = sin
		ui._mapa["objetos"] = (ui._mapa["objetos"] as Array).filter(func(o: Dictionary) -> bool: return not sin.has(String(o["id"])))
	ui._calcular_iconos()


## Los cerrojos que el generador no pone: el elemental no cierra su sala (allí `jefe_elemental` va sin cerrojo) y la puerta «se abre al vencer» salía abierta.
## Una línea de pieza y otra de puzle por cada puerta pedida; [] si no falta ninguna.
func _cierres_jefe(lineas: Variant) -> Array:
	var res: Array = []
	for u in _receta()["uniones"]:
		if String(u.get("cierre", "")) != "cerrojo":
			continue
		var quien: String = String(u.get("abre", "")) if String(u.get("abre", "")) != "" else String(u["de"])
		var sj: Dictionary = sala_de(ui._mapa, quien)
		var otra: Dictionary = sala_de(ui._mapa, String(u["a"]) if quien == String(u["de"]) else String(u["de"]))
		if sj.is_empty() or otra.is_empty():
			continue
		var r: Rect2i = sj["rect"]
		var de: String = "%d,%d..%d,%d" % [r.position.x, r.position.y, r.end.x - 1, r.end.y - 1]
		var vigia: String = ""
		var flag: String = ""
		var cerrada: bool = false
		for l in lineas:
			var t: PackedStringArray = String(l).split(" ", false)
			if t.size() > 4 and t[1] == "pieza" and t[3] == "vigia" and t.has("de=" + de):
				vigia = t[2]
				for x in t:
					if x.begins_with("flag="):
						flag = x.trim_prefix("flag=")
			elif t.size() > 4 and t[1] == "pieza" and t[3] == "cerrojo" and t.has("sala=" + de):
				cerrada = true
		if cerrada or vigia == "" or flag == "":
			continue
		var celdas: Array = []
		for pu in ui._mapa["puertas"]:
			if (pu["salas"] as Array).has(int(sj["id"])) and (pu["salas"] as Array).has(int(otra["id"])):
				celdas.append("%d,%d" % [pu["c"].x, pu["c"].y])
		if celdas.is_empty():
			continue
		var pid: String = vigia.trim_suffix("_vigia") + "_salida"
		var c0: PackedStringArray = String(celdas[0]).split(",")
		res.append("; pieza %s cerrojo %s %s celdas=%s sala=%s hasta=%s" % [pid, c0[0], c0[1], "+".join(PackedStringArray(celdas)), de, flag])
		res.append("; puzle %s_abre cuando=%s.todos_derrotados hace=%s.abrir" % [pid, vigia, pid])
	return res


func refrescar() -> void:
	_aplicar_recompensas()
	_visto = ui._mapa
	var r: Dictionary = _receta()
	var cat: Dictionary = Catalogo.todos()
	_info = {}
	inventario.usadas = {}
	for n in r["nodos"]:
		var id: String = String(n["id"])
		var pl: String = String(n.get("plantilla", ""))
		var s: Dictionary = sala_de(ui._mapa, id)
		var puesta: String = pl if pl != "" else String(s.get("catalogo", ""))
		var t: String = String(n.get("tipo", "libre"))
		if t == "puzle" and cat.has(puesta) and Catalogo.es_combate(cat[puesta]):
			t = "combate"
		var tit: String = String(n.get("titulo", ""))
		if tit == "":
			tit = String(cat[puesta]["titulo"]) if cat.has(puesta) else String(Iconos.NOMBRE.get(t, id))
		_info[id] = {"tipo": t, "titulo": tit, "sala": s, "nota": String(n.get("nota", "")), "plantilla": puesta, "enemigos": enemigos_de(s),
			"cofres": cofres_de(id).map(func(c: Dictionary) -> String: return c["calidad"])}
		if puesta != "":
			inventario.usadas[puesta] = true
	if not _info.has(lienzo.sel):
		lienzo.sel = ""
	lienzo.poner(r, _info, ui._mapa, ui._lineas_id)
	_titulo.text = String(ui._par.get("titulo_nivel", "")) if String(ui._par.get("titulo_nivel", "")) != "" else String(ui._par.get("nombre", ""))
	_b_deshacer.disabled = ui._deshacer.is_empty()
	_b_rehacer.disabled = ui._rehacer.is_empty()
	_refrescar_inventario()
	_rehacer_detalle()
	_rehacer_notas()


func _refrescar_inventario() -> void:
	inventario.abre_puerta = false
	for u in _receta()["uniones"]:
		if lienzo.sel != "" and String(u.get("abre", "")) == lienzo.sel and String(u.get("cierre", "")) == "barrera":
			inventario.abre_puerta = true
	inventario.refrescar()


func decir(t: String, col: Color = Iconos.TENUE) -> void:
	_estado.text = t.replace("\n", " ")
	_estado.tooltip_text = t
	_estado.add_theme_color_override("font_color", col)


func elegir(id: String) -> void:
	guardar_notas()
	lienzo.sel = id
	lienzo.sel_enlace = -1
	cofre_sel = ""
	mano_sel = -1
	if id != "":
		var t: String = _info[id]["tipo"]
		if Inventario.CLASES.has(t):
			inventario.clase = t
	lienzo.queue_redraw()
	_refrescar_inventario()
	_rehacer_detalle()
	_rehacer_notas()


func elegir_enlace(i: int) -> void:
	elegir("")
	lienzo.sel_enlace = i
	_rehacer_detalle()


# =====================================================================================================================
#  Detalle de la sala (o del paso) elegida
# =====================================================================================================================

func _fila() -> HFlowContainer:
	var f: HFlowContainer = HFlowContainer.new()
	_detalle.add_child(f)
	return f


func _rehacer_detalle() -> void:
	for ch in _detalle.get_children():
		_detalle.remove_child(ch)
		ch.queue_free()
	var id: String = lienzo.sel
	dibujo.visible = id != ""
	if lienzo.sel_enlace >= 0:
		_detalle_enlace(lienzo.enlaces[lienzo.sel_enlace])
		return
	if id == "":
		_detalle.add_child(_texto("Toca una sala para verla.\nArrástrala a un + para moverla, o sobre otra para cambiarlas de sitio.\nToca una línea para cerrarla con una puerta.\nEl + añade una sala.", 15, Iconos.TENUE))
		return
	var d: Dictionary = _info[id]
	var cofres: Array = cofres_de(id)
	if cofre_sel != "nuevo" and not cofres.any(func(c: Dictionary) -> bool: return c["id"] == cofre_sel):
		cofre_sel = ""
		for cal in Recompensas.ORDEN:                                 # de entrada, el más valioso
			for c in cofres:
				if c["calidad"] == cal:
					cofre_sel = String(c["id"])
	dibujo.anadidos = ui._anadidos
	dibujo.sel = mano_sel
	dibujo.poner(ui._mapa, ui._lineas_id, d["sala"], cofre_sel)
	var cab: HBoxContainer = HBoxContainer.new()
	_detalle.add_child(cab)
	var nombre: LineEdit = LineEdit.new()
	nombre.text = d["titulo"]
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre.add_theme_font_size_override("font_size", 17)
	var poner_nombre: Callable = func(_t: String = "") -> void:
		if nombre.text.strip_edges() != String(_info.get(id, {}).get("titulo", nombre.text)):
			renombrar(id, nombre.text.strip_edges())
	nombre.text_submitted.connect(poner_nombre)
	nombre.focus_exited.connect(poner_nombre)
	cab.add_child(nombre)
	if d["tipo"] == "inicio" or d["tipo"] == "salida":
		_detalle.add_child(_texto("%s %s" % ["Vuelve a" if d["tipo"] == "inicio" else "Lleva a", String(nodo(id).get("a", "")).get_slice(":", 0)], 14, Iconos.TENUE))
	else:
		cab.add_child(BotonIcono.crear("borrar", "plano", "Quitar esta sala (las de detrás se unen a la de delante)", borrar.bind(id), 34.0))
		var f: HFlowContainer = _fila()
		for t in TIPOS_NUEVOS:
			var b: Button = BotonIcono.crear(t, "medallon", Iconos.NOMBRE[t], cambiar_tipo.bind(id, t), 38.0, Iconos.CORTO[t])
			b.custom_minimum_size.x = 62
			b.elegido = d["tipo"] == t
			f.add_child(b)
	_detalle_enemigos(id)
	_detalle_recompensa(id, cofres)


## Los enemigos: un clic añade uno; se arrastran por el dibujo para moverlos. El número es cuántos hay puestos a mano en la sala.
func _detalle_enemigos(id: String) -> void:
	_detalle.add_child(_texto("ENEMIGOS", 12, Iconos.TENUE))
	var cuantos: Dictionary = {}
	var s: Dictionary = _info[id]["sala"]
	for a in ui._anadidos:
		if String(a["que"]) == "enemigo" and not s.is_empty() and (s["rect"] as Rect2i).has_point(a["c"]):
			cuantos[String(a["tipo"])] = int(cuantos.get(String(a["tipo"]), 0)) + 1
	var tipos: Array = tipos_enemigo()
	for t in cuantos:
		if not tipos.has(t):
			tipos.append(t)
	var f: HFlowContainer = _fila()
	for t in tipos:
		var b: Button = BotonIcono.crear("", "plano", "%s\nClic: añadir uno. También se arrastra a una casilla o a otra sala." % String(Generador.ENEMIGOS[t]["titulo"]), anadir_enemigo.bind(id, t), 40.0, Iconos.nombre_enemigo(t))
		b.enemigo = t
		b.lineas = 2
		b.custom_minimum_size = Vector2(76, 74)
		b.cuenta = int(cuantos.get(t, 0))
		b.elegido = mano_sel >= 0 and mano_sel < (ui._anadidos as Array).size() and ui._anadidos[mano_sel]["tipo"] == t
		f.add_child(b)
	f.add_child(BotonIcono.crear("menos" if _todos_enemigos else "mas", "plano", "Solo los del bioma" if _todos_enemigos else "Ver todos los enemigos", func() -> void:
		_todos_enemigos = not _todos_enemigos
		_rehacer_detalle(), 34.0))
	if mano_sel >= 0 and mano_sel < (ui._anadidos as Array).size() and String(ui._anadidos[mano_sel]["que"]) == "enemigo":
		f.add_child(BotonIcono.crear("borrar", "plano", "Quitar el enemigo elegido (Supr)", quitar_enemigo, 34.0))


## Los que se ofrecen: el gatopedro y los del bioma del nivel; con el +, todos.
func tipos_enemigo() -> Array:
	if _todos_enemigos:
		return Array(Generador.ORDEN_ENEMIGOS)
	var res: Array = ["gatopedro"]
	for fila in Generador.ENEMIGOS_POR_BIOMA[Generador.bioma_enemigos(ui._par)]:
		for t in (["guerrero", "arquero"] if fila[0] == "goblin" else [String(fila[0])]):
			res.append(t)
	return res


## Cuántos enemigos hay en una sala (los puestos a mano y los del generador o el puzle).
func enemigos_de(s: Dictionary) -> int:
	if s.is_empty():
		return 0
	return DibujoSala.piezas_en(ui._mapa, ui._lineas_id, s["rect"]).filter(func(p: Dictionary) -> bool: return DibujoSala.es_enemigo(ui._mapa, p["id"], p["tipo"])).size()


## La recompensa: los cofres de la sala, su rareza (cada una con su contorno) y lo que dan.
func _detalle_recompensa(id: String, cofres: Array) -> void:
	_detalle.add_child(_texto("RECOMPENSA", 12, Iconos.TENUE))
	if cofres.size() > 1 or (cofre_sel == "nuevo" and not cofres.is_empty()):
		var fc: HFlowContainer = _fila()
		for c in cofres:
			var bc: Button = BotonIcono.crear(c["calidad"], "cofre", _da_dicho(c["claves"]), func() -> void:
				cofre_sel = c["id"]
				_rehacer_detalle(), 44.0)
			bc.elegido = c["id"] == cofre_sel
			fc.add_child(bc)
	var actual: Dictionary = {}
	for c in cofres:
		if c["id"] == cofre_sel:
			actual = c
	var clase: String = clase_cofre(cofre_sel)
	var f: HFlowContainer = _fila()
	for cal in Recompensas.ORDEN:
		var b: Button = BotonIcono.crear(cal, "cofre", "Cofre %s" % String(Recompensas.TITULO[cal]).to_lower(), poner_calidad.bind(id, cal), 56.0, Recompensas.TITULO[cal])
		b.elegido = actual.get("calidad", "") == cal
		f.add_child(b)
	if clase == "anadido" or es_cofre_jefe(cofre_sel):
		f.add_child(BotonIcono.crear("borrar", "plano", "Quitar este cofre", quitar_cofre, 34.0))
	if not actual.is_empty():
		f.add_child(BotonIcono.crear("mas", "plano", "Otro cofre en esta sala", func() -> void:
			cofre_sel = "nuevo"
			_rehacer_detalle(), 34.0))
		var fp: HFlowContainer = _fila()
		for p in premios_de(actual):
			var bp: Button = BotonIcono.crear("tesoro", "plano", p["titulo"], poner_premio.bind(id, p["premio"]), 46.0, p["corto"])
			bp.lineas = 2
			bp.custom_minimum_size = Vector2(100, 82)
			bp.textura = p["icono"]
			bp.que = "oro" if String(p["corto"]).begins_with("Oro") else "tesoro"
			bp.giro = PI / 2.0 if p["premio"] == "glifo:haz" else 0.0
			bp.elegido = p["elegido"]
			fp.add_child(bp)


## De quién es un cofre: "anadido" (puesto a mano), "plantilla" (de un puzle), "fijo" (tesoro, llave, jefe, campamento: no se
## quita) o "".
func clase_cofre(cid: String) -> String:
	if cid == "" or cid == "nuevo":
		return ""
	if cid.begins_with("cofre_m"):
		return "anadido"
	if cid.begins_with("cat"):
		return "plantilla"
	return "fijo"


func es_cofre_jefe(cid: String) -> bool:
	return cid.begins_with("jefe") and cid.ends_with("_cofre")


func _da_dicho(claves: Dictionary) -> String:
	var t: String = String(ui._da_dicho(String(claves.get("da", "")))) if String(claves.get("da", "")) != "" else ""
	if String(claves.get("glifo", "")) != "":
		t = "glifo «%s»" % Sigils.nombre_visible(String(claves["glifo"])) + (" + " + t if t != "" else "")
	return t


## Los premios que se pueden elegir para un cofre: [{premio, titulo, corto, icono, elegido}].
func premios_de(c: Dictionary) -> Array:
	var claves: Dictionary = c["claves"]
	var glifo: String = String(claves.get("glifo", ""))
	var ahora: String = "glifo:" + glifo if glifo != "" else String(claves.get("da", ""))
	var res: Array = []
	for q in Recompensas.PREMIOS[c["calidad"]]:
		var t: String = "Glifo «%s»" % Sigils.nombre_visible(String(q).substr(6)) if String(q).begins_with("glifo:") else _da_dicho({"da": q})
		res.append({"premio": q, "titulo": t, "corto": _corto(q), "icono": _icono_premio(q), "elegido": q == ahora})
	if not Recompensas.PREMIOS[c["calidad"]].has(ahora) and _da_dicho(claves) != "":
		res.push_front({"premio": "=", "titulo": "Lo que da ahora: " + _da_dicho(claves), "corto": _corto(ahora), "icono": _icono_premio(ahora), "elegido": true})
	return res


static func _principal(premio: String) -> String:
	var mejor: String = premio.get_slice("+", 0)
	for t in premio.split("+", false):                         # lo que no es oro ni pociones es lo que cuenta
		if not String(t).begins_with("oro") and not String(t).begins_with("pocion"):
			mejor = String(t)
	return mejor


func _corto(premio: String) -> String:
	var t: PackedStringArray = _principal(premio).split(":")
	if t[0] == "glifo":
		return Sigils.nombre_visible(t[1]).capitalize()
	if t[0] == "tabla":
		return "Al azar"
	var n: String = "Oro" if t[0] == "oro" else String(Objetos_.nombre(t[0]))
	return n + (" ×%s" % t[1] if t.size() > 1 and t[1] != "1" else "")


func _icono_premio(premio: String) -> Texture2D:
	var t: PackedStringArray = _principal(premio).split(":")
	if t[0] == "glifo":
		return Inventario._textura_runa(t[1])
	return Objetos_.icono(t[0], 64.0)


func _detalle_enlace(e: Dictionary) -> void:
	_detalle.add_child(_texto("%s  →  %s" % [_info[e["de"]]["titulo"], _info[e["a"]]["titulo"]], 17, Iconos.TEXTO))
	var f: HFlowContainer = _fila()
	for c in ["", "barrera", "cerrojo", "llave", "precipicio"]:
		var b: Button = BotonIcono.crear(c if c != "" else "libre_paso", "medallon", Iconos.NOMBRE[c], poner_cierre.bind(e, c, ""), 48.0, ["Libre", "Puzle", "Combate", "Llave", "Precipicio"][["", "barrera", "cerrojo", "llave", "precipicio"].find(c)])
		b.elegido = e["cierre"] == c
		f.add_child(b)
	if e["cierre"] != "barrera":
		return
	_detalle.add_child(_texto("LA ABRE", 12, Iconos.TENUE))
	var f2: HFlowContainer = _fila()
	for id in abridores():
		var b2: Button = BotonIcono.crear("puzle", "medallon", _info[id]["titulo"], poner_cierre.bind(e, "barrera", id), 44.0, _info[id]["titulo"])
		b2.custom_minimum_size.x = 150
		b2.elegido = e["abre"] == id
		f2.add_child(b2)


## Las salas con un puzle que puede abrir una puerta.
func abridores() -> Array:
	var cat: Dictionary = Catalogo.todos()
	return _info.keys().filter(func(id: String) -> bool:
		var pl: String = String(nodo(id).get("plantilla", ""))
		return cat.has(pl) and Inventario.es_activador(cat[pl]))


# =====================================================================================================================
#  Notas y avisos
# =====================================================================================================================

func _rehacer_notas() -> void:
	var id: String = lienzo.sel
	_nota.visible = id != ""
	if _nota_de != id or not _nota.has_focus():
		_nota_de = id
		var t: String = String(nodo(id).get("nota", "")) if id != "" else ""
		if _nota.text != t:
			_nota.text = t
	if not _notas.has_focus() and _notas.text != String(_receta().get("notas", "")):
		_notas.text = String(_receta().get("notas", ""))
	for ch in _avisos.get_children():
		_avisos.remove_child(ch)
		ch.queue_free()
	var errores: Array = Array(ui._mapa.get("errores", PackedStringArray()))
	for e in ed.validacion()["errores"]:
		if not errores.has(e):
			errores.append(e)
	var avisos: Array = _avisos_propios()
	for a in ui._mapa.get("avisos", []):
		if not _es_de_pasillo(String(a)):
			avisos.append([String(a), ""])
	for e in errores:
		_linea_aviso(EditorRecorrido.dicho_sin_nodo(String(e), "sala"), Iconos.MAL, _culpable(String(e)))
	for a in avisos:
		_linea_aviso(EditorRecorrido.dicho_sin_nodo(a[0], "sala"), Iconos.AVISO, a[1] if a[1] != "" else _culpable(a[0]))
	for k in _info:                                            # las notas de las demás salas, a mano
		if String(_info[k]["nota"]) != "" and k != id:
			_linea_aviso("%s: %s" % [_info[k]["titulo"], _info[k]["nota"]], TURQUESA, k)
	_color_punto = Iconos.MAL if not errores.is_empty() else (Iconos.AVISO if not avisos.is_empty() else Iconos.BIEN)
	_punto.tooltip_text = "%d errores: el nivel no se puede guardar" % errores.size() if not errores.is_empty() else ("%d avisos (abajo a la derecha)" % avisos.size() if not avisos.is_empty() else "Todo bien")
	_punto.queue_redraw()


## Los puzles que piden un hechizo que el nivel no tiene.
func _avisos_propios() -> Array:
	var res: Array = []
	var cat: Dictionary = Catalogo.todos()
	for id in _info:
		var pl: String = _info[id]["plantilla"]
		if cat.has(pl) and not Catalogo.se_puede(cat[pl], inventario.runas):
			res.append(["«%s» no se resuelve con los hechizos del nivel (pide %s)." % [_info[id]["titulo"], Catalogo.necesita_dicho(cat[pl])], id])
	return res


## Un aviso de cámara («Sala de 5×2 en 13,46: la cámara…») de un pasillo no dice nada útil aquí: sigue en la herramienta completa.
func _es_de_pasillo(t: String) -> bool:
	if not t.contains("la cámara tendrá que"):
		return false
	var xy: PackedStringArray = t.get_slice(" en ", 1).get_slice(":", 0).split(",")
	for s in ui._mapa["salas"]:
		if xy.size() == 2 and (s["rect"] as Rect2i).position == Vector2i(xy[0].to_int(), xy[1].to_int()):
			var id: String = String(s.get("nodo", ""))
			return id == "" or String(_info[id]["tipo"]) == "pasillo"
	return false


func _culpable(t: String) -> String:
	for id in _info:
		if t.contains("«%s»" % id):
			return id
	return ""


func _linea_aviso(t: String, col: Color, id: String) -> void:
	for k in _info:                                            # en pantalla, el nombre de la sala y no su id
		t = t.replace("«%s»" % k, "«%s»" % _info[k]["titulo"])
	var h: HBoxContainer = HBoxContainer.new()
	var p: Control = Control.new()
	p.custom_minimum_size = Vector2(16, 20)
	p.draw.connect(func() -> void: p.draw_circle(Vector2(7, 11), 5.0, col, true, -1.0, true))
	h.add_child(p)
	var l: Label = _texto(t, 13, Iconos.TEXTO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.max_lines_visible = 3
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.tooltip_text = t
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(l)
	if id != "" and _info.has(id) and _info[id]["tipo"] != "pasillo":
		h.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		h.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				elegir.call_deferred(id))
	_avisos.add_child(h)


func guardar_notas() -> void:
	_t_nota.stop()
	if ui == null:
		return
	var r: Dictionary = _receta().duplicate(true)
	var cambia: bool = false
	for n in r["nodos"]:
		if String(n["id"]) == _nota_de and String(n.get("nota", "")) != _nota.text:
			cambia = true
			_poner_o_quitar(n, "nota", _nota.text)
	if String(r.get("notas", "")) != _notas.text:
		cambia = true
		_poner_o_quitar(r, "notas", _notas.text)
	if cambia:
		ed._aplicar(r, "escribir una nota")
		ui._regenerar()


static func _poner_o_quitar(d: Dictionary, k: String, v: String) -> void:
	if v.strip_edges() == "":
		d.erase(k)
	else:
		d[k] = v


func renombrar(id: String, t: String) -> void:
	ed.cambiar_nodo(id, "titulo", t)
	ui._regenerar()


# =====================================================================================================================
#  Cambios del grafo
# =====================================================================================================================

## Aplica una receta nueva. Primero la prueba en un generador aparte: si el mapa sale con errores (y antes no los tenía), no se hace y se dice por qué.
## Lo que iba con cada sala (cofres y enemigos puestos a mano, retoques de piezas) sigue a su sala, por el id de su nodo; lo de una sala borrada se va con ella.
func aplicar(r: Dictionary, que: String, olvidar: String = "") -> bool:
	if ui._sucio:
		ui._regenerar()
	var vieja: Dictionary = _receta()
	var pares: Dictionary = EditorRecorrido.pares_entre(vieja, r)
	var par: Dictionary = (ui._par as Dictionary).duplicate(true)
	par["receta"] = r
	# 1 · las claves por pieza de plantilla (cats<nº de sala>_…) cambian de número con su sala.
	var movidas: Dictionary = {}                                # id de pieza nuevo → [id de nodo, casilla relativa]
	for k in ["piezas_mano", "premios"]:
		if not par.get(k) is Dictionary:
			continue
		var nuevo: Dictionary = {}
		for pid in par[k]:
			var sala: int = _sala_de_pieza(String(pid))
			if sala < 0:
				nuevo[pid] = par[k][pid]
			elif pares.has(sala) and String(vieja["nodos"][sala]["id"]) != olvidar:
				var nid: String = "cats%d%s" % [int(pares[sala]), String(pid).substr(("cats%d" % sala).length())]
				var v: Variant = par[k][pid]
				if v is Dictionary and (v as Dictionary).has("en"):
					v = (v as Dictionary).duplicate(true)
					var s0: Dictionary = ui._mapa["salas"][sala]
					movidas[nid] = [String(vieja["nodos"][sala]["id"]), Vector2i(int(v["en"][0]), int(v["en"][1])) - (s0["rect"] as Rect2i).position]
					v.erase("en")
				nuevo[nid] = v
		if nuevo.is_empty():
			par.erase(k)
		else:
			par[k] = nuevo
	# 2 · dónde está cada cosa puesta a mano: en qué sala y en qué casilla de ella.
	var anclas: Array = []
	for a in ui._anadidos:
		var id_a: String = ""
		var rel: Vector2i = Vector2i.ZERO
		for s in ui._mapa["salas"]:
			if (s["rect"] as Rect2i).has_point(a["c"]) and String(s.get("nodo", "")) != "":
				id_a = String(s["nodo"])
				rel = (a["c"] as Vector2i) - (s["rect"] as Rect2i).position
				break
		anclas.append([id_a, rel])
	# 3 · la prueba.
	var prueba: Dictionary = Generador.new().generar(par.duplicate(true), {}, {}, ui._puzles, {}, [], [], {})
	var errs: PackedStringArray = PackedStringArray(prueba["errores"])
	var semilla: int = int(par["semilla"])
	var vuelta: int = 0
	var t0: int = Time.get_ticks_msec()
	while not errs.is_empty() and _es_de_sitio(errs) and Time.get_ticks_msec() - t0 < TOPE_RECOLOCAR_MS:
		# No cabe así: se le abre sitio (ver `_abrir_sitio`) y se prueba otra colocación (otra semilla).
		_abrir_sitio(r, par, errs, vuelta)
		vuelta += 1
		par["semilla"] = int(par["semilla"]) + 1
		prueba = Generador.new().generar(par.duplicate(true), {}, {}, ui._puzles, {}, [], [], {})
		errs = PackedStringArray(prueba["errores"])
	var recolocado: bool = errs.is_empty() and int(par["semilla"]) != semilla
	if not errs.is_empty() and (ui._mapa["errores"] as PackedStringArray).is_empty():
		var motivo: String = EditorRecorrido.dicho_sin_nodo(errs[0], "sala")
		for k2 in _info:
			motivo = motivo.replace("«%s»" % k2, "«%s»" % _info[k2]["titulo"])
		if errs[0].contains("al agrandarla tropieza"):
			motivo = "el puzle de «%s» ocupa la sala de lado a lado y cerraría el paso. Prueba con otro." % errs[0].get_slice("«", 1).get_slice("»", 0)
			for k3 in _info:
				motivo = motivo.replace("«%s»" % k3, "«%s»" % _info[k3]["titulo"])
		elif _es_de_sitio(errs):
			motivo = "no hay sitio alrededor. Prueba a meter la sala en otro punto o a quitar un ramal cercano."
		elif errs[0].contains("no es un puzle cuya plantilla acabe en activador"):
			motivo = "esa sala abre una puerta y tiene que llevar un puzle que la abra (los que llevan candado en el inventario)."
		decir("No se puede %s: %s" % [que, motivo], Iconos.AVISO)
		return false
	# 4 · de verdad.
	ui._plano = {}
	ed.plano_fijado = false
	ed.sel_nodo = ""
	ed.sel_union = -1
	if not ed._aplicar(r, que):
		return false
	if recolocado:
		ui._par["semilla"] = par["semilla"]
		ui._poner_control("semilla", par["semilla"])
		ui._par["pasillos"] = par["pasillos"]
		ui._poner_control("pasillos", par["pasillos"])
	for nid in movidas:
		var s2: Dictionary = sala_de(prueba, movidas[nid][0])
		if not s2.is_empty():
			var c2: Vector2i = (s2["rect"] as Rect2i).position + (movidas[nid][1] as Vector2i)
			par["piezas_mano"][nid]["en"] = [c2.x, c2.y]
	for k in ["piezas_mano", "premios"]:
		ui._poner_par(k, par.get(k, {}))
	var quedan: Array = []
	var numero: Dictionary = {}
	for i in range(anclas.size()):
		var a2: Dictionary = (ui._anadidos[i] as Dictionary).duplicate(true)
		if anclas[i][0] != "":
			var s3: Dictionary = sala_de(prueba, anclas[i][0])
			if s3.is_empty() and not _tiene_nodo(r, anclas[i][0]):
				continue
			if not s3.is_empty():
				var rc: Rect2i = s3["rect"]
				a2["c"] = rc.position + (anclas[i][1] as Vector2i).clamp(Vector2i.ZERO, rc.size - Vector2i.ONE)
		numero["a%d" % i] = "a%d" % quedan.size()
		quedan.append(a2)
	ui._anadidos = quedan
	var aps: Array = []
	for ap in ui._apariciones:
		var cof: String = String(ap["cofre"])
		if cof.begins_with("a") and cof.substr(1).is_valid_int():
			if not numero.has(cof):
				continue
			cof = numero[cof]
		var ens: Array = []
		for e in ap["enemigos"]:
			if not String(e).substr(1).is_valid_int():
				ens.append(e)
			elif numero.has(String(e)):
				ens.append(numero[String(e)])
		if not ens.is_empty():
			aps.append({"cofre": cof, "enemigos": ens})
	ui._apariciones = aps
	ui._regenerar()
	ui._actualizar_candado()
	var cruces: Callable = func(x: Dictionary) -> int: return (x["nodos"] as Array).filter(func(n: Dictionary) -> bool: return String(n["id"]).begins_with("cruce")).size()
	if cruces.call(r) > cruces.call(vieja):
		decir("He puesto un cruce: ahí no cabían todas las salas que colgaban de la misma.")
	else:
		decir("El mapa se ha recolocado para que quepa todo." if recolocado else "")
	return true


## ¿Todos los errores son de que una sala no cabe donde toca (o se ha quedado pequeña para su puzle)?
static func _es_de_sitio(errs: PackedStringArray) -> bool:
	return Array(errs).all(func(e: String) -> bool: return e.contains("no cabe junto a") or e.contains("al agrandarla tropieza"))


## Cambia la receta `r` (la que se está probando, la misma que `par["receta"]`) para que quepa lo que ha fallado:
##   · una sala que se queda pequeña para su puzle nace más grande (`tam`);
##   · dos salas que no caben juntas se separan: primero con más pasillos en todo el mapa; si no basta, la sala de la que cuelga crece (más pared donde abrir puertas),
##     y si tampoco, con un pasillo fijo entre ellas, cada vez más largo (en la pantalla sigue siendo una línea).
static func _abrir_sitio(r: Dictionary, par: Dictionary, errs: PackedStringArray, vuelta: int) -> void:
	for e in errs:
		if e.contains("al agrandarla tropieza"):
			var i: int = e.get_slice("(sala ", 1).get_slice(")", 0).to_int()
			var mide: PackedStringArray = e.get_slice("la plantilla mide ", 1).get_slice(" y la sala", 0).split(" × ")
			var sala: PackedStringArray = e.get_slice("y la sala ", 1).get_slice(";", 0).split(" × ")
			if i < (r["nodos"] as Array).size() and mide.size() == 2 and sala.size() == 2:
				if vuelta >= 4:
					continue                                       # ya ha crecido: no es de tamaño (el puzle ocupa la sala de lado a lado)
				r["nodos"][i]["tam"] = [maxi(sala[0].to_int(), mide[0].to_int() + 2), maxi(sala[1].to_int(), mide[1].to_int() + 2)]
			continue
		par["pasillos"] = maxi(int(par.get("pasillos", 0)), 70)
		if vuelta < 2:
			continue
		var x: String = e.get_slice("«", 1).get_slice("»", 0)
		var y: String = e.get_slice("«", 2).get_slice("»", 0)
		var ancla: String = y
		if _tipo_nodo(r, y) == "pasillo":
			for u0 in r["uniones"]:
				if String(u0["a"]) == y:
					ancla = String(u0["de"])
		var e_ancla: Dictionary = Catalogo.todos().get(String(_nodo_de(r, ancla).get("plantilla", "")), {})
		if not (e_ancla.get("bocas", []) as Array).is_empty() or vuelta == 8:
			_poner_cruce(r, ancla)
		for n0 in r["nodos"]:
			if String(n0["id"]) == ancla and not ["pasillo", "lugar"].has(String(n0["tipo"])):
				var base: Vector2i = Vector2i(6, 6)
				var pl: String = String(n0.get("plantilla", ""))
				if Catalogo.todos().has(pl):
					base = Vector2i(int(Catalogo.todos()[pl]["ancho"]) + 2, int(Catalogo.todos()[pl]["alto"]) + 2)
				var ya: Array = n0.get("tam", [base.x, base.y])
				n0["tam"] = [clampi(int(ya[0]) + 2, base.x, maxi(int(ya[0]), base.x + 6)), clampi(int(ya[1]) + 2, base.y, maxi(int(ya[1]), base.y + 6))]
		if vuelta < 4:
			continue
		for u in (r["uniones"] as Array).duplicate():
			var a: String = String(u["de"])
			var b: String = String(u["a"])
			if (a == x and b == y) or (a == y and b == x):
				if _tipo_nodo(r, a) == "pasillo" or _tipo_nodo(r, b) == "pasillo":
					for n1 in r["nodos"]:                          # ya hay un pasillo: se alarga para salir de lo apretado
						if [a, b].has(String(n1["id"])) and String(n1["tipo"]) == "pasillo":
							n1["tam"] = [mini(int((n1.get("tam", [5, 2]) as Array)[0]) + 3, 20), 2]
					continue
				var n: int = 1
				while _tiene_nodo(r, "pas%d" % n):
					n += 1
				(r["nodos"] as Array).append({"id": "pas%d" % n, "tipo": "pasillo"})
				u["a"] = "pas%d" % n
				(r["uniones"] as Array).append({"de": "pas%d" % n, "a": b})


## Un puzle con una sola salida no puede tener dos salas detrás: se le pone un cruce (sala vacía) y las de detrás cuelgan de él. Sin dos salas detrás no hace nada.
static func _poner_cruce(r: Dictionary, id: String) -> void:
	var padre: Dictionary = {}
	var cola: Array = []
	for n in r["nodos"]:
		if String(n.get("tipo", "")) == "inicio":
			cola.append(String(n["id"]))
			padre[String(n["id"])] = ""
	var detras: Array = []
	while not cola.is_empty():
		var x: String = cola.pop_front()
		for u in r["uniones"]:
			var y: String = String(u["a"]) if String(u["de"]) == x else (String(u["de"]) if String(u["a"]) == x else "")
			if y != "" and not padre.has(y):
				padre[y] = x
				cola.append(y)
				if x == id:
					detras.append(u)
	if detras.size() < 2:
		return
	var n2: int = 1
	while _tiene_nodo(r, "cruce%d" % n2):
		n2 += 1
	var cruce: String = "cruce%d" % n2
	for u in detras:
		u["de" if String(u["de"]) == id else "a"] = cruce
	(r["nodos"] as Array).append({"id": cruce, "tipo": "libre", "titulo": "Cruce", "tam": [6, 6]})
	(r["uniones"] as Array).append({"de": id, "a": cruce})


static func _nodo_de(r: Dictionary, id: String) -> Dictionary:
	for n in r["nodos"]:
		if String(n["id"]) == id:
			return n
	return {}


static func _tipo_nodo(r: Dictionary, id: String) -> String:
	return String(_nodo_de(r, id).get("tipo", ""))


static func _tiene_nodo(r: Dictionary, id: String) -> bool:
	return (r["nodos"] as Array).any(func(n: Dictionary) -> bool: return String(n["id"]) == id)


static func _sala_de_pieza(pid: String) -> int:
	if not pid.begins_with("cats"):
		return -1
	var n: String = pid.substr(4).get_slice("_", 0)
	return n.to_int() if n.is_valid_int() else -1


## El menú de tipos (medallones) junto al ratón.
func _menu_tipo(al_elegir: Callable) -> void:
	for ch in _menu.get_children():
		_menu.remove_child(ch)
		ch.queue_free()
	var h: HBoxContainer = HBoxContainer.new()
	for t in TIPOS_NUEVOS:
		h.add_child(BotonIcono.crear(t, "medallon", Iconos.NOMBRE[t], func() -> void:
			_menu.hide()
			al_elegir.call(t), 48.0, Iconos.CORTO[t]))
	_menu.add_child(h)
	_menu.reset_size()
	_menu.popup(Rect2i(Vector2i(lienzo.get_screen_position() + lienzo._sobre) + Vector2i(-40, 18), Vector2i.ZERO))


## Los campos de un nodo para un tipo y una plantilla ("" = la elige el generador).
func _campos(tipo: String, pl: String) -> Dictionary:
	var cat: Dictionary = Catalogo.todos()
	if pl != "":
		return {"tipo": "jefe" if Generador.JEFES.has(pl) else ("lugar" if Catalogo.es_lugar(cat[pl]) else "puzle"), "plantilla": pl}
	if tipo == "lugar":
		for id in cat:
			if Catalogo.es_lugar(cat[id]) and inventario.vale(cat[id]) and not inventario.usadas.has(id):
				return {"tipo": "lugar", "plantilla": String(id)}
	if tipo == "jefe":
		return {"tipo": "jefe", "plantilla": "jefe_golem" if inventario.estilo == "cueva" else "jefe_elemental"}
	return {"tipo": tipo}


## Añade una sala: `donde` = "enlace" (en medio del enlace `que`) o "rama" (colgando de la tarjeta `que`). Nace unida. Devuelve su id ("" si no se ha podido).
func anadir(donde: String, que: Variant, tipo: String, pl: String) -> String:
	var r: Dictionary = _receta().duplicate(true)
	var nd: Dictionary = _campos(tipo, pl)
	var n: int = 1
	while _tiene_nodo(r, "%s%d" % [nd["tipo"], n]):
		n += 1
	var id: String = "%s%d" % [nd["tipo"], n]
	nd["id"] = id
	(r["nodos"] as Array).append(nd)
	_enganchar(r, id, donde, r["uniones"][(lienzo.enlaces[int(que)]["uniones"] as Array).back()] if donde == "enlace" else {}, String(lienzo.enlaces[int(que)]["a"]) if donde == "enlace" else String(que))
	_soltar_imposibles(r)
	_poner_runas_si_hace_falta(pl)
	if not aplicar(r, "añadir la sala"):
		return ""
	refrescar()
	elegir(id)
	if pl == "" and nd["tipo"] == "puzle":
		decir("Sala añadida con un puzle al azar. Elige otro en el inventario de la izquierda.")
	return id


## Une la sala `id` al grafo: "rama" = cuelga de `ref`; "enlace" = en medio de la unión `u`, delante de `ref` (el cierre se queda delante de la sala).
static func _enganchar(r: Dictionary, id: String, donde: String, u: Dictionary, ref: String) -> void:
	if donde == "rama":
		(r["uniones"] as Array).append({"de": ref, "a": id})
		return
	u["de"] = String(u["a"]) if String(u["de"]) == ref else String(u["de"])
	u["a"] = id
	(r["uniones"] as Array).append({"de": id, "a": ref})


## Suelta la sala `id` del grafo: las de detrás se unen a la de delante y la puerta que había delante sigue ahí. Devuelve los ids que sobran (los pasillos que llevaban a ella).
func _sacar(r: Dictionary, id: String) -> Dictionary:
	var padre: String = ""
	var fuera: Dictionary = {}
	var quitar: Array = []
	var cierre: Dictionary = {}
	for e in lienzo.enlaces:
		if e["a"] == id and padre == "":
			padre = e["de"]
			quitar = e["uniones"]
			if e["cierre"] != "":
				cierre = r["uniones"][e["k_cierre"]]
	for k in quitar:
		for x in [String(r["uniones"][k]["de"]), String(r["uniones"][k]["a"])]:
			if x != padre and x != id:
				fuera[x] = true
	var us: Array = []
	var primera: bool = true
	for k in range((r["uniones"] as Array).size()):
		if quitar.has(k):
			continue
		var u: Dictionary = r["uniones"][k]
		if String(u["de"]) == id or String(u["a"]) == id:
			u["a"] = String(u["a"]) if String(u["de"]) == id else String(u["de"])
			u["de"] = padre
			if primera and String(u.get("cierre", "")) == "" and not cierre.is_empty():
				u["cierre"] = cierre["cierre"]
				if cierre.has("abre"):
					u["abre"] = cierre["abre"]
			primera = false
		us.append(u)
	r["uniones"] = us
	r["nodos"] = (r["nodos"] as Array).filter(func(n: Dictionary) -> bool: return not fuera.has(String(n["id"])))
	return fuera


func borrar(id: String) -> bool:
	var r: Dictionary = _receta().duplicate(true)
	_sacar(r, id)
	r["nodos"] = (r["nodos"] as Array).filter(func(n: Dictionary) -> bool: return String(n["id"]) != id)
	for u in r["uniones"]:
		if String(u.get("abre", "")) == id:                            # lo que abría ya no está: el paso queda libre
			u.erase("abre")
			u.erase("cierre")
	_soltar_imposibles(r)
	if not aplicar(r, "quitar la sala"):
		return false
	elegir_nada_y_refrescar()
	return true


## Lleva una sala, con todo lo que tiene, a otro punto del grafo: "enlace" (en medio del enlace `que`) o "rama" (colgando de la tarjeta `que`).
func mover_sala(id: String, donde: String, que: Variant) -> bool:
	if not _movible(id):
		return false
	var r: Dictionary = _receta().duplicate(true)
	var u: Dictionary = {}
	var ref: String = String(que) if donde == "rama" else ""
	if donde == "enlace":
		var e: Dictionary = lienzo.enlaces[int(que)]
		if e["de"] == id or e["a"] == id:                              # ya está ahí
			return false
		u = r["uniones"][(e["uniones"] as Array).back()]
		ref = String(e["a"])
	elif ref == id or lienzo.enlaces.any(func(e2: Dictionary) -> bool: return e2["de"] == ref and e2["a"] == id):
		return false
	_sacar(r, id)
	_enganchar(r, id, donde, u, ref)
	return _acabar_mover(r, id, "mover ahí la sala")


## Cambia dos salas de sitio entre sí. Las puertas se quedan donde están; si las dos salas pueden abrirlas, cada una abre la de su sitio nuevo.
func intercambiar(a: String, b: String) -> bool:
	if a == b or not _movible(a) or not _movible(b):
		return false
	var r: Dictionary = _receta().duplicate(true)
	var otro: Dictionary = {a: b, b: a}
	var campos: Array = ["de", "a"]
	if abridores().has(a) and abridores().has(b):
		campos.append("abre")
	for u in r["uniones"]:
		for c in campos:
			if otro.has(String(u.get(c, ""))):
				u[c] = otro[String(u[c])]
	return _acabar_mover(r, a, "cambiar esas salas de sitio")


func _acabar_mover(r: Dictionary, id: String, que: String) -> bool:
	var libres: int = _soltar_imposibles(r)
	if not aplicar(r, que):
		return false
	refrescar()
	var dicho: String = _estado.text
	elegir(id)
	decir("Una puerta ha quedado libre: la sala que la abría está ahora detrás de ella." if libres > 0 else dicho, Iconos.AVISO if libres > 0 else Iconos.TENUE)
	return true


func _movible(id: String) -> bool:
	if not _info.has(id) or ["inicio", "salida"].has(_info[id]["tipo"]):
		decir("La entrada y la salida no se mueven.", Iconos.AVISO)
		return false
	return true


## Deja libres los pasos cuya puerta ya no se puede abrir (lo que la abre queda detrás, no hay quien la abra…). Devuelve cuántos.
static func _soltar_imposibles(r: Dictionary) -> int:
	var n: int = 0
	for _i in range((r["uniones"] as Array).size()):
		var mal: int = -1
		for u in Generador.analizar_receta(r)["uniones"]:
			if not bool(u["ok"]) and String(u["cierre"]) != "" and mal < 0:
				mal = int(u["k"])
		if mal < 0:
			break
		(r["uniones"][mal] as Dictionary).erase("cierre")
		(r["uniones"][mal] as Dictionary).erase("abre")
		n += 1
	return n


func elegir_nada_y_refrescar() -> void:
	lienzo.sel = ""
	cofre_sel = ""
	_nota_de = ""
	_nota.text = ""
	refrescar()


func cambiar_tipo(id: String, tipo: String) -> bool:
	if _info[id]["tipo"] == tipo:
		return false
	return _cambiar_contenido(id, _campos(tipo, ""), "cambiar la sala")


func poner_plantilla(id: String, pl: String) -> bool:
	if ["inicio", "salida"].has(_info[id]["tipo"]):
		decir("La entrada y la salida no llevan puzle: ponlo en otra sala o arrástralo a un +.", Iconos.AVISO)
		return false
	_poner_runas_si_hace_falta(pl)
	return _cambiar_contenido(id, _campos("", pl), "poner ahí «%s»" % String(Catalogo.todos().get(pl, {}).get("titulo", "el jefe")))


func _cambiar_contenido(id: String, campos: Dictionary, que: String) -> bool:
	var r: Dictionary = _receta().duplicate(true)
	for n in r["nodos"]:
		if String(n["id"]) == id:
			for k in ["plantilla", "filtro", "tam", "titulo", "tipo"]:
				(n as Dictionary).erase(k)
			(n as Dictionary).merge(campos)
			for k2 in (n.get("cofres", {}) as Dictionary).keys():  # lo elegido para el cofre del puzle que se va
				if not String(k2).begins_with("m"):
					(n["cofres"] as Dictionary).erase(k2)
	var libres: int = _soltar_puertas(r, id, campos)
	if not aplicar(r, que, id):
		return false
	refrescar()
	elegir(id)
	if libres > 0:
		decir("La puerta que abría esta sala ha quedado libre: esto no la abre. Toca la línea para cerrarla de otra forma.", Iconos.AVISO)
	return true


## Las puertas que abría la sala `id` y que con lo nuevo ya no puede abrir: el paso queda libre (la llave se va a otra sala). Devuelve cuántas han quedado libres.
func _soltar_puertas(r: Dictionary, id: String, campos: Dictionary) -> int:
	var cat: Dictionary = Catalogo.todos()
	var pl: String = String(campos.get("plantilla", ""))
	var de_plano: bool = ["puzle", "lugar"].has(String(campos["tipo"]))
	var n: int = 0
	for u in r["uniones"]:
		if String(u.get("abre", "")) != id:
			continue
		match String(u.get("cierre", "")):
			"llave":
				if de_plano:
					u.erase("abre")
			"barrera", "cerrojo":
				var vale: bool = not de_plano if u["cierre"] == "cerrojo" else (cat.has(pl) and Inventario.es_activador(cat[pl]))
				if not vale:
					u.erase("abre")
					u.erase("cierre")
					n += 1
	return n


func poner_cierre(e: Dictionary, cierre: String, abre: String) -> bool:
	var r: Dictionary = _receta().duplicate(true)
	var k: int = int(e["k_cierre"]) if int(e["k_cierre"]) >= 0 else int(e["uniones"][0])
	var u: Dictionary = r["uniones"][k]
	u.erase("cierre")
	u.erase("abre")
	if cierre != "":
		u["cierre"] = cierre
	if cierre == "barrera":
		if abre == "" and abridores().has(e["de"]):                    # lo natural: la abre el puzle de la sala de antes
			abre = e["de"]
		if abre != "":
			u["abre"] = abre
	var de: String = e["de"]
	var a: String = e["a"]
	if not aplicar(r, "cerrar así el paso"):
		return false
	refrescar()
	for i in range(lienzo.enlaces.size()):
		if lienzo.enlaces[i]["de"] == de and lienzo.enlaces[i]["a"] == a:
			elegir_enlace(i)
	return true


func _del_inventario(pl: String) -> void:
	if lienzo.sel != "":
		poner_plantilla(lienzo.sel, pl)
	else:
		decir("Elige primero una sala, o arrastra el puzle hasta una sala o un +.", Iconos.AVISO)


func _soltado(donde: String, que: Variant, pl: String) -> void:
	if donde == "tarjeta":
		poner_plantilla(String(que), pl)
	else:
		anadir(donde, que, "", pl)


## Los hechizos del nivel cambian: se guardan en la receta (para este inventario) y en el mapa (para lo que reparte el generador).
func _cambiar_runas(rs: Array) -> void:
	inventario.runas = rs
	var r: Dictionary = _receta().duplicate(true)
	r[CLAVE_RUNAS] = rs
	ui._par["runas"] = ",".join(PackedStringArray(rs))
	ui._poner_control("runas", ui._par["runas"])
	ed._aplicar(r, "cambiar los hechizos")
	ui._regenerar()


## El mapa guarda sus propias runas (la cueva, solo fuego y flecha): si el puzle nuevo pide otra que el nivel sí tiene, el mapa pasa a tener las del nivel.
func _poner_runas_si_hace_falta(pl: String) -> void:
	var cat: Dictionary = Catalogo.todos()
	if cat.has(pl) and not Catalogo.se_puede(cat[pl], Array(Generador.runas_de(ui._par))) and Catalogo.se_puede(cat[pl], inventario.runas):
		ui._par["runas"] = ",".join(PackedStringArray(inventario.runas))
		ui._poner_control("runas", ui._par["runas"])


# =====================================================================================================================
#  Recompensas
# =====================================================================================================================

## Hace un retoque de `ui` sin dejar la forma bloqueada (aquí los retoques siguen a su sala: ver `aplicar`).
func _retocar(f: Callable) -> void:
	var plano: Dictionary = ui._plano
	f.call()
	ui._plano = plano
	ui._fijado_al_retocar = false
	if not ui._sucio:                                          # ya se ha regenerado (y apuntado) con la forma bloqueada
		ui._ref = ui._foto()
	ui._regenerar()
	ui._actualizar_candado()


func poner_calidad(id: String, cal: String) -> void:
	if clase_cofre(cofre_sel) != "":
		_elegir_recompensa(id, cal, Recompensas.PREMIOS[cal][0])
	elif _cofre_nuevo(id):
		refrescar()
		_elegir_recompensa(id, cal, Recompensas.PREMIOS[cal][0], true)
	refrescar()


func poner_premio(id: String, premio: String) -> void:
	if premio == "=" or premio == "" or clase_cofre(cofre_sel) == "":
		return
	_elegir_recompensa(id, DibujoSala.calidad(ui._lineas_id[cofre_sel]["claves"]), premio)
	refrescar()


## Apunta en la receta lo que da el cofre elegido. `mismo_paso`: se deshace junto con lo anterior (poner el cofre).
func _elegir_recompensa(id: String, cal: String, premio: String, mismo_paso: bool = false) -> void:
	var r: Dictionary = _receta().duplicate(true)
	var n: Dictionary = _nodo_de(r, id)
	var ped: Dictionary = n.get("cofres", {})
	ped[Recompensas.clave(cofre_sel, _puestos(cofres_de(id)))] = {"cal": cal, "da": premio}
	n["cofres"] = ped
	var pasos: Array = (ui._deshacer as Array).duplicate()
	ed._aplicar(r, "cambiar una recompensa")
	ui._regenerar()
	if mismo_paso:
		ui._deshacer = pasos


func quitar_cofre() -> bool:
	if es_cofre_jefe(cofre_sel):                                 # viene con su sala: se apunta que va sin él
		_elegir_recompensa(lienzo.sel, "comun", Recompensas.QUITADO)
		cofre_sel = ""
		refrescar()
		return true
	if clase_cofre(cofre_sel) != "anadido":
		return false
	var id: String = lienzo.sel
	var puestos: Array = _puestos(cofres_de(id))
	var i: int = puestos.find(cofre_sel)
	_retocar(func() -> void: ui._quitar_anadido(_indice_anadido(cofre_sel)))
	var r: Dictionary = _receta().duplicate(true)
	var n: Dictionary = _nodo_de(r, id)
	if n.has("cofres") and i >= 0:                               # los de detrás corren un puesto
		var ped: Dictionary = n["cofres"]
		ped.erase("m%d" % i)
		for k in range(i + 1, puestos.size()):
			if ped.has("m%d" % k):
				ped["m%d" % (k - 1)] = ped["m%d" % k]
				ped.erase("m%d" % k)
		if ped.is_empty():
			n.erase("cofres")
		var pasos: Array = (ui._deshacer as Array).duplicate()
		ed._aplicar(r, "quitar un cofre")
		ui._regenerar()
		ui._deshacer = pasos
	cofre_sel = ""
	refrescar()
	return true


func _indice_anadido(cid: String) -> int:
	for o in ui._mapa["objetos"]:
		if String(o["id"]) == cid and o.has("anadido"):
			return int(o["anadido"])
	return -1


## Las casillas libres de una sala, de la más céntrica a la más apartada (las del puzle, al final).
func _casillas_libres(id: String) -> Array:
	var s: Dictionary = sala_de(ui._mapa, id)
	if s.is_empty():
		return []
	var r: Rect2i = s["rect"]
	var puestas: Dictionary = {}
	for pid in ui._lineas_id:
		puestas[ui._lineas_id[pid]["c"]] = true
	for o in ui._mapa["objetos"]:
		puestas[o["c"]] = true
	var casillas: Array = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c: Vector2i = Vector2i(x, y)
			if DibujoSala._letra(ui._mapa, x, y) == "." and not puestas.has(c):
				var coste: float = Vector2(c).distance_to(Vector2(r.position) + Vector2(r.size - Vector2i.ONE) * 0.5)
				if s.has("zona_cat") and (s["zona_cat"] as Rect2i).has_point(c):
					coste += 100.0
				casillas.append([coste, c])
	casillas.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return casillas.map(func(x: Array) -> Vector2i: return x[1])


## Pone un cofre en la sala, en la casilla libre más céntrica (fuera del puzle si puede). Si el motor no le encuentra sitio dentro de la sala, no se pone.
func _cofre_nuevo(id: String) -> bool:
	var n: int = (ui._anadidos as Array).size()
	for c in _casillas_libres(id).slice(0, 6):
		if _poner_uno(id, func() -> void: ui._anadir_cofre("comun", "", c), n):
			for o in ui._mapa["objetos"]:
				if int(o.get("anadido", -1)) == n:
					cofre_sel = String(o["id"])
			decir("")
			return true
	decir("En esta sala no queda sitio para un cofre.", Iconos.AVISO)
	return false


## Hace `cambio` y mira que lo puesto a mano número `i` haya quedado en la sala `id`. Si no (el motor lo manda a la casilla válida más cercana, o no lo pone), lo deshace.
func _poner_uno(id: String, cambio: Callable, i: int) -> bool:
	if ui._sucio:
		ui._regenerar()
	var antes: Dictionary = ui._foto()
	var pasos: Array = (ui._deshacer as Array).duplicate()
	var rehacer: Array = (ui._rehacer as Array).duplicate()
	var n: int = (ui._anadidos as Array).size()
	_retocar(cambio)
	var s: Dictionary = sala_de(ui._mapa, id)
	if (ui._anadidos as Array).size() >= maxi(n, i + 1):
		for o in ui._mapa["objetos"]:
			if int(o.get("anadido", -1)) == i and not s.is_empty() and (s["rect"] as Rect2i).has_point(o["c"]):
				return true
	ui._aplicar_foto(antes)
	ui._regenerar()
	ui._deshacer = pasos
	ui._rehacer = rehacer
	return false


# =====================================================================================================================
#  Enemigos
# =====================================================================================================================

## Añade un enemigo a la sala: en la casilla `c` o, sin ella, en la libre más céntrica.
func anadir_enemigo(id: String, tipo: String, c: Vector2i = Vector2i(-1, -1)) -> bool:
	var n: int = (ui._anadidos as Array).size()
	for x in ([c] if c.x >= 0 else _casillas_libres(id).slice(0, 4)):
		if _poner_uno(id, func() -> void: ui._anadir_enemigo(tipo, x), n):
			_elegido_a_mano(id, n)
			return true
	decir("Ahí no cabe %s." % Iconos.nombre_enemigo(tipo).to_lower(), Iconos.AVISO)
	return false


## Mueve lo puesto a mano número `i` a la casilla `c` de la sala elegida.
func mover(i: int, c: Vector2i) -> bool:
	return _mover(i, lienzo.sel, [c])


func mover_a_sala(i: int, id: String) -> bool:
	var s: Dictionary = sala_de(ui._mapa, id)
	if not s.is_empty() and (s["rect"] as Rect2i).has_point(ui._anadidos[i]["c"]):
		return false
	return _mover(i, id, _casillas_libres(id).slice(0, 4))


func _mover(i: int, id: String, casillas: Array) -> bool:
	for c in casillas:
		if ui._anadidos[i]["c"] == c:
			return false
		if _poner_uno(id, func() -> void:
				ui._anadidos[i]["c"] = c
				ui._sucio = true, i):
			_elegido_a_mano(id, i)
			return true
	decir("Ahí no cabe.", Iconos.AVISO)
	return false


func quitar_enemigo() -> void:
	var i: int = mano_sel
	mano_sel = -1
	_retocar(func() -> void: ui._quitar_anadido(i))
	refrescar()


## Tras poner o mover algo: se enseña su sala con ello elegido.
func _elegido_a_mano(id: String, i: int) -> void:
	refrescar()
	if lienzo.sel != id:
		elegir(id)
	if String(ui._anadidos[i]["que"]) == "enemigo":
		mano_sel = i
	else:
		for o in ui._mapa["objetos"]:
			if int(o.get("anadido", -1)) == i:
				cofre_sel = String(o["id"])
	_rehacer_detalle()
	decir("")


# =====================================================================================================================
#  Barra y teclado
# =====================================================================================================================

func _deshacer(otra_vez: bool) -> void:
	guardar_notas()
	mano_sel = -1
	if otra_vez:
		ui._rehacer_paso()
	else:
		ui._deshacer_paso()
	ui._regenerar()
	inventario.runas = _runas_nivel()
	refrescar()


## El concepto entero en un diccionario: lo que se ve en las tarjetas (salas, notas, enemigos, cofres, pasos) y el .txt del mapa tal como se exportaría, para poder abrirlo igual.
func concepto() -> Dictionary:
	_aplicar_recompensas()
	var salas: Array = []
	for t in lienzo.tarjetas:
		var id: String = t["id"]
		var i: Dictionary = _info[id]
		var s: Dictionary = i["sala"]
		var d: Dictionary = {"id": id, "titulo": i["titulo"], "tipo": i["tipo"], "plantilla": i["plantilla"], "nota": String(nodo(id).get("nota", "")), "enemigos": {}, "cofres": []}
		if not s.is_empty():
			var rect: Rect2i = s["rect"]
			d["mide"] = [rect.size.x, rect.size.y]
			for p in DibujoSala.piezas_en(ui._mapa, ui._lineas_id, rect):
				if DibujoSala.es_enemigo(ui._mapa, p["id"], p["tipo"]):
					d["enemigos"][String(p["tipo"])] = int(d["enemigos"].get(String(p["tipo"]), 0)) + 1
			for c in cofres_de(id):
				d["cofres"].append({"rareza": c["calidad"], "da": ("glifo:" + String(c["claves"]["glifo"])) if (c["claves"] as Dictionary).has("glifo") else String((c["claves"] as Dictionary).get("da", ""))})
		salas.append(d)
	var pasos: Array = lienzo.enlaces.map(func(e: Dictionary) -> Dictionary: return {"de": e["de"], "a": e["a"], "cierre": e["cierre"], "abre": e["abre"]})
	return {"nivel": String(ui._par["nombre"]), "apuntes": String(_receta().get("notas", "")), "salas": salas, "pasos": pasos,
		"errores": Array(ui._mapa["errores"]), "mapa_txt": Array(Exportador.texto_mapa(ui._mapa).split("\n"))}


static var carpeta_conceptos: String = "Resultados/conceptos"      ## (la prueba usa otra, para no tocar los conceptos de verdad)


static func ruta_concepto(nivel: String) -> String:
	return ProjectSettings.globalize_path("res://").path_join(carpeta_conceptos).path_join(nivel.validate_filename() + ".json")


## Guarda el concepto en Resultados/conceptos/<nivel>.json (lo que había pasa a conceptos/copias/). NO toca el nivel del juego: la cueva tiene su escena hecha a mano
## y exportar encima la sustituiría. abrir_nivel.gd abre este archivo si existe. Devuelve la ruta, o "".
func guardar() -> String:
	guardar_notas()
	var ruta: String = ruta_concepto(String(ui._par["nombre"]))
	var copias: String = ruta.get_base_dir().path_join("copias")
	DirAccess.make_dir_recursive_absolute(copias)
	var texto: String = JSON.stringify(concepto(), "\t", false)
	if FileAccess.file_exists(ruta) and FileAccess.get_file_as_string(ruta) != texto:
		var n: int = 1
		while FileAccess.file_exists(copias.path_join("%s_%d.json" % [ruta.get_file().get_basename(), n])):
			n += 1
		if DirAccess.copy_absolute(ruta, copias.path_join("%s_%d.json" % [ruta.get_file().get_basename(), n])) != OK:
			decir("No guardado: no he podido hacer copia del anterior.", Iconos.AVISO)
			return ""
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		decir("No guardado: no he podido escribir %s" % ruta, Iconos.AVISO)
		return ""
	f.store_string(texto)
	f.close()
	_guardado = ui._mapa
	decir("Guardado en Resultados/conceptos/%s · %s" % [ruta.get_file(), Time.get_time_string_from_system().left(5)])
	return ruta


## Guarda y abre la carpeta con el archivo marcado.
func compartir() -> void:
	var ruta: String = guardar()
	if ruta != "":
		OS.shell_show_in_file_manager(ruta)


## Al cerrar la ventana, lo que esté sin guardar se guarda solo.
func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST and ui != null:
		guardar_notas()
		if ui._mapa != _guardado:
			guardar()


## Juega lo que se ve en una copia temporal (la borra la herramienta): el nivel del juego no se toca.
func _probar() -> void:
	guardar()
	var ped: Dictionary = _pedidos()
	for id in _info:
		if _info[id]["tipo"] == "inicio" and not (_info[id]["sala"] as Dictionary).is_empty():
			var j: Dictionary = ui._preparar_jugar_desde(int(_info[id]["sala"]["id"]))
			if not bool(j["ok"]):
				decir("No se puede jugar: " + String(j["error"]), Iconos.AVISO)
				return
			_recompensas_en_archivo(String(j["mapa"]), ped, _cierres_jefe(FileAccess.get_file_as_string(String(j["mapa"])).split("\n")))
			if OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), String(j["escena"])]) <= 0:
				decir("No se pudo abrir el juego.", Iconos.AVISO)
				return
			decir("Jugando una copia temporal: el nivel del juego no se toca.")


## `cierres`: las líneas de `_cierres_jefe`.
static func _recompensas_en_archivo(ruta: String, ped: Dictionary, cierres: Array = []) -> void:
	var l: Array = Recompensas.en_lineas(FileAccess.get_file_as_string(ruta).split("\n"), ped)
	l.append_array(cierres)
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(l)))
	f.close()


func _unhandled_key_input(ev: InputEvent) -> void:
	if not visible:
		return
	accept_event()                                             # con esta pantalla delante, los atajos de la herramienta (F5: otra semilla…) no se disparan
	var k: InputEventKey = ev as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if (k.ctrl_pressed or k.meta_pressed) and k.keycode == KEY_Z:
		_deshacer(k.shift_pressed)
	elif (k.ctrl_pressed or k.meta_pressed) and k.keycode == KEY_Y:
		_deshacer(true)
	elif k.keycode == KEY_DELETE and mano_sel >= 0:
		quitar_enemigo()
	elif k.keycode == KEY_DELETE and lienzo.sel != "" and not ["inicio", "salida"].has(_info[lienzo.sel]["tipo"]):
		borrar(lienzo.sel)
	elif k.keycode == KEY_ESCAPE:
		elegir("")
