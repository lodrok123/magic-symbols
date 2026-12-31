@abstract
# LibroRojo, capa 6 de 10: el gesto: cerrar lo dibujado, aceptar o rechazar (con la explicación del tramo malo) y el modo grabación de muestras.
extends "res://presentacion/ui/libro_rojo/libro_rojo_tinta.gd"

## Solo jugando desde el repo y con el interruptor puesto.
static func grabacion_disponible() -> bool:
	return GRABACION_ACTIVA and OS.has_feature("editor")

func _biblioteca() -> GestureLibrary:
	return biblioteca if biblioteca != null else GestureLibrary.get_shared()

## El gesto que se graba ahora.
func grab_gesto() -> String:
	if _grab_indice < 0:
		return ""
	return GestureLibrary.RECORDABLE[_grab_indice]

func _alternar_grabacion() -> void:
	grabando = not grabando
	_grab_borrar_armado = false
	_trazos.clear()
	_trazo = PackedVector2Array()
	_cuenta = 0.0
	_trazo_rechazado = false
	aviso = ""
	if grabando and _grab_indice < 0:
		# Primer glifo del universo de la demo que se pueda grabar: es lo que Pablo necesita grabar con este libro. Después se recuerda el último elegido.
		_grab_indice = 0
		for g in UNIVERSO_DEMO_GLIFOS:
			var i: int = GestureLibrary.RECORDABLE.find(String(g))
			if i >= 0:
				_grab_indice = i
				break
	print("Modo grabación (libro verde): ", "ON" if grabando else "OFF")
	queue_redraw()

## Teclas del modo grabación. Devuelve true si la tecla es suya (se consume, también 1/2/3, que mientras se graba no pasan página).
func _tecla_de_grabacion(ev: InputEvent, k: Key) -> bool:
	if k == KEY_LEFT or k == KEY_RIGHT:
		_grab_indice = posmod(_grab_indice + (1 if k == KEY_RIGHT else -1), GestureLibrary.RECORDABLE.size())
		_grab_borrar_armado = false
		aviso = ""
		queue_redraw()
		return true
	if k == KEY_BACKSPACE:
		_grab_borrar(false)
		return true
	if k == KEY_DELETE:
		_grab_borrar(true)
		return true
	return Controles.tecla_pagina_de(ev) >= 0

## Como `Spellbook._erase`: Retroceso quita la última muestra; Supr, dos veces seguidas, todas.
func _grab_borrar(todas: bool) -> void:
	var nombre: String = grab_gesto()
	var bib: GestureLibrary = _biblioteca()
	if not todas:
		bib.remove_last_sample(nombre)
		_grab_borrar_armado = false
		aviso = "Borrada la última muestra: quedan %d" % bib.sample_count(nombre)
		print("Borrada la última muestra de '", nombre, "': quedan ", bib.sample_count(nombre))
	elif _grab_borrar_armado:
		bib.clear_gesture(nombre)
		_grab_borrar_armado = false
		aviso = "Borradas TODAS las muestras de «%s»" % nombre
		print("Borradas TODAS las muestras de '", nombre, "'")
	else:
		_grab_borrar_armado = true
		aviso = "Pulsa Supr otra vez para borrar todas las muestras"
		print("Pulsa SUPR otra vez para borrar todas las muestras de '", nombre, "'")
		queue_redraw()
		return
	if guardar_en_disco:
		bib.save()
	queue_redraw()

## Guarda `crudos` (trazos de pantalla, sin rectificar) como muestra del gesto elegido, igual que `Spellbook._record_sample`. Devuelve true si se guardó.
func _grabar_muestra(crudos: Array) -> bool:
	_cuenta = 0.0
	var normalizado: PackedVector2Array = GestureRecognizer.normalize(crudos)
	_trazos.clear()
	_trazo = PackedVector2Array()
	if normalizado.is_empty():
		aviso = "Gesto inválido, no se guarda"
		print("Gesto inválido, no se guarda.")
		return false
	var nombre: String = grab_gesto()
	var bib: GestureLibrary = _biblioteca()
	bib.add_sample(nombre, normalizado, crudos.size())
	if guardar_en_disco:
		bib.save()
	_grab_borrar_armado = false
	aviso = "Guardada muestra %d de «%s»" % [bib.sample_count(nombre), nombre]
	print("Guardada muestra de '", nombre, "': ", bib.sample_count(nombre), " en total")
	PlayLog.event("libro_rojo_muestra", {"gesto": nombre, "total": bib.sample_count(nombre), "trazos": crudos.size()})
	queue_redraw()
	return true

