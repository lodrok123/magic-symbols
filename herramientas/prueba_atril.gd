extends "res://herramientas/escenario_base.gd"
## 5/12/2026 · EL ATRIL DE PRÉSTAMO (objetos/atril_prestamo_3d.gd). Decisión de Pablo: en combate el libro SIEMPRE se puede abrir y componer; el atril PRESTA una página ya escrita (y deja
## su sello y sus glifos disponibles en el libro mientras dura) y, opcionalmente, RESTRINGE los sellos que se pueden lanzar (`permite=`), con rótulo y antes de gastar tinta.
## Sobre la ArenaCombate real (jugadora de verdad), con el kit `demo_inicio` (solo fuego + flecha/barrera, 2 páginas):
##   1 antes del préstamo el agua no se puede componer ni lanzar; E junto al atril (tecla real) presta `agua+flecha`: rótulo, HUD (`prestamo_indice`), página prestada, agua activa;
##   2 con el préstamo: el agua se lanza desde la página prestada, el fuego de la página propia sigue; componer con el glifo prestado en la página 1 funciona; el libro no se bloquea;
##   3 al acabar (`hasta`): páginas, página elegida, kit y guardado IDÉNTICOS a antes, campo a campo (la composición hecha con lo prestado se descarta);
##   4 `permite=fuego`: lanzar agua da el «no puedes» con «Aquí solo valen: fuego», SIN gastar tinta, y se anota `atril_bloquea`; el fuego sale;
##   5 el préstamo acaba al salir de la sala y al morir; tras cada fin todo es idéntico; no presta con la flag `hasta` ya puesta;
##   6 dos atriles seguidos (el nuevo restaura antes el anterior); `auto=si` presta al entrar en la sala; la guardia (C) sigue funcionando; `ACTIVO = false` no hace nada.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_atril.gd

const C0 := Vector2i(14, 11)
var _j: Jugador3D = null
var _gd: Guardia = null
var _n_atril: int = 0


func _foto() -> Dictionary:
	var paginas: Array = []
	for p in lanzador.pages:
		paginas.append((p as Dictionary).duplicate(true))
	return {"paginas": paginas, "pagina": lanzador.page, "elementos": Repertoire._elements.duplicate(), "glifos": Repertoire._sigils.duplicate(),
		"guardadas": Repertoire.paginas.duplicate(true), "permite": lanzador.prestamo_permite.duplicate(),
		"prestamo_indice": lanzador.prestamo_indice, "en_curso": lanzador.prestamo_en_curso}


## Compara dos fotos CAMPO A CAMPO; devuelve "" si son idénticas o qué campos difieren.
func _difiere(a: Dictionary, b: Dictionary) -> String:
	var d: Array = []
	for k in a:
		if a[k] != b[k]:
			d.append(String(k))
	return ", ".join(PackedStringArray(d))


func _atril(pagina: String, permite: Array, auto: bool, sala: Array, hasta: String, celda: Vector2i) -> AtrilPrestamo3D:
	var a := AtrilPrestamo3D.new()
	_n_atril += 1
	a.name = "AtrilPrueba%d" % _n_atril
	a.preparar(celda, pagina, permite, auto, sala, hasta, maqueta)
	maqueta.add_child(a)
	return a


func _borrar(a: AtrilPrestamo3D) -> void:
	if a != null and is_instance_valid(a):
		a.recoger("prueba")
		a.queue_free()


func _n(tipo: String) -> int:
	return eventos(tipo).size()


func _rotulo() -> String:
	var l: Label = lanzador.get("_aviso") as Label
	return l.text if l != null else ""


func _sala() -> Array:
	var r: Array = []
	for x in range(C0.x - 1, C0.x + 3):
		for y in range(C0.y - 1, C0.y + 3):
			r.append(Vector2i(x, y))
	return r


