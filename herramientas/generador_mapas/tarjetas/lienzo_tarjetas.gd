extends Control
## El grafo del nivel como tarjetas: el camino principal en una fila y los ramales colgando debajo. Los pasillos no son tarjetas: son la línea entre dos.
## Solo dibuja y avisa; los cambios los hace pantalla_tarjetas.gd.

signal tarjeta(id: String)
signal enlace(i: int)
signal mas_en_enlace(i: int)
signal mas_en_tarjeta(id: String)
signal soltado(donde: String, que: Variant, plantilla: String)      ## donde: tarjeta | enlace | rama
signal a_sala(id: String, que: Dictionary)     ## se suelta un enemigo o un cofre ({"mueve"} o {"enemigo"}) en una tarjeta
signal sala_soltada(id: String, donde: String, que: Variant)     ## una tarjeta arrastrada; donde: tarjeta (se cambian de sitio) | enlace | rama
signal nada

const Iconos = preload("res://herramientas/generador_mapas/tarjetas/iconos_tarjetas.gd")
const DibujoSala = preload("res://herramientas/generador_mapas/tarjetas/dibujo_sala.gd")
const TAM: Vector2 = Vector2(136, 138)
const PASO: Vector2 = Vector2(184, 196)
const MARGEN: float = 26.0

var mapa: Dictionary = {}
var lineas_id: Dictionary = {}
var tarjetas: Array = []              ## [{id, tipo, titulo, sala, cofres: [calidad], nota, celda: Vector2i}]
var enlaces: Array = []               ## [{de, a, cierre, abre, uniones: [k], k_cierre}]
var sel: String = ""
var sel_enlace: int = -1
var zoom: float = 1.0
var origen: Vector2 = Vector2.ZERO
var _mover: bool = false
var _a_mano: bool = false             ## el zoom lo ha cambiado la persona: no se reencaja solo
var _sobre: Vector2 = Vector2(-1, -1)


func _init() -> void:
	clip_contents = true
	mouse_exited.connect(func() -> void:
		_sobre = Vector2(-1, -1)
		queue_redraw())
	resized.connect(func() -> void:
		if not _a_mano:
			encajar())


## De la receta a tarjetas y enlaces. `info` = id de nodo → {tipo, titulo, sala, cofres, nota}.
func poner(receta: Dictionary, info: Dictionary, p_mapa: Dictionary, p_lineas: Dictionary) -> void:
	mapa = p_mapa
	lineas_id = p_lineas
	var antes: int = tarjetas.size()
	var vec: Dictionary = {}                                   # id → [[k, otro]]
	var pasillo: Dictionary = {}
	for n in receta["nodos"]:
		vec[String(n["id"])] = []
	var us: Array = receta["uniones"]
	for k in range(us.size()):
		(vec[String(us[k]["de"])] as Array).append([k, String(us[k]["a"])])
		(vec[String(us[k]["a"])] as Array).append([k, String(us[k]["de"])])
	for n in receta["nodos"]:
		if String(n.get("tipo", "")) == "pasillo" and (vec[String(n["id"])] as Array).size() == 2:
			pasillo[String(n["id"])] = true
	enlaces = []
	var usada: Dictionary = {}
	for n in receta["nodos"]:
		var id: String = String(n["id"])
		if pasillo.has(id):
			continue
		for v in vec[id]:
			if usada.has(v[0]):
				continue
			var ks: Array = [v[0]]
			var cur: String = v[1]
			usada[v[0]] = true
			while pasillo.has(cur):
				var sig: Array = vec[cur][0] if vec[cur][0][0] != ks.back() else vec[cur][1]
				if usada.has(sig[0]):
					break
				ks.append(sig[0])
				usada[sig[0]] = true
				cur = sig[1]
			var e: Dictionary = {"de": id, "a": cur, "uniones": ks, "cierre": "", "abre": "", "k_cierre": -1}
			for k in ks:
				if String(us[k].get("cierre", "")) != "" and e["cierre"] == "":
					e["cierre"] = String(us[k]["cierre"])
					e["abre"] = String(us[k].get("abre", ""))
					e["k_cierre"] = k
			enlaces.append(e)
	_colocar(receta, pasillo, info)
	if sel_enlace >= enlaces.size():
		sel_enlace = -1
	if antes == 0 or not _a_mano:
		encajar()
	queue_redraw()