## Cierra el gesto en curso. Devuelve true si se aceptó. Público para las pruebas: `trazos` sustituye a lo dibujado.
func cerrar_gesto(trazos: Array = []) -> bool:
	var c: Grimorio = caster()
	var crudos: Array = trazos if not trazos.is_empty() else _trazos.duplicate()
	if grabando:
		return _grabar_muestra(crudos) if not crudos.is_empty() else false     # grabando no se reconoce ni se escribe: se guarda como muestra
	_cuenta = 0.0
	if c == null or crudos.is_empty() or familia_esperada() == "":
		return false
	var enviar: Array = preparar_trazos(crudos)
	var lectura: Dictionary = _leer(enviar)
	if es_destino_hijo():
		return _cerrar_gesto_hijo(crudos, enviar, lectura)
	desviado_de = ""
	if RELLENO_INTELIGENTE:
		var otro: String = _destino_por_familia(enviar, lectura)
		if otro == "lleno":
			return _rechazar(crudos, "Página llena: borra un glifo (clic derecho) para poner otro", lectura)
		if otro != "":
			desviado_de = destino
			destino = otro
			lectura = _leer(enviar)                  # la lectura que se apunta es la de la familia a la que va
	# Anidación: el tope es de 6 glifos EN TOTAL entre los dos círculos.
	if ver_anidacion and familia_esperada() == "glifo" and n_glifos_total() >= tope_total():
		return _rechazar(crudos, "Ya hay %d glifos en total: quita o mueve uno" % tope_total(), lectura)
	var combinar: bool = destino == "nucleo2"
	if combinar and modo_demo:
		return false
	var libro_antes: String = Repertoire.libro
	if combinar:
		Repertoire.libro = "avanzado"            # el segundo sello va a `element2`, con la lógica de combinación de siempre
		c.sellos_por_pagina = maxi(c.sellos_por_pagina, 2)     # 22/12/2026: el libro de siempre lo dejaba en 1 (la lámina verde, de serie desde el 10/12, tiene un medallón) y aquí el segundo sello sustituía al primero
	elif destino == "nucleo" and not _pagina_tiene_dos_sellos() and Repertoire.libro == "avanzado" and _libro_previo != "avanzado":
		Repertoire.libro = _libro_previo         # un sello solo: el libro de siempre (no se crea un segundo sello por accidente)
	var antes: String = _foto_pagina()
	var anula_antes: int = c.anulaciones_lineas          # 10/12/2026: regla «Haz o Muro» (el libro borra las líneas de la página y lo dice)
	var fb_antes: int = c.avisos_dados        # 7/12/2026: el contador, no `feedback_until` (dos avisos en el mismo ms dejaban la misma marca y sonaban dos `sello_no`)
	c.tono_acierto = float(NOTAS[mini(0 if familia_esperada() == "sello" else 1 + n_glifos_principal(), NOTAS.size() - 1)])
	c.add_gesture(enviar, sector_de_destino())
	c.tono_acierto = 0.0
	var despues: String = _foto_pagina()
	if c.anulaciones_lineas != anula_antes:
		# La página cambió (se borraron las líneas), pero el trazo nuevo NO entró: se enseña el motivo en el aviso del libro (el sonido de pasar página ya lo dio el lanzador).
		if combinar and not _pagina_tiene_dos_sellos():
			Repertoire.libro = libro_antes
		if orden_por_huecos:
			reordenar_por_huecos()
		return _rechazar(crudos, c.feedback_text, lectura, false)
	if despues == antes:
		if combinar and not _pagina_tiene_dos_sellos():
			Repertoire.libro = libro_antes
		# 7/12 (gamefeel tanda 2, 3.3): el grimorio del lanzador ya suena `sello_no` en cada rechazo que deja un aviso (no reconocido, trazo corto, sello bloqueado, hueco ocupado, página
		# llena…). Si no dejó ninguno, el rechazo era mudo: ahí suena el libro. Así nunca hay dos fallos a la vez.
		var caster_callo: bool = c.avisos_dados == fb_antes
		if caster_callo and not combinar and bool(lectura.get("accepted", false)) and String(lectura["name"]) == _simbolo_en_destino():
			# 21/12: volver a dibujar el sello que ya había no cambia el hechizo, pero no es un error: se queda la letra nueva (antes decía «No reconocido»).
			_aceptar(String(lectura["name"]), lectura, crudos, enviar)
			if destino == "nucleo" and _pasa_a_glifos():
				_siguiente_hueco_libre()
			return true
		return _rechazar(crudos, c.feedback_text if c.feedback_text != "" else "No reconocido: corrígelo o bórralo (clic derecho)", lectura, caster_callo)
	if orden_por_huecos:
		reordenar_por_huecos()
	var simbolo: String = _simbolo_en_destino()
	if combinar:
		_t_combinar = 0.0
		Sfx.play_ui("pagina")
	_aceptar(simbolo, lectura, crudos, enviar)
	# 29/12/2026: un glifo desviado desde el núcleo en una página sin sello devuelve el destino al núcleo (lo que falta es el sello).
	if desviado_de == "nucleo" and destino.begins_with("hueco:") and _simbolo_actual_de("nucleo") == "":
		destino = "nucleo"
	elif destino.begins_with("hueco:") or (destino == "nucleo" and _pasa_a_glifos()):
		_siguiente_hueco_libre()
	return true

