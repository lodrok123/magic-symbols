extends Control
## 10/12 · El DIBUJO de la lámina de un puzle (1800 × 720): plano, columna central y la captura del juego. Se pinta dentro de un SubViewport (lo monta `herramientas/lamina_puzle.gd`) y se guarda.
## Lo que lee de la plantilla y cómo, en `lamina_puzle.gd` (Lamina).

const Lamina = preload("res://herramientas/generador_mapas/lamina_puzle.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Paleta = preload("res://herramientas/generador_mapas/paleta_salas.gd")
const EditorPlantilla = preload("res://herramientas/generador_mapas/editor_plantilla.gd")
const ModoSalas = preload("res://herramientas/generador_mapas/modo_salas.gd")
const TAM_LAMINA: Vector2i = Vector2i(1800, 720)
const TAM_JUEGO: int = 620
const C_FONDO: Color = Color("112426")
const C_PANEL: Color = Color("172f30")
const C_BORDE: Color = Color("b79a64")
const C_TEXTO: Color = Color("f5e8c9")
const C_ROTULO: Color = Color("89d6cb")
const C_PASO: Color = Color("ffcd80")
const C_RUTA: Color = Color("80dfdf")
const C_SUELO: Color = Color("304442")
const C_SUELO_L: Color = Color("52645a")
const C_FUERA: Color = Color("203536")
const C_MURO: Color = Color("68756b")
const C_MURO_L: Color = Color("2f3a35")
const C_AGUA: Color = Color("2e6c8a")

var e: Dictionary = {}
var n: int = 1                              ## el número de la lámina («0N / VISTA CENITAL»)
var juego: Texture2D = null                 ## la captura del juego (620 × 620)
var tw: int = 0
var th: int = 0
var _f_cuerpo: Font = null
var _f_titulo: Font = null
var _f_negrita: Font = null
var _g: Rect2i = Rect2i()                   ## las casillas que se dibujan (el plano + lo que la ruta pisa fuera de él)
var _cs: float = 40.0
var _o: Vector2 = Vector2.ZERO              ## esquina de arriba a la izquierda de la casilla `_g.position`
var _ps: Array = []
var _ruta: Dictionary = {}
var marcas: Array = []                      ## 29/12: en una sala, [pid, posición en la captura (0..1)] de cada enemigo
var _sala: String = ""                      ## 29/12: el texto, solo si es una sala de enemigos del editor (`Lamina.es_sala`)

func _init() -> void:
	var f1: SystemFont = SystemFont.new()
	f1.font_names = PackedStringArray(["Segoe UI", "Arial"])
	_f_cuerpo = f1
	var f2: SystemFont = SystemFont.new()
	f2.font_names = PackedStringArray(["Georgia", "Cambria", "Times New Roman"])
	_f_titulo = f2
	var f3: SystemFont = SystemFont.new()
	f3.font_names = PackedStringArray(["Segoe UI Semibold", "Segoe UI", "Arial"])
	f3.font_weight = 650
	_f_negrita = f3

func preparar(p_e: Dictionary, p_n: int, p_juego: Texture2D, p_tw: int = 0) -> void:
	e = p_e
	n = p_n
	juego = p_juego
	tw = p_tw if p_tw > 0 else Catalogo.ancho_de_prueba(e)
	th = int(e["alto"])
	_ps = Lamina.piezas(e, tw, th)
	_ruta = Lamina.ruta(e, tw, th)
	_sala = Catalogo.texto_de(String(e["id"])) if Lamina.es_sala(e) else ""
	size = Vector2(TAM_LAMINA)
	custom_minimum_size = size
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), C_FONDO)
	if e.is_empty():
		return
	_plano()
	_centro()
	_derecha()

# --- texto ---------------------------------------------------------------------------------------------------------

