@abstract
# LibroRojo, capa 9 de 10: dibujo de las dos páginas: trazado, conjuro, anidación, pestañas, botones y pie.
extends "res://presentacion/ui/libro_rojo/libro_rojo_cuaderno.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func paginas_en_uso() -> int

func texto_pie() -> String:
	var tecla: String = Controles.texto_teclas(accion_abrir).get_slice(" / ", 0)
	var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
	if lz != null and lz.has_method("sin_hechizos") and bool(lz.call("sin_hechizos")):
		return "%s o Esc cierra" % tecla          # 01/01/2027: en una ciudad no se lanza, y el pie no lo promete
	return "%s cierra y lanza · Esc cierra" % tecla

## 22/12/2026 (playtest, primeros minutos: «T cierra el libro Y lanza; nada lo dice»): una línea al pie del libro, fuera de él, con la tecla REAL del libro (la primera: en la Fraga la H la
## captura el Cuaderno). Solo en un nivel; en el laboratorio el libro se abre con L y no lanza.
func _dibujar_pie_teclas() -> void:
	if not en_juego():
		return
	var der: Rect2 = pagina_der()               # bajo la página derecha: en el centro caía encima del hueco «3» del HUD, que asoma por debajo del libro
	var aparta: float = 40.0 if paginas_en_uso() >= Grimorio.TECLAS_PAGINA else 0.0      # 31/12: con cuatro páginas la pestaña 4 del HUD llega hasta aquí
	_texto(Vector2(der.get_center().x + aparta, minf(libro_rect().end.y + 20.0, size.y - 6.0)), texto_pie(), 14, Color(PERGAMINO, 0.85), true, der.size.x)

## Las páginas en la PESTAÑA del lateral izquierdo de la lámina (sin tapar las esquinas de bronce): una sobre otra.
## 29/12/2026: con más de cuatro, solo las CUATRO DEL CAPÍTULO abierto (las de las teclas 1-4) entre dos flechas. Cada pestaña lleva una cinta del color de su sello.
func _dibujar_pestanas_pagina() -> void:
	var c: Grimorio = caster()
	if c == null:
		return
	var tab: Rect2 = de_lamina(PESTANA_IZQ_LAM)
	var total: int = paginas_en_uso()
	var por_capitulo: int = Grimorio.TECLAS_PAGINA
	var con_capitulos: bool = total > por_capitulo
	var primera: int = c.capitulo() * por_capitulo if con_capitulos else 0
	var visibles: int = mini(por_capitulo, total - primera) if con_capitulos else total
	var filas: int = visibles + (2 if con_capitulos else 0)
	var alto: float = clampf(tab.size.y / float(maxi(filas, 1)), 20.0, 30.0)
	var y0: float = tab.get_center().y - alto * float(filas) * 0.5
	var ancho: float = maxf(tab.size.x * 0.9, 26.0)
	var x: float = tab.get_center().x - ancho * 0.5
	var fila: int = 0
	if con_capitulos:
		_flecha_capitulo("capitulo:-1", Rect2(Vector2(x, y0), Vector2(ancho, alto - 3.0)), -1.0)
		fila = 1
	for k in range(visibles):
		var i: int = primera + k
		var r := Rect2(Vector2(x, y0 + float(fila + k) * alto), Vector2(ancho, alto - 3.0))
		_boton_pestana("pagina:%d" % i, r, str(i + 1), i == c.page)
		if _t_pagina_nueva >= 0.0 and i == EncargoMarimanta.PAGINAS_CON_ENCARGO - 1:
			var kp: float = fmod(_t_pagina_nueva, T_HUECO_NUEVO) / T_HUECO_NUEVO      # dos latidos de oro en la pestaña nueva
			draw_rect(r, Color(HuecoGrimorio.ORO_CLARO, 0.75 * sin(kp * PI)))
			draw_rect(r.grow(lerpf(1.0, 14.0, ease(kp, 0.5))), Color(HuecoGrimorio.ORO, 1.0 - kp), false, 3.0)
		var rd: RuneData = c.page_element_data(i)
		if COLOR_ELEMENTO and rd != null:
			draw_rect(Rect2(r.position, Vector2(maxf(r.size.x * 0.12, 4.0), r.size.y)), rd.color)
	if con_capitulos:
		_flecha_capitulo("capitulo:1", Rect2(Vector2(x, y0 + float(fila + visibles) * alto), Vector2(ancho, alto - 3.0)), 1.0)