## ¿Tras escribir el sello se sigue con los glifos? Solo si hay alguno que dibujar.
func _pasa_a_glifos() -> bool:
	return SALTO_A_GLIFOS and not ids_de_tab("glifos").is_empty()

## 29/12/2026 · Lo que le TOCA a la página: sin sello (o sin glifos que dibujar), el núcleo; con sello, el primer hueco libre; con todo escrito, el núcleo.
func destino_natural() -> String:
	var f: Dictionary = _ficha()
	if f.is_empty() or int(f.get("element", Runes.Type.NONE)) == Runes.Type.NONE or not _pasa_a_glifos():
		return "nucleo"
	var libre: int = primer_hueco_libre()
	return "hueco:%d" % libre if libre >= 0 else "nucleo"

## 29/12/2026 · ¿Lo dibujado es de la OTRA familia y debería ir a otro sitio? "" (se queda), el destino nuevo o "lleno" (glifo sin hueco libre). Manda lo esperado: si vale
## para el destino elegido no se mueve. Solo en la página normal (ni anidación ni dos sellos).
func _destino_por_familia(enviar: Array, lectura: Dictionary) -> String:
	if ver_anidacion or _pagina_tiene_dos_sellos() or enviar.is_empty():
		return ""
	if destino == "nucleo":
		if bool(lectura.get("accepted", false)) and Repertoire.element_active(String(lectura.get("name", ""))):
			return ""
		if enviar.size() == 1 and _es_raya_del_lanzador(enviar[0]) and _es_diagonal(enviar[0]):
			return ""                               # una raya en diagonal es un sello mal hecho, no un Haz
		if not _es_glifo_conocido(enviar):
			return ""                               # ni sello ni glifo: que lo diga el lanzador
		var libre: int = primer_hueco_libre()
		return "hueco:%d" % libre if libre >= 0 else "lleno"
	if destino.begins_with("hueco:"):
		if _es_glifo_conocido(enviar) or (enviar.size() == 1 and _es_raya_del_lanzador(enviar[0])):
			return ""
		var sello: Dictionary = TrazosRectos.reconocer(enviar, TrazosRectos.ELEMENTOS)
		if not bool(sello.get("accepted", false)) or not Repertoire.element_active(String(sello.get("name", ""))):
			return ""
		return "nucleo" if SELLO_SUSTITUYE_DESDE_HUECO or _simbolo_actual_de("nucleo") == "" else ""
	return ""