func _t(texto: String, pos: Vector2, tam: int, col: Color, fuente: Font = null, ancho: float = -1.0, alin: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(fuente if fuente != null else _f_cuerpo, pos, texto, alin, ancho, tam, col)

func _reducido(texto: String, fuente: Font, tam: int, ancho: float) -> int:
	var t: int = tam
	while t > 20 and fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x > ancho:
		t -= 2
	return t

# --- columna izquierda: el plano -----------------------------------------------------------------------------------

func _pc(c: Vector2) -> Vector2:
	return _o + (c - Vector2(_g.position) + Vector2(0.5, 0.5)) * _cs

func _plano() -> void:
	_t("%02d    /    VISTA CENITAL" % n, Vector2(60, 65), 16, C_ROTULO)
	var tam_txt: String = "%d × %d CASILLAS" % [tw, th]
	_t(tam_txt, Vector2(590.0 - _f_cuerpo.get_string_size(tam_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 65), 16, C_ROTULO)
	draw_rect(Rect2(60, 98, 530, 530), C_PANEL)
	draw_rect(Rect2(60, 98, 530, 530), C_BORDE, false, 1.5)
	# lo que se dibuja: el plano y todo lo que la ruta (o la entrada) pisa fuera de él
	var lo: Vector2i = Vector2i(0, 0)
	var hi: Vector2i = Vector2i(tw, th)                       # (fin excluido)
	var pts: Array = [_ruta["inicio"]]
	for tz in (_ruta["trazos"] as Array):
		pts.append(tz["a"])
		pts.append(tz["b"])
	for q in pts:
		lo = Vector2i(mini(lo.x, (q as Vector2i).x), mini(lo.y, (q as Vector2i).y))
		hi = Vector2i(maxi(hi.x, (q as Vector2i).x + 1), maxi(hi.y, (q as Vector2i).y + 1))
	_g = Rect2i(lo, hi - lo)
	var lado: String = Lamina.lado_entrada(e)
	var caja: Rect2 = Rect2(70, 108, 510, 510)
	var margen: float = 56.0                                  # el sitio de la flecha de entrada, en el lado por el que se entra
	match lado:
		"s":
			caja.size.y -= margen
		"n":
			caja.position.y += margen
			caja.size.y -= margen
		"e":
			caja.size.x -= margen
		"o":
			caja.position.x += margen
			caja.size.x -= margen
	_cs = minf(caja.size.x / float(_g.size.x), caja.size.y / float(_g.size.y))
	_cs = minf(_cs, 110.0)
	_o = caja.position + (caja.size - Vector2(_g.size) * _cs) * 0.5
	if _sala != "":
		ModoSalas.dibujar_plano(self, _sala, _pc(Vector2.ZERO) - Vector2(_cs, _cs) * 0.5, _cs)     # los mismos dibujos que el editor
		_entrada()
		return
	var filas: Array = Catalogo._filas_estiradas(e, tw)
	for y in range(_g.position.y, _g.end.y):
		for x in range(_g.position.x, _g.end.x):
			var r: Rect2 = Rect2(_pc(Vector2(x, y)) - Vector2(_cs, _cs) * 0.5, Vector2(_cs, _cs))
			var dentro: bool = x >= 0 and y >= 0 and y < filas.size() and x < String(filas[y]).length()
			var ch: String = String(filas[y])[x] if dentro else ""
			if not dentro:
				draw_rect(r.grow(-1.0), C_FUERA)
				continue
			match ch:
				" ":
					pass
				"#":
					draw_rect(r.grow(-1.0), C_MURO)
					draw_rect(r.grow(-1.5), C_MURO_L, false, 2.0)
					draw_line(r.position + Vector2(_cs * 0.12, _cs * 0.5), r.position + Vector2(_cs * 0.88, _cs * 0.5), C_MURO_L, 1.5)
				"~", "c":
					draw_rect(r.grow(-1.0), C_AGUA)
					draw_rect(r.grow(-1.5), Color("5aa8c8"), false, 1.5)
					for k in range(2):
						var yy: float = r.position.y + _cs * (0.35 + 0.3 * k)
						draw_polyline(PackedVector2Array([Vector2(r.position.x + _cs * 0.2, yy), Vector2(r.position.x + _cs * 0.4, yy - _cs * 0.06), Vector2(r.position.x + _cs * 0.6, yy), Vector2(r.position.x + _cs * 0.8, yy - _cs * 0.06)]), Color(1, 1, 1, 0.35), 1.5)
				_:
					_suelo(r)
	# letras del plano que son una pieza o un símbolo (las que ya tienen pieza encima no se repiten)
	var tapadas: Dictionary = {}
	for p in _ps:
		tapadas[Vector2i(int(p["x"]), int(p["y"]))] = true
	for y in range(mini(th, filas.size())):
		for x in range(mini(tw, String(filas[y]).length())):
			var ch2: String = String(filas[y])[x]
			if "#.~c ".contains(ch2) or tapadas.has(Vector2i(x, y)):
				continue
			if ch2 == "T":
				_icono("brasero", _pc(Vector2(x, y)), "")
			else:
				_circulo_letra(_pc(Vector2(x, y)), ch2, ch2)
	_piezas()
	_trazos()
	_rotulos()
	_entrada()

func _suelo(r: Rect2) -> void:
	draw_rect(r.grow(-1.0), C_SUELO)
	draw_rect(r.grow(-1.5), C_SUELO_L, false, 1.5)
	draw_polyline(PackedVector2Array([r.position + Vector2(_cs * 0.08, _cs * 0.7), r.position + Vector2(_cs * 0.08, _cs * 0.1), r.position + Vector2(_cs * 0.75, _cs * 0.1)]), Color("425650"), 1.2)

func _piezas() -> void:
	for p in _ps:
		_icono(String(p["tipo"]), _pc(Vector2(int(p["x"]), int(p["y"]))), String(p["id"]), p)


## Los ids de las piezas que se repiten de tipo (dos pulsadores, dos receptores…), con un fondo oscuro, por ENCIMA de la ruta para que se lean.
func _rotulos() -> void:
	var por_tipo: Dictionary = {}
	for p in _ps:
		por_tipo[String(p["tipo"])] = int(por_tipo.get(String(p["tipo"]), 0)) + 1
	for p in _ps:
		var tipo: String = String(p["tipo"])
		if int(por_tipo[tipo]) <= 1 or tipo == "secuencia":
			continue
		var c: Vector2 = _pc(Vector2(int(p["x"]), int(p["y"])))
		var tam: int = maxi(11, int(_cs * 0.17))
		var txt: String = String(p["id"])
		var w: float = _f_cuerpo.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 8.0
		var r: Rect2 = Rect2(c.x - w * 0.5, c.y + _cs * 0.5 - tam - 8.0, w, tam + 5.0)
		draw_rect(r, Color(C_FONDO, 0.85))
		_t(txt, Vector2(r.position.x + 4.0, r.end.y - 4.0), tam, C_TEXTO)


func _circulo_letra(c: Vector2, letra: String, clave: String) -> void:
	var col: Color = EditorPlantilla._color_de(clave)
	draw_circle(c, _cs * 0.3, col)
	draw_arc(c, _cs * 0.3, 0.0, TAU, 28, Color(0, 0, 0, 0.45), 2.0, true)
	var tam: int = maxi(12, int(_cs * 0.34))
	_t(letra.substr(0, 1).to_upper(), c + Vector2(-_cs * 0.5, tam * 0.36), tam, Color("172426"), _f_negrita, _cs, HORIZONTAL_ALIGNMENT_CENTER)

## El icono de una pieza por tipo, centrado en `c`, de lado ≈ una casilla.
func _icono(tipo: String, c: Vector2, id: String, p: Dictionary = {}) -> void:
	var u: float = _cs
	match tipo:
		"brasero":
			draw_circle(c, u * 0.5, Color(1.0, 0.52, 0.18, 0.18))
			draw_circle(c, u * 0.3, Color("231f1d"))
			draw_arc(c, u * 0.3, 0.0, TAU, 28, Color("d09250"), maxf(2.0, u * 0.05), true)
			_llama(c, u * 0.3)
		"cofre":
			var r: Rect2 = Rect2(c - Vector2(u * 0.34, u * 0.25), Vector2(u * 0.68, u * 0.5))
			draw_rect(r, Color("7d4f26"))
			draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.42)), Color("96612f"))
			draw_rect(r, Color("e0b343"), false, maxf(2.0, u * 0.05))
			draw_rect(Rect2(c.x - u * 0.05, r.position.y + r.size.y * 0.3, u * 0.1, u * 0.16), Color("f2d36b"))
			draw_line(Vector2(r.position.x, r.position.y + r.size.y * 0.42), Vector2(r.end.x, r.position.y + r.size.y * 0.42), Color("e0b343"), maxf(1.5, u * 0.035))
		"pulsador":
			var r2: Rect2 = Rect2(c - Vector2(u * 0.36, u * 0.36), Vector2(u * 0.72, u * 0.72))
			draw_rect(r2, Color("2a4448"))
			draw_rect(r2, Color("80dfdf"), false, maxf(2.0, u * 0.045))
			var par: Dictionary = p.get("par", {})
			if String(par.get("modo", "")) == "presencia" and par.has("peso"):
				_pesa(c, u)
			elif String(par.get("modo", "")) == "presencia":
				_huellas(c, u)
			else:
				draw_circle(c, u * 0.17, Color("80dfdf", 0.25))
				draw_arc(c, u * 0.17, 0.0, TAU, 24, Color("80dfdf"), maxf(1.5, u * 0.035), true)
		"roca", "roca_empujable":
			var pts: PackedVector2Array = PackedVector2Array()
			for k in range(9):
				var a: float = TAU * k / 9.0 + 0.3
				var rr: float = u * (0.36 if k % 2 == 0 else 0.3)
				pts.append(c + Vector2(cos(a), sin(a) * 0.85) * rr)
			draw_colored_polygon(pts, Color("8f938b"))
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color("3f4540"), maxf(2.0, u * 0.04))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.18, -u * 0.12), c + Vector2(u * 0.02, -u * 0.2), c + Vector2(u * 0.1, -u * 0.05), c + Vector2(-u * 0.08, 0.0)]), Color("b3b7ad"))
		"receptor":
			var r3: Rect2 = Rect2(c - Vector2(u * 0.36, u * 0.36), Vector2(u * 0.72, u * 0.72))
			draw_rect(r3, Color("3b4d4c"))
			draw_rect(r3, Color("1e2d2e"), false, 2.0)
			draw_arc(c, u * 0.26, 0.0, TAU, 28, Color("80dfdf"), maxf(2.0, u * 0.06), true)
			draw_arc(c, u * 0.12, 0.0, TAU, 20, Color("80dfdf"), maxf(2.0, u * 0.05), true)
		"puerta", "reja":
			var r4: Rect2 = Rect2(c - Vector2(u * 0.36, u * 0.4), Vector2(u * 0.72, u * 0.8))
			draw_rect(r4, Color("1d2425"))
			for k in range(4):
				var xx: float = r4.position.x + r4.size.x * (0.14 + 0.24 * k)
				draw_line(Vector2(xx, r4.position.y + 3.0), Vector2(xx, r4.end.y - 3.0), Color("9aa3a0"), maxf(2.0, u * 0.06))
			draw_line(Vector2(r4.position.x, r4.position.y + r4.size.y * 0.35), Vector2(r4.end.x, r4.position.y + r4.size.y * 0.35), Color("737b78"), maxf(1.5, u * 0.04))
			draw_rect(r4, Color("b0b7b3"), false, maxf(2.0, u * 0.05))
		"mural":
			var r5: Rect2 = Rect2(c - Vector2(u * 0.36, u * 0.36), Vector2(u * 0.72, u * 0.72))
			draw_rect(r5, Color("17383c"))
			draw_rect(r5, C_RUTA, false, maxf(2.0, u * 0.045))
			var a1: Vector2 = c + Vector2(u * 0.2, u * 0.16)
			var a2: Vector2 = c + Vector2(0.0, -u * 0.2)
			var a3: Vector2 = c + Vector2(-u * 0.2, u * 0.16)
			draw_polyline(PackedVector2Array([a1, a2, a3]), C_RUTA, maxf(1.5, u * 0.035))
			for q in [a1, a2, a3]:
				draw_circle(q, maxf(2.0, u * 0.045), C_RUTA)
		"bancal":
			draw_colored_polygon(_elipse(c + Vector2(0, u * 0.12), u * 0.34, u * 0.17), Color("5a3b22"))
			for s in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, u * 0.08), c + Vector2(s * u * 0.3, -u * 0.12), c + Vector2(s * u * 0.12, u * 0.0)]), Color("63c05f"))
			draw_line(c + Vector2(0, u * 0.12), c + Vector2(0, -u * 0.22), Color("7dd878"), maxf(2.0, u * 0.05))
		"puente":
			var celdas: Array = (p.get("celdas", []) as Array) if not p.is_empty() else []
			if celdas.is_empty():
				celdas = [Vector2i(int(p.get("x", 0)), int(p.get("y", 0)))]
			var vertical: bool = String((p.get("par", {}) as Dictionary).get("dir", "n")) in ["n", "s"]
			for cc in celdas:
				var cp: Vector2 = _pc(Vector2(cc))
				for k in range(3):
					var off: float = (k - 1) * u * 0.27
					var rr2: Rect2 = Rect2(cp + (Vector2(-u * 0.4, off - u * 0.11) if vertical else Vector2(off - u * 0.11, -u * 0.4)), Vector2(u * 0.8, u * 0.22) if vertical else Vector2(u * 0.22, u * 0.8))
					draw_rect(rr2, Color("a9783e", 0.85))
					draw_rect(rr2, Color("4a3018"), false, 1.5)
		"veta":
			var celdas2: Array = (p.get("celdas", []) as Array) if not p.is_empty() else []
			var pts2: PackedVector2Array = PackedVector2Array()
			for cc2 in celdas2:
				pts2.append(_pc(Vector2(cc2)))
			if pts2.size() >= 2:
				draw_polyline(pts2, Color("7a3b10"), maxf(4.0, u * 0.14), true)
				draw_polyline(pts2, Color("ffb43c"), maxf(2.5, u * 0.08), true)
			draw_circle(c, u * 0.17, Color("fff0a0", 0.35))
			draw_circle(c, u * 0.11, Color("ffb43c"))
			draw_arc(c, u * 0.15, 0.0, TAU, 20, Color("fff0a0"), maxf(1.5, u * 0.035), true)
		"secuencia":
			pass                                                     # la clave oculta: no se dibuja
		_:
			_circulo_letra(c, tipo, tipo)