func _colocar(receta: Dictionary, pasillo: Dictionary, info: Dictionary) -> void:
	var ini: String = ""
	var fin: String = ""
	var hijos: Dictionary = {}
	var ids: Array = []
	for n in receta["nodos"]:
		var id: String = String(n["id"])
		if pasillo.has(id):
			continue
		ids.append(id)
		hijos[id] = []
		if String(n.get("tipo", "")) == "inicio":
			ini = id
		elif String(n.get("tipo", "")) == "salida" and fin == "":
			fin = id
	var padre: Dictionary = {ini: ""}
	var cola: Array = [ini]
	var orden: Array = []
	while not cola.is_empty():
		var x: String = cola.pop_front()
		orden.append(x)
		for e in enlaces:
			var y: String = String(e["a"]) if String(e["de"]) == x else (String(e["de"]) if String(e["a"]) == x else "")
			if y != "" and not padre.has(y):
				padre[y] = x
				(hijos[x] as Array).append(y)
				cola.append(y)
	if not padre.has(fin):
		fin = orden.back()
	var principal: Array = []
	var p: String = fin
	while p != "":
		principal.push_front(p)
		p = String(padre[p])
	# Cada enlace mira en el sentido en que se recorre.
	for e in enlaces:
		if String(padre.get(e["de"], "")) == String(e["a"]):
			var t: String = e["de"]
			e["de"] = e["a"]
			e["a"] = t
			(e["uniones"] as Array).reverse()
	var celda: Dictionary = {}
	var ocupada: Dictionary = {}
	for i in range(principal.size()):
		celda[principal[i]] = Vector2i(i, 0)
		ocupada[Vector2i(i, 0)] = true
	var poner_hijos: Array = principal.duplicate()
	while not poner_hijos.is_empty():
		var x2: String = poner_hijos.pop_front()
		for h in hijos[x2]:
			if celda.has(h):
				continue
			var c: Vector2i = (celda[x2] as Vector2i) + Vector2i(0, 1)
			while ocupada.has(c):
				c.y += 1
			celda[h] = c
			ocupada[c] = true
			poner_hijos.append(h)
	tarjetas = []
	for id in ids:
		var d: Dictionary = (info[id] as Dictionary).duplicate()
		d["id"] = id
		if not celda.has(id):
			celda[id] = Vector2i(tarjetas.size(), 3)
		d["celda"] = celda[id]
		tarjetas.append(d)


func encajar() -> void:
	_a_mano = false
	var m: Vector2i = Vector2i.ONE
	for t in tarjetas:
		m = Vector2i(maxi(m.x, t["celda"].x + 1), maxi(m.y, t["celda"].y + 1))
	var tam: Vector2 = Vector2(m) * PASO - (PASO - TAM) + Vector2(MARGEN, MARGEN) * 2.0
	zoom = clampf(minf(size.x / tam.x, size.y / tam.y), 0.45, 1.35)
	origen = Vector2(maxf(0.0, (size.x - tam.x * zoom) * 0.5), maxf(0.0, (size.y - tam.y * zoom) * 0.5)) + Vector2(MARGEN, MARGEN) * zoom
	queue_redraw()


func rect_de(t: Dictionary) -> Rect2:
	return Rect2(origen + Vector2(t["celda"]) * PASO * zoom, TAM * zoom)


func _por_id(id: String) -> Dictionary:
	for t in tarjetas:
		if t["id"] == id:
			return t
	return {}


