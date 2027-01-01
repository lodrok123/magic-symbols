# LibroRojo, capa 10 de 10: mandos: abrir y cerrar, renombrar, pasar de página, cintas, clics y botones, y la runa a la mano.
extends "res://presentacion/ui/libro_rojo/libro_rojo_paginas.gd"

func abrir() -> void:
	if abierto:
		return
	if en_juego():
		# En un nivel: no se abre con otra pantalla que ya pausa (muerte, victoria, mochila, pausa) ni en combate (el libro es para preparar; ahí se lanza con 1/2/3).
		if get_tree().paused:
			return
		var lz: Node = get_tree().get_first_node_in_group("spellcaster")
		if lz != null and lz.has_method("libro_bloqueado_por_combate") and bool(lz.call("libro_bloqueado_por_combate")):
			return
		Estadisticas.libro_abierto()
	abierto = true
	visible = true
	_libro_previo = Repertoire.libro
	if en_juego() and Flags.i().tiene(CeremoniaCofre3D.FLAG_HUECO_NUEVO):
		Flags.i().quitar(CeremoniaCofre3D.FLAG_HUECO_NUEVO)
		_t_hueco_nuevo = 0.0
	if en_juego() and Flags.i().tiene(EncargoMarimanta.PAGINA_NUEVA):
		Flags.i().quitar(EncargoMarimanta.PAGINA_NUEVA)
		_t_pagina_nueva = 0.0
	if _pagina_tiene_dos_sellos():
		Repertoire.libro = "avanzado"            # una página combinada guardada se lee como combinada
	if RELLENO_INTELIGENTE and not ver_anidacion:
		destino = destino_natural()              # 29/12/2026: se abre apuntando a lo que le falta a la página
	_borrado = {}
	_tinte = TINTA
	get_tree().paused = true
	Sfx.play_ui("libro_abre")
	queue_redraw()

## `lanzar` (30/11, Pablo: «cerrar y lanzar»): en un nivel, cerrar con la tecla del libro lanza la página que se ve, como hacía el libro de siempre. Escape cierra sin lanzar.
func cerrar(lanzar: bool = false) -> void:
	if not abierto:
		return
	_escribir_pendiente()
	var lz: Grimorio = caster() if lanzar and en_juego() else null
	# 22/12/2026 (playtest, primeros minutos): mirar el libro y cerrarlo con T con la página SIN SELLO no es un intento de lanzar: antes sonaba «sello_no» y salía «La página 1 no tiene elemento».
	# Se mira el sello de la página y no su nombre: un sello solo (sin glifos) sí se lanza (toque básico).
	if lz != null and int(_ficha().get("element", Runes.Type.NONE)) == Runes.Type.NONE:
		lz = null
	terminar_renombrar(false)
	if RUNA_A_LA_MANO and en_juego():
		_mandar_runa_a_la_mano()
	abierto = false
	visible = false
	grabando = false                 # cerrar el libro apaga la grabación
	_grab_borrar_armado = false
	_borrar_trazo()
	_trazo = PackedVector2Array()
	_dibujando = false
	_vuelos.clear()                  # lo escrito ya está en la página: el vuelo era solo dibujo
	_destellos.clear()
	TintaViva.parar_pluma(_pluma)
	_pluma = null
	catalogo_abierto = false
	guia_receta = {}
	_prac_dibujando = false
	get_tree().paused = false
	if en_juego():
		Estadisticas.libro_cerrado()
	Sfx.play_ui("libro_cierra")
	if lz != null:
		lz.cast_current()          # ya sin pausa; una página vacía no lanza nada (lo decide el lanzador)

## 22/12/2026: cerrar el libro o pasar de página durante la espera (`PAUSA_GESTO`) tiraba la runa recién dibujada. Con ᚱ, suelo o buscar aprendidas un palo ya no se escribe al soltar
## (puede ser su arranque), así que «fuego, Muro y T» perdía el Muro. Si lo dibujado ya es una runa que la jugadora conoce, se escribe; un garabato se tira, como siempre.
func _escribir_pendiente() -> void:
	if _cuenta <= 0.0 or _dibujando or grabando or _trazo_rechazado or _trazos.is_empty():
		return
	var prep: Array = preparar_trazos(_trazos)
	if not _es_runa_conocida(prep):
		# 29/12/2026: también lo que el relleno inteligente llevaría a otro sitio.
		var otro: String = _destino_por_familia(prep, _leer(prep)) if RELLENO_INTELIGENTE and familia_esperada() != "" else ""
		if otro == "" or otro == "lleno":
			return
	_cierre = "cerrar"
	cerrar_gesto()
	_cierre = "pausa"