## Placa de peso: una pesa (cuerpo trapezoidal con asa).
func _pesa(c: Vector2, u: float) -> void:
	var col: Color = Color("80dfdf")
	draw_line(c + Vector2(-u * 0.2, 0), c + Vector2(u * 0.2, 0), col, maxf(3.0, u * 0.07))
	for s in [-1.0, 1.0]:
		draw_rect(Rect2(c + Vector2(u * (0.2 if s > 0 else -0.3), -u * 0.17), Vector2(u * 0.1, u * 0.34)), col)
		draw_rect(Rect2(c + Vector2(u * (0.12 if s > 0 else -0.2), -u * 0.1), Vector2(u * 0.08, u * 0.2)), Color(col, 0.75))


## Placa de presencia: dos huellas (suela y puntera).
func _huellas(c: Vector2, u: float) -> void:
	var col: Color = Color("80dfdf")
	for k in range(2):
		var o: Vector2 = c + Vector2((-0.1 if k == 0 else 0.11) * u, (0.06 if k == 0 else -0.08) * u)
		draw_colored_polygon(_elipse(o + Vector2(0, u * 0.07), u * 0.065, u * 0.1), col)
		draw_colored_polygon(_elipse(o + Vector2(0, -u * 0.07), u * 0.055, u * 0.07), col)


