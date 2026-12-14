extends Control
## 11/12 · EL DIAGRAMA DE BLOQUES del esqueleto de un nivel (docs/INVESTIGACION_GENERACION_COHERENTE_2026-12-11.md §6): una fila de bloques de izquierda a derecha, uno por línea del esqueleto.
## Los HITOS (inicio, lugares, jefe, salida) son bloques llenos con su título y «da X»; los TRAMOS son bloques discontinuos con sus segundos y sus papeles; debajo de cada bloque va lo que
## se lleva a esa altura (lo que se gana en ese bloque, con «+»); los avisos de la comprobación van en ROJO, pegados al bloque que los causa; abajo, la suma de segundos frente a la ruta.
## Mismo estilo y técnica que `lamina_dibujo.gd` (colores, fuentes del sistema, `draw_*` de un Control). Se usa dentro de un SubViewport (`herramientas/diagrama_esqueleto.gd`, que lo
## guarda en docs/esqueletos/<nivel>.png) o directamente en el panel del editor del recorrido.

const Dibujo = preload("res://herramientas/generador_mapas/lamina_dibujo.gd")
const Esqueleto = preload("res://herramientas/generador_mapas/esqueleto.gd")
const C_FONDO: Color = Dibujo.C_FONDO
const C_PANEL: Color = Dibujo.C_PANEL
const C_BORDE: Color = Dibujo.C_BORDE
const C_TEXTO: Color = Dibujo.C_TEXTO
const C_ROTULO: Color = Dibujo.C_ROTULO
const C_PASO: Color = Dibujo.C_PASO
const C_RUTA: Color = Dibujo.C_RUTA
const C_ROJO: Color = Color("ff7a6b")
const C_BIEN: Color = Color("86d38f")
const C_GRIS: Color = Color("8fa5a0")
const ANCHO_HITO: float = 210.0
const ANCHO_TRAMO: float = 250.0
const HUECO: float = 40.0
const MARGEN: float = 44.0
const Y_BLOQUES: float = 120.0
const ALTO_BLOQUE: float = 170.0

var esq: Dictionary = {}
var comp: Dictionary = {}
var _f_cuerpo: Font = null
var _f_titulo: Font = null
var _f_negrita: Font = null
var _x: Array = []                        ## la x de cada bloque
var _w: Array = []                        ## su ancho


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


## El esqueleto leído y su comprobación (`Esqueleto.comprobar`).
func preparar(p_esq: Dictionary, p_comp: Dictionary) -> void:
	esq = p_esq
	comp = p_comp
	_x = []
	_w = []
	var x: float = MARGEN
	for b in (esq.get("bloques", []) as Array):
		var w: float = ANCHO_TRAMO if String(b["tipo"]) == "tramo" else ANCHO_HITO
		_x.append(x)
		_w.append(w)
		x += w + HUECO
	var ancho: float = maxf(x - HUECO + MARGEN, 900.0)
	var alto: float = 700.0
	size = Vector2(ancho, alto)
	custom_minimum_size = size
	queue_redraw()


func _t(texto: String, pos: Vector2, tam: int, col: Color, fuente: Font = null) -> void:
	draw_string(fuente if fuente != null else _f_cuerpo, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)


