@abstract
# LibroRojo, capa 7 de 10: esquema bajo la rueda: vista previa de lo que cambiaría, casillas que toca el hechizo y coste de tinta.
extends "res://presentacion/ui/libro_rojo/libro_rojo_gesto.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func renombrando() -> bool

## QUÉ CAMBIARÍA, sin tocar la página. `clave`: «nota:<runa>» = la página con esa runa escrita en el destino (o en el primer hueco libre); «hueco:<i>» = lo que pone el glifo que ya hay ahí
## (la página sin él → con él). {base, h: Hechizo, r_base, r: casillas, nuevas, perdidas, tinta_base, tinta, texto, titulo}; {aviso, titulo} si el libro no lo admitiría; {} si no hay nada
## que enseñar. Es una consulta: el gesto se sigue dibujando.
func vista_previa(clave: String) -> Dictionary:
	var c: Grimorio = caster()
	var f: Dictionary = _ficha()
	if c == null or f.is_empty() or ver_anidacion or clave == "":
		return {}
	var k: String = "%s|%s|%d|%s|%s" % [clave, destino, c.page, _foto_pagina(), str(orden_por_huecos)]
	if k == _vp_clave:
		return _vp
	_vp_clave = k
	_vp = _calcular_vista_previa(c, f, clave)
	return _vp

func _calcular_vista_previa(c: Grimorio, f: Dictionary, clave: String) -> Dictionary:
	var con: Dictionary = {"element": f["element"], "element_q": f.get("element_q", 1.0), "element2": f.get("element2", Runes.Type.NONE), "element2_q": f.get("element2_q", 1.0),
		"origen_explicito": f.get("origen_explicito", false), "components": (f["components"] as Array).duplicate(true)}
	var sin: Dictionary = con.duplicate(true)
	var titulo: String = ""
	if clave.begins_with("nota:"):
		var id: String = clave.substr(5)
		if not conocido(id):
			return {}
		titulo = "Con «%s»" % verbo_de(id)
		if GestureLibrary.ELEMENTS.has(id):
			if destino != "nucleo" or _pagina_tiene_dos_sellos():
				return {}
			con["element"] = Grimorio.GESTURE_TO_RUNE.get(id, Runes.Type.NONE)
		else:
			var glifo: String = String({"haz": "linea_x", "muro": "linea_z"}.get(id, id))
			var hueco: int = _hueco_para_probar()
			if hueco < 0:
				return {"titulo": titulo, "aviso": "la página está llena"}
			for comp in (con["components"] as Array):
				for s in (comp["sigils"] as Array):
					if Sigils.formas_chocan(String(s), glifo):          # 22/12/2026: «una sola forma por hechizo» (tabla de categorías), no solo haz contra muro
						return {"titulo": titulo, "aviso": Sigils.AVISO_LINEAS_SIN_MEZCLA}
			(con["components"] as Array).append({"direction": Grimorio.dir_corona(hueco), "sigils": [glifo], "quality": [1.0]})
			if orden_por_huecos:
				(con["components"] as Array).sort_custom(func(a, b) -> bool: return _indice_corona(a["direction"]) < _indice_corona(b["direction"]))
	elif clave.begins_with("hueco:"):
		var dir: Variant = null
		for g in glifos_en_huecos():
			if int(g["i"]) == int(clave.substr(6)) and g.has("dir"):
				dir = g["dir"]
				titulo = "«%s» pone" % verbo_de(Sigils.repertorio_de(String(g["nombre"])) if not String(g["nombre"]).begins_with("linea_") else ("haz" if String(g["nombre"]) == "linea_x" else "muro"))
		if dir == null:
			return {}
		sin["components"] = (sin["components"] as Array).filter(func(comp: Variant) -> bool: return not (comp["direction"] as Vector2).is_equal_approx(dir))
	else:
		return {}
	var a: Dictionary = _hechizo_de(c, sin)
	var b: Dictionary = _hechizo_de(c, con)
	if b["h"] == null:
		return {}
	var h: Hechizo = b["h"]
	var base: Hechizo = a["h"]
	var r: Dictionary = Casillas.calcular(h)
	var r_base: Dictionary = Casillas.calcular(base)
	var frases: PackedStringArray = PackedStringArray()
	for x in String(r["nota"]).split(" · ", false):            # lo que el esquema no puede dibujar y este glifo trae («rebota 1 vez», «persigue») va lo primero
		if not String(r_base["nota"]).split(" · ", false).has(x):
			frases.append(x)
	if base != null and not h.toque and int(con["element"]) == int(sin["element"]):
		# Como en el resumen del Grimorio: el toque básico no es «el hechizo sin el glifo»; se compara con la receta base.
		var desde: Hechizo = Lanzador3D.Receta3D.new(Vector2.RIGHT).hechizo(b["rune"]) if base.toque else base
		for x in Hechizo.frases_cambio(h.diferencia(desde)):
			# Las que no tienen frase propia salen como «campo: 0 → 1,74»: eso es para el registro, no para la jugadora.
			if not bool(x["numerico"]) and not String(x["texto"]).contains(": "):
				frases.append(String(x["texto"]).replace("+1 m de", "+1 casilla de").replace(" m de", " casillas de"))
	return {"titulo": titulo, "h": h, "base": base, "r": r, "r_base": r_base, "nuevas": Casillas.nuevas(r, r_base), "perdidas": Casillas.nuevas(r_base, r),
		"tinta": b["tinta"], "tinta_base": a["tinta"], "texto": " · ".join(frases), "color": COLOR_SELLO.get(Objetos.elemento_de(b["rune"]), TINTA) if b["rune"] != null else TINTA}