func renombrando() -> bool:
	return _campo_nombre != null and is_instance_valid(_campo_nombre) and _campo_nombre.visible

func empezar_renombrar() -> bool:
	var c: Grimorio = caster()
	if c == null or not abierto or catalogo_abierto or ver_anidacion or grabando or _dibujando or renombrando():
		return false
	if c.nombre_pagina(c.page) == "":
		return false                           # una página vacía no tiene qué nombrar
	if _campo_nombre == null or not is_instance_valid(_campo_nombre):
		_campo_nombre = LineEdit.new()
		_campo_nombre.name = "CampoNombre"
		_campo_nombre.theme = TemaInterfaz.tema_pergamino()
		_campo_nombre.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_campo_nombre.max_length = NombreHechizo.LARGO_MAX
		_campo_nombre.context_menu_enabled = false
		_campo_nombre.add_theme_font_size_override("font_size", 22)
		_campo_nombre.add_theme_stylebox_override("normal", TemaInterfaz.caja_papel(Color("fbf5e6"), _c_sel, 2, 8, 8.0))
		_campo_nombre.add_theme_stylebox_override("focus", TemaInterfaz.caja_papel(Color("fbf5e6"), _c_sel, 2, 8, 8.0))
		_campo_nombre.add_theme_color_override("font_color", TINTA)
		_campo_nombre.add_theme_color_override("caret_color", TINTA)
		_campo_nombre.add_theme_color_override("selection_color", Color(_c_sel, 0.3))
		_campo_nombre.add_theme_color_override("font_placeholder_color", Color(TINTA, 0.4))
		_campo_nombre.text_submitted.connect(func(_t: String) -> void: terminar_renombrar(true))
		_campo_nombre.focus_exited.connect(func() -> void: terminar_renombrar(true))
		add_child(_campo_nombre)
	var r: Rect2 = pagina_der()
	var ancho: float = minf(r.size.x - 60.0, 340.0)
	_campo_nombre.position = Vector2(r.get_center().x - ancho * 0.5, r.position.y + 16.0)
	_campo_nombre.size = Vector2(ancho, 40.0)
	_campo_nombre.text = c.nombre_pagina(c.page) if c.nombre_es_propio(c.page) else ""
	var r0: Dictionary = c.resumen_pagina(c.page)
	_campo_nombre.placeholder_text = NombreHechizo.automatico(r0.get("hechizo") as Hechizo) if not r0.is_empty() else ""
	_campo_nombre.visible = true
	_campo_nombre.grab_focus()
	_campo_nombre.caret_column = _campo_nombre.text.length()
	Sfx.play_ui("ui_tick")
	queue_redraw()
	return true

## Cierra el campo. `guardar` false (Escape, cerrar el libro, cambiar de página) deja el nombre como estaba.
func terminar_renombrar(guardar: bool) -> void:
	if not renombrando():
		return
	var texto: String = _campo_nombre.text
	_campo_nombre.visible = false                # antes de soltar el foco: `focus_exited` vuelve a entrar aquí y ya no hace nada
	_campo_nombre.release_focus()
	var c: Grimorio = caster()
	if guardar and c != null:
		var antes: String = c.nombre_pagina(c.page)
		c.renombrar_pagina(c.page, texto)
		if c.nombre_pagina(c.page) != antes:
			Sfx.play_ui("ui_tick")
			if en_juego():
				PlayLog.event("hechizo_renombrado", {"pagina": c.page, "nombre": c.nombre_pagina(c.page), "propio": c.nombre_es_propio(c.page)})
	queue_redraw()