func _elipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for k in range(20):
		var a: float = TAU * k / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

func _llama(c: Vector2, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.75), c + Vector2(-r * 0.8, r * 0.3), c + Vector2(-r * 0.55, -r * 0.4), c + Vector2(-r * 0.3, -r * 0.1), c + Vector2(0, -r * 1.1),
		c + Vector2(r * 0.7, r * 0.2)]), Color("ff8538"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.65), c + Vector2(-r * 0.35, r * 0.3), c + Vector2(r * 0.05, -r * 0.3), c + Vector2(r * 0.4, r * 0.3)]), Color("ffe296"))

# --- la ruta ---------------------------------------------------------------------------------------------------------

func _flecha(a: Vector2, b: Vector2, col: Color, ancho: float, punta: float) -> void:
	var d: Vector2 = (b - a)
	if d.length() < 1.0:
		return
	var u: Vector2 = d.normalized()
	var base: Vector2 = b - u * punta
	draw_line(a, base, col, ancho, true)
	var v: Vector2 = Vector2(-u.y, u.x)
	draw_colored_polygon(PackedVector2Array([b, base + v * punta * 0.55, base - v * punta * 0.55]), col)

func _trazos() -> void:
	var corto: float = _cs * 0.34                                  # los trazos salen y llegan al borde del icono, no a su centro
	for tz in (_ruta["trazos"] as Array):
		var a: Vector2 = _pc(Vector2(tz["a"]))
		var b: Vector2 = _pc(Vector2(tz["b"]))
		var dir: Vector2 = (b - a).normalized() if (b - a).length() > 0.5 else Vector2.ZERO
		match String(tz["t"]):
			"anda":
				var pts: Array = tz.get("puntos", [tz["a"], tz["b"]])
				for k in range(pts.size() - 1):
					draw_dashed_line(_pc(Vector2(pts[k])), _pc(Vector2(pts[k + 1])), C_RUTA, 3.0, 9.0, true, true)
				if pts.size() >= 2:
					var fin: Vector2 = _pc(Vector2(pts[pts.size() - 1]))
					var dv: Vector2 = (fin - _pc(Vector2(pts[pts.size() - 2]))).normalized()
					var vv: Vector2 = Vector2(-dv.y, dv.x)
					var pm: Vector2 = fin - dv * (_cs * 0.1)
					draw_colored_polygon(PackedVector2Array([pm + dv * 8.0, pm - dv * 6.0 + vv * 8.0, pm - dv * 6.0 - vv * 8.0]), C_RUTA)
			"hechizo":
				var col: Color = Lamina.COLOR_ELEMENTO.get(String(tz["elem"]), C_PASO)
				if dir != Vector2.ZERO:
					_flecha(a + dir * corto * 0.6, b - dir * corto, col, 4.0, 13.0)
			"empuje":
				if dir != Vector2.ZERO:
					_flecha(a, b, Color(C_TEXTO, 0.95), 5.0, 14.0)
			"abre":
				draw_arc(b, _cs * 0.46, 0.0, TAU, 32, C_PASO, 2.5, true)
	for tz in (_ruta["trazos"] as Array):
		if int(tz["n"]) > 0:
			var bb: Vector2 = _pc(Vector2(tz["b"])) + Vector2(-_cs * 0.34, -_cs * 0.34)
			var rr: float = maxf(9.0, _cs * 0.19)
			draw_circle(bb, rr, Color("ffcf7e"))
			draw_arc(bb, rr, 0.0, TAU, 20, Color("172426"), 1.5, true)
			var tam: int = int(rr * 1.35)
			_t(str(int(tz["n"])), bb + Vector2(-rr, tam * 0.36), tam, Color("172426"), _f_negrita, rr * 2.0, HORIZONTAL_ALIGNMENT_CENTER)

