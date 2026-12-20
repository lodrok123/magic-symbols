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
	# 20/12 (Pablo): el libro es solo lo que es anotación; la Bolsa y el Equipo van en su propia pantalla (antes, 2/12, la bolsa era una sección del libro).
	_ok("1 el libro son las anotaciones; la Bolsa y el Equipo no", not m.es_libro(MenuPestanas.INDICE_INVENTARIO) and not m.es_libro(MenuPestanas.INDICE_VESTUARIO)
		and m.es_libro(MenuPestanas.INDICE_MISIONES) and m.es_libro(MenuPestanas.INDICE_MAPA) and m.es_libro(MenuPestanas.INDICE_BESTIARIO) and m.es_libro(MenuPestanas.INDICE_ESTADISTICAS))
	# 19-20/12: la página de atuendos se llama «Equipo» desde que lleva también el brazal.
	_ok("1 los nombres: La bolsa, Misiones, Mapa, Bestiario, Equipo, Diario", String(MenuPestanas.PESTANAS[0]["nombre"]) == "La bolsa"
		and String(MenuPestanas.PESTANAS[MenuPestanas.INDICE_VESTUARIO]["nombre"]) == "Equipo" and String(MenuPestanas.PESTANAS[MenuPestanas.INDICE_BESTIARIO]["nombre"]) == "Bestiario")
	m.abrir()
	await process_frame
	_ok("1 en la bolsa no hay cintas del libro: está el marco oscuro con Bolsa | Equipo", not m._barra.visible and m._marco_mochila.visible)
	_ok("1 la bolsa no cruza el lomo: el zurrón en la página izquierda y el detalle en la derecha",
		m._rejilla.position.x + m._rejilla.size.x <= MenuPestanas.LOMO_IZQ and m._detalle.position.x >= MenuPestanas.LOMO_DER and m._cordel.position.x + m._cordel.size.x <= MenuPestanas.LOMO_IZQ + 0.5,
		"zurrón hasta %.0f · detalle desde %.0f" % [m._rejilla.position.x + m._rejilla.size.x, m._detalle.position.x])

	# 2 · Q/E
	# 20/12: Q/E no salen de la pantalla: en la bolsa van y vienen al Equipo; en el libro recorren sus páginas.
	m.siguiente_pestana(1)
	_ok("2 E en la bolsa pasa al Equipo (misma pantalla)", m.pestana == MenuPestanas.INDICE_VESTUARIO and not m._marco_mochila.visible and m._pag_vest.visible, m.pestana_id())
	m.siguiente_pestana(1)
	_ok("2 E en el Equipo vuelve a la bolsa (no entra en el libro)", m.pestana == MenuPestanas.INDICE_INVENTARIO, m.pestana_id())
	m.cambiar_pestana(MenuPestanas.INDICE_MISIONES)
	m.siguiente_pestana(-1)
	_ok("2 Q en Misiones da la vuelta al Diario, sin pasar por la bolsa", m.pestana == MenuPestanas.INDICE_ESTADISTICAS and m._barra.visible and not m._marco_mochila.visible, m.pestana_id())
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
	_ok("3 I desde el Mapa pasa a la bolsa (cambia de pantalla: suena a bolsa)", m.pestana == MenuPestanas.INDICE_INVENTARIO and Sfx.veces("bolsa") == 1, str(Sfx.CONTEO))
	_tecla(m, KEY_ESCAPE)
	_ok("3 Esc cierra", not m.abierta)
	await _veda()
	Sfx.vaciar_registro()
	_tecla(m, KEY_I)
	_ok("3 I con todo cerrado abre el libro por la bolsa, y suena a bolsa", m.abierta and m.pestana == MenuPestanas.INDICE_INVENTARIO and Sfx.veces("bolsa") == 1, str(Sfx.CONTEO))
	_tecla(m, KEY_I)
	await _veda()
	_ok("3 T sin libro de hechizos en el árbol no rompe nada", not m.ir_a_glifos())

	# 4 · cintas
	var rs: Array = MenuPestanas.rects_cintas(430.0, 0.0, "misiones")
	_ok("4 cinco cintas: Glifos, Misiones, Mapa, Bestiario y Diario (sin Bolsa ni Equipo, 20/12)", rs.size() == 5 and String(rs[0]["id"]) == "glifos" and String(rs[4]["id"]) == "estadisticas"
		and not str(rs).contains("inventario") and not str(rs).contains("vestuario"))
	var solapan: bool = false
	for i in range(rs.size() - 1):
		solapan = solapan or (rs[i]["rect"] as Rect2).end.x > (rs[i + 1]["rect"] as Rect2).position.x
	_ok("4 no se solapan y caben sobre el libro", not solapan and (rs[0]["rect"] as Rect2).position.x >= 430.0 - MenuPestanas.LIBRO_LAMINA.size.x * 0.5)
	_ok("4 la elegida asoma más", (rs[1]["rect"] as Rect2).size.y > (rs[2]["rect"] as Rect2).size.y)
	var centro: Vector2 = (rs[3]["rect"] as Rect2).get_center()
	_ok("4 un clic sobre la del Bestiario la encuentra", MenuPestanas.cinta_en(centro, 430.0, 0.0, "misiones") == "bestiario")
	m.elegir_cinta("bestiario")
	_ok("4 elegirla abre esa página", m.abierta and m.pestana == MenuPestanas.INDICE_BESTIARIO and m._pag_best.visible)
	m.cambiar_pestana(MenuPestanas.INDICE_VESTUARIO)
	_ok("4 el Equipo se ve a pantalla completa, sin cintas", m.pestana == MenuPestanas.INDICE_VESTUARIO and m._pag_vest.visible and not m._barra.visible)
	m.cambiar_pestana(MenuPestanas.INDICE_INVENTARIO)
	_ok("4 y la bolsa, con su marco oscuro", m.pestana == MenuPestanas.INDICE_INVENTARIO and m._pag_inv.visible and m._marco_mochila.visible and not m._pag_vest.visible)

	# 5 · el lomo
	# 20/12 (Pablo): Equipo no es una página del libro sino una pantalla propia, a pantalla completa (atuendos y brazal), así que
	# las cartas de atuendos ya no se miden contra el lomo (la prueba vieja llamaba a `rect_carta`, que ya no existe).
	_ok("5 la ficha de la misión está en la página derecha", m._diario._ficha.position.x >= MenuPestanas.LOMO_DER and m._diario._lista.size.x <= MenuPestanas.LOMO_IZQ)
	_ok("5 las dos columnas del Diario, una a cada lado del lomo", m._col_nivel.position.x >= MenuPestanas.LOMO_DER and m._col_total.position.x + m._col_total.custom_minimum_size.x <= MenuPestanas.LOMO_IZQ)

	# 6 · bestiario
	var antes: Dictionary = (Estadisticas.total["enemigos"] as Dictionary).duplicate()
	Estadisticas.total["enemigos"] = {"Limo": 1, "Lesma": 1, "Goblin guerrero": 5, "Canouro": 2}
	var f: Array = MenuPestanas.PaginaBestiario.filas()
	_ok("6 el bestiario va de más a menos (y por nombre si empatan)", f == [["Goblin guerrero", 5], ["Canouro", 2], ["Lesma", 2]], str(f))
	Estadisticas.total["enemigos"] = {}
	_ok("6 sin enemigos vencidos, vacío", MenuPestanas.PaginaBestiario.filas().is_empty())
	Estadisticas.total["enemigos"] = antes

	# 7 · la tecla M
	_ok("7 la acción «mapa» existe y es la M", InputMap.has_action("mapa") and Controles.de_fabrica("mapa") == [KEY_M])

	m.cerrar()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
