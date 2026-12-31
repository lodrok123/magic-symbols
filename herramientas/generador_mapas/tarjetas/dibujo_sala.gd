extends "res://herramientas/generador_mapas/lamina_dibujo.gd"
## Dibuja UNA sala del mapa generado, en grande (panel de detalle) o en miniatura (`mini`, para las tarjetas). Los iconos de las piezas son los de las láminas de puzles.

signal cofre_tocado(id: String)
signal tocado(i: int)                         ## una cosa puesta a mano (su número en `_anadidos`; -1 = nada)
signal soltado(que: Dictionary, c: Vector2i)  ## {"mueve": i} o {"enemigo": clave} en una casilla

const BotonIcono = preload("res://herramientas/generador_mapas/tarjetas/boton_icono.gd")

const Iconos = preload("res://herramientas/generador_mapas/tarjetas/iconos_tarjetas.gd")
const C_PISO: Color = Color("f3ead6")
const C_RAYA: Color = Color("d9ccb0")
const C_ROCA: Color = Color("4b433b")
const LETRA_COLOR: Dictionary = {"~": Color("7fb7d6"), "c": Color("b5d9ea"), "g": Color("dcc39a"), "R": Color("cfcfd4"), ",": Color("d5dfb0"), "v": Color("a9c77f"), "b": Color("c79f6a")}
const PUNTO: Dictionary = {"brasero": Color("f08a1d"), "cofre": Color("d9a520"), "pulsador": Color("8a5fd0"), "vagoneta": Color("7a5a3c"), "muro": Color("6b6058"), "bloque": Color("8d8578"),
	"roca_empujable": Color("8d8578"), "barril": Color("a5562a"), "puerta": Color("4a2f1d"), "cristal": Color("4aa8e0"), "receptor": Color("d8452e"), "jarron": Color("b08d62"),
	"entrada": Color("3f9b52"), "salida": Color("3b74c9"), "veta": Color("ffb43c")}
## Piezas de lógica o sin sitio visible: no se dibujan.
const NO_SE_VE: Array[String] = ["contador", "secuencia", "zona_recolectables", "muestrario", "decorado", "luz"]

var mapa: Dictionary = {}
var lineas_id: Dictionary = {}
var sala: Dictionary = {}
var cofre_sel: String = ""
var anadidos: Array = []                ## los de la herramienta: lo que está aquí se puede arrastrar
var sel: int = -1                       ## el elegido (número en `anadidos`)
var _destino: Vector2i = Vector2i(-1, -1)
var _num: Dictionary = {}               ## id de objeto → número en `anadidos`
var _toques: Array = []                 ## [Rect2, id] de los cofres dibujados


func poner(p_mapa: Dictionary, p_lineas: Dictionary, p_sala: Dictionary, p_cofre: String) -> void:
	mapa = p_mapa
	lineas_id = p_lineas
	sala = p_sala
	cofre_sel = p_cofre
	_num = {}
	for o in mapa.get("objetos", []):
		if o.has("anadido"):
			_num[String(o["id"])] = int(o["anadido"])
	queue_redraw()


## Lo que se ve dentro de `r` (casillas): [{tipo, id, c, par, enemigo}].
static func piezas_en(m: Dictionary, lineas: Dictionary, r: Rect2i) -> Array:
	var res: Array = []
	var vistos: Dictionary = {}
	for id in lineas:
		var l: Dictionary = lineas[id]
		if r.has_point(l["c"]) and not NO_SE_VE.has(String(l["pieza"])):
			res.append({"tipo": String(l["pieza"]), "id": String(id), "c": l["c"], "par": l["claves"]})
			vistos[l["c"]] = true
	for o in m.get("objetos", []):
		var c: Vector2i = o["c"]
		var t: String = String(o["tipo"])
		if r.has_point(c) and not vistos.has(c) and not NO_SE_VE.has(t) and t != "catalogo":
			res.append({"tipo": t, "id": String(o.get("id", "")), "c": c, "par": {}})
			vistos[c] = true
	return res


static func es_enemigo(m: Dictionary, id: String, t: String) -> bool:
	if ["guerrero", "arquero", "elemental"].has(t):
		return true
	return id.begins_with("enemigo_") or String(Catalogo.FAMILIAS_POR_PIEZA.get(t, "")) == "enemigos/combate" and not ["cerrojo", "vigia", "atril"].has(t)


static func calidad(par: Dictionary) -> String:
	var mo: String = String(par.get("modelo", ""))
	return mo if ["raro", "epico", "legendario"].has(mo) else "comun"


static func _letra(m: Dictionary, x: int, y: int) -> String:
	var filas: PackedStringArray = m["filas"]
	return filas[y][x] if y >= 0 and y < filas.size() and x >= 0 and x < filas[y].length() else "#"