func _entrada() -> void:
	var lado: String = Lamina.lado_entrada(e)
	var c: Vector2 = _pc(Vector2(_ruta["inicio"]))
	var d: Vector2i = Lamina.DIRS[lado]
	# la flecha de entrada: fuera del plano, en el lado de la puerta, apuntando hacia dentro, a la altura (o la columna) de la casilla de entrada
	var dv: Vector2 = Vector2(d)
	var borde: Vector2 = c
	match lado:
		"s":
			borde = Vector2(c.x, _o.y + _g.size.y * _cs)
		"n":
			borde = Vector2(c.x, _o.y)
		"e":
			borde = Vector2(_o.x + _g.size.x * _cs, c.y)
		"o":
			borde = Vector2(_o.x, c.y)
	var punta: Vector2 = borde + dv * 10.0
	var base: Vector2 = borde + dv * 38.0
	var v: Vector2 = Vector2(-dv.y, dv.x)
	draw_colored_polygon(PackedVector2Array([punta, base + v * 15.0, base - dv * 8.0, base - v * 15.0]), C_TEXTO)
	var txt: String = "ENTRADA " + String(Lamina.NOMBRE_LADO[lado])
	var anc: float = _f_cuerpo.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var pt: Vector2
	match lado:
		"s":
			pt = Vector2(325.0 - anc * 0.5, 662.0)
		"n":
			pt = Vector2(325.0 - anc * 0.5, 662.0)
		"e":
			pt = Vector2(325.0 - anc * 0.5, 662.0)
		_:
			pt = Vector2(325.0 - anc * 0.5, 662.0)
	_t(txt, pt, 16, C_ROTULO)
	# Mid, que es donde se para en la captura: un punto discreto en su casilla
	draw_circle(c + Vector2(0, 0), _cs * 0.1, Color(C_TEXTO, 0.9))