## ¿Lo dibujado es un glifo que la jugadora TIENE? Una raya recta (haz o muro según su orientación) o los trazos rectos, como el lanzador.
func _es_glifo_conocido(enviar: Array) -> bool:
	if enviar.size() == 1 and _es_raya_del_lanzador(enviar[0]):
		var t: PackedVector2Array = enviar[0]
		return Repertoire.sigil_active(Sigils.repertorio_de(Sigils.orientacion_linea(t[0], t[t.size() - 1])))
	var r: Dictionary = TrazosRectos.reconocer(enviar, TrazosRectos.SELLOS)
	return bool(r.get("accepted", false)) and Repertoire.sigil_active(Sigils.repertorio_de(String(r.get("name", ""))))

## La raya como la mide el lanzador (`Grimorio.STRAIGHT_RATIO`), algo más ancha de manga que `_es_raya`.
static func _es_raya_del_lanzador(t: PackedVector2Array) -> bool:
	if t.size() < 2:
		return false
	var largo: float = 0.0
	for j in range(1, t.size()):
		largo += t[j].distance_to(t[j - 1])
	var punta: float = t[0].distance_to(t[t.size() - 1])
	return punta >= 1.0 and largo / punta <= Grimorio.STRAIGHT_RATIO

## La misma regla de diagonal que `_es_runa_conocida`: el componente menor pasa de la mitad del mayor.
static func _es_diagonal(t: PackedVector2Array) -> bool:
	var v: Vector2 = t[t.size() - 1] - t[0]
	return minf(absf(v.x), absf(v.y)) > maxf(absf(v.x), absf(v.y)) * 0.5

## El hijo de la anidación: no hay página del lanzador para él, así que se reconoce aquí, con el mismo reconocedor (`TrazosRectos`), la raya ᛁ y los mismos filtros
## (runa activa). No se lanza todavía.
func _cerrar_gesto_hijo(crudos: Array, enviar: Array, lectura: Dictionary) -> bool:
	var h: Dictionary = hijo()
	if destino == "hijo_nucleo":
		if not bool(lectura.get("accepted", false)):
			return _rechazar(crudos, "No reconocido · se parece a: %s" % String(lectura.get("name", "?")), lectura)
		var e: String = String(lectura["name"])
		if not Repertoire.element_active(e):
			return _rechazar(crudos, "Aún no conoces el sello de %s" % e, lectura)
		h["elemento"] = e
		_guardar_pagina()
		_aceptar(e, lectura, crudos, enviar)
		if _pasa_a_glifos():
			_siguiente_hueco_libre()
		return true
	var i: int = int(destino.substr(11))
	if String((h["glifos"] as Array)[i]) == "" and n_glifos_total() >= tope_total():
		return _rechazar(crudos, "Ya hay %d glifos en total: quita o mueve uno" % tope_total(), lectura)
	var g: String = ""
	if enviar.size() == 1 and _es_raya(enviar[0]):
		var t: PackedVector2Array = enviar[0]
		var orientacion: String = Sigils.orientacion_linea(t[0], t[t.size() - 1])
		if Repertoire.sigil_active(Sigils.repertorio_de(orientacion)):
			g = orientacion
		elif Repertoire.linea_activa():
			return _rechazar(crudos, Sigils.aviso_linea_desconocida(orientacion), lectura)          # 10/12: se tiene el Haz pero no el Muro, o al revés
	elif bool(lectura.get("accepted", false)) and Repertoire.sigil_active(String(lectura["name"])):
		g = String(lectura["name"])
	if g == "":
		return _rechazar(crudos, "No reconocido · se parece a: %s" % String(lectura.get("name", "?")), lectura)
	(h["glifos"] as Array)[i] = g
	_guardar_pagina()
	_aceptar(g, lectura, crudos, enviar)
	_siguiente_hueco_libre()
	return true

func _aceptar(simbolo: String, lectura: Dictionary, crudos: Array = [], enviar: Array = []) -> void:
	anotar_reciente(simbolo)
	if not _borrado.is_empty() and String(_borrado["destino"]) == destino:
		_borrado = {}
	_borrar_trazo()
	_apuntar(true, simbolo, lectura)
	if VUELO and not crudos.is_empty():
		_echar_a_volar(simbolo, lectura, crudos, enviar)
	else:
		_empezar_escritura(simbolo)
	escrito.emit(destino, simbolo)
	queue_redraw()

