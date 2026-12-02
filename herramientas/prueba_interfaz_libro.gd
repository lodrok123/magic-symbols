extends SceneTree
## REVISIÓN DE INTERFAZ, TANDA 3 «EL LIBRO VERDE» (2/12/2026; plan en docs/propuesta_interfaz_2026-12-02/). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_interfaz_libro.gd
## 1 la bolsa y las páginas del libro;  2 Q/E pasan de página dentro del libro (y no hacen nada en la bolsa);  3 J, M e I;  4 las cintas;
## 5 nada cruza el lomo (Atuendos, Misiones, Diario);  6 el Bestiario;  7 la tecla M existe.

var _fallos: int = 0


func _initialize() -> void:
	call_deferred("_probar")


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	if not bien:
		_fallos += 1
	print(("OK    " if bien else "FALLO ") + nombre + ("  " + info if info != "" else ""))


func _tecla(m: MenuPestanas, k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = true
	m._input(ev)


func _veda() -> void:
	await create_timer(maxf(0.25, float(Sfx.VEDA_MS + 40) / 1000.0), true, false, true).timeout


## ¿Cruza el rectángulo (px del cuerpo) el lomo del libro?
func _cruza_lomo(x0: float, x1: float) -> bool:
	return x1 > MenuPestanas.LOMO_IZQ + 0.5 and x0 < MenuPestanas.LOMO_DER - 0.5


func _probar() -> void:
	Estado.nuevo()
	Flags.nuevo()
	Sfx.REGISTRAR = true
	var m := MenuPestanas.new()
	root.add_child(m)
	await process_frame

	# 1 · bolsa y libro
	_ok("1 la primera pestaña es la bolsa y las demás son del libro", not m.es_libro(0) and m.es_libro(MenuPestanas.INDICE_MISIONES) and m.es_libro(MenuPestanas.INDICE_ESTADISTICAS))
	_ok("1 los nombres: La bolsa, Misiones, Mapa, Bestiario, Atuendos, Diario", String(MenuPestanas.PESTANAS[0]["nombre"]) == "La bolsa"
		and String(MenuPestanas.PESTANAS[MenuPestanas.INDICE_VESTUARIO]["nombre"]) == "Atuendos" and String(MenuPestanas.PESTANAS[MenuPestanas.INDICE_BESTIARIO]["nombre"]) == "Bestiario")
	m.abrir()
	await process_frame
	_ok("1 en la bolsa no se ven las cintas", not m._barra.visible)

	# 2 · Q/E
	m.siguiente_pestana(1)
	_ok("2 E en la bolsa no hace nada (no hay pestañas)", m.pestana == MenuPestanas.INDICE_INVENTARIO)
	m.cambiar_pestana(MenuPestanas.INDICE_MISIONES)
	_ok("2 en el libro se ven las cintas", m._barra.visible)
	m.siguiente_pestana(-1)
	_ok("2 Q en Misiones da la vuelta hasta el Diario, sin pasar por la bolsa", m.pestana == MenuPestanas.INDICE_ESTADISTICAS, m.pestana_id())
	m.siguiente_pestana(1)
	_ok("2 E en el Diario vuelve a Misiones", m.pestana == MenuPestanas.INDICE_MISIONES, m.pestana_id())
	m.cerrar()
	await _veda()

	# 3 · teclas
	Sfx.vaciar_registro()
	_tecla(m, KEY_J)
	_ok("3 J abre el libro en Misiones, con sonido de libro", m.abierta and m.pestana == MenuPestanas.INDICE_MISIONES and Sfx.veces("libro_abre") == 1, str(Sfx.CONTEO))
	_tecla(m, KEY_M)
	_ok("3 M pasa a la página del Mapa", m.abierta and m.pestana == MenuPestanas.INDICE_MAPA)
	_tecla(m, KEY_M)
	_ok("3 M otra vez cierra", not m.abierta)
	await _veda()
	_tecla(m, KEY_M)
	_ok("3 M con todo cerrado abre en el Mapa", m.abierta and m.pestana == MenuPestanas.INDICE_MAPA)
	await _veda()
	Sfx.vaciar_registro()
	_tecla(m, KEY_I)
	_ok("3 I desde el libro va a la bolsa (suena la bolsa, no una página)", m.pestana == MenuPestanas.INDICE_INVENTARIO and Sfx.veces("bolsa") == 1 and Sfx.veces("pagina") == 0, str(Sfx.CONTEO))
	_tecla(m, KEY_ESCAPE)
	_ok("3 Esc cierra", not m.abierta)
	await _veda()
	_ok("3 T sin libro de hechizos en el árbol no rompe nada", not m.ir_a_glifos())

	# 4 · cintas
	var rs: Array = MenuPestanas.rects_cintas(430.0, 0.0, "misiones")
	_ok("4 seis cintas: Glifos y las cinco páginas", rs.size() == 6 and String(rs[0]["id"]) == "glifos" and String(rs[5]["id"]) == "estadisticas")
	var solapan: bool = false
	for i in range(rs.size() - 1):
		solapan = solapan or (rs[i]["rect"] as Rect2).end.x > (rs[i + 1]["rect"] as Rect2).position.x
	_ok("4 no se solapan", not solapan)
	_ok("4 la elegida asoma más", (rs[1]["rect"] as Rect2).size.y > (rs[2]["rect"] as Rect2).size.y)
	var centro: Vector2 = (rs[3]["rect"] as Rect2).get_center()
	_ok("4 un clic sobre la del Bestiario la encuentra", MenuPestanas.cinta_en(centro, 430.0, 0.0, "misiones") == "bestiario")
	m.elegir_cinta("bestiario")
	_ok("4 elegirla abre esa página", m.abierta and m.pestana == MenuPestanas.INDICE_BESTIARIO and m._pag_best.visible)
	m.elegir_cinta("vestuario")
	_ok("4 y la de Atuendos, la suya", m.pestana == MenuPestanas.INDICE_VESTUARIO and m._pag_vest.visible)

	# 5 · el lomo
	var n: int = Atuendos.ids().size()
	var cruza: bool = false
	for i in range(n):
		var r: Rect2 = m._pag_vest.rect_carta(i, n)
		cruza = cruza or _cruza_lomo(r.position.x, r.end.x) or r.position.x < 0.0 or r.end.x > MenuPestanas.CUERPO_TAM.x
	_ok("5 ninguna carta de Atuendos cruza el lomo ni se sale (%d cartas)" % n, n > 0 and not cruza)
	_ok("5 la ficha de la misión está en la página derecha", m._diario._ficha.position.x >= MenuPestanas.LOMO_DER and m._diario._lista.size.x <= MenuPestanas.LOMO_IZQ)
	_ok("5 las dos columnas del Diario, una a cada lado del lomo", m._col_nivel.position.x >= MenuPestanas.LOMO_DER and m._col_total.position.x + m._col_total.custom_minimum_size.x <= MenuPestanas.LOMO_IZQ)

	# 6 · bestiario
	var antes: Dictionary = (Estadisticas.total["enemigos"] as Dictionary).duplicate()
	Estadisticas.total["enemigos"] = {"Limo": 2, "Goblin guerrero": 5, "Canouro": 2}
	var f: Array = MenuPestanas.PaginaBestiario.filas()
	_ok("6 el bestiario va de más a menos (y por nombre si empatan)", f == [["Goblin guerrero", 5], ["Canouro", 2], ["Limo", 2]], str(f))
	Estadisticas.total["enemigos"] = {}
	_ok("6 sin enemigos vencidos, vacío", MenuPestanas.PaginaBestiario.filas().is_empty())
	Estadisticas.total["enemigos"] = antes

	# 7 · la tecla M
	_ok("7 la acción «mapa» existe y es la M", InputMap.has_action("mapa") and Controles.de_fabrica("mapa") == [KEY_M])

	m.cerrar()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