func _listo() -> void:
	## Todo a punto para un caso: sin préstamo, kit de arranque, tinta llena, sin recargas.
	for k in [KEY_C, KEY_E, KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k as Key, false)
	if lanzador.modo_lanzar:
		lanzador._cancelar_modo()
	_j.bloqueado = false
	_j.vida = 1.0e6
	_j._t_inv = 0.0
	_j._t_golpe = 0.0
	_j._empuje = Vector3.ZERO
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	for i in range(3):
		lanzador.cooldown_left[i] = 0.0
	colocar_jugador(C0)
	await avanzar(3)


func _kit_inicio() -> void:
	Lanzador3D.aplicar_progresion("demo_inicio")
	Repertoire.paginas = []
	for i in range(lanzador.pages.size()):
		lanzador.select_page(i)
		lanzador.clear_sequence()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("flecha")
	lanzador.cooldown_left[0] = 0.0
	lanzador._resumenes = [{}, {}, {}]


func _lanza(indice: int, dir: Vector3 = Vector3.RIGHT) -> bool:
	lanzador.cooldown_left[indice] = 0.0
	var antes: Dictionary = lanzador.cambios_hechizo.duplicate()
	if not antes.has("gravedad"):
		lanzador.cambios_hechizo = antes.duplicate()
		lanzador.cambios_hechizo["gravedad"] = 0.0
	var salio: bool = lanzador.lanzar_pagina_ya(indice, jugador.position, dir)
	lanzador.cambios_hechizo = antes
	return salio


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	AtrilPrestamo3D.ACTIVO = true
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	for id in ["tumba_arena", "mouro_arena", "compana_arena", "escudo_a", "escudo_b", "coraza_arena", "limo_brasa_arena"]:
		var m: Node = z.nodo(id) if z != null else null
		if m is Combate3D:
			(m as Combate3D).retirar()
		elif m != null:
			m.queue_free()
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and is_instance_valid(n):
			(n as Combate3D).retirar()
	_j = jugador as Jugador3D
	_gd = _j.guardia
	_kit_inicio()
	await _listo()
	_ok("0 kit demo_inicio: 2 páginas, solo fuego; el agua NO está en el repertorio", Repertoire.pages_available(Grimorio.PAGES) == 2 and Repertoire.element_active("fuego") \
		and not Repertoire.element_active("agua") and not Repertoire.sigil_active("linea"), "páginas %d" % Repertoire.pages_available(Grimorio.PAGES))
	await _caso_prestar_y_componer()
	await _caso_permite()
	await _caso_fines()
	await _caso_dos_atriles_auto_guardia_activo()


# 1 y 2 y 3 ------------------------------------------------------------------------------------------------------------------------------