## Una flecha de capítulo (▲ o ▼) dibujada a mano: la fuente del juego no trae esos signos.
func _flecha_capitulo(nombre: String, r: Rect2, sentido: float) -> void:
	_botones[nombre] = r
	draw_rect(r, Color(0.0, 0.0, 0.0, 0.18))
	var m: Vector2 = r.get_center()
	var h: float = minf(r.size.y * 0.28, 6.0)
	draw_colored_polygon(PackedVector2Array([m + Vector2(-h * 1.5, -h * sentido), m + Vector2(h * 1.5, -h * sentido), m + Vector2(0.0, h * sentido)]), Color(1.0, 0.94, 0.82, 0.8))

func _dibujar_trazado() -> void:
	var l: Rect2 = pagina_izq()
	var z: Dictionary = zona_trazado()
	var cz: Vector2 = z["centro"]
	var rz: float = z["radio"]
	# Una sola guía muy tenue: sin marco grueso.
	draw_arc(cz, rz, 0.0, TAU, 96, TINTA_GUIA, 1.5, true)
	draw_line(cz - Vector2(rz, 0.0), cz + Vector2(rz, 0.0), Color(TINTA_GUIA, 0.10), 1.0)
	draw_line(cz - Vector2(0.0, rz), cz + Vector2(0.0, rz), Color(TINTA_GUIA, 0.10), 1.0)
	actualizar_candidatos()                  # la tinta en vivo mira al sello que va ganando (está en caché)
	var titulo: String = titulo_trazado()
	if grabando:
		_dibujar_cartel_grabacion(l)
	else:
		_texto(Vector2(l.get_center().x, l.position.y + 40.0), titulo, 18, TINTA, true, l.size.x - 40.0)
	# AYUDA AL DIBUJO: el gesto de práctica (del catálogo), animado; si no, el del símbolo que ya hay en el destino, tenue.
	var guia: String = ""
	var guia_elem: bool = false
	if grabando:
		pass                                    # grabando no hay guía: se graba como sale de la mano
	elif practica != "":
		guia = practica
		guia_elem = practica_es_elemento
	else:
		var actual: String = _simbolo_actual_de(destino)
		if actual != "":
			guia = Sigils.repertorio_de(actual) if not GestureLibrary.ELEMENTS.has(actual) else actual
			guia_elem = GestureLibrary.ELEMENTS.has(actual)
		elif simbolo_de_guia(destino) != "" and _trazos.is_empty() and not _dibujando:
			# La letra que ella hizo la otra vez, punteada: qué toca aquí y cómo lo escribió.
			for l_g in _trazos_de_guia(destino):
				var pg := PackedVector2Array()
				for q in (l_g as PackedVector2Array):
					pg.append(cz + q * rz * 1.3)
				TintaViva.punteada(self, pg, Color(TINTA, 0.40), 2.2)
	if guia != "":
		var texto_g: String = TrazosRectos.texto_guia(guia, guia_elem)
		if texto_g != "":
			var caja := Rect2(cz - Vector2(rz, rz) * 0.8, Vector2(rz, rz) * 1.6)
			if practica != "":
				_guia_animada(texto_g, caja, clampf(_t_practica / T_PRACTICA, 0.0, 1.0), _color_guia(practica, practica_es_elemento))
				_texto(Vector2(cz.x, cz.y - rz - 6.0), "Practica: %s" % _nombre_simbolo(practica), 14, Color(TINTA, 0.6), true, l.size.x - 40.0)
			else:
				TrazosRectos.dibujar_guia(self, texto_g, caja, Color(TINTA, 0.10), 2.0)
	# La chuleta MÍNIMA: solo los últimos símbolos de la familia esperada que se han escrito o practicado (la referencia completa está en la hoja de catálogo).
	# (5.ª vuelta: la chuleta va en las notas del personaje, fuera del libro; la zona de trazado queda limpia.)
	var col: Color = TINTA_GRABANDO if grabando else (RECHAZO if _trazo_rechazado else TINTA)
	var grosor: float = 3.0
	if _trazo_rechazado and _t_rechazo >= 0.0:
		# 7/12 (gamefeel tanda 2, 3.3): el trazo rechazado nace rojo y algo más grueso y se apaga hasta su color tachado.
		var f: float = clampf(_t_rechazo / maxf(T_FLASH_RECHAZO, 0.01), 0.0, 1.0)
		col = COLOR_FLASH_RECHAZO.lerp(RECHAZO, f * f)
		grosor = lerpf(5.0, 3.0, f)
	# Tanda 2: la tinta fresca nace con un punto del color del libro y se seca a la de siempre.
	var humeda: Color = col if grabando or _trazo_rechazado else col.lerp(_c_acento, 0.55)
	if not grabando and not _trazo_rechazado:
		# 29/12/2026: lo dibujado va en `_tinte` (negra, o la del sello que se reconoce).
		col = _tinte
		var tenido: float = clampf(Vector3(_tinte.r - TINTA.r, _tinte.g - TINTA.g, _tinte.b - TINTA.b).length() / 0.4, 0.0, 1.0)
		humeda = TINTA.lerp(_c_acento, 0.55).lerp(_tinte.darkened(0.35), tenido)
	for i in range(_trazos.size()):
		TintaViva.dibujar(self, _trazos[i], _tintas[i] if i < _tintas.size() else null, _reloj, col, humeda, grosor, grosor / 3.0)
	if not _trazo.is_empty() and _dibujando:
		TintaViva.dibujar(self, _trazo, _tinta, _reloj, col, humeda, 3.0, 1.0, false)
		draw_line(_trazo[_trazo.size() - 1], _pluma_pos, humeda, 3.0, true)       # hasta la punta: el último punto guardado puede ir 4 px por detrás
		if TintaViva.TRAZO_BONITO:
			draw_circle(_pluma_pos, 2.8, humeda.darkened(0.25), true, -1.0, true)   # 29/12/2026: la punta de la pluma, cargada de tinta
	_dibujar_explicacion()
	# 7/12 (gamefeel tanda 2, 3.3): la espera de PAUSA_GESTO antes de reconocer se ve: un aro fino que se cierra en la punta del último trazo.
	if ESPERA_VISIBLE and _cuenta > 0.0 and not _dibujando and not _trazo_rechazado and not _trazos.is_empty():
		var ult: PackedVector2Array = _trazos[_trazos.size() - 1]
		if ult.size() >= 1:
			var avance: float = clampf(1.0 - _cuenta / _pausa_gesto, 0.0, 1.0)
			draw_arc(ult[ult.size() - 1], RADIO_ESPERA, -PI * 0.5, -PI * 0.5 + TAU * avance, 24, Color(TINTA, ALFA_ESPERA), GROSOR_ESPERA, true)
	# El aviso, justo bajo la zona y siempre por encima de los botones de prueba.
	var y_aviso: float = minf(cz.y + rz + 24.0, l.end.y - 56.0)
	if aviso != "":
		_texto(Vector2(l.get_center().x, y_aviso), aviso, 16, RUBI, true, l.size.x - 40.0)
	elif _cuenta > 0.0 and not _trazos.is_empty():
		_texto(Vector2(l.get_center().x, y_aviso), "…", 18)

