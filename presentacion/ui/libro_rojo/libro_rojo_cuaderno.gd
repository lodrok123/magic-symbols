@abstract
# LibroRojo, capa 8 de 10: notas del personaje, cuaderno de runas con práctica y «Tus hechizos» (recetas de guía).
extends "res://presentacion/ui/libro_rojo/libro_rojo_esquema.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _pulsar(nombre: String) -> void

## Ayuda al dibujo: enseña animado el gesto de `nombre` en la zona de trazado, para practicar. No lo inscribe.
func practicar(nombre: String) -> void:
	practica = nombre
	practica_es_elemento = GestureLibrary.ELEMENTS.has(nombre)
	_t_practica = 0.0
	catalogo_abierto = false
	anotar_reciente(nombre)
	queue_redraw()


# ---------------------------------------------------------------------------------------------------------------------
#  Dibujo
# ---------------------------------------------------------------------------------------------------------------------

## El catálogo se abre con el CIERRE del lateral derecho de la lámina. La capacidad se ve siempre, en pequeño, al pie de la página derecha.
## LAS NOTAS DEL PERSONAJE, a la izquierda del libro: tres hojas apiladas (Sellos · Unión · Glifos) y delante la del destino elegido.
func _dibujar_notas() -> void:
	var r: Rect2 = notas_rect()
	if r.size.x < 80.0:
		return
	actualizar_candidatos()
	var tabs: Array = hojas_notas()
	var delante: String = tab_notas()
	# Las hojas de detrás asoman arriba con su pestaña (clic = abre el cuaderno por esa pestaña). Las hojas llevan el aspecto de las páginas del libro (`_hoja`).
	var k: int = 0
	for t in tabs:
		if String(t[0]) == delante:
			continue
		var hoja := Rect2(r.position + Vector2(6.0 + float(k) * 14.0, float(k) * 30.0), Vector2(r.size.x - 20.0, 60.0))
		_hoja(hoja, Color(0.86, 0.80, 0.68))
		_texto(Vector2(hoja.position.x + 20.0, hoja.position.y + 24.0), String(t[1]), 15, Color(TINTA, 0.75), false, hoja.size.x - 40.0)
		_botones["tabc:%s" % String(t[0])] = Rect2(hoja.position, Vector2(hoja.size.x, 28.0))
		k += 1
	# La hoja de delante: tapa a las de detrás (su sombra recortada con su propio borde irregular).
	var f := Rect2(r.position + Vector2(0.0, 62.0), r.size - Vector2(0.0, 62.0))
	_hoja(Rect2(f.position + Vector2(3.0, 4.0), f.size), Color(0.0, 0.0, 0.0, 0.30))
	_hoja(f)
	var titulo: String = {"sellos": "Sellos", "union": "Unión", "glifos": "Glifos"}[delante]
	var x_in: float = f.position.x + 22.0
	_texto(Vector2(f.get_center().x, f.position.y + 42.0), titulo, 24, TINTA, true, f.size.x - 50.0)
	draw_line(Vector2(x_in, f.position.y + 52.0), Vector2(f.end.x - 22.0, f.position.y + 52.0), Color(TINTA, 0.5), 1.0)
	var y: float = f.position.y + 62.0
	if delante == "union":
		for u in UNION:
			_texto(Vector2(x_in, y + 14.0), String(u[0]), 16, TINTA, false, f.size.x - 48.0)
			_texto(Vector2(x_in, y + 32.0), String(u[1]), 11, Color(TINTA, 0.65), false, f.size.x - 48.0)
			y += 48.0
		return
	# 22/12/2026: los glifos van agrupados por categoría, cada una con su rótulo (`grupos_de_tab`); las categorías sin nada conocido no salen.
	var grupos: Array = grupos_de_tab(delante)
	var alto: float = clampf((f.end.y - 40.0 - y) / maxf(_filas_de(grupos), 1.0), 20.0, 40.0)
	for grupo in grupos:
		if String(grupo[0]) != "":
			y = _rotulo_grupo(String(grupo[0]), x_in, f.end.x - 22.0, y, alto)
		for id in (grupo[1] as Array):
			var vivo: bool = candidato_vivo(String(id))
			var lider: bool = candidato_lider() == String(id)
			var col: Color = Color(TINTA, 1.0 if vivo else 0.22)
			var caja := Rect2(Vector2(x_in - 4.0, y + 2.0), Vector2(alto - 4.0, alto - 4.0))
			var t: String = TrazosRectos.texto_guia(String(id), delante == "sellos")
			if t != "":
				# 29/12/2026: cada sello, apuntado con la tinta de su elemento (el nombre sigue en negro).
				var tinta_sello: Color = color_de_sello(String(id)) if delante == "sellos" else TINTA
				var col_guia: Color = Color(tinta_sello, col.a) if tinta_sello != TINTA else col
				TrazosRectos.dibujar_guia(self, t, caja, col_guia, 1.6 if tinta_sello != TINTA else 1.4)          # con el punto de inicio y la flecha: cómo se dibuja
			_texto(Vector2(caja.end.x + 8.0, y + alto * 0.5 + 5.0), verbo_de(id), 15, col, false, f.size.x - alto - 74.0)
			if lider:
				_texto(Vector2(f.end.x - 34.0, y + alto * 0.5 + 6.0), "✓", 18, _c_acento)
				draw_line(Vector2(caja.end.x + 8.0, y + alto - 4.0), Vector2(f.end.x - 40.0, y + alto - 4.0), Color(_c_acento, 0.6), 1.2)
			# El último intento fallido, TACHADO junto a la runa que parecía.
			if ultimo_rechazo.get("tab", "") == delante and String(ultimo_rechazo.get("parece", "")) == String(id):
				_tachon(Rect2(Vector2(f.end.x - alto - 22.0, y + 2.0), Vector2(alto - 6.0, alto - 6.0)), ultimo_rechazo.get("trazos", []))
			_botones["nota:%s" % String(id)] = Rect2(Vector2(f.position.x + 12.0, y), Vector2(f.size.x - 24.0, alto))
			y += alto
	var faltan: int = por_descubrir(delante)
	if faltan > 0:
		_texto(Vector2(f.get_center().x, f.end.y - 22.0), "%d por descubrir" % faltan, 12, Color(TINTA, 0.55), true, f.size.x - 50.0)