## Los puntos de la línea de un enlace.
func _linea(e: Dictionary) -> PackedVector2Array:
	var a: Rect2 = rect_de(_por_id(e["de"]))
	var b: Rect2 = rect_de(_por_id(e["a"]))
	if is_equal_approx(a.position.y, b.position.y) and b.position.x > a.position.x:
		return PackedVector2Array([Vector2(a.end.x, a.get_center().y), Vector2(b.position.x, b.get_center().y)])
	if is_equal_approx(a.position.x, b.position.x) and b.position.y > a.position.y:
		if b.position.y - a.end.y < PASO.y * zoom:
			return PackedVector2Array([Vector2(a.get_center().x, a.end.y), Vector2(b.get_center().x, b.position.y)])
		var x: float = a.end.x + 16.0 * zoom                     # salta por el lado las tarjetas que hay en medio
		return PackedVector2Array([Vector2(a.end.x, a.end.y - 20 * zoom), Vector2(x, a.end.y - 20 * zoom), Vector2(x, b.get_center().y), Vector2(b.end.x, b.get_center().y)])
	return PackedVector2Array([a.get_center(), b.get_center()])


func _medio(e: Dictionary) -> Vector2:
	var l: PackedVector2Array = _linea(e)
	return (l[l.size() / 2 - 1] + l[l.size() / 2]) * 0.5


## El + de un enlace: al lado del cierre, para no taparlo.
func _mas_de(e: Dictionary) -> Vector2:
	var l: PackedVector2Array = _linea(e)
	return _medio(e) + (Vector2(0, -34) if absf(l[0].y - l[1].y) < 1.0 else Vector2(34, 0)) * zoom


func _mas_abajo(t: Dictionary) -> Vector2:
	var r: Rect2 = rect_de(t)
	return Vector2(r.get_center().x, r.end.y + 24.0 * zoom)


func _admite_rama(t: Dictionary) -> bool:
	if t["tipo"] == "salida" or t["tipo"] == "jefe":
		return false
	for o in tarjetas:
		if o["celda"] == t["celda"] + Vector2i(0, 1):
			return false
	return true


## Qué hay en un punto: [clase, valor] con clase tarjeta | enlace | mas_enlace | mas_rama | "".
func en(p: Vector2) -> Array:
	var r: float = 17.0 * zoom + 2.0
	for i in range(enlaces.size()):
		if p.distance_to(_mas_de(enlaces[i])) < r:
			return ["mas_enlace", i]
		if p.distance_to(_medio(enlaces[i])) < r:
			return ["enlace", i]
	for t in tarjetas:
		if rect_de(t).has_point(p):
			return ["tarjeta", t["id"]]
		if _admite_rama(t) and p.distance_to(_mas_abajo(t)) < r:
			return ["mas_rama", t["id"]]
	return ["", null]