func _rechazar(crudos: Array, texto: String, lectura: Dictionary, sonar: bool = true) -> bool:
	ultimo_rechazo = {"parece": String(lectura.get("name", "")), "trazos": crudos.duplicate(), "tab": tab_notas()}
	_trazo_rechazado = true
	_trazos = crudos
	aviso = texto
	# «Aún no conoces X» solo se deja tal cual si el trazo ES esa runa; si solo se le parecía, lo útil es a qué runa CONOCIDA se acercaba.
	var explicable: bool = texto.begins_with("No reconocido") or (texto.begins_with("Aún no conoces") and int(lectura.get("desviacion", 0)) > 0)
	_explicacion = _explicar(crudos, lectura) if explicable else {}
	if not _explicacion.is_empty():
		aviso = String(_explicacion["texto"])
	# 7/12 (gamefeel tanda 2, 3.3): antes el rechazo del libro (tope de glifos, hijo, trazo corto…) era mudo. Suena el `sello_no` validado (salvo si el lanzador ya lo ha sonado: `sonar`
	# false) y el trazo destella en rojo (`_draw`), también en los rechazos que ya sonaban.
	if sonar and SONIDO_RECHAZO != "":
		Sfx.play_ui(SONIDO_RECHAZO)
	_t_rechazo = 0.0
	_apuntar(false, "", lectura)
	rechazado.emit(destino, aviso)
	queue_redraw()
	return false

## EL TRAMO MALO (tanda 2): en vez de «se parece a…», cuál de lo dibujado estorba y qué falta, contra la runa CONOCIDA más cercana. {} si está demasiado lejos de todas (un garabato):
## ahí decir «casi» sería mentir. Añade a `TrazosRectos.explicar` el texto del aviso y la guía encajada sobre lo dibujado (`encaje`: escala y desplazamiento).
func _explicar(crudos: Array, lectura: Dictionary) -> Dictionary:
	var es_sello: bool = familia_esperada() == "sello"
	var voc: Dictionary = TrazosRectos.ELEMENTOS if es_sello else TrazosRectos.SELLOS
	var prep: Array = preparar_trazos(crudos)
	var ex: Dictionary = TrazosRectos.explicar(prep, voc, conocidos_de(voc), String(lectura.get("name", "")))
	if ex.is_empty():
		return {}
	var bien: int = 0
	var mal: int = 0
	var sobra: int = 0
	for t in (ex["tramos"] as Array):
		match String(t["estado"]):
			"bien": bien += 1
			"mal": mal += 1
			_: sobra += 1
	var faltan: int = (ex["faltan"] as Array).size()
	if bien == 0 or float(ex["coste"]) >= 2.5 or mal + sobra + faltan == 0:
		return {}
	var que: String = "corrige lo rojo"
	if mal + sobra == 0:
		que = "te falta un tramo" if faltan == 1 else "te faltan %d tramos" % faltan
	elif sobra == 0 and faltan == 0:
		que = "endereza lo rojo"
	elif mal == 0 and faltan == 0:
		que = "te sobra lo rojo"
	ex["texto"] = "Casi «%s»: %s" % [verbo_de(String(ex["nombre"])), que]
	ex["base"] = crudos if prep.size() == crudos.size() else prep
	ex["guia"] = _encajar_guia(ex, TrazosRectos.guia_polilineas(String(voc[ex["nombre"]])))
	return ex