## Cuántas filas de runa «cuestan» estos grupos (cada runa una, cada rótulo `ROTULO_FILA_K`): para repartir el alto de la hoja.
func _filas_de(grupos: Array) -> float:
	var n: float = 0.0
	for g in grupos:
		n += float((g[1] as Array).size()) + (ROTULO_FILA_K if String(g[0]) != "" else 0.0)
	return n

## El rótulo de una categoría (Forma, Lugar…) con una línea fina debajo; devuelve la `y` de debajo. `alto` es el de una fila de runa.
func _rotulo_grupo(titulo: String, x0: float, x1: float, y: float, alto: float) -> float:
	var h: float = alto * ROTULO_FILA_K
	_texto(Vector2(x0, y + h - 5.0), titulo.to_upper(), 12, Color(TINTA, 0.6), false, x1 - x0)
	draw_line(Vector2(x0, y + h - 1.0), Vector2(x1, y + h - 1.0), Color(TINTA, 0.22), 1.0)
	return y + h

## Un trazo en miniatura dentro de `caja`, tachado con una X: el intento que no se reconoció.
func _tachon(caja: Rect2, trazos: Array) -> void:
	var todo := Rect2()
	var primero: bool = true
	for t in trazos:
		for p in (t as PackedVector2Array):
			todo = Rect2(p, Vector2.ZERO) if primero else todo.expand(p)
			primero = false
	if primero:
		return
	var lado: float = maxf(todo.size.x, todo.size.y)
	if lado < 0.001:
		return
	for t in trazos:
		var pts := PackedVector2Array()
		for p in (t as PackedVector2Array):
			pts.append(caja.position + (p - todo.position) / lado * caja.size.x)
		if pts.size() >= 2:
			draw_polyline(pts, Color(TINTA, 0.45), 1.2, true)
	draw_line(caja.position, caja.end, Color(RUBI, 0.6), 1.4)
	draw_line(Vector2(caja.end.x, caja.position.y), Vector2(caja.position.x, caja.end.y), Color(RUBI, 0.6), 1.4)