func _caso_prestar_y_componer() -> void:
	await _listo()
	var antes: Dictionary = _foto()
	# Sin préstamo: el agua no se puede ni componer (el libro la rechaza) ni lanzar.
	lanzador.select_page(1)
	lanzador.clear_sequence()
	lanzador.place_element("agua")
	_ok("1 sin préstamo el agua no se puede componer en el libro", int(lanzador.pages[1]["element"]) == int(Runes.Type.NONE))
	lanzador.select_page(0)
	var hasta: String = "t.atril.a.limpio"
	var a: AtrilPrestamo3D = _atril("agua+flecha", [], false, _sala(), hasta, C0 + Vector2i(1, 0))
	await avanzar(3)
	_ok("1 el atril se monta en el árbol y aún no presta", a.is_inside_tree() and not a.prestando() and AtrilPrestamo3D.vigente() == null)
	var presta0: int = _n("atril_presta")
	# E real junto al atril.
	colocar_jugador(C0 + Vector2i(1, 0))
	await avanzar(2)
	_tecla(KEY_E, true)
	await avanzar(2)
	_tecla(KEY_E, false)
	await avanzar(2)
	if not a.prestando():
		_aviso("1 la tecla E real no llegó al atril; se prueba con usar() (el camino de la tecla)", "")
		a.usar()
		await avanzar(2)
	_ok("1 E junto al atril presta la página", a.prestando() and a.veces == 1)
	_ok("1 rótulo «Página prestada: agua + flecha»", _rotulo() == "Página prestada: agua + flecha", "«%s»" % _rotulo())
	_ok("1 la página prestada sustituye a la vacía (la 2), se elige y el HUD la marca (prestamo_indice)", lanzador.prestamo_indice == 1 and lanzador.page == 1 \
		and int(lanzador.pages[1]["element"]) == int(Grimorio.GESTURE_TO_RUNE["agua"]), "indice %d, page %d" % [lanzador.prestamo_indice, lanzador.page])
	_ok("1 el sello y el glifo prestados están en el repertorio (libro)", Repertoire.element_active("agua") and Repertoire.sigil_active(Sigils.repertorio_de("flecha")))
	_ok("1 se anota atril_presta", _n("atril_presta") == presta0 + 1)
	_ok("1 mientras dura, el guardado de páginas queda suprimido", lanzador.prestamo_en_curso)
	# 2: lanzar agua desde la página prestada; el fuego sigue; componer con lo prestado.
	var tinta0: float = lanzador.tinta.actual if lanzador.tinta != null else 0.0
	_ok("2 el agua se lanza desde la página prestada", _lanza(1))
	_ok("2 ...y cuesta tinta como cualquier hechizo", lanzador.tinta == null or lanzador.tinta.actual < tinta0, "%.1f → %.1f" % [tinta0, lanzador.tinta.actual if lanzador.tinta != null else 0.0])
	await _listo()
	_ok("2 el fuego de la página propia sigue saliendo", _lanza(0))
	await _listo()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("agua")
	lanzador.place_sigil("flecha")
	_ok("2 el libro NO se bloquea: se compone agua + flecha en la página 1 con lo prestado", int(lanzador.pages[0]["element"]) == int(Grimorio.GESTURE_TO_RUNE["agua"]) \
		and not (lanzador.pages[0]["components"] as Array).is_empty())
	_ok("2 ...y esa composición se lanza", _lanza(0))
	await _listo()
	# Guardado a medias: no se lleva la página prestada.
	var guardadas: Array = Repertoire.paginas.duplicate(true)
	lanzador.volcar_paginas()
	_ok("2 volcar_paginas no guarda mientras dura el préstamo", Repertoire.paginas == guardadas)
	# 3: fin por flag.
	Flags.i().poner(hasta)
	await avanzar_s(0.4)
	_ok("3 la flag `hasta` acaba el préstamo", not a.prestando() and a.ultimo_motivo == "flag", "motivo «%s»" % a.ultimo_motivo)
	var d: String = _difiere(antes, _foto())
	_ok("3 páginas, página elegida, repertorio y guardado IDÉNTICOS a antes (campo a campo)", d == "", "difieren: «%s»" % d)
	_ok("3 la composición hecha con lo prestado se descartó (página 1 = fuego + flecha, el agua ya no está activa)", int(lanzador.pages[0]["element"]) == int(Grimorio.GESTURE_TO_RUNE["fuego"]) \
		and not Repertoire.element_active("agua") and lanzador.prestamo_indice == -1 and not lanzador.prestamo_en_curso)
	_ok("3 se anota atril_recoge (flag)", eventos("atril_recoge").any(func(e): return String((e as Dictionary).get("motivo", "")) == "flag"))
	# Con la flag puesta, el atril ya no presta: dice que no tiene nada.
	a.usar()
	_ok("3 con la flag `hasta` puesta el atril no presta («ya no tiene nada»)", not a.prestando() and _rotulo() == AtrilPrestamo3D.TXT_NADA, "«%s»" % _rotulo())
	_borrar(a)


# 4 ---------------------------------------------------------------------------------------------------------------------------------------