static func _suelo_de(ci: CanvasItem, m: Dictionary, g: Rect2i, o: Vector2, cs: float, rejilla: bool) -> void:
	for y in range(g.position.y, g.end.y):
		for x in range(g.position.x, g.end.x):
			var ch: String = _letra(m, x, y)
			if ch == "#" or ch == " ":
				continue
			var r: Rect2 = Rect2(o + Vector2(x - g.position.x, y - g.position.y) * cs, Vector2(cs, cs))
			ci.draw_rect(r.grow(0.3), LETRA_COLOR.get(ch, C_PISO))
			if rejilla:
				ci.draw_rect(r, C_RAYA, false, 1.0)


## La miniatura de una sala dentro de `r`: suelo y un punto de color por pieza.
static func mini(ci: CanvasItem, m: Dictionary, lineas: Dictionary, s: Dictionary, r: Rect2) -> void:
	ci.draw_rect(r, C_ROCA)
	var g: Rect2i = (s["rect"] as Rect2i).grow(1)
	var cs: float = minf(r.size.x / g.size.x, r.size.y / g.size.y)
	var o: Vector2 = r.position + (r.size - Vector2(g.size) * cs) * 0.5
	_suelo_de(ci, m, g, o, cs, false)
	for p in piezas_en(m, lineas, g):
		var c: Vector2 = o + (Vector2(p["c"] - g.position) + Vector2(0.5, 0.5)) * cs
		var t: String = String(p["tipo"])
		if t == "cofre" or t.begins_with("cofre_"):
			ci.draw_rect(Rect2(c - Vector2(cs, cs) * 0.42, Vector2(cs, cs) * 0.84), Iconos.color_calidad(calidad(p["par"])).darkened(0.15))
		elif es_enemigo(m, String(p["id"]), t):
			ci.draw_circle(c, cs * 0.45, Color("c8323c"))
		elif ["brasero", "jarron", "entrada", "salida", "inicio"].has(t):
			ci.draw_circle(c, cs * 0.42, PUNTO.get(t, Color("3f9b52")))
		else:
			ci.draw_rect(Rect2(c - Vector2(cs, cs) * 0.4, Vector2(cs, cs) * 0.8), PUNTO.get(t, Color("2f8f86")))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), C_ROCA)
	_toques = []
	if sala.is_empty() or mapa.is_empty():
		return
	_g = (sala["rect"] as Rect2i).grow(1)
	_cs = minf(minf(size.x / _g.size.x, size.y / _g.size.y), 64.0)
	_o = (size - Vector2(_g.size) * _cs) * 0.5
	_suelo_de(self, mapa, _g, _o, _cs, true)
	var cofres: Array = []
	for p in piezas_en(mapa, lineas_id, _g):
		var t: String = String(p["tipo"])
		var c: Vector2 = _pc(Vector2(p["c"]))
		if t == "cofre" or t.begins_with("cofre_"):
			cofres.append([p, c])
			continue
		_pieza(t, String(p["id"]), c, p)
	for x in cofres:
		var id: String = String(x[0]["id"])
		if id == cofre_sel:
			draw_circle(x[1], _cs * 0.62, Color(Iconos.ELEGIDO, 0.45))
		Iconos.cofre(self, calidad(x[0]["par"]), x[1], _cs * 0.48)
		_toques.append([Rect2(x[1] - Vector2(_cs, _cs) * 0.5, Vector2(_cs, _cs)), id])
	if _destino.x >= 0:
		draw_rect(Rect2(_pc(Vector2(_destino)) - Vector2(_cs, _cs) * 0.5, Vector2(_cs, _cs)), Color(Iconos.BIEN, 0.55), false, 4.0)