func _dibujar_cuaderno() -> void:
	var c: Rect2 = cuaderno_rect()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.35))
	draw_rect(c.grow(4.0), Color(0.0, 0.0, 0.0, 0.25))
	draw_rect(c, PERGAMINO)
	draw_rect(c, Color(TINTA, 0.35), false, 1.5)
	var mitad: float = c.size.x * 0.5
	draw_line(Vector2(c.position.x + mitad, c.position.y + 12.0), Vector2(c.position.x + mitad, c.end.y - 12.0), Color(TINTA, 0.25), 1.0)
	_texto(Vector2(c.position.x + mitad * 0.5, c.position.y + 36.0), "Cuaderno de runas", 22, TINTA, true, mitad - 30.0)
	_texto(Vector2(c.position.x + mitad * 0.5, c.position.y + 56.0), texto_capacidad(), 12, Color(TINTA, 0.55), true, mitad - 30.0)
	# Pestañas.
	var tabs: Array = hojas_notas()
	for k in range(tabs.size()):
		var rr := Rect2(Vector2(c.position.x + 20.0 + float(k) * ((mitad - 40.0) / float(tabs.size())), c.position.y + 66.0), Vector2((mitad - 40.0) / float(tabs.size()) - 6.0, 26.0))
		_boton("tabc:%s" % String(tabs[k][0]), rr, String(tabs[k][1]), cuaderno_tab == String(tabs[k][0]))
	_boton("cerrar_cuaderno", Rect2(Vector2(c.end.x - 110.0, c.position.y + 14.0), Vector2(96.0, 26.0)), "Cerrar")
	# Índice.
	var y: float = c.position.y + 104.0
	if cuaderno_tab == "union":
		for u in UNION:
			_texto(Vector2(c.position.x + 24.0, y + 16.0), String(u[0]), 16, TINTA, false, mitad - 40.0)
			_texto(Vector2(c.position.x + 24.0, y + 34.0), String(u[1]), 12, Color(TINTA, 0.65), false, mitad - 40.0)
			y += 52.0
		_texto(Vector2(c.position.x + mitad * 1.5, c.get_center().y), "La unión se escribe en el conjuro, no se dibuja.", 14, Color(TINTA, 0.6), true, mitad - 40.0)
		return
	if cuaderno_tab == "tuyos":
		_dibujar_recordados(c, y)
		return
	var ids: Array = ids_de_tab(cuaderno_tab)
	var grupos: Array = grupos_de_tab(cuaderno_tab)         # 22/12/2026: los glifos, por categoría y con su rótulo
	var alto: float = clampf((c.end.y - 40.0 - y) / maxf(_filas_de(grupos), 1.0), 22.0, 40.0)
	for grupo in grupos:
		if String(grupo[0]) != "":
			y = _rotulo_grupo(String(grupo[0]), c.position.x + 24.0, c.position.x + mitad - 20.0, y, alto)
		for id in (grupo[1] as Array):
			var sel: bool = sel_catalogo == String(id)
			var caja := Rect2(Vector2(c.position.x + 24.0, y + 2.0), Vector2(alto - 4.0, alto - 4.0))
			if sel:
				draw_rect(Rect2(Vector2(c.position.x + 16.0, y), Vector2(mitad - 32.0, alto)), Color(_c_acento, 0.10))
			TrazosRectos.dibujar_guia(self, TrazosRectos.texto_guia(String(id), cuaderno_tab == "sellos"), caja, color_de_sello(String(id)) if cuaderno_tab == "sellos" else TINTA, 1.3)
			_texto(Vector2(caja.end.x + 10.0, y + alto * 0.5 + 5.0), verbo_de(id), 15, TINTA, false, mitad - alto - 60.0)
			_botones["cat:%s" % String(id)] = Rect2(Vector2(c.position.x + 16.0, y), Vector2(mitad - 32.0, alto))
			y += alto
	var faltan: int = por_descubrir(cuaderno_tab)
	if faltan > 0:
		_texto(Vector2(c.position.x + mitad * 0.5, c.end.y - 16.0), "%d por descubrir" % faltan, 12, Color(TINTA, 0.5), true, mitad - 30.0)
	# La runa elegida.
	if not conocido(sel_catalogo) or not ids.has(sel_catalogo):
		if not ids.is_empty():
			sel_catalogo = String(ids[0])
		else:
			return
	var x: float = c.position.x + mitad + 24.0
	var es_sello: bool = cuaderno_tab == "sellos"
	var t: String = TrazosRectos.texto_guia(sel_catalogo, es_sello)
	_texto(Vector2(x, c.position.y + 44.0), verbo_de(sel_catalogo), 26, TINTA, false, mitad - 140.0)
	var futhark: String = String((GestureLibrary.BIBLIA.get(sel_catalogo, {}) as Dictionary).get("futhark", ""))
	var n_trazos: int = 1 if t == "" else t.split("|").size()
	_texto(Vector2(x, c.position.y + 68.0), "%s · %d %s" % [futhark if futhark != "" else _nombre_simbolo(sel_catalogo), n_trazos, "trazo" if n_trazos == 1 else "trazos"], 13, Color(TINTA, 0.6), false, mitad - 40.0)
	var lado: float = minf(c.size.y * 0.30, mitad * 0.42)
	if t != "":
		_guia_animada(t, Rect2(Vector2(x, c.position.y + 82.0), Vector2(lado, lado)), clampf(_t_practica / T_PRACTICA, 0.0, 1.0), _color_guia(sel_catalogo, es_sello))
	var fi: Array = ficha_de(sel_catalogo)
	var xt: float = x + lado + 16.0
	_texto(Vector2(xt, c.position.y + 104.0), String(fi[0]), 14, TINTA, false, c.end.x - xt - 20.0)
	if String(fi[1]) != "":
		_texto(Vector2(xt, c.position.y + 126.0), "Vale con: %s" % String(fi[1]), 12, Color(TINTA, 0.65), false, c.end.x - xt - 20.0)
	_boton("practicar_sel", Rect2(Vector2(xt, c.position.y + 142.0), Vector2(150.0, 26.0)), "▶ Practicar en el libro")
	# El recuadro de práctica.
	var p: Rect2 = caja_practica()
	draw_rect(p, Color(PERGAMINO_SOMBRA, 0.35))
	draw_rect(p, Color(TINTA, 0.35), false, 1.0)
	_texto(Vector2(p.get_center().x, p.position.y - 8.0), "Practica aquí: dibuja «%s»" % verbo_de(sel_catalogo), 13, Color(TINTA, 0.7), true, p.size.x + 80.0)
	for tr in _prac_trazos:
		if (tr as PackedVector2Array).size() >= 2:
			draw_polyline(tr, TINTA, 3.0, true)
	if _prac_trazo.size() >= 2:
		draw_polyline(_prac_trazo, TINTA, 3.0, true)
	if prac_resultado != "":
		_texto(Vector2(p.get_center().x, p.end.y + 20.0), prac_resultado, 15, Color(0.15, 0.45, 0.15) if prac_ok else RUBI, true, p.size.x + 120.0)

