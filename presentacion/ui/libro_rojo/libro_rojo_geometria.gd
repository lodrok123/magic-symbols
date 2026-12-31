# LibroRojo, capa 3 de 10: geometría y piezas de dibujo: rectángulos del libro, posiciones de huecos y sellos, hojas, texto, botones y guía animada.
extends "res://presentacion/ui/libro_rojo/libro_rojo_pagina.gd"

func lamina() -> Texture2D:
	var ruta: String = String(ESTILOS[estilo][0])
	if _tex_lamina == null and ResourceLoader.exists(ruta):
		_tex_lamina = load(ruta) as Texture2D
	return _tex_lamina

func hoja_nota() -> Texture2D:
	if _tex_hoja == null and ResourceLoader.exists(HOJA_NOTA):
		_tex_hoja = load(HOJA_NOTA) as Texture2D
	return _tex_hoja

## Una hoja de las notas con el aspecto de las páginas del libro: el PNG del pergamino con su borde, como 9-patch (esquinas y lados fijos, centro estirado).
## `tinte` oscurece (la sombra) o cambia el tono. Sin PNG, el rectángulo plano de antes.
func _hoja(r: Rect2, tinte: Color = Color.WHITE) -> void:
	var tex: Texture2D = hoja_nota()
	if tex == null:
		draw_rect(r, PERGAMINO if tinte == Color.WHITE else tinte)
		return
	var ts: Vector2 = tex.get_size()
	var m: float = minf(HOJA_MARGEN, minf(r.size.x, r.size.y) * 0.5)
	var ms: float = HOJA_MARGEN
	var xs: Array = [0.0, ms, ts.x - ms, ts.x]
	var ys: Array = [0.0, ms, ts.y - ms, ts.y]
	var xd: Array = [r.position.x, r.position.x + m, r.end.x - m, r.end.x]
	var yd: Array = [r.position.y, r.position.y + m, r.end.y - m, r.end.y]
	for j in range(3):
		for i in range(3):
			var dst := Rect2(Vector2(xd[i], yd[j]), Vector2(xd[i + 1] - xd[i], yd[j + 1] - yd[j]))
			if dst.size.x <= 0.0 or dst.size.y <= 0.0:
				continue
			draw_texture_rect_region(tex, dst, Rect2(Vector2(xs[i], ys[j]), Vector2(xs[i + 1] - xs[i], ys[j + 1] - ys[j])), tinte)

## El libro en pantalla, con la PROPORCIÓN de la lámina (1513 / 926 ≈ 1,63, más ancha que la del libro de siempre): se escala igual en X y en Y, sin deformarse.
func libro_rect() -> Rect2:
	var prop: float = LAMINA_TAM.x / LAMINA_TAM.y
	var x0: float = size.x * NOTAS_ANCHO_K                  # 5.ª vuelta: a la izquierda van las notas del personaje
	var disponible: float = size.x - x0 - size.x * 0.01
	var bw: float = minf(disponible, size.y * 0.94 * prop)
	var bh: float = bw / prop
	return Rect2(Vector2(x0 + (disponible - bw) * 0.5, (size.y - bh) * 0.5), Vector2(bw, bh))

## El rectángulo de las notas: el hueco a la izquierda del libro.
func notas_rect() -> Rect2:
	var b: Rect2 = libro_rect()
	return Rect2(Vector2(size.x * 0.008, b.position.y + b.size.y * 0.04), Vector2(b.position.x - size.x * 0.008 - 4.0, b.size.y * 0.92))

## Un rectángulo de la lámina (px de la imagen) en pantalla.
func de_lamina(r: Rect2) -> Rect2:
	var b: Rect2 = libro_rect()
	var k: float = b.size.x / LAMINA_TAM.x
	return Rect2(b.position + r.position * k, r.size * k)

func pagina_izq() -> Rect2:
	return de_lamina(PAGINA_IZQ_LAM)

func pagina_der() -> Rect2:
	return de_lamina(PAGINA_DER_LAM)

func zona_trazado() -> Dictionary:
	var l: Rect2 = pagina_izq()
	return {"centro": l.get_center() + Vector2(0.0, -l.size.y * 0.02), "radio": minf(l.size.x, l.size.y) * 0.33}