func _hechizo_de(c: Grimorio, ficha: Dictionary) -> Dictionary:
	var rune: RuneData = c.rune_de_ficha(ficha)["rune"]
	var t: Tinta = c.get("tinta") as Tinta
	var h: Hechizo = Lanzador3D.receta_de_ficha(ficha, rune, t)["hechizo"]
	return {"h": h, "rune": rune, "tinta": Lanzador3D.tinta_prevista(h, rune, t) if h != null and rune != null else 0.0}

## El hueco en que caería un glifo nuevo: el del destino si está libre; si no, el primero libre; -1 si no queda ninguno.
func _hueco_para_probar() -> int:
	var primero: int = -1
	for g in glifos_en_huecos():
		if String(g["nombre"]) == "":
			if destino == "hueco:%d" % int(g["i"]):
				return int(g["i"])
			if primero < 0:
				primero = int(g["i"])
	return primero

## Lo que hay bajo el ratón que tenga vista previa: una nota de la izquierda o un hueco escrito.
func _bajo_el_raton() -> String:
	if _dibujando or catalogo_abierto or grabando or renombrando():
		return ""
	for b in _botones:
		if String(b).begins_with("nota:") and (_botones[b] as Rect2).has_point(_raton):
			return String(b)
	for g in glifos_en_huecos():
		if String(g["nombre"]) != "" and _raton.distance_to(pos_hueco(int(g["i"]))) <= radio_hueco() * 1.15:
			return "hueco:%d" % int(g["i"])
	return ""

## El esquema de la página, con las casillas que acaba de poner lo último escrito. Solo se rehace al cambiar la página.
func _casillas_de_pagina(res: Dictionary) -> Dictionary:
	var c: Grimorio = caster()
	var clave: String = String(res.get("clave", ""))
	if String(_cas.get("clave", "?")) != clave or int(_cas.get("pagina", -1)) != c.page:
		var r: Dictionary = Casillas.calcular(res.get("hechizo") as Hechizo)
		var nuevas: Dictionary = Casillas.nuevas(r, _cas["r"]) if int(_cas.get("pagina", -1)) == c.page else {}
		_cas = {"clave": clave, "pagina": c.page, "r": r, "nuevas": nuevas, "t": _reloj}
	return _cas