func _dibujar_conjuro() -> void:
	var c: Grimorio = caster()
	if c == null:
		return
	var r: Rect2 = pagina_der()
	var cc: Vector2 = centro_conjuro()
	var rc: float = radio_conjuro()
	# Cabecera: el nombre del hechizo (H16).
	var nombre: String = String(c.call("nombre_pagina", c.page)) if c.has_method("nombre_pagina") else ""
	if renombrando():
		_texto(Vector2(r.get_center().x, r.position.y + 72.0), "Enter: guardar · Esc: cancelar · vacío: nombre automático", 11, Color(TINTA, 0.6), true, r.size.x - 40.0)
	else:
		_texto(Vector2(r.get_center().x, r.position.y + 44.0), nombre if nombre != "" else "Página %d vacía" % (c.page + 1), 22, TINTA, true, r.size.x - 60.0)
		if nombre != "":
			# 12/12: el nombre se pulsa para cambiarlo. Un lápiz pequeño a su derecha lo dice; si el nombre es de la jugadora, el lápiz va en el color del libro.
			var ancho_n: float = minf(TemaInterfaz.fuente().get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x, r.size.x - 60.0)
			_rect_nombre = Rect2(Vector2(r.get_center().x - ancho_n * 0.5 - 10.0, r.position.y + 18.0), Vector2(ancho_n + 44.0, 36.0))
			var lp: Vector2 = Vector2(r.get_center().x + ancho_n * 0.5 + 12.0, r.position.y + 42.0)
			var col_l: Color = _c_sel if c.nombre_es_propio(c.page) else Color(TINTA, 0.45)
			draw_line(lp, lp + Vector2(11.0, -11.0), col_l, 2.4, true)
			draw_line(lp + Vector2(-3.0, 3.0), lp, col_l, 1.2, true)
			draw_line(lp + Vector2(-4.0, 6.0), lp + Vector2(8.0, 6.0), Color(col_l, col_l.a * 0.6), 1.0)
	# El doble contorno: una manifestación. Pulso al acabar de combinar.
	var pulso: float = 0.0
	if _t_combinar >= T_COMBINAR:
		pulso = 1.0 - clampf((_t_combinar - T_COMBINAR) / 0.35, 0.0, 1.0)
	_doble_contorno(cc, rc, Color(TINTA.lerp(_c_acento, pulso), 1.0), 2.0 + 2.0 * pulso)
	if _corona > 0.001:
		# Tanda 2: el contorno se enciende con el color del elemento, un trozo por hueco lleno.
		var col_p: Color = color_de_pagina()
		draw_arc(cc, rc * 0.965, -PI * 0.5, -PI * 0.5 + TAU * _corona, 96, Color(col_p, 0.30), rc * 0.075, true)
		draw_arc(cc, rc, -PI * 0.5, -PI * 0.5 + TAU * _corona, 96, col_p, 2.6, true)
	# Los huecos de la corona (los abiertos).
	for g in glifos_en_huecos():
		var i: int = int(g["i"])
		_hueco(pos_hueco(i), radio_hueco(), "hueco:%d" % i, String(g["nombre"]))
		if orden_por_huecos:
			_texto(pos_hueco(i) + Vector2(radio_hueco() * 0.95, -radio_hueco() * 0.75), str(i + 1), 12, Color(TINTA, 0.55))
	if _t_hueco_nuevo >= 0.0 and Grimorio.huecos_abiertos() > 0:
		var kh: float = _t_hueco_nuevo / T_HUECO_NUEVO          # un latido: el aro de oro se abre y se apaga
		var ph: Vector2 = pos_hueco(Grimorio.huecos_abiertos() - 1)
		draw_circle(ph, radio_hueco(), Color(HuecoGrimorio.ORO_CLARO, 0.75 * sin(kh * PI)))
		draw_arc(ph, radio_hueco() * lerpf(1.0, 1.9, ease(kh, 0.5)), 0.0, TAU, 48, Color(HuecoGrimorio.ORO, 1.0 - kh), 4.0, true)
	# El núcleo: uno o dos alojamientos de sello.
	var f: Dictionary = _ficha()
	var ps: Array = pos_sellos()
	if ps.size() == 1:
		var e1: String = c._gesture_name_of(f["element"]) if not f.is_empty() else ""
		_alojamiento(cc, radio_nucleo(), "nucleo", e1)
		if e1 != "" and not modo_demo:
			# La marca para combinar un segundo sello (estructura B).
			var mc: Vector2 = pos_marca_combinar()
			var selc: bool = destino == "nucleo2"
			draw_circle(mc, rc * 0.075, PERGAMINO)
			draw_arc(mc, rc * 0.075, 0.0, TAU, 32, _c_sel if selc else Color(TINTA, 0.6), 1.6, true)
			draw_line(mc - Vector2(rc * 0.04, 0.0), mc + Vector2(rc * 0.04, 0.0), Color(TINTA, 0.7), 1.6)
			draw_line(mc - Vector2(0.0, rc * 0.04), mc + Vector2(0.0, rc * 0.04), Color(TINTA, 0.7), 1.6)
	else:
		# Estructura B: dos alojamientos en el MISMO contorno y una conexión interior sencilla.
		var rn: float = radio_nucleo() * 0.62
		draw_line(ps[0] + Vector2(rn, 0.0), ps[1] - Vector2(rn, 0.0), TINTA, 1.6)
		for k in range(2):
			var dk: String = "nucleo" if k == 0 else "nucleo2"
			var ek: String = c._gesture_name_of(f["element"] if k == 0 else f["element2"]) if not f.is_empty() else ""
			_alojamiento(ps[k], rn, dk, ek)
		var par: Dictionary = c.rune_de_ficha(f) if not f.is_empty() else {}
		if String(par.get("estado", "")) == CombosSellos.SE_ANULAN:
			var rx: float = rc * 0.18
			draw_line(cc + Vector2(-rx, -rx), cc + Vector2(rx, rx), RUBI, 3.0, true)       # se anulan: la cruz, como en el HUD
			draw_line(cc + Vector2(-rx, rx), cc + Vector2(rx, -rx), RUBI, 3.0, true)
		if String(par.get("nombre", "")) != "":
			_texto(Vector2(cc.x, cc.y + radio_nucleo() + 26.0), String(par["nombre"]), 16, Color(TINTA, 0.8))
	_dibujar_escritura()
	_dibujar_vuelos()
	_dibujar_borrado()
	if ESQUEMA:
		_dibujar_esquema(r, cc.y + rc)
	else:
		_dibujar_coste(Vector2(r.get_center().x, cc.y + rc + 40.0), r.size.x * 0.55)