func centro_conjuro() -> Vector2:
	var r: Rect2 = pagina_der()
	return r.get_center() + Vector2(0.0, -r.size.y * 0.03)

func radio_conjuro() -> float:
	var r: Rect2 = pagina_der()
	return minf(r.size.x, r.size.y) * 0.32

func pos_hueco(i: int) -> Vector2:
	return centro_conjuro() + Grimorio.dir_corona(i) * radio_conjuro() * 0.70

func radio_hueco() -> float:
	return radio_conjuro() * 0.15

func radio_nucleo() -> float:
	return radio_conjuro() * 0.30

## Dónde va cada alojamiento de sello: uno en el centro (A) o dos lado a lado (B), con la transición `_t_combinar`.
func pos_sellos() -> Array:
	var c: Vector2 = centro_conjuro()
	if not _pagina_tiene_dos_sellos() and _t_combinar < 0.0:
		return [c]
	var k: float = 1.0 if _t_combinar < 0.0 else smoothstep(0.0, 1.0, clampf(_t_combinar / T_COMBINAR, 0.0, 1.0))
	var sep: float = radio_nucleo() * 0.62 * k
	return [c - Vector2(sep, 0.0), c + Vector2(sep, 0.0)]

func pos_marca_combinar() -> Vector2:
	return centro_conjuro() + Vector2(radio_nucleo() * 0.82, -radio_nucleo() * 0.82)

## Anidación: el principal arriba a la izquierda y el hijo abajo a la derecha.
func centro_principal() -> Vector2:
	var r: Rect2 = pagina_der()
	return r.position + Vector2(r.size.x * 0.33, r.size.y * 0.36)

func centro_hijo() -> Vector2:
	var r: Rect2 = pagina_der()
	return r.position + Vector2(r.size.x * 0.68, r.size.y * 0.66)

func radio_anidado() -> float:
	return radio_conjuro() * 0.66

func pos_hueco_anidado(hijo: bool, i: int) -> Vector2:
	return (centro_hijo() if hijo else centro_principal()) + Grimorio.dir_corona(i) * radio_anidado() * 0.70

func pos_condicion() -> Vector2:
	var a: Vector2 = centro_principal()
	var b: Vector2 = centro_hijo()
	return a.lerp(b, 0.5)


# ---------------------------------------------------------------------------------------------------------------------
#  Página (del lanzador)
# ---------------------------------------------------------------------------------------------------------------------

func _pos_y_radio_de(d: String) -> Array:
	if d == "nucleo" or d == "nucleo2":
		if ver_anidacion:
			return [centro_principal(), radio_anidado() * 0.38]
		var ps: Array = pos_sellos()
		var idx: int = 1 if d == "nucleo2" and ps.size() > 1 else 0
		return [ps[idx], radio_nucleo() * (0.62 if ps.size() > 1 else 1.0)]        # 21/12: 1.0 = el radio del alojamiento (era 0.85 y el símbolo daba un salto al acabar de escribirse)
	if d == "hijo_nucleo":
		return [centro_hijo(), radio_anidado() * 0.38]
	if d.begins_with("hijo_hueco:"):
		return [pos_hueco_anidado(true, int(d.substr(11))), radio_anidado() * 0.16]
	if ver_anidacion:
		return [pos_hueco_anidado(false, int(d.substr(6))), radio_anidado() * 0.16]
	return [pos_hueco(int(d.substr(6))), radio_hueco()]

## Texto centrado (o no) que NUNCA se sale de `ancho_max`: baja el tamaño hasta que cabe (con un suelo de 11 px).
func _texto(pos: Vector2, t: String, tam: int, col: Color = TINTA, centrado: bool = true, ancho_max: float = -1.0) -> void:
	var f: Font = TemaInterfaz.fuente()
	var tam_real: int = tam
	if ancho_max > 0.0:
		while tam_real > 11 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_real).x > ancho_max:
			tam_real -= 1
	var ancho: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_real).x
	draw_string(f, pos - Vector2(ancho * 0.5 if centrado else 0.0, 0.0), t, HORIZONTAL_ALIGNMENT_LEFT, ancho_max if ancho_max > 0.0 else -1.0, tam_real, col)