# --- columna central -------------------------------------------------------------------------------------------------

func _centro() -> void:
	var x: float = 635.0
	var ancho: float = 480.0
	var tipo: String = String(e.get("tipo", "premio")).to_upper()
	var dif: int = int(e.get("dificultad", 0))
	var cab: String = "CATÁLOGO    /    %s" % tipo + (("     •     NIVEL %d" % dif) if dif > 0 else "")
	_t(cab, Vector2(x, 94), 17, C_ROTULO)
	var titulo: String = String(e.get("titulo", e.get("id", "")))
	var tam_t: int = _reducido(titulo, _f_titulo, 54, ancho)
	_t(titulo, Vector2(x - 3.0, 167), tam_t, C_TEXTO, _f_titulo)
	if _sala != "":
		_centro_sala(x, ancho)
		_pie(x, ancho, dif)
		return
	var y: float = 215.0
	var meta: String = String(e.get("pide", ""))
	for l in Lamina.envolver(meta, _f_cuerpo, 21, ancho).slice(0, 3):
		_t(l, Vector2(x, y), 21, C_TEXTO)
		y += 28.0
	y = maxf(y + 34.0, 290.0)
	var ps: Array = Lamina.pasos(e, tw, th)
	var i: int = 0
	for p in ps:
		var num: String = "%02d    " % (i + 1)
		var f_num: float = _f_negrita.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var lin_t: PackedStringArray = Lamina.envolver(String(p[0]), _f_negrita, 24, ancho - f_num)
		var lin_x: PackedStringArray = Lamina.envolver(String(p[1]), _f_cuerpo, 20, ancho)
		var alto: float = 28.0 * mini(lin_t.size(), 2) + 12.0 + 28.0 * mini(lin_x.size(), 3) + 34.0
		if y + alto > 620.0 and i > 0:
			break
		_t(num, Vector2(x, y), 24, C_PASO, _f_negrita)
		for l_t in lin_t.slice(0, 2):
			_t(l_t, Vector2(x + f_num, y), 24, C_PASO, _f_negrita)
			y += 30.0
		y += 8.0
		for l2 in lin_x.slice(0, 3):
			_t(l2, Vector2(x, y), 20, C_TEXTO)
			y += 28.0
		y += 34.0
		i += 1
	_pie(x, ancho, dif)