## Cierra el gesto del recuadro de práctica: lo rectifica a la escala del recuadro y lo reconoce contra la familia de la pestaña. No toca el conjuro.
## Público para las pruebas (`trazos` sustituye a lo dibujado). Devuelve true si salió la runa que se practica.
func evaluar_practica(trazos: Array = []) -> bool:
	var crudos: Array = trazos if not trazos.is_empty() else _prac_trazos.duplicate()
	_prac_cuenta = 0.0
	if crudos.is_empty():
		return false
	var rz: float = caja_practica().size.x * 0.5
	var prep: Array = GestureRectify.rectificar_gesto(crudos, rz * ESCALA_RECTIFICADO, rz * ESCALA_FORMA) if Estado.i().trazo_recto else crudos
	var leido: String = ""
	var es_sello: bool = cuaderno_tab == "sellos"
	if not es_sello and prep.size() == 1 and _es_raya(prep[0]):
		leido = _lectura_raya(prep[0]) if sel_catalogo == "haz" or sel_catalogo == "muro" else "linea"          # 10/12: practicar Haz o Muro cuenta la orientación del trazo
	else:
		var r: Dictionary = TrazosRectos.reconocer(prep, TrazosRectos.ELEMENTOS if es_sello else TrazosRectos.SELLOS)
		if bool(r.get("accepted", false)):
			leido = String(r["name"])
		else:
			leido = "?" + String(r.get("name", ""))
	prac_ok = leido == sel_catalogo
	if prac_ok:
		prac_resultado = "¡Bien! Eso es «%s»." % verbo_de(leido)
	elif leido.begins_with("?"):
		prac_resultado = "No lo reconozco (se parece a «%s»)." % verbo_de(leido.substr(1))
	else:
		prac_resultado = "Eso es «%s», no «%s»." % [verbo_de(leido), verbo_de(sel_catalogo)]
	PlayLog.event("libro_rojo_practica", {"practica": sel_catalogo, "leido": leido, "ok": prac_ok})
	_prac_trazos.clear()
	queue_redraw()
	return prac_ok