func _pieza(t: String, id: String, c: Vector2, p: Dictionary) -> void:
	var u: float = _cs
	if es_enemigo(mapa, id, t):
		var i: int = int(_num.get(id, -1))
		if i >= 0 and i == sel:
			draw_circle(c, u * 0.58, Color(Iconos.ELEGIDO, 0.6))
		Iconos.enemigo(self, String(anadidos[i]["tipo"]) if i >= 0 and i < anadidos.size() else t, c, u * 0.42)
		return
	match t:
		"inicio", "entrada":
			Iconos.medallon(self, "inicio", c, u * 0.4)
		"salida":
			Iconos.medallon(self, "salida", c, u * 0.4)
		"vagoneta":
			draw_rect(Rect2(c - Vector2(0.38, 0.22) * u, Vector2(0.76, 0.36) * u), Color("7a5a3c"))
			draw_rect(Rect2(c - Vector2(0.38, 0.22) * u, Vector2(0.76, 0.36) * u), Color("3a2a1c"), false, 2.0)
			for s in [-0.2, 0.2]:
				draw_circle(c + Vector2(s, 0.24) * u, u * 0.11, Color("2c2622"))
		"muro", "pared_hueca", "columna":
			for f in range(3):
				for k in range(2):
					draw_rect(Rect2(c + Vector2(-0.42 + 0.43 * k + (0.06 if f == 1 else 0.0), -0.4 + 0.28 * f) * u, Vector2(0.38, 0.23) * u), Color("7d7167"))
		"bloque", "roca", "roca_empujable":
			super._icono("roca", c, id, p)
		"barril":
			draw_circle(c, u * 0.34, Color("a5562a"))
			draw_arc(c, u * 0.34, 0.0, TAU, 24, Color("4a2413"), maxf(2.0, u * 0.07), true)
			draw_circle(c, u * 0.1, Color("ffcd4a"))
		"cristal", "prisma", "geoda":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.42) * u, c + Vector2(0.27, 0) * u, c + Vector2(0, 0.42) * u, c + Vector2(-0.27, 0) * u]), Color("4aa8e0"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.42) * u, c + Vector2(0.1, 0) * u, c + Vector2(0, 0.42) * u, c + Vector2(-0.27, 0) * u]), Color("9ad6f5"))
		"jarron":
			draw_colored_polygon(_elipse(c + Vector2(0, 0.06) * u, u * 0.2, u * 0.25), Color("b08d62"))
			draw_rect(Rect2(c + Vector2(-0.1, -0.3) * u, Vector2(0.2, 0.14) * u), Color("8d6d47"))
		"receptor":
			draw_circle(c, u * 0.4, Color("d8452e"))
			super._icono("receptor", c, id, p)
		"veta", "puente":
			var q: Dictionary = p.duplicate()
			q["x"] = p["c"].x
			q["y"] = p["c"].y
			q["celdas"] = Lamina._lista_celdas(String((p["par"] as Dictionary).get("celdas", "")))
			super._icono(t, c, id, q)
		"placa":
			super._icono("pulsador", c, id, p)
		_:
			super._icono(t, c, id, p)


func _gui_input(ev: InputEvent) -> void:
	var b: InputEventMouseButton = ev as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
		for t in _toques:
			if (t[0] as Rect2).has_point(b.position):
				cofre_tocado.emit(String(t[1]))
				return
		tocado.emit(movible_en(casilla(b.position)))


## La casilla del mapa que hay en un punto del dibujo.
func casilla(p: Vector2) -> Vector2i:
	return Vector2i(((p - _o) / _cs).floor()) + _g.position if not sala.is_empty() else Vector2i(-1, -1)


## Lo puesto a mano (enemigo o cofre) que hay en una casilla: su número, o -1.
func movible_en(c: Vector2i) -> int:
	for o in mapa.get("objetos", []):
		if o["c"] == c and o.has("anadido"):
			return int(o["anadido"])
	return -1


func _get_drag_data(at: Vector2) -> Variant:
	var i: int = movible_en(casilla(at))
	if i < 0 or i >= anadidos.size():
		return null
	if String(anadidos[i]["que"]) == "enemigo":
		set_drag_preview(BotonIcono.vista_enemigo(String(anadidos[i]["tipo"])))
	else:
		var v: Control = Control.new()
		var cal: String = String(anadidos[i]["tipo"])
		v.draw.connect(func() -> void: Iconos.cofre(v, cal, Vector2.ZERO, 20.0))
		set_drag_preview(v)
	return {"mueve": i}


func _can_drop_data(at: Vector2, data: Variant) -> bool:
	var c: Vector2i = casilla(at)
	var si: bool = data is Dictionary and ((data as Dictionary).has("mueve") or (data as Dictionary).has("enemigo")) and not sala.is_empty() \
		and (sala["rect"] as Rect2i).has_point(c) and not ["#", " "].has(_letra(mapa, c.x, c.y))
	_destino = c if si else Vector2i(-1, -1)
	queue_redraw()
	return si


func _drop_data(at: Vector2, data: Variant) -> void:
	_destino = Vector2i(-1, -1)
	soltado.emit(data, casilla(at))


func _notification(n: int) -> void:
	if n == NOTIFICATION_DRAG_END or n == NOTIFICATION_MOUSE_EXIT:
		_destino = Vector2i(-1, -1)
		queue_redraw()


func _get_tooltip(at: Vector2) -> String:
	var i: int = movible_en(casilla(at))
	if i >= 0 and i < anadidos.size():
		return ("%s. " % Iconos.nombre_enemigo(String(anadidos[i]["tipo"])) if String(anadidos[i]["que"]) == "enemigo" else "") + "Arrástralo para moverlo, o suéltalo en la tarjeta de otra sala."
	return ""