## Lo mismo al arrastrar algo, con más tino: cerca de un + vale como encima.
func en_soltar(p: Vector2) -> Array:
	var q: Array = en(p)
	if q[0] != "":
		return ["mas_enlace", q[1]] if q[0] == "enlace" else q
	var cerca: float = 46.0 * zoom
	for i in range(enlaces.size()):
		var d: float = p.distance_to(_mas_de(enlaces[i]))
		if d < cerca:
			cerca = d
			q = ["mas_enlace", i]
	for t in tarjetas:
		if _admite_rama(t) and p.distance_to(_mas_abajo(t)) < cerca:
			cerca = p.distance_to(_mas_abajo(t))
			q = ["mas_rama", t["id"]]
	return q


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Iconos.FONDO)
	var f: Font = get_theme_default_font()
	var arrastra: bool = get_viewport().gui_is_dragging()
	var que: Array = en_soltar(_sobre) if arrastra else en(_sobre)
	for i in range(enlaces.size()):
		draw_polyline(_linea(enlaces[i]), Iconos.ELEGIDO if i == sel_enlace else Iconos.LINEA, 5.0 * zoom, true)
	for t in tarjetas:
		var r: Rect2 = rect_de(t)
		var col: Color = Iconos.COLOR.get(t["tipo"], Iconos.COLOR["libre"])
		if t["id"] == sel:
			draw_rect(r.grow(7 * zoom), Iconos.ELEGIDO)
			draw_rect(r.grow(3 * zoom), Iconos.FONDO)
		draw_rect(r, col.lightened(0.25) if que[0] == "tarjeta" and que[1] == t["id"] else col)
		draw_rect(r.grow(-3 * zoom), Iconos.TARJETA)
		var ri: Rect2 = Rect2(r.position + Vector2(8, 8) * zoom, Vector2(TAM.x - 16, TAM.y - 38) * zoom)
		if not (t["sala"] as Dictionary).is_empty():
			DibujoSala.mini(self, mapa, lineas_id, t["sala"], ri)
		else:
			draw_rect(ri, DibujoSala.C_ROCA)
			Iconos.icono(self, t["tipo"], ri.get_center(), 26 * zoom, Iconos.TENUE)
		var tam: int = maxi(8, int(14 * zoom))
		var txt: String = String(t["titulo"])
		var ancho: float = r.size.x - 10 * zoom
		while txt.length() > 4 and f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho:
			txt = txt.trim_suffix("…").left(-1).strip_edges() + "…"
		draw_string(f, Vector2(r.position.x + 5 * zoom, r.end.y - 11 * zoom), txt, HORIZONTAL_ALIGNMENT_CENTER, ancho, tam, Iconos.TEXTO)
		Iconos.medallon(self, t["tipo"], r.position + Vector2(5, 5) * zoom, 16 * zoom)
		var k: int = 0
		for cal in t["cofres"]:
			Iconos.cofre(self, cal, Vector2(r.end.x - (4 + 32 * k) * zoom, r.position.y + 5 * zoom), 17 * zoom)
			k += 1
		if int(t["enemigos"]) > 0:
			var ce: Vector2 = r.position + Vector2(20, TAM.y - 44) * zoom
			draw_rect(Rect2(ce - Vector2(0, 11) * zoom, Vector2(30, 22) * zoom), Iconos.PANEL)
			Iconos.medallon(self, "combate", ce, 12 * zoom)
			draw_string(f, ce + Vector2(15, 5) * zoom, str(t["enemigos"]), HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(8, int(15 * zoom)), Color.WHITE)
		if String(t["nota"]) != "":
			draw_circle(r.end - Vector2(6, 6) * zoom, 7 * zoom, Color("3fb8a5"), true, -1.0, true)
		if _admite_rama(t):
			_mas(_mas_abajo(t), que[0] == "mas_rama" and que[1] == t["id"])
	for i in range(enlaces.size()):
		var e: Dictionary = enlaces[i]
		if e["cierre"] != "":
			Iconos.medallon(self, e["cierre"], _medio(e), 16 * zoom)
		else:
			draw_circle(_medio(e), 6 * zoom, Iconos.LINEA, true, -1.0, true)
		if i == sel_enlace:
			draw_arc(_medio(e), 20 * zoom, 0.0, TAU, 32, Iconos.ELEGIDO, 3.0, true)
		_mas(_mas_de(e), que[0] == "mas_enlace" and que[1] == i)