## Pone el libro en la página `i` (índice desde 0) si la jugadora ya la tiene. Lo usan la pestaña del lateral, las teclas 1-4 y Q / E. Devuelve false si no se puede.
func ir_a_pagina(i: int) -> bool:
	var c: Grimorio = caster()
	if c == null or i < 0 or i >= mini(Repertoire.pages_available(Grimorio.PAGES), c.pages.size()):
		return false
	terminar_renombrar(false)
	_escribir_pendiente()                      # antes de cambiar: la runa dibujada es de la página que se deja
	c.select_page(i)
	_borrado = {}
	if _pagina_tiene_dos_sellos():
		Repertoire.libro = "avanzado"
	elif Repertoire.libro == "avanzado" and _libro_previo != "avanzado":
		Repertoire.libro = _libro_previo
	elegir_destino(destino_natural() if RELLENO_INTELIGENTE and not ver_anidacion else "nucleo")
	queue_redraw()
	return true

## Cuántas páginas enseña el libro ahora (las que la jugadora tiene).
func paginas_en_uso() -> int:
	var c: Grimorio = caster()
	return 0 if c == null else mini(Repertoire.pages_available(Grimorio.PAGES), c.pages.size())

## Q / E: la página de al lado, con vuelta. Devuelve false si solo hay una.
func pasar_pagina(paso: int) -> bool:
	var c: Grimorio = caster()
	var total: int = paginas_en_uso()
	if c == null or total <= 1:
		return false
	return ir_a_pagina(posmod(c.page + paso, total))

## Las flechas ▲ ▼ de la pestaña (solo con más de cuatro páginas): la primera página del capítulo de al lado, con vuelta.
func pasar_capitulo(paso: int) -> bool:
	var c: Grimorio = caster()
	var total: int = paginas_en_uso()
	if c == null or total <= Grimorio.TECLAS_PAGINA:
		return false
	var capitulos: int = int(ceil(float(total) / float(Grimorio.TECLAS_PAGINA)))
	return ir_a_pagina(posmod(c.capitulo() + paso, capitulos) * Grimorio.TECLAS_PAGINA)


# ---------------------------------------------------------------------------------------------------------------------
#  Geometría
# ---------------------------------------------------------------------------------------------------------------------

## LAS CINTAS (2/12, interfaz tanda 3): en un nivel, el libro de hechizos es la página «Glifos» del libro verde y asoman por arriba las cintas de las demás
## (Misiones, Mapa, Bestiario, Atuendos, Diario; las dibuja y las coloca `MenuPestanas`). Pulsar una cierra el libro SIN lanzar y abre esa página.
## EN COMBATE (2/12, Pablo: «en combate eso no aparece; solo estaría glifos y las chuletas»): sin cintas, y I/J/M no sacan del libro (ver `MenuPestanas._cerrar_libro_nuevo`).
func _con_cintas() -> bool:
	return en_juego() and _menu_paginas() != null and not en_combate()

## ¿Hay enemigos persiguiendo a la jugadora? (`Sensacion3D.enemigos_en_combate`, el mismo criterio que decide si el libro se abre en combate).
func en_combate() -> bool:
	var lz: Node = caster()
	var j: Variant = lz.get("jugador") if lz != null else null
	return j is Node3D and is_instance_valid(j) and not Sensacion3D.enemigos_en_combate(j as Node3D).is_empty()

func _menu_paginas() -> Node:
	var lz: Node = caster()
	return lz.get("menu") as Node if lz != null and lz.get("menu") != null else null

## Las cintas a la escala del libro en pantalla (la lámina mide 1513 px; en el menú, 930).
func _k_cintas() -> float:
	return libro_rect().size.x / MenuPestanas.LIBRO_LAMINA.size.x

func _clic_cinta(p: Vector2) -> bool:
	if not _con_cintas():
		return false
	var b: Rect2 = libro_rect()
	var id: String = MenuPestanas.cinta_en(p, b.get_center().x, b.position.y + 6.0 * _k_cintas(), "glifos", _k_cintas())
	if id == "" or id == "glifos":
		return id == "glifos"
	var menu: Node = _menu_paginas()
	cerrar(false)
	menu.call("abrir", MenuPestanas.indice_de(id))
	return true