## Estructura C (anidación, H12): principal arriba a la izquierda, hijo abajo a la derecha, cada uno con su doble contorno, y un enlace con la condición y su dirección.
## EDITABLE (sellos, glifos, condición, mover glifos; 6 glifos en total), pero NO se lanza todavía.
func _dibujar_anidacion() -> void:
	var c: Grimorio = caster()
	var r: Rect2 = pagina_der()
	var rc: float = radio_anidado()
	var p1: Vector2 = centro_principal()
	var p2: Vector2 = centro_hijo()
	_texto(Vector2(r.get_center().x, r.position.y + 44.0), "Anidación · %d/%d glifos en total (no se lanza aún)" % [n_glifos_total(), tope_total()], 18, TINTA, true, r.size.x - 40.0)
	_doble_contorno(p1, rc)
	_doble_contorno(p2, rc)
	# El enlace (sin envolvente común) con su condición y una marca de dirección.
	var a: Vector2 = p1 + (p2 - p1).normalized() * rc
	var bfin: Vector2 = p2 - (p2 - p1).normalized() * rc
	draw_line(a, bfin, TINTA, 2.0, true)
	var m: Vector2 = pos_condicion()
	var selc: bool = destino == "condicion"
	var rombo := PackedVector2Array([m + Vector2(0, -16), m + Vector2(16, 0), m + Vector2(0, 16), m + Vector2(-16, 0), m + Vector2(0, -16)])
	draw_colored_polygon(rombo, PERGAMINO)
	draw_polyline(rombo, _c_sel if selc else TINTA, 2.5 if selc else 2.0, true)
	draw_circle(m, 4.0, TINTA)
	var flecha: Vector2 = a.lerp(bfin, 0.80)
	var d: Vector2 = (bfin - a).normalized()
	var lado: Vector2 = Vector2(-d.y, d.x)
	draw_line(flecha, flecha - d * 10.0 + lado * 6.0, TINTA, 2.0, true)
	draw_line(flecha, flecha - d * 10.0 - lado * 6.0, TINTA, 2.0, true)
	_texto(m + Vector2(30.0, -10.0), texto_condicion(), 14, TINTA, false)
	if c == null:
		return
	var f: Dictionary = _ficha()
	# Principal: lo que hay en la página del lanzador.
	_alojamiento(p1, rc * 0.38, "nucleo", c._gesture_name_of(f["element"]) if not f.is_empty() else "")
	var gs: Array = glifos_en_huecos()
	for g in gs:
		_hueco(pos_hueco_anidado(false, int(g["i"])), rc * 0.16, "hueco:%d" % int(g["i"]), String(g["nombre"]))
	# Hijo: su sello y sus glifos (en la página, `hijo`).
	var h: Dictionary = hijo()
	_alojamiento(p2, rc * 0.38, "hijo_nucleo", String(h.get("elemento", "")))
	for k in range(Grimorio.huecos_abiertos()):
		_hueco(pos_hueco_anidado(true, k), rc * 0.16, "hijo_hueco:%d" % k, String((h["glifos"] as Array)[k]))
	_dibujar_escritura()
	_dibujar_vuelos()