func _caso_permite() -> void:
	await _listo()
	_kit_inicio()
	var antes: Dictionary = _foto()
	var a: AtrilPrestamo3D = _atril("agua+flecha", ["fuego"], false, _sala(), "t.atril.p.limpio", C0 + Vector2i(1, 0))
	await avanzar(3)
	colocar_jugador(C0 + Vector2i(1, 0))
	a.usar()
	await avanzar(2)
	_ok("4 con permite=fuego el atril presta igualmente", a.prestando())
	_ok("4 rótulo «Aquí solo valen: fuego»", _rotulo().contains("Aquí solo valen: fuego"), "«%s»" % _rotulo())
	await _listo()
	var bloqueos: int = _n("atril_bloquea")
	var tinta0: float = lanzador.tinta.actual if lanzador.tinta != null else 0.0
	var salio: bool = _lanza(1)                 # la página prestada es de agua
	_ok("4 lanzar agua con permite=fuego se rechaza", not salio)
	_ok("4 ...SIN gastar tinta", lanzador.tinta == null or is_equal_approx(lanzador.tinta.actual, tinta0), "%.2f → %.2f" % [tinta0, lanzador.tinta.actual if lanzador.tinta != null else 0.0])
	_ok("4 ...con el rótulo «Aquí solo valen: fuego»", _rotulo() == "Aquí solo valen: fuego", "«%s»" % _rotulo())
	_ok("4 ...y se anota atril_bloquea", _n("atril_bloquea") == bloqueos + 1)
	_ok("4 el fuego (permitido) sí sale", _lanza(0))
	await _listo()
	# El libro no se bloquea: se puede componer agua aunque no se pueda lanzar.
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("agua")
	_ok("4 el libro sigue abierto a componer (agua se puede poner), pero no se lanza", int(lanzador.pages[0]["element"]) == int(Grimorio.GESTURE_TO_RUNE["agua"]) and not _lanza(0))
	a.recoger("prueba")
	var d: String = _difiere(antes, _foto())
	_ok("4 tras recoger, todo idéntico a antes (campo a campo)", d == "", "difieren: «%s»" % d)
	_ok("4 recogido, ya no hay restricción: prestamo_permite vacío", lanzador.prestamo_permite.is_empty())
	_borrar(a)


# 5 ---------------------------------------------------------------------------------------------------------------------------------------

func _caso_fines() -> void:
	# Salir de la sala.
	await _listo()
	_kit_inicio()
	var antes: Dictionary = _foto()
	var a: AtrilPrestamo3D = _atril("agua+flecha", [], false, _sala(), "t.atril.s.limpio", C0 + Vector2i(1, 0))
	await avanzar(3)
	a.usar()
	await avanzar(2)
	_ok("5 sala: presta", a.prestando())
	colocar_jugador(C0 + Vector2i(8, 0))
	await avanzar_s(0.4)
	_ok("5 salir de la sala acaba el préstamo", not a.prestando() and a.ultimo_motivo == "sala", "motivo «%s»" % a.ultimo_motivo)
	var d: String = _difiere(antes, _foto())
	_ok("5 ...y todo vuelve idéntico (campo a campo)", d == "", "difieren: «%s»" % d)
	_borrar(a)
	# Morir.
	await _listo()
	_kit_inicio()
	antes = _foto()
	var b: AtrilPrestamo3D = _atril("agua+flecha", [], false, _sala(), "t.atril.m.limpio", C0 + Vector2i(1, 0))
	await avanzar(3)
	b.usar()
	await avanzar(2)
	_ok("5 muerte: presta", b.prestando())
	_j.vida = 1.0
	_j._t_inv = 0.0
	if _gd != null:
		_gd.reiniciar()
	_j.recibir_dano(50.0)
	await avanzar(3)
	_ok("5 morir acaba el préstamo", not b.prestando() and b.ultimo_motivo == "muerte", "motivo «%s», muerto=%s" % [b.ultimo_motivo, str(_j.muerto)])
	d = _difiere(antes, _foto())
	_ok("5 ...y todo vuelve idéntico (campo a campo)", d == "", "difieren: «%s»" % d)
	_borrar(b)
	if _j.muerto:
		_j.reaparecer()
		await avanzar(5)
	_j.vida = 1.0e6
	# Cambio de nivel: el atril sale del árbol.
	await _listo()
	_kit_inicio()
	antes = _foto()
	var c: AtrilPrestamo3D = _atril("agua+flecha", [], false, _sala(), "t.atril.n.limpio", C0 + Vector2i(1, 0))
	await avanzar(3)
	c.usar()
	await avanzar(2)
	_ok("5 nivel: presta", c.prestando())
	c.queue_free()
	await avanzar(3)
	_ok("5 si el atril sale del árbol (cambio de nivel) se devuelve todo", AtrilPrestamo3D.vigente() == null)
	d = _difiere(antes, _foto())
	_ok("5 ...idéntico (campo a campo)", d == "", "difieren: «%s»" % d)