## El pie de la columna central: validación y runas.
func _pie(x: float, ancho: float, dif: int) -> void:
	var val: String = String(e.get("validacion", "pendiente"))
	var marca: String = String(Catalogo.MARCA_VALIDACION.get(val, "○"))
	_t("Validación: %s %s" % [marca, val] + (("  ·  dificultad %d" % dif) if dif > 0 else ""), Vector2(x, 650), 16, C_ROTULO)
	var runas: String = Lamina.linea_runas(e)
	if runas == "":
		return
	var ly: float = 674.0
	for l3 in Lamina.envolver(runas, _f_cuerpo, 15, ancho).slice(0, 2):
		_t(l3, Vector2(x, ly), 15, Color(C_ROTULO, 0.85))
		ly += 20.0

## La columna central de una sala de enemigos: quién hay, con qué cubrirse, qué más, y lo que haya escrito quien la hizo.
func _centro_sala(x: float, ancho: float) -> void:
	var d: Dictionary = Lamina.datos_sala(_sala)
	var y: float = 208.0
	y = _seccion("ENEMIGOS", d["enemigos"], x, y, 2, ancho)
	if (d["enemigos"] as Array).is_empty():
		_t("ninguno", Vector2(x, y), 19, C_TEXTO)
		y += 34.0
	if bool(d["puestos"]):
		ModoSalas.dibujar_elemento(self, Rect2(x, y - 4.0, 30, 30), "puesto")
		_t("Los números unidos: puestos entre los que corre el hondero", Vector2(x + 40.0, y + 17.0), 15, C_TEXTO)
		y += 40.0
	if not (d["cobertura"] as Array).is_empty():
		_t("COBERTURA", Vector2(x, y + 20.0), 15, C_ROTULO, _f_negrita)
		y += 30.0
		for f in d["cobertura"]:
			ModoSalas.dibujar_elemento(self, Rect2(x, y, 32, 32), String(f["pid"]))
			_t(String(f["nombre"]), Vector2(x + 42.0, y + 22.0), 19, C_TEXTO)
			var renglones: PackedStringArray = Lamina.envolver(String(Lamina.LEYENDA_COBERTURA.get(f["pid"], "")), _f_cuerpo, 15, ancho - 170.0)
			for k in range(renglones.size()):
				_t(renglones[k], Vector2(x + 170.0, y + 22.0 + k * 18.0), 15, Color(C_TEXTO, 0.75))
			y += maxf(38.0, renglones.size() * 18.0 + 14.0)
	if not (d["otros"] as Array).is_empty():
		y = _seccion("OTROS", d["otros"], x, y, 1 if (d["otros"] as Array).size() < 3 else 2, ancho)
	for p in Lamina.pasos_de(e):
		for l in Lamina.envolver("%s: %s" % [p[0], p[1]], _f_cuerpo, 15, ancho):
			if y < 606.0:
				_t(l, Vector2(x, y + 18.0), 15, C_PASO)
				y += 20.0
	for nota in d["notas"]:
		for l in Lamina.envolver(String(nota), _f_cuerpo, 15, ancho):
			if y < 606.0:
				_t(l, Vector2(x, y + 18.0), 15, C_TEXTO)
				y += 20.0