func _dibujar_botones() -> void:
	if catalogo_abierto:
		return                                   # el catálogo usa toda la página izquierda (sus filas de abajo quedaban bajo los botones)
	var l: Rect2 = pagina_izq()
	var y: float = l.end.y - 46.0
	var x: float = l.position.x + 18.0
	var w: float = (l.size.x - 36.0 - 30.0) / 4.0
	# Etiquetas cortas: con las notas a la izquierda el libro es más estrecho y las largas se cortaban («Orden: dibuj»).
	_boton("orden", Rect2(Vector2(x, y), Vector2(w, 32.0)), "Huecos" if orden_por_huecos else "Dibujo", orden_por_huecos)
	if not modo_demo:
		_boton("anidacion", Rect2(Vector2(x + (w + 10.0), y), Vector2(w, 32.0)), "Anidar", ver_anidacion)
	_boton("vaciar", Rect2(Vector2(x + (w + 10.0) * (1.0 if modo_demo else 2.0), y), Vector2(w, 32.0)), "Vaciar")
	if ver_anidacion:
		_boton("mover", Rect2(Vector2(x + (w + 10.0) * 3.0, y), Vector2(w, 32.0)), "Mover")
	elif _pagina_tiene_dos_sellos():
		_boton("separar", Rect2(Vector2(x + (w + 10.0) * 3.0, y), Vector2(w, 32.0)), "Separar")
	_texto(Vector2(x, y - 6.0), "Orden de los glifos:", 11, Color(TINTA, 0.55), false, w * 2.0)
	if not guia_receta.is_empty():
		_boton("sin_guia", Rect2(Vector2(l.position.x + 20.0, l.position.y + 56.0), Vector2(110.0, 28.0)), "Quitar guía")
	if practica != "":
		_boton("sin_practica", Rect2(Vector2(l.end.x - 140.0, l.position.y + 56.0), Vector2(120.0, 28.0)), "Quitar práctica")