func _doble_contorno(c: Vector2, r: float, col: Color = TINTA, grosor: float = 2.0) -> void:
	draw_arc(c, r, 0.0, TAU, 96, col, grosor, true)
	draw_arc(c, r * 0.93, 0.0, TAU, 96, col, grosor * 0.6, true)

func _boton(nombre: String, r: Rect2, texto: String, activo: bool = false) -> void:
	_botones[nombre] = r
	draw_rect(r, Color(PERGAMINO_SOMBRA, 0.9) if not activo else Color(_c_acento, 0.2))
	draw_rect(r, _c_sel if activo else Color(TINTA, 0.5), false, 1.5)
	_texto(Vector2(r.get_center().x, r.get_center().y + 6.0), texto, 15, TINTA, true, r.size.x - 8.0)

## Una pestaña sobre el cuero: tinta clara, sin la caja de pergamino de los botones de prueba.
func _boton_pestana(nombre: String, r: Rect2, texto: String, activo: bool) -> void:
	_botones[nombre] = r
	draw_rect(r, Color(0.98, 0.9, 0.75, 0.30) if activo else Color(0.0, 0.0, 0.0, 0.18))
	if activo:
		draw_rect(r, Color(1.0, 0.92, 0.7, 0.9), false, 1.5)
	_texto(Vector2(r.get_center().x, r.get_center().y + 5.0), texto, 14, Color(1.0, 0.94, 0.82) if activo else Color(1.0, 0.94, 0.82, 0.7), true, r.size.x - 2.0)

## La guía de un gesto dibujándose (práctica): cada trazo con su punto de inicio y la punta que avanza.
func _guia_animada(texto: String, caja: Rect2, k: float, color: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	var c_guia: Color = _c_acento if color.a <= 0.0 else color      # 29/12/2026: un sello se practica con la tinta de su elemento
	var lado: float = minf(caja.size.x, caja.size.y) * 0.78
	var origen: Vector2 = caja.get_center() - Vector2(lado, lado) * 0.5
	var lineas: Array = TrazosRectos.guia_polilineas(texto)
	var total: float = 0.0
	for linea in lineas:
		for j in range(1, (linea as PackedVector2Array).size()):
			total += (linea[j] - linea[j - 1]).length()
	var hasta: float = total * k
	TrazosRectos.dibujar_guia(self, texto, caja, Color(TINTA, 0.10), 2.0)
	for linea in lineas:
		var l: PackedVector2Array = linea
		var pts := PackedVector2Array([origen + l[0] * lado])
		draw_circle(pts[0], 4.0, Color(c_guia, 0.6))
		for j in range(1, l.size()):
			if hasta <= 0.0:
				break
			var seg: float = (l[j] - l[j - 1]).length()
			pts.append(origen + l[j - 1].lerp(l[j], clampf(hasta / seg, 0.0, 1.0)) * lado)
			hasta -= seg
		if pts.size() >= 2:
			draw_polyline(pts, Color(c_guia, 0.55), 3.0, true)
			draw_circle(pts[pts.size() - 1], 4.5, Color(c_guia, 0.8))
		if hasta <= 0.0:
			break

## Lado (px) de la letra de la jugadora en un hueco cuyo símbolo tiene este radio (algo menos que la runa de imprenta: los trazos llegan hasta el borde de su caja).
func _lado_letra(radio: float) -> float:
	return radio * 1.7

## EL CUADERNO: la página extendida de runas, a doble página sobre el libro (mientras se consulta no se compone). Índice a la izquierda, por pestañas, y a la derecha
## la runa elegida: su verbo, cómo se dibuja (animado, con el punto de inicio y el sentido), cuántos trazos, una frase, con qué vale, y un RECUADRO DE PRÁCTICA:
## se dibuja ahí y el reconocedor contesta sin tocar el conjuro.
func cuaderno_rect() -> Rect2:
	return libro_rect().grow(-libro_rect().size.y * 0.03)

func caja_practica() -> Rect2:
	var c: Rect2 = cuaderno_rect()
	var mitad: float = c.size.x * 0.5
	var lado: float = minf(c.size.y * 0.40, mitad * 0.55)
	return Rect2(Vector2(c.position.x + mitad + mitad * 0.5 - lado * 0.5, c.end.y - lado - 30.0), Vector2(lado, lado))