## Un texto en varias líneas dentro de `ancho`; devuelve el alto que ha ocupado.
func _par(texto: String, pos: Vector2, ancho: float, tam: int, col: Color, fuente: Font = null, alin: int = HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var f: Font = fuente if fuente != null else _f_cuerpo
	draw_multiline_string(f, pos + Vector2(0, f.get_ascent(tam)), texto, alin, ancho, tam, -1, col)
	return f.get_multiline_string_size(texto, alin, ancho, tam).y


func _discontinuo(r: Rect2, col: Color, grosor: float) -> void:
	var lados: Array = [[r.position, r.position + Vector2(r.size.x, 0)], [r.position + Vector2(r.size.x, 0), r.end], [r.end, r.position + Vector2(0, r.size.y)], [r.position + Vector2(0, r.size.y), r.position]]
	for l in lados:
		var a: Vector2 = l[0]
		var b: Vector2 = l[1]
		var largo: float = a.distance_to(b)
		var u: Vector2 = (b - a) / maxf(largo, 0.001)
		var d: float = 0.0
		while d < largo:
			draw_line(a + u * d, a + u * minf(d + 12.0, largo), col, grosor, true)
			d += 20.0


func _flecha(a: Vector2, b: Vector2, col: Color) -> void:
	var u: Vector2 = (b - a).normalized()
	var base: Vector2 = b - u * 10.0
	draw_line(a, base, col, 3.0, true)
	var v: Vector2 = Vector2(-u.y, u.x)
	draw_colored_polygon(PackedVector2Array([b, base + v * 6.0, base - v * 6.0]), col)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), C_FONDO)
	if esq.is_empty():
		return
	var bl: Array = esq["bloques"]
	_t("ESQUELETO · %s" % String(esq["nombre"]), Vector2(MARGEN, 52), 36, C_TEXTO, _f_titulo)
	var trae: String = ", ".join(PackedStringArray(esq["trae"])) if not (esq["trae"] as Array).is_empty() else "nada"
	_t("estilo %s  ·  Mid trae: %s  ·  ruta objetivo %.0f s corriendo" % [String(esq["estilo"]), trae, float(esq["ruta"])], Vector2(MARGEN, 86), 20, C_ROTULO)
	var lleva_d: Array = comp.get("lleva_despues", [])
	var lleva_a: Array = comp.get("lleva_antes", [])
	var avisos: Array = comp.get("avisos", [])
	for i in range(bl.size()):
		var b: Dictionary = bl[i]
		var r: Rect2 = Rect2(_x[i], Y_BLOQUES, _w[i], ALTO_BLOQUE)
		var con_aviso: bool = false
		for a in avisos:
			con_aviso = con_aviso or int(a["bloque"]) == i
		if i > 0:
			_flecha(Vector2(_x[i - 1] + _w[i - 1] + 4.0, Y_BLOQUES + ALTO_BLOQUE * 0.5), Vector2(_x[i] - 4.0, Y_BLOQUES + ALTO_BLOQUE * 0.5), C_RUTA)
		if String(b["tipo"]) == "tramo":
			_tramo(b, r, con_aviso)
		else:
			_hito(b, r, con_aviso)
		# lo que se lleva
		var y: float = Y_BLOQUES + ALTO_BLOQUE + 16.0
		if i < lleva_d.size():
			var antes: Array = lleva_a[i]
			var viejas: PackedStringArray = PackedStringArray()
			var nuevas: PackedStringArray = PackedStringArray()
			for g in (lleva_d[i] as Array):
				if antes.has(g):
					viejas.append(String(g))
				else:
					nuevas.append(String(g))
			y += _par("lleva: " + (", ".join(viejas) if not viejas.is_empty() else "nada"), Vector2(r.position.x, y), r.size.x, 18, C_GRIS) + 2.0
			if not nuevas.is_empty():
				y += _par("+ " + ", ".join(nuevas), Vector2(r.position.x, y), r.size.x, 20, C_PASO, _f_negrita) + 6.0
		# los avisos de este bloque, en rojo
		y = maxf(y, Y_BLOQUES + ALTO_BLOQUE + 70.0)
		for a in avisos:
			if int(a["bloque"]) == i:
				y += _par("⚠ " + String(a["texto"]), Vector2(r.position.x, y), r.size.x, 17, C_ROJO) + 6.0
	# abajo: la suma frente a la ruta
	var suma: float = float(comp.get("suma", 0.0))
	var ruta: float = float(esq["ruta"])
	var bien: bool = absf(suma - ruta) <= ruta * Esqueleto.TOLERANCIA
	var yf: float = size.y - 78.0
	draw_line(Vector2(MARGEN, yf - 14.0), Vector2(size.x - MARGEN, yf - 14.0), Color(C_BORDE, 0.5), 2.0)
	var texto: String = "Suma de tramos: %.0f s   ·   ruta objetivo: %.0f s   (%+.0f %%)" % [suma, ruta, ((suma - ruta) / ruta * 100.0) if ruta > 0.0 else 0.0]
	_t(texto, Vector2(MARGEN, yf + 18.0), 28, C_BIEN if bien else C_ROJO, _f_negrita)
	var yb: float = yf + 36.0
	var ancho_barra: float = size.x - MARGEN * 2.0
	draw_rect(Rect2(MARGEN, yb, ancho_barra, 12), C_PANEL)
	var tope: float = maxf(suma, ruta) * 1.0
	if tope > 0.0:
		draw_rect(Rect2(MARGEN, yb, ancho_barra * suma / tope, 12), Color(C_BIEN if bien else C_ROJO, 0.85))
		draw_line(Vector2(MARGEN + ancho_barra * ruta / tope, yb - 4.0), Vector2(MARGEN + ancho_barra * ruta / tope, yb + 16.0), C_TEXTO, 3.0)
	var y_g: float = Y_BLOQUES + ALTO_BLOQUE + 330.0
	for a in avisos:
		if int(a["bloque"]) < 0:
			y_g += _par("⚠ " + String(a["texto"]), Vector2(MARGEN, minf(y_g, yf - 60.0)), size.x - MARGEN * 2.0, 18, C_ROJO)


func _hito(b: Dictionary, r: Rect2, con_aviso: bool) -> void:
	draw_rect(r, C_PANEL)
	draw_rect(r, C_ROJO if con_aviso else C_BORDE, false, 3.0)
	var tipo: String = String(b["tipo"])
	_t(tipo.to_upper(), r.position + Vector2(14, 28), 16, C_ROTULO)
	var titulo: String = Esqueleto.titulo_bloque(b)
	var y: float = r.position.y + 40.0
	y += _par(titulo, Vector2(r.position.x + 12, y), r.size.x - 24, 22, C_TEXTO, _f_negrita, HORIZONTAL_ALIGNMENT_CENTER) + 8.0
	if tipo == "lugar" and not (b["da"] as Array).is_empty():
		_par("da " + ", ".join(PackedStringArray(b["da"])), Vector2(r.position.x + 12, y), r.size.x - 24, 22, C_PASO, _f_negrita, HORIZONTAL_ALIGNMENT_CENTER)


func _tramo(b: Dictionary, r: Rect2, con_aviso: bool) -> void:
	_discontinuo(r, C_ROJO if con_aviso else C_RUTA, 2.5)
	var y: float = r.position.y + 14.0
	_t("%.0f s" % float(b["segundos"]), Vector2(r.position.x + 18, y + 38), 40, C_RUTA, _f_titulo)
	y += 62.0
	if (b["papeles"] as Array).is_empty():
		_par("camino libre: relleno", Vector2(r.position.x + 18, y + 8), r.size.x - 36, 18, C_GRIS)
		return
	var glifo: String = String(b["glifo"])
	if glifo != "":
		_t(glifo.to_upper(), Vector2(r.position.x + 18, y + 18), 18, C_PASO, _f_negrita)
		y += 28.0
	var partes: PackedStringArray = PackedStringArray()
	for p in (b["papeles"] as Array):
		partes.append(_papel_txt(String(p)))
	_par(" · ".join(partes), Vector2(r.position.x + 18, y), r.size.x - 36, 20, C_TEXTO)


static func _papel_txt(p: String) -> String:
	match p:
		"ensena":
			return "enseña"
		"practica":
			return "practica"
	return p