func _gui_cuaderno(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			for nombre in _botones:
				if (_botones[nombre] as Rect2).has_point(mb.position) and (String(nombre).begins_with("cat:") or String(nombre).begins_with("tabc:") or String(nombre).begins_with("receta:") or nombre == "guia_receta" or nombre == "cerrar_cuaderno" or nombre == "practicar_sel" or nombre == "catalogo"):
					_pulsar(String(nombre))
					return
			if caja_practica().has_point(mb.position) and cuaderno_tab != "union" and cuaderno_tab != "tuyos":
				if not prac_resultado.is_empty() and _prac_trazos.is_empty():
					prac_resultado = ""
				_prac_dibujando = true
				_prac_trazo = PackedVector2Array([mb.position])
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _prac_dibujando:
			_prac_dibujando = false
			if _prac_trazo.size() >= 2:
				_prac_trazos.append(_prac_trazo)
				_prac_cuenta = T_PRACTICA_CUADERNO
			_prac_trazo = PackedVector2Array()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_prac_trazos.clear()
			prac_resultado = ""
	elif ev is InputEventMouseMotion and _prac_dibujando:
		var p: Vector2 = (ev as InputEventMouseMotion).position
		if _prac_trazo.is_empty() or _prac_trazo[_prac_trazo.size() - 1].distance_to(p) >= MIN_DIST_PUNTO:
			_prac_trazo.append(p)
	accept_event()
	queue_redraw()


# ---------------------------------------------------------------------------------------------------------------------
#  El libro recuerda tus hechizos (22/12/2026)
# ---------------------------------------------------------------------------------------------------------------------
## Lo que ya ha lanzado, con su nombre y su letra. NO es una lista de la que elegir para escribirlo de golpe: «Tenerlo de guía» deja sus runas tenues en los huecos y hay que volver a dibujarlas.

func _dibujar_recordados(c: Rect2, y0: float) -> void:
	var lista: Array = Repertoire.recordados
	if lista.is_empty():
		return
	sel_receta = clampi(sel_receta, 0, lista.size() - 1)
	var mitad: float = c.size.x * 0.5
	var y: float = y0
	var alto: float = clampf((c.end.y - 30.0 - y) / float(lista.size()), 24.0, 44.0)
	for i in range(lista.size()):
		var e: Dictionary = lista[i]
		var fila := Rect2(Vector2(c.position.x + 16.0, y), Vector2(mitad - 32.0, alto))
		if i == sel_receta:
			draw_rect(fila, Color(_c_acento, 0.10))
		_dibujar_receta(e, Vector2(fila.position.x + alto * 0.5 + 4.0, y + alto * 0.5), alto * 0.46, 1.2)
		_texto(Vector2(fila.position.x + alto + 16.0, y + alto * 0.5 + 5.0), String(e["nombre"]), 15, TINTA, false, fila.size.x - alto - 24.0)
		_botones["receta:%d" % i] = fila
		y += alto
	var r: Dictionary = lista[sel_receta]
	var cx: float = c.position.x + mitad * 1.5
	_texto(Vector2(cx, c.position.y + 74.0), String(r["nombre"]), 24, TINTA, true, mitad - 50.0)
	var radio: float = minf(c.size.y * 0.27, mitad * 0.34)
	var centro := Vector2(cx, c.position.y + 98.0 + radio)
	_dibujar_receta(r, centro, radio, 3.4)
	var pasos: PackedStringArray = PackedStringArray([_nombre_simbolo(String(r["elemento"]))])
	for g in (r["glifos"] as Array):
		pasos.append(verbo_de(Sigils.repertorio_de(String(g))))
	_texto(Vector2(cx, centro.y + radio + 30.0), " · ".join(pasos), 15, Color(TINTA, 0.75), true, mitad - 50.0)
	_boton("guia_receta", Rect2(Vector2(cx - 105.0, centro.y + radio + 48.0), Vector2(210.0, 30.0)), "Tenerlo de guía al dibujar")

## La página entera en pequeño: su círculo, el sello en el centro y los glifos en su hueco, con la letra de la jugadora.
func _dibujar_receta(e: Dictionary, centro: Vector2, radio: float, grosor: float) -> void:
	draw_circle(centro, radio, Color(COLOR_SELLO.get(String(e["elemento"]), TINTA), 0.14))
	draw_arc(centro, radio, 0.0, TAU, 64, Color(TINTA, 0.45), maxf(grosor * 0.45, 1.0), true)
	for linea in RunasTinta3D.componer(RunasTinta3D.de_receta(e)):
		var pts := PackedVector2Array()
		for q in (linea as PackedVector2Array):
			pts.append(centro + Vector2(q.x, -q.y) * radio * 0.94)
		draw_polyline(pts, TINTA, grosor, true)

## Pone la receta `i` de guía y el destino en lo primero que falta. Solo enseña: la página no cambia.
func poner_guia(i: int) -> void:
	if i < 0 or i >= Repertoire.recordados.size():
		return
	guia_receta = (Repertoire.recordados[i] as Dictionary).duplicate(true)
	catalogo_abierto = false
	practica = ""
	for d in _destinos_de_guia():
		if _simbolo_actual_de(d) == "":
			elegir_destino(d)
			break
	queue_redraw()

func _destinos_de_guia() -> Array:
	var salida: Array = ["nucleo"]
	for k in range(mini((guia_receta.get("glifos", []) as Array).size(), Grimorio.huecos_abiertos())):
		salida.append("hueco:%d" % k)
	return salida

## La runa que la guía pide en un destino VACÍO; "" = ninguna.
func simbolo_de_guia(d: String) -> String:
	if guia_receta.is_empty() or _simbolo_actual_de(d) != "":
		return ""
	if d == "nucleo":
		return String(guia_receta["elemento"])
	var gl: Array = guia_receta["glifos"]
	var k: int = int(d.substr(6)) if d.begins_with("hueco:") else -1
	return String(gl[k]) if k >= 0 and k < gl.size() else ""

func _trazos_de_guia(d: String) -> Array:
	var runas: Array = RunasTinta3D.de_receta(guia_receta)
	var k: int = 0 if d == "nucleo" else int(d.substr(6)) + 1
	return runas[k]["t"] if k < runas.size() else []

func _dibujar_guia_en(d: String, p: Vector2, radio: float) -> void:
	if simbolo_de_guia(d) == "":
		return
	for linea in _trazos_de_guia(d):
		var pts := PackedVector2Array()
		for q in (linea as PackedVector2Array):
			pts.append(p + q * _lado_letra(radio))
		draw_polyline(pts, Color(TINTA, 0.22), 2.0, true)

## Abre el cuaderno en una runa (o en su pestaña).
func abrir_cuaderno(id: String = "", tab: String = "") -> void:
	catalogo_abierto = true
	if id != "":
		sel_catalogo = id
		cuaderno_tab = "sellos" if FAMILIA_SELLOS.has(id) else "glifos"
	elif tab != "":
		cuaderno_tab = "glifos" if (modo_demo and tab == "union") else tab
	_prac_trazos.clear()
	prac_resultado = ""
	_t_practica = 0.0
	queue_redraw()

func _dibujar_pestana_catalogo() -> void:
	var cierre: Rect2 = de_lamina(CIERRE_DER_LAM)
	_botones["catalogo"] = cierre
	if catalogo_abierto:
		draw_arc(cierre.get_center(), minf(cierre.size.x, cierre.size.y) * 0.32, 0.0, TAU, 32, Color(1.0, 0.92, 0.7, 0.9), 2.0, true)
	var r: Rect2 = pagina_der()
	_texto(Vector2(r.get_center().x, r.end.y - 14.0), "Catálogo (cierre derecho) · %s" % texto_capacidad(), 13, Color(TINTA, 0.65), true, r.size.x - 30.0)