## Botones, pestañas y alojamientos. Devuelve true si el clic era de alguno.
func _clic(p: Vector2) -> bool:
	if _clic_cinta(p):
		return true
	for nombre in _botones:
		if (_botones[nombre] as Rect2).has_point(p):
			_pulsar(String(nombre))
			return true
	if not ver_anidacion and _rect_nombre.has_point(p):
		empezar_renombrar()
		return true
	if ver_anidacion:
		return _clic_anidacion(p)
	if _pagina_tiene_dos_sellos():
		var ps: Array = pos_sellos()
		for k in range(ps.size()):
			if p.distance_to(ps[k]) <= radio_nucleo() * 0.62:
				elegir_destino("nucleo" if k == 0 else "nucleo2")
				return true
	elif p.distance_to(centro_conjuro()) <= radio_nucleo():
		elegir_destino("nucleo")
		return true
	if not modo_demo and not _pagina_tiene_dos_sellos() and int(_ficha().get("element", Runes.Type.NONE)) != Runes.Type.NONE and p.distance_to(pos_marca_combinar()) <= radio_conjuro() * 0.09:
		elegir_destino("nucleo2")
		return true
	for g in glifos_en_huecos():
		if p.distance_to(pos_hueco(int(g["i"]))) <= radio_hueco() * 1.15:
			elegir_destino("hueco:%d" % int(g["i"]))
			return true
	return false

func _clic_anidacion(p: Vector2) -> bool:
	var rn: float = radio_anidado() * 0.38
	if p.distance_to(centro_principal()) <= rn:
		elegir_destino("nucleo")
		return true
	if p.distance_to(centro_hijo()) <= rn:
		elegir_destino("hijo_nucleo")
		return true
	if p.distance_to(pos_condicion()) <= 22.0:
		elegir_destino("condicion")
		siguiente_condicion()
		return true
	var rh: float = radio_anidado() * 0.16 * 1.2
	for i in range(Grimorio.huecos_abiertos()):
		if p.distance_to(pos_hueco_anidado(false, i)) <= rh:
			elegir_destino("hueco:%d" % i)
			return true
		if p.distance_to(pos_hueco_anidado(true, i)) <= rh:
			elegir_destino("hijo_hueco:%d" % i)
			return true
	return false

func _clic_derecho(p: Vector2) -> void:
	if pagina_izq().has_point(p):
		if not _trazos.is_empty() and Sfx.CATALOGO.has(SONIDO_BORRAR_TRAZO):
			Sfx.play_ui(SONIDO_BORRAR_TRAZO, DB_BORRAR_TRAZO)      # 29/12/2026: borrar lo dibujado también se oye
		_borrar_trazo()
		_cuenta = 0.0
		queue_redraw()
		return
	var c: Grimorio = caster()
	if c == null:
		return
	if ver_anidacion:
		var rh: float = radio_anidado() * 0.16 * 1.2
		for i in range(Grimorio.huecos_abiertos()):
			if p.distance_to(pos_hueco_anidado(false, i)) <= rh:
				c.quitar_glifo_hueco(i)
				queue_redraw()
				return
			if p.distance_to(pos_hueco_anidado(true, i)) <= rh:
				(hijo()["glifos"] as Array)[i] = ""
				_guardar_pagina()
				return
		if p.distance_to(centro_hijo()) <= radio_anidado() * 0.38:
			hijo()["elemento"] = ""
			_guardar_pagina()
		return
	for g in glifos_en_huecos():
		if p.distance_to(pos_hueco(int(g["i"]))) <= radio_hueco() * 1.15:
			borrar_glifo(int(g["i"]))
			return
	if _pagina_tiene_dos_sellos() and (pos_sellos()[1] as Vector2).distance_to(p) <= radio_nucleo() * 0.62:
		separar_sellos()

## 29/12/2026 · Borra el glifo del hueco `i` (clic derecho): se va desvaneciendo y el destino pasa a ESE hueco. Público para las pruebas. false si estaba vacío.
func borrar_glifo(i: int) -> bool:
	var c: Grimorio = caster()
	if c == null:
		return false
	var d: String = "hueco:%d" % i
	var nombre: String = _simbolo_actual_de(d)
	var letra: Array = _letra_de(d, nombre)        # antes de quitarlo
	if not c.quitar_glifo_hueco(i):
		return false
	if T_BORRADO > 0.0 and nombre != "":
		_borrado = {"destino": d, "nombre": nombre, "letra": letra, "t": 0.0}
	if RELLENO_INTELIGENTE and not ver_anidacion:
		destino = d
	queue_redraw()
	return true