## Un rótulo y sus elementos («1 × Hondero» con su dibujo), en `columnas`. Devuelve dónde acaba.
func _seccion(rotulo: String, filas: Array, x: float, y: float, columnas: int, ancho: float) -> float:
	_t(rotulo, Vector2(x, y + 20.0), 15, C_ROTULO, _f_negrita)
	y += 30.0
	var paso: float = ancho / columnas
	for i in range(filas.size()):
		var f: Dictionary = filas[i]
		var q: Vector2 = Vector2(x + (i % columnas) * paso, y + (i / columnas) * 36.0)
		if Paleta.ficha(String(f["pid"])).is_empty():
			_circulo_en(q + Vector2(15, 15))
		else:
			ModoSalas.dibujar_elemento(self, Rect2(q, Vector2(30, 30)), String(f["pid"]))
		_t("%d × %s" % [int(f["n"]), f["nombre"]], q + Vector2(40.0, 22.0), 19, C_TEXTO)
	return y + ceilf(filas.size() / float(columnas)) * 36.0 + 4.0


func _circulo_en(c: Vector2) -> void:
	draw_circle(c, 13.0, Color(0.3, 0.7, 0.68))
	_t("?", c + Vector2(-13, 6), 17, Color("172426"), _f_negrita, 26.0, HORIZONTAL_ALIGNMENT_CENTER)


# --- columna derecha: la captura del juego ---------------------------------------------------------------------------

func _derecha() -> void:
	var r: Rect2 = Rect2(1150, 50, TAM_JUEGO, TAM_JUEGO)
	if _sala != "" and juego != null:          # la de una sala viene recortada a la sala: su alto, centrada
		var alto: float = TAM_JUEGO * float(juego.get_height()) / juego.get_width()
		r = Rect2(1150, 50 + (TAM_JUEGO - alto) * 0.5, TAM_JUEGO, alto)
	draw_rect(r.grow(8.0), C_PANEL)
	draw_rect(r.grow(8.0), C_BORDE, false, 1.5)
	if juego != null:
		draw_texture_rect(juego, r, false)
	else:
		draw_rect(r, Color("0c1a1b"))
		_t("sin captura del juego", r.get_center() + Vector2(-90, 0), 20, C_ROTULO)
	for m in marcas:                            # el dibujo del enemigo encima de donde empieza, con un pico hasta él
		var q: Vector2 = r.position + (m[1] as Vector2) * r.size
		var cen: Vector2 = q + Vector2(0, -30)
		draw_colored_polygon(PackedVector2Array([q + Vector2(0, -6), cen + Vector2(-8, 10), cen + Vector2(8, 10)]), C_TEXTO)
		draw_circle(cen, 18.0, C_TEXTO)
		ModoSalas.dibujar_elemento(self, Rect2(cen - Vector2(15, 15), Vector2(30, 30)), String(m[0]))
	var pie: String = "VISTA DEL JUEGO  •  Mid a la entrada" if _sala == "" else "VISTA DEL JUEGO  •  las señales marcan dónde empieza cada enemigo"
	_t(pie, Vector2(1150, 704), 14, Color(C_ROTULO, 0.8))