## La runa de la guía a la escala y en el sitio de lo dibujado, usando los tramos que están bien (con uno solo ya se sabe el tamaño y dónde va).
func _encajar_guia(ex: Dictionary, polis: Array) -> Array:
	var suyos: Array = []
	var guia: Array = []
	for t in (ex["tramos"] as Array):
		if String(t["estado"]) != "bien":
			continue
		var tr: PackedVector2Array = _trozo_de(ex["base"][int(t["trazo"])], float(t["desde"]), float(t["hasta"]))
		var linea: PackedVector2Array = polis[int(t["de"][0])]
		var k: int = int(t["de"][1])
		if tr.size() < 2 or k + 1 >= linea.size():
			continue
		suyos.append_array([tr[0], tr[tr.size() - 1]])
		guia.append_array([linea[k + 1], linea[k]] if bool(t["al_reves"]) else [linea[k], linea[k + 1]])
	if suyos.is_empty():
		return []
	var cs := Vector2.ZERO
	var cg := Vector2.ZERO
	for i in range(suyos.size()):
		cs += (suyos[i] as Vector2) / float(suyos.size())
		cg += (guia[i] as Vector2) / float(suyos.size())
	var ds: float = 0.0
	var dg: float = 0.0
	for i in range(suyos.size()):
		ds += (suyos[i] as Vector2).distance_squared_to(cs)
		dg += (guia[i] as Vector2).distance_squared_to(cg)
	var esc: float = sqrt(ds / maxf(dg, 0.0001))
	var res: Array = []
	for l in polis:
		var pts := PackedVector2Array()
		for p in (l as PackedVector2Array):
			pts.append(cs + (p - cg) * esc)
		res.append(pts)
	return res

## Un trozo del trazo por fracciones del recorrido; en un trazo cerrado puede dar la vuelta (`desde` > `hasta`).
static func _trozo_de(pts: PackedVector2Array, desde: float, hasta: float) -> PackedVector2Array:
	if desde <= hasta:
		return TintaViva.trozo(pts, desde, hasta)
	var a: PackedVector2Array = TintaViva.trozo(pts, desde, 1.0)
	a.append_array(TintaViva.trozo(pts, 0.0, hasta))
	return a

func _dibujar_explicacion() -> void:
	if not _trazo_rechazado or _explicacion.is_empty():
		return
	for l in (_explicacion["guia"] as Array):
		draw_polyline(l, Color(_c_acento, 0.22), 2.0, true)                    # la runa entera, muy tenue, donde tocaría
	for t in (_explicacion["tramos"] as Array):
		if String(t["estado"]) != "bien":
			var tr: PackedVector2Array = _trozo_de(_explicacion["base"][int(t["trazo"])], float(t["desde"]), float(t["hasta"]))
			if tr.size() >= 2:
				draw_polyline(tr, COLOR_FLASH_RECHAZO, 5.0, true)                  # además de rojo, más grueso: no depende solo del color
	for f in (_explicacion["faltan"] as Array):
		if int(f[0]) < (_explicacion["guia"] as Array).size():
			var l: PackedVector2Array = _explicacion["guia"][int(f[0])]
			var k: int = int(f[1])
			if k + 1 < l.size():
				TintaViva.punteada(self, PackedVector2Array([l[k], l[k + 1]]), Color(_c_acento, 0.9), 3.0)

## Cada intento a `PlayLog` («libro_rojo_trazo»): qué se esperaba, qué se leyó, si entró, la desviación y la secuencia, para que Pablo diga cuáles fallan.
func _apuntar(aceptado: bool, simbolo: String, lectura: Dictionary) -> void:
	ultimo_intento = {"destino": destino, "espera": familia_esperada(), "aceptado": aceptado, "escrito": simbolo,
		"leido": String(lectura.get("name", "")), "rival": String(lectura.get("second_name", "")),
		"desviacion": lectura.get("desviacion", -1), "secuencia": String(lectura.get("secuencia", "")), "aviso": aviso, "cierre": _cierre}
	PlayLog.event("libro_rojo_trazo", ultimo_intento)

## El cartel del modo grabación en la página izquierda: qué gesto se graba, cuántas muestras lleva y las teclas.
func _dibujar_cartel_grabacion(l: Rect2) -> void:
	var nombre: String = grab_gesto()
	var runa: String = String((GestureLibrary.BIBLIA.get(nombre, {}) as Dictionary).get("futhark", ""))
	var n: int = _biblioteca().sample_count(nombre)
	var x: float = l.get_center().x
	_texto(Vector2(x, l.position.y + 36.0), "GRABANDO %s %s — %d %s" % [runa, nombre, n, "muestra" if n == 1 else "muestras"], 18, TINTA_GRABANDO, true, l.size.x - 40.0)
	_texto(Vector2(x, l.position.y + 58.0), "← → cambia · Retroceso borra la última · Supr×2 borra todas · G sale", 13, Color(TINTA_GRABANDO, 0.9), true, l.size.x - 40.0)