## Bajo la rueda: a la izquierda, las casillas que toca el hechizo vistas desde arriba; a la derecha, la tinta y lo que hace en palabras. Con el ratón sobre una nota o sobre un hueco
## escrito enseña ESE cambio (marco grueso = casillas que pone; raya = las que dejaría de tocar).
func _dibujar_esquema(r: Rect2, y_rueda: float) -> void:
	var c: Grimorio = caster()
	var res: Dictionary = c.resumen_pagina(c.page)
	var prev: Dictionary = vista_previa(_sobre)
	var con_prev: bool = prev.has("r")
	if res.is_empty() or (bool(res.get("vacia", true)) and prev.is_empty()):
		return
	var cas: Dictionary = _casillas_de_pagina(res)
	var y0: float = y_rueda + 14.0
	var caja := Rect2(Vector2(r.position.x + 22.0, y0), Vector2((r.size.x - 44.0) * 0.54, r.end.y - 34.0 - y0))
	var ver: Dictionary = prev["r"] if con_prev else cas["r"]
	var late: float = 0.5 + 0.5 * sin(_reloj * 7.0)
	if not (ver["golpe"] as Dictionary).is_empty():
		var resaltar: Dictionary = {}
		if con_prev:
			resaltar = prev["nuevas"]
		elif _reloj - float(cas["t"]) < T_NUEVAS:
			resaltar = cas["nuevas"]
		var lejos: Vector2i = Casillas.extension(ver)
		var filas: int = 7 if lejos.y >= 3 else 5
		Casillas.dibujar(self, caja, ver, prev["color"] if con_prev else color_de_pagina(), TINTA, resaltar, late, prev["perdidas"] if con_prev else {}, filas, clampi(lejos.x + 3, 10, 14))
	var x: float = caja.end.x + 12.0
	var ancho: float = r.end.x - 22.0 - x
	_dibujar_coste(Vector2(x + ancho * 0.5, y0 + 4.0), ancho, float(prev["tinta"]) if con_prev else -1.0)
	var lineas: PackedStringArray = PackedStringArray()
	if not prev.is_empty():
		lineas.append(String(prev["titulo"]) + (":" if con_prev and String(prev["texto"]) != "" else ""))
		if prev.has("aviso"):
			lineas.append(String(prev["aviso"]))
		elif String(prev["texto"]) != "":
			lineas.append_array(String(prev["texto"]).split(" · ").slice(0, 2))
		elif String(prev["r"]["nota"]) != "":
			lineas.append(String(prev["r"]["nota"]))
	elif String(ver["nota"]) != "":
		lineas.append_array(String(ver["nota"]).split(" · ").slice(0, 3))
	var y: float = y0 + 52.0
	for l in lineas:
		if y > caja.end.y + 6.0:
			break
		_texto(Vector2(x, y), l, 13, TINTA if y < y0 + 60.0 and not prev.is_empty() else Color(TINTA, 0.8), false, ancho)
		y += 16.0

## `previsto` ≥ 0: la tinta que costaría con lo que se está mirando (tanda 3): se pinta el tramo de más y el texto pasa a «tinta 8 → 18».
func _dibujar_coste(centro: Vector2, ancho: float, previsto: float = -1.0) -> void:
	var c: Grimorio = caster()
	if c == null:
		return
	var res: Dictionary = c.resumen_pagina(c.page)
	if res.is_empty() or (bool(res.get("vacia", true)) and previsto < 0.0):
		return
	var coste: float = float(res.get("tinta_prevista", 0.0))
	var t: Tinta = c.get("tinta") as Tinta
	var hay: float = t.actual if t != null else Tinta.MAXIMA_INICIAL
	var tope: float = maxf(Tinta.MAXIMA_INICIAL, hay)
	var r := Rect2(centro - Vector2(ancho * 0.5, 0.0), Vector2(ancho, 10.0))
	draw_rect(r, Color(TINTA, 0.10))
	draw_rect(Rect2(r.position, Vector2(ancho * clampf(coste / tope, 0.0, 1.0), r.size.y)), Color(RUBI, 0.75) if coste > hay else Color(TINTA, 0.65))
	draw_line(Vector2(r.position.x + ancho * clampf(hay / tope, 0.0, 1.0), r.position.y - 3.0), Vector2(r.position.x + ancho * clampf(hay / tope, 0.0, 1.0), r.end.y + 3.0), _c_acento, 2.0)
	if previsto >= 0.0 and int(ceil(previsto)) != int(ceil(coste)):
		var xa: float = r.position.x + ancho * clampf(minf(coste, previsto) / tope, 0.0, 1.0)
		var xb: float = r.position.x + ancho * clampf(maxf(coste, previsto) / tope, 0.0, 1.0)
		draw_rect(Rect2(Vector2(xa, r.position.y), Vector2(xb - xa, r.size.y)), Color(RUBI if previsto > hay else _c_acento, 0.55))
		_texto(Vector2(centro.x, r.end.y + 20.0), "tinta %d → %d de %d" % [int(ceil(coste)), int(ceil(previsto)), int(hay)], 14, RUBI if previsto > hay else TINTA, true, ancho)
		return
	_texto(Vector2(centro.x, r.end.y + 20.0), "tinta %d de %d" % [int(ceil(coste)), int(hay)], 14, Color(TINTA, 0.8), true, ancho)