func _pulsar(nombre: String) -> void:
	var c: Grimorio = caster()
	match nombre:
		"catalogo":
			if catalogo_abierto:
				catalogo_abierto = false
			else:
				abrir_cuaderno("", tab_notas())
		"cerrar_cuaderno":
			catalogo_abierto = false
		"orden":
			cambiar_orden(not orden_por_huecos)
		"anidacion":
			if modo_demo:
				return                           # prototipo que la demo no tiene (ni se lanza)
			ver_anidacion = not ver_anidacion
			elegir_destino("nucleo")
		"vaciar":
			if c != null:
				c.clear_sequence()
				if _pagina_tiene_dos_sellos():
					separar_sellos()
				var f: Dictionary = _ficha()
				f.erase("hijo")
				f.erase("condicion")
				_guardar_pagina()
			elegir_destino("nucleo")
		"separar":
			separar_sellos()
		"mover":
			if not mover_glifo_al_otro_circulo():
				aviso = "Elige un glifo escrito; en el otro círculo tiene que haber un hueco libre"
		"sin_practica":
			practica = ""
		_:
			if nombre.begins_with("pagina:") and c != null:
				ir_a_pagina(int(nombre.substr(7)))
			elif nombre.begins_with("capitulo:"):
				if pasar_capitulo(int(nombre.substr(9))):
					Sfx.play_ui("pagina")
			elif nombre.begins_with("practica:"):
				practicar(nombre.substr(9))
			elif nombre.begins_with("cat:"):
				sel_catalogo = nombre.substr(4)            # elige la ficha (no inscribe ni cierra)
				_prac_trazos.clear()
				prac_resultado = ""
				_t_practica = 0.0
			elif nombre.begins_with("receta:"):
				sel_receta = int(nombre.substr(7))
			elif nombre == "guia_receta":
				poner_guia(sel_receta)
			elif nombre == "sin_guia":
				guia_receta = {}
			elif nombre.begins_with("tabc:"):
				if catalogo_abierto:
					cuaderno_tab = nombre.substr(5)
				else:
					abrir_cuaderno("", nombre.substr(5))
			elif nombre.begins_with("nota:"):
				abrir_cuaderno(nombre.substr(5))
			elif nombre == "practicar_sel" and conocido(sel_catalogo):
				practicar(sel_catalogo)
	queue_redraw()

## EL HECHIZO SALE DEL LIBRO Y VA A LA MANO al cerrar: el sello y los glifos, con la letra de la jugadora. No pausa ni bloquea; una página sin sello no manda nada.
func _mandar_runa_a_la_mano() -> void:
	var f: Dictionary = _ficha()
	var lz: Grimorio = caster()
	if f.is_empty() or lz == null or get_parent() == null or ver_anidacion or color_de_pagina() == TINTA:
		return
	var cc: Vector2 = centro_conjuro()
	var piezas: Array = []
	var destinos: Array = ["nucleo", "nucleo2"] if _pagina_tiene_dos_sellos() else ["nucleo"]
	for g in glifos_en_huecos():
		destinos.append("hueco:%d" % int(g["i"]))
	for d in destinos:
		var s: String = _simbolo_actual_de(String(d))
		if s == "":
			continue
		var pr: Array = _pos_y_radio_de(String(d))
		piezas.append({"pos": (pr[0] as Vector2) - cc, "radio": float(pr[1]) * 0.62, "trazos": _letra_de(String(d), s), "tex": _textura_de(s)})
	var vieja: Node = get_parent().get_node_or_null("RunaALaMano")
	if vieja != null:
		vieja.free()
	var v: Control = RunaALaMano.new()
	v.name = "RunaALaMano"
	v.lanzador = lz
	v.piezas = piezas
	v.desde = cc
	v.color = color_de_pagina()
	get_parent().add_child(v)