func _mas(c: Vector2, vivo: bool) -> void:
	draw_circle(c, 13 * zoom, Iconos.BIEN if vivo else Iconos.PANEL, true, -1.0, true)
	draw_arc(c, 13 * zoom, 0.0, TAU, 28, Iconos.BIEN if vivo else Color(Iconos.TENUE, 0.55), 1.5, true)
	Iconos.icono(self, "mas", c, 9 * zoom, Color.WHITE if vivo else Iconos.TENUE)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var m: InputEventMouseMotion = ev
		if _mover:
			origen += m.relative
			_a_mano = true
		_sobre = m.position
		var q: Array = en(m.position)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if q[0] != "" else Control.CURSOR_ARROW
		queue_redraw()
		return
	var b: InputEventMouseButton = ev as InputEventMouseButton
	if b == null:
		return
	if b.pressed and (b.button_index == MOUSE_BUTTON_WHEEL_UP or b.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var z: float = clampf(zoom * (1.1 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1), 0.35, 2.0)
		origen = b.position - (b.position - origen) * (z / zoom)
		zoom = z
		_a_mano = true
		queue_redraw()
		accept_event()
	elif b.button_index == MOUSE_BUTTON_MIDDLE or b.button_index == MOUSE_BUTTON_RIGHT:
		_mover = b.pressed
	elif b.button_index == MOUSE_BUTTON_LEFT:
		if not b.pressed:
			_mover = false
			return
		var q2: Array = en(b.position)
		match String(q2[0]):
			"tarjeta":
				tarjeta.emit(q2[1])
			"enlace":
				enlace.emit(q2[1])
			"mas_enlace":
				mas_en_enlace.emit(q2[1])
			"mas_rama":
				mas_en_tarjeta.emit(q2[1])
			_:
				_mover = true
				nada.emit()


func _get_tooltip(at: Vector2) -> String:
	var q: Array = en(at)
	match String(q[0]):
		"tarjeta":
			var t: Dictionary = _por_id(q[1])
			return "%s · %s%s\nArrástrala para moverla" % [Iconos.NOMBRE.get(t["tipo"], ""), t["titulo"], ("\n" + String(t["nota"])) if String(t["nota"]) != "" else ""]
		"enlace":
			return "%s. Clic para cambiarlo." % Iconos.NOMBRE.get(enlaces[q[1]]["cierre"], "")
		"mas_enlace":
			return "Meter una sala aquí en medio"
		"mas_rama":
			return "Añadir una sala como ramal"
	return ""


func _get_drag_data(at: Vector2) -> Variant:
	var q: Array = en(at)
	if q[0] != "tarjeta" or ["inicio", "salida"].has(_por_id(q[1])["tipo"]):
		return null
	var t: Dictionary = _por_id(q[1])
	var v: Control = Control.new()
	v.modulate.a = 0.8
	v.draw.connect(func() -> void:
		var r: Rect2 = Rect2(Vector2(12, 12), TAM * 0.62)
		v.draw_rect(r, Iconos.COLOR.get(t["tipo"], Iconos.COLOR["libre"]))
		if (t["sala"] as Dictionary).is_empty():
			v.draw_rect(r.grow(-3), Iconos.TARJETA)
		else:
			DibujoSala.mini(v, mapa, lineas_id, t["sala"], r.grow(-3)))
	set_drag_preview(v)
	return {"sala": q[1]}


func _can_drop_data(at: Vector2, data: Variant) -> bool:
	if data is Dictionary and (data as Dictionary).has("sala"):
		_sobre = at
		queue_redraw()
		var d: Array = en_soltar(at)
		return d[0] != "" and d[1] is int or d[0] == "mas_rama" or (d[0] == "tarjeta" and d[1] != data["sala"] and not ["inicio", "salida"].has(_por_id(d[1])["tipo"]))
	_sobre = at
	queue_redraw()
	if data is Dictionary and ((data as Dictionary).has("mueve") or (data as Dictionary).has("enemigo")):
		return String(en(at)[0]) == "tarjeta"
	return data is Dictionary and (data as Dictionary).has("plantilla") and String(en_soltar(at)[0]) in ["tarjeta", "mas_enlace", "mas_rama"]


func _drop_data(at: Vector2, data: Variant) -> void:
	var q: Array = en_soltar(at)
	if (data as Dictionary).has("sala"):
		sala_soltada.emit(String(data["sala"]), {"tarjeta": "tarjeta", "mas_enlace": "enlace", "mas_rama": "rama"}[q[0]], q[1])
		return
	if not (data as Dictionary).has("plantilla"):
		a_sala.emit(String(q[1]), data)
		return
	soltado.emit({"tarjeta": "tarjeta", "mas_enlace": "enlace", "mas_rama": "rama"}[q[0]], q[1], String(data["plantilla"]))