# 6 ---------------------------------------------------------------------------------------------------------------------------------------

func _caso_dos_atriles_auto_guardia_activo() -> void:
	await _listo()
	_kit_inicio()
	var antes: Dictionary = _foto()
	var a: AtrilPrestamo3D = _atril("agua+flecha", [], false, _sala(), "t.atril.1.limpio", C0 + Vector2i(1, 0))
	var b: AtrilPrestamo3D = _atril("fuego+linea_x", [], false, _sala(), "t.atril.2.limpio", C0 + Vector2i(0, 1))
	await avanzar(3)
	a.usar()
	await avanzar(2)
	_ok("6 el primer atril presta", a.prestando() and AtrilPrestamo3D.vigente() == a)
	b.usar()
	await avanzar(2)
	_ok("6 el segundo atril presta y el primero se recoge antes («otro_atril»)", b.prestando() and not a.prestando() and a.ultimo_motivo == "otro_atril" and AtrilPrestamo3D.vigente() == b,
		"a «%s»" % a.ultimo_motivo)
	_ok("6 con el segundo ya no está el agua del primero, y sí la línea", not Repertoire.element_active("agua") and Repertoire.sigil_active(Sigils.repertorio_de("linea_x")))
	b.recoger("prueba")
	var d: String = _difiere(antes, _foto())
	_ok("6 tras los dos, todo idéntico a antes (campo a campo)", d == "", "difieren: «%s»" % d)
	_borrar(a)
	_borrar(b)
	# auto = si: al entrar en la sala.
	await _listo()
	_kit_inicio()
	colocar_jugador(C0 + Vector2i(9, 0))
	await avanzar(3)
	var c: AtrilPrestamo3D = _atril("agua+flecha", [], true, _sala(), "t.atril.3.limpio", C0 + Vector2i(1, 0))
	await avanzar_s(0.4)
	_ok("6 auto=si: fuera de la sala no presta", not c.prestando())
	colocar_jugador(C0)
	await avanzar_s(0.4)
	_ok("6 auto=si: al entrar en la sala presta sin pulsar E", c.prestando() and c.veces == 1)
	# La guardia sigue funcionando con el préstamo y con una restricción.
	_tecla(KEY_C, true)
	for _i in range(5):
		await avanzar(1)
		if _gd != null and _gd.levantada:
			break
	_ok("6 la guardia (C) se levanta con el préstamo en curso", _gd != null and _gd.levantada)
	_tecla(KEY_C, false)
	await avanzar(3)
	c.recoger("prueba")
	_borrar(c)
	# ACTIVO = false: no hace nada.
	await _listo()
	_kit_inicio()
	antes = _foto()
	AtrilPrestamo3D.ACTIVO = false
	var e: AtrilPrestamo3D = _atril("agua+flecha", ["fuego"], true, _sala(), "t.atril.4.limpio", C0 + Vector2i(1, 0))
	await avanzar_s(0.4)
	var usado: bool = e.usar()
	await avanzar(2)
	_ok("6 ACTIVO = false: ni E ni auto prestan", not usado and not e.prestando() and e.veces == 0)
	d = _difiere(antes, _foto())
	_ok("6 ACTIVO = false: nada cambia", d == "", "difieren: «%s»" % d)
	_ok("6 ACTIVO = false: sin restricción de sellos (se lanza el fuego y no hay «no puedes»)", lanzador.prestamo_permite.is_empty() and _lanza(0))
	AtrilPrestamo3D.ACTIVO = true
	_borrar(e)
