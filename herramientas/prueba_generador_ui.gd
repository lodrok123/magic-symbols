extends SceneTree
## PRUEBA de la INTERFAZ del generador de mapas (2/12/2026, fase 0 · higiene). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_generador_ui.gd
## Instancia la herramienta tal como la abre GENERADOR_MAPAS.cmd y la maneja llamando a sus funciones y a sus controles (los mismos que toca una persona).
## NO escribe nada en el proyecto (no exporta). Cada línea es `OK …` o `FALLO …`; al final `FALLOS: N`.
## LO QUE NO SE PUEDE EJERCITAR SIN VENTANA (y no se finge): que el diálogo «Seguir / Cancelar» se vea y se pulse con el ratón (se comprueba su contenido y se
## emiten sus señales a mano), que el menú «Abrir» se despliegue de verdad (se emite su `about_to_popup`), el aspecto de la vista y las teclas reales (se le
## entrega a la herramienta un `InputEventKey` hecho a mano, pero no pasa por el foco de la ventana).

const ESCENA: String = "res://herramientas/generador_mapas/GeneradorMapas.tscn"
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")

var _fallos: int = 0
var _hechas: int = 0
var _ui: Control = null


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	var t0: int = Time.get_ticks_msec()
	_ui = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(_ui)
	await _frames(5)
	_ui.set("_par", _par_con(_ui.get("_par"), {"semilla": 11}))     # una semilla fija: la prueba se repite igual
	_ui.set("_sucio", true)
	await _frames(3)
	await _abrir_mapa_antiguo()
	await _deshacer_y_rehacer()
	await _trazo_un_solo_paso()
	await _teclas()
	await _aviso_antes_de_perder()
	await _avanzado()
	await _menu_abrir()
	await _recargar_catalogo()
	await _colores_y_letras()
	print("%d comprobaciones en %d ms" % [_hechas, Time.get_ticks_msec() - t0])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


# --- ayudas ---

func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _ok(bien: bool, texto: String, info: String = "") -> void:
	_hechas += 1
	if bien:
		print("OK    " + texto)
	else:
		_fallos += 1
		print("FALLO " + texto + ("  " + info if info != "" else ""))


func _par_con(par: Dictionary, cambios: Dictionary) -> Dictionary:
	var r: Dictionary = par.duplicate(true)
	r.merge(cambios, true)
	return r


## Deja que la herramienta regenere (su `_process` lo hace al ver `_sucio`) y devuelve la foto del estado ya asentado.
func _asentar() -> Dictionary:
	await _frames(2)
	return _ui.call("_foto")


func _texto_de(foto: Dictionary) -> String:
	return var_to_str(foto)


func _control(k: String) -> Control:
	return (_ui.get("_controles") as Dictionary).get(k)


## El valor que enseña un control, para compararlo con lo que dice `_par`.
func _valor_de(c: Control) -> Variant:
	if c is OptionButton:
		return String((c as OptionButton).get_item_metadata((c as OptionButton).selected))
	if c is SpinBox:
		return (c as SpinBox).value
	if c is CheckBox:
		return (c as CheckBox).button_pressed
	if c is LineEdit:
		return (c as LineEdit).text
	return null


func _controles_cuadran(cual: String) -> void:
	var mal: PackedStringArray = PackedStringArray()
	for k in (_ui.get("_controles") as Dictionary):
		var esperado: Variant = _ui.call("_valor_par", String(k))
		var c: Control = _control(String(k))
		var visto: Variant = _valor_de(c)
		var igual: bool = false
		if c is SpinBox:
			var sb: SpinBox = c
			igual = is_equal_approx(sb.value, clampf(float(esperado), sb.min_value, sb.max_value))
		elif c is CheckBox:
			igual = bool(visto) == bool(esperado)
		elif c is OptionButton and String(esperado) == "" and not _tiene_opcion(c as OptionButton, ""):
			igual = (c as OptionButton).selected == 0          # (`cabana` vale "" de serie y su lista empieza por «no»: sin coincidencia, un OptionButton enseña la primera)
		else:
			igual = String(visto) == String(esperado)
		if not igual:
			mal.append("%s: control %s, par %s" % [k, str(visto), str(esperado)])
	_ok(mal.is_empty(), "%s: los %d controles del panel enseñan el valor de `_par` (o su valor de serie)" % [cual, (_ui.get("_controles") as Dictionary).size()], "; ".join(mal))


func _tiene_opcion(ob: OptionButton, valor: String) -> bool:
	for i in ob.item_count:
		if String(ob.get_item_metadata(i)) == valor:
			return true
	return false


## Contesta el diálogo «Seguir / Cancelar» como lo haría un clic: emite la señal y lo cierra (un diálogo de verdad se cierra solo).
func _contestar(seguir: bool) -> void:
	var dlg: ConfirmationDialog = _ui.get("_confirmar_perder")
	if seguir:
		dlg.confirmed.emit()
	else:
		dlg.canceled.emit()
	dlg.hide()


## Una casilla de suelo del interior del mapa que no sea sala de inicio ni lleve objeto: sirve para pintar un muro.
func _casilla_libre(salto: int = 0) -> Vector2i:
	var m: Dictionary = _ui.get("_mapa")
	var filas: PackedStringArray = m["filas"]
	var ocupadas: Dictionary = {}
	for o in m["objetos"]:
		ocupadas[o["c"]] = true
	var vistas: int = 0
	for y in range(3, int(m["alto"]) - 3):
		for x in range(3, int(m["ancho"]) - 3):
			if filas[y][x] == "." and not ocupadas.has(Vector2i(x, y)):
				if vistas == salto:
					return Vector2i(x, y)
				vistas += 1
	return Vector2i(-1, -1)


# --- 6 · abrir un mapa antiguo ---

## Un mapa exportado hace tiempo no guarda `ruinas_completas` ni `ruinas_interior` (no están en `parametros_defecto()`): `_al_abrir` leía `_par[k]` de todos los controles.
func _abrir_mapa_antiguo() -> void:
	var nombres: PackedStringArray = _ui.call("_mapas_abribles")
	var elegido: String = ""
	for n in ["MazmorraGen", "Bosque_02", "Bosque01demo"]:
		if nombres.has(n):
			elegido = n
			break
	if elegido == "" and nombres.size() > 0:
		elegido = nombres[0]
	_ok(elegido != "", "hay algún mapa generado que abrir (se usa «%s»)" % elegido)
	if elegido == "":
		return
	var par_guardado: Dictionary = Exportador.parametros_de(FileAccess.get_file_as_string(Exportador.ruta_mapa(elegido)))
	_ok(not par_guardado.has("ruinas_interior") and not par_guardado.has("ruinas_completas"), "«%s» es un mapa antiguo: no guarda ruinas_completas ni ruinas_interior" % elegido)
	var abierto: bool = _ui.call("_abrir_mapa", elegido)
	_ok(abierto, "abrir «%s» no falla" % elegido)
	await _asentar()
	_controles_cuadran("tras abrir «%s»" % elegido)
	var par: Dictionary = _ui.get("_par")
	_ok(int(par["semilla"]) == int(par_guardado["semilla"]) and String(par["algoritmo"]) == String(par_guardado["algoritmo"]) and String(par["nombre"]) == String(par_guardado["nombre"]),
		"abrir «%s» recupera semilla, algoritmo y nombre guardados" % elegido)
	_ok((_control("ruinas_interior") as CheckBox).button_pressed and not (_control("ruinas_completas") as CheckBox).button_pressed,
		"las casillas de ruinas salen con su valor de serie (interior sí, completas no)")
	# Abrir no cambia nada: el texto que da la herramienta es el mismo que regenera el exportador a partir de los parámetros guardados en el archivo.
	# (No se compara con el archivo tal cual: un mapa viejo puede salir distinto si el generador ha cambiado desde que se exportó.)
	var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa(elegido))
	_ok(Exportador._sin_fecha(String(_ui.get("_texto").text)).strip_edges() == Exportador._sin_fecha(Exportador._regenerado(texto)).strip_edges(),
		"el texto que saldría de «%s» abierto es idéntico al que regenera el exportador desde sus parámetros" % elegido)


# --- 2 · deshacer y rehacer ---

func _deshacer_y_rehacer() -> void:
	# Un mapa limpio con semilla fija.
	_ui.set("_par", _par_con(_ui.call("_foto")["par"], {"algoritmo": "salas", "nombre": "PruebaUI", "semilla": 21, "enemigos": 1.0, "ruinas_interior": true}))
	for k in ["_retoques", "_enlaces", "_puzles", "_movidos"]:
		(_ui.get(k) as Dictionary).clear()
	for k in ["_anadidos", "_apariciones"]:
		(_ui.get(k) as Array).clear()
	_ui.call("_poner_controles")
	_ui.set("_sucio", true)
	await _asentar()
	_ui.get("_deshacer").clear()             # (el montaje de arriba cuenta como un cambio: se empieza con las pilas vacías)
	_ui.get("_rehacer").clear()
	var a: Dictionary = await _asentar()
	_ok((_ui.get("_deshacer") as Array).is_empty(), "al empezar no hay nada que deshacer")
	var celda: Vector2i = _casilla_libre()
	_ok(celda.x >= 0, "hay una casilla de suelo donde pintar", str(celda))
	# 1) pintar una casilla de muro
	_ui.get("_vista").pincel = "#"
	_ui.call("_al_pintar", celda)
	var b: Dictionary = await _asentar()
	_ok((_ui.get("_retoques") as Dictionary).has(celda), "pintar una casilla la deja en los retoques")
	_ok((_ui.get("_deshacer") as Array).size() == 1, "pintar una casilla es un paso", str((_ui.get("_deshacer") as Array).size()))
	# 2) cambiar un parámetro con su control (como lo hace una persona)
	(_control("enemigos") as SpinBox).value = 2.5
	var c: Dictionary = await _asentar()
	_ok(is_equal_approx(float((_ui.get("_par") as Dictionary)["enemigos"]), 2.5), "el control «Enemigos» cambia `_par`")
	_ok((_ui.get("_deshacer") as Array).size() == 2, "cambiar un control es un paso", str((_ui.get("_deshacer") as Array).size()))
	# 3) otra semilla (hay un retoque: pide confirmación y se sigue)
	_ui.call("_otra_semilla")
	_ok((_ui.get("_tras_perder") as Callable).is_valid(), "con un retoque, «Otra semilla» pregunta antes")
	_ok(int((_ui.get("_par") as Dictionary)["semilla"]) == 21, "mientras no se contesta, la semilla no cambia")
	_contestar(true)
	var d: Dictionary = await _asentar()
	_ok(int((_ui.get("_par") as Dictionary)["semilla"]) != 21 and (_ui.get("_retoques") as Dictionary).is_empty(), "al seguir, hay otra semilla y se borran los retoques")
	_ok((_ui.get("_deshacer") as Array).size() == 3, "«Otra semilla» es un paso", str((_ui.get("_deshacer") as Array).size()))
	# Deshacer tres veces: d → c → b → a, exactos, y los controles al valor restaurado.
	_ui.call("_deshacer_paso")
	var d1: Dictionary = await _asentar()
	_ok(_texto_de(d1) == _texto_de(c), "deshacer «otra semilla» deja el estado exacto de antes (semilla %d, retoques de nuevo)" % int((c["par"] as Dictionary)["semilla"]))
	_ok(int(_valor_de(_control("semilla"))) == int((c["par"] as Dictionary)["semilla"]), "…y el control «Semilla» vuelve a su valor")
	_ui.call("_deshacer_paso")
	var c1: Dictionary = await _asentar()
	_ok(_texto_de(c1) == _texto_de(b), "deshacer el cambio de parámetro deja el estado exacto de antes")
	_ok(is_equal_approx(float(_valor_de(_control("enemigos"))), 1.0), "…y el control «Enemigos» vuelve a 1", str(_valor_de(_control("enemigos"))))
	_ui.call("_deshacer_paso")
	var b1: Dictionary = await _asentar()
	_ok(_texto_de(b1) == _texto_de(a), "deshacer el trazo deja el estado exacto del principio")
	_ok((_ui.get("_retoques") as Dictionary).is_empty(), "…sin retoques")
	_ok((_ui.get("_deshacer") as Array).is_empty() and (_ui.get("_rehacer") as Array).size() == 3, "la pila: nada que deshacer, 3 para rehacer")
	_ok((_ui.get("_btn_deshacer") as Button).disabled and not (_ui.get("_btn_rehacer") as Button).disabled, "los botones de abajo lo reflejan")
	# Rehacer tres veces: vuelve a b, c, d.
	_ui.call("_rehacer_paso")
	_ok(_texto_de(await _asentar()) == _texto_de(b), "rehacer vuelve al estado con la casilla pintada")
	_ui.call("_rehacer_paso")
	_ok(_texto_de(await _asentar()) == _texto_de(c), "rehacer vuelve al estado con «Enemigos» a 2,5")
	_ok(is_equal_approx(float(_valor_de(_control("enemigos"))), 2.5), "…y el control «Enemigos» a 2,5")
	_ui.call("_rehacer_paso")
	_ok(_texto_de(await _asentar()) == _texto_de(d), "rehacer vuelve al estado de la otra semilla")
	_ok((_ui.get("_rehacer") as Array).is_empty(), "no queda nada que rehacer")
	# Un cambio nuevo tras deshacer borra lo que se podía rehacer.
	_ui.call("_deshacer_paso")
	await _asentar()
	(_control("braseros") as SpinBox).value = 3.0
	await _asentar()
	_ok((_ui.get("_rehacer") as Array).is_empty(), "un cambio nuevo vacía la pila de rehacer")
	# El tope: con la pila llena (100 pasos), un cambio más descarta el más antiguo.
	var antiguo: Dictionary = (_ui.call("_foto") as Dictionary).duplicate(true)
	(antiguo["par"] as Dictionary)["semilla"] = 777
	var pila: Array = _ui.get("_deshacer")
	pila.clear()
	pila.append(antiguo)
	for i in range(99):
		pila.append(_ui.call("_foto"))
	(_control("jarrones") as SpinBox).value = 4.0
	await _asentar()
	_ok(pila.size() == 100, "la pila de deshacer se queda en 100 pasos", str(pila.size()))
	_ok(int((pila[0]["par"] as Dictionary)["semilla"]) != 777, "…y el que sobra es el más antiguo")


# --- 2 · un trazo de pincel = un paso ---

func _trazo_un_solo_paso() -> void:
	_ui.get("_deshacer").clear()
	_ui.get("_rehacer").clear()
	var antes: Dictionary = await _asentar()
	var vista: Control = _ui.get("_vista")
	vista.set("pincel", "#")
	# Un trazo de verdad: botón pulsado, tres movimientos, botón soltado, con la herramienta regenerando entre un evento y otro.
	var e: float = float(vista.get("escala"))
	var o: Vector2 = vista.get("origen")
	var c0: Vector2i = _casilla_libre(5)
	var c1: Vector2i = _casilla_libre(6)
	var c2: Vector2i = _casilla_libre(7)
	var pulsar: InputEventMouseButton = InputEventMouseButton.new()
	pulsar.button_index = MOUSE_BUTTON_LEFT
	pulsar.pressed = true
	pulsar.position = o + (Vector2(c0) + Vector2(0.5, 0.5)) * e
	vista.call("_gui_input", pulsar)
	_ok(bool(vista.get("_pintando")), "el botón izquierdo con un pincel empieza un trazo")
	await _frames(2)
	for c in [c1, c2]:
		var mover: InputEventMouseMotion = InputEventMouseMotion.new()
		mover.position = o + (Vector2(c) + Vector2(0.5, 0.5)) * e
		vista.call("_gui_input", mover)
		await _frames(2)
	var soltar: InputEventMouseButton = InputEventMouseButton.new()
	soltar.button_index = MOUSE_BUTTON_LEFT
	soltar.pressed = false
	soltar.position = pulsar.position
	vista.call("_gui_input", soltar)
	await _frames(2)
	var ret: Dictionary = _ui.get("_retoques")
	_ok(ret.has(c0) and ret.has(c1) and ret.has(c2), "el trazo pinta las tres casillas", str(ret.keys()))
	_ok((_ui.get("_deshacer") as Array).size() == 1, "un trazo de pincel entero es UN paso (no uno por casilla)", str((_ui.get("_deshacer") as Array).size()))
	_ui.call("_deshacer_paso")
	_ok(_texto_de(await _asentar()) == _texto_de(antes), "un solo deshacer quita el trazo entero")
	# Otro trazo después es otro paso.
	vista.call("_gui_input", pulsar)
	await _frames(2)
	vista.call("_gui_input", soltar)
	await _frames(2)
	_ui.get("_vista").set("pincel", "")
	_ok((_ui.get("_deshacer") as Array).size() == 1, "el trazo siguiente es otro paso")


# --- 2 · teclas ---

func _teclas() -> void:
	var antes: Dictionary = await _asentar()
	var pasos: int = (_ui.get("_deshacer") as Array).size()
	_ok(pasos > 0, "hay algo que deshacer para probar las teclas")
	_ui.call("_unhandled_key_input", _tecla(KEY_Z, true, false))
	var tras_z: Dictionary = await _asentar()
	_ok((_ui.get("_deshacer") as Array).size() == pasos - 1 and _texto_de(tras_z) != _texto_de(antes), "Ctrl+Z deshace un paso")
	_ui.call("_unhandled_key_input", _tecla(KEY_Y, true, false))
	_ok(_texto_de(await _asentar()) == _texto_de(antes), "Ctrl+Y rehace")
	_ui.call("_unhandled_key_input", _tecla(KEY_Z, true, false))
	await _asentar()
	_ui.call("_unhandled_key_input", _tecla(KEY_Z, true, true))
	_ok(_texto_de(await _asentar()) == _texto_de(antes), "Ctrl+Mayús+Z rehace")
	# Los botones de la barra de abajo.
	(_ui.get("_btn_deshacer") as Button).pressed.emit()
	_ok((_ui.get("_deshacer") as Array).size() == pasos - 1, "el botón «Deshacer» deshace")
	(_ui.get("_btn_rehacer") as Button).pressed.emit()
	_ok((_ui.get("_deshacer") as Array).size() == pasos, "el botón «Rehacer» rehace")
	await _asentar()


func _tecla(codigo: Key, ctrl: bool, mayus: bool) -> InputEventKey:
	var ev: InputEventKey = InputEventKey.new()
	ev.keycode = codigo
	ev.pressed = true
	ev.ctrl_pressed = ctrl
	ev.shift_pressed = mayus
	return ev


# --- 3 · aviso antes de perder retoques ---

func _aviso_antes_de_perder() -> void:
	# Un estado con retoques de varios tipos.
	_ui.set("_par", _par_con(_ui.call("_foto")["par"], {"algoritmo": "salas", "semilla": 21, "ancho": 40, "alto": 34, "nombre": "PruebaUI"}))
	for k in ["_retoques", "_enlaces", "_puzles", "_movidos"]:
		(_ui.get(k) as Dictionary).clear()
	for k in ["_anadidos", "_apariciones"]:
		(_ui.get(k) as Array).clear()
	_ui.call("_poner_controles")
	_ui.set("_sucio", true)
	await _asentar()
	_ok(String(_ui.call("_texto_recuento")) == "", "sin retoques, el recuento está vacío")
	# Sin nada que perder no pregunta: ni «Otra semilla» ni un cambio de forma.
	(_control("ancho") as SpinBox).value = 44
	await _asentar()
	_ok(not (_ui.get("_tras_perder") as Callable).is_valid() and int((_ui.get("_par") as Dictionary)["ancho"]) == 44, "sin retoques, cambiar el ancho no pregunta")
	_ui.call("_otra_semilla")
	_ok(not (_ui.get("_tras_perder") as Callable).is_valid(), "sin retoques, «Otra semilla» no pregunta")
	await _asentar()
	# Con retoques: tres casillas, un puzle a mano, un enemigo añadido y un movimiento.
	var ids: Array = Catalogo.todos().keys()
	ids.sort()
	_ui.get("_vista").set("pincel", "#")
	for i in range(3):
		_ui.call("_al_pintar", _casilla_libre(10 + i * 4))
	(_ui.get("_puzles") as Dictionary)[1] = String(ids[0])
	(_ui.get("_puzles") as Dictionary)[2] = String(ids[1])
	_ui.get("_anadidos").append({"que": "enemigo", "tipo": "limo", "c": _casilla_libre(40)})
	_ui.set("_sucio", true)
	var  ant: Dictionary = await _asentar()
	var r: Dictionary = _ui.call("_recuento_retoques")
	_ok(int(r["casillas"]) == 3 and int(r["puzles"]) >= 0 and int(r["anadidos"]) == 1, "el recuento cuenta los retoques por tipo", str(r))
	var txt: String = _ui.call("_texto_recuento")
	_ok(txt.contains("3 casillas pintadas") and txt.contains("1 objeto añadido"), "el texto lo dice con palabras: «%s»" % txt)
	# Cambiar el ancho: pregunta, y al cancelar el control vuelve al valor de antes sin tocar nada.
	var ancho_antes: int = int((_ui.get("_par") as Dictionary)["ancho"])
	(_control("ancho") as SpinBox).value = 52
	var dlg: ConfirmationDialog = _ui.get("_confirmar_perder")
	_ok((_ui.get("_tras_perder") as Callable).is_valid() and dlg.dialog_text.contains("3 casillas pintadas") and dlg.dialog_text.contains("Ancho"),
		"cambiar el ancho con retoques pregunta, diciendo cuáles se pierden")
	_ok(int((_ui.get("_par") as Dictionary)["ancho"]) == ancho_antes, "mientras no se contesta, `_par` no cambia")
	_contestar(false)
	await _asentar()
	_ok(int(_valor_de(_control("ancho"))) == ancho_antes and int((_ui.get("_par") as Dictionary)["ancho"]) == ancho_antes, "al cancelar, el control vuelve al valor anterior")
	_ok(_texto_de(_ui.call("_foto")) == _texto_de(ant), "al cancelar no se pierde ningún retoque")
	# «Otra semilla» con retoques y cancelar.
	var semilla_antes: int = int((_ui.get("_par") as Dictionary)["semilla"])
	_ui.call("_otra_semilla")
	_ok((_ui.get("_tras_perder") as Callable).is_valid() and dlg.dialog_text.contains("3 casillas pintadas"), "«Otra semilla» con retoques pregunta")
	_contestar(false)
	await _asentar()
	_ok(int((_ui.get("_par") as Dictionary)["semilla"]) == semilla_antes and _texto_de(_ui.call("_foto")) == _texto_de(ant), "cancelar «Otra semilla» no cambia nada")
	# Cambiar el ancho y seguir: se pierde todo y el ancho cambia.
	(_control("ancho") as SpinBox).value = 52
	_contestar(true)
	await _asentar()
	_ok(int((_ui.get("_par") as Dictionary)["ancho"]) == 52 and (_ui.get("_retoques") as Dictionary).is_empty() and (_ui.get("_anadidos") as Array).is_empty() and (_ui.get("_puzles") as Dictionary).is_empty(),
		"al seguir, el ancho cambia y se pierden los retoques")
	# Y se recupera con deshacer.
	_ui.call("_deshacer_paso")
	var rec: Dictionary = await _asentar()
	_ok(_texto_de(rec) == _texto_de(ant) and int(_valor_de(_control("ancho"))) == ancho_antes, "Ctrl+Z recupera los retoques y el ancho")
	# Un cambio que NO es de forma (enemigos) no pregunta aunque haya retoques.
	(_control("enemigos") as SpinBox).value = 0.5
	_ok(not (_ui.get("_tras_perder") as Callable).is_valid(), "un cambio de contenido (enemigos) no pregunta")
	await _asentar()


# --- 8 · pestaña «Avanzado» ---

func _avanzado() -> void:
	_ui.set("_par", _par_con(_ui.call("_foto")["par"], {"algoritmo": "salas", "semilla": 21, "ancho": 40, "alto": 34, "nombre": "PruebaUI"}))
	for k in ["_retoques", "_enlaces", "_puzles", "_movidos"]:
		(_ui.get(k) as Dictionary).clear()
	for k in ["_anadidos", "_apariciones"]:
		(_ui.get(k) as Array).clear()
	_ui.call("_poner_controles")
	_ui.set("_sucio", true)
	await _asentar()
	var pestanas: TabContainer = _ui.get("_pestanas")
	var hay_tab: bool = false
	for i in pestanas.get_tab_count():
		hay_tab = hay_tab or pestanas.get_tab_title(i) == "Avanzado"
	_ok(hay_tab, "hay una pestaña «Avanzado»")
	var claves: PackedStringArray = PackedStringArray(["salas_grandes", "muros_interiores", "muros_irregulares", "puertas_sin_tiro", "rio_sinuoso", "puzles_combate", "ancho_puzle",
		"recolectables", "jarrones_zona", "fuentes_reactivas", "cofres_variados", "titulo_nivel", "tamano"])
	var faltan: PackedStringArray = PackedStringArray()
	for k in claves:
		if _control(k) == null:
			faltan.append(k)
	_ok(faltan.is_empty(), "los 13 parámetros avanzados tienen su control", ", ".join(faltan))
	var defecto: Dictionary = (load("res://herramientas/generador_mapas/generador_mazmorra.gd")).parametros_defecto()
	var dentro: PackedStringArray = PackedStringArray()
	for k in claves:
		if defecto.has(k) or (_ui.get("_par") as Dictionary).has(k):
			dentro.append(k)
	_ok(dentro.is_empty(), "ninguno está en `_par` de entrada (ni en los parámetros de serie)", ", ".join(dentro))
	var base_texto: String = String(_ui.get("_texto").text)
	_ok(not base_texto.contains("rio_sinuoso") and not base_texto.contains("puertas_sin_tiro"), "el `; generador` de un mapa sin tocar no lleva ningún avanzado")
	# Cada uno: cambiarlo lo mete en `_par` y en el texto; devolverlo a su valor de serie lo saca, y el texto queda idéntico al de antes.
	var pruebas: Array = [
		["rio_sinuoso", 40, 0], ["puzles_combate", 2, 0], ["ancho_puzle", 12, 0], ["recolectables", 1.5, 0.0], ["fuentes_reactivas", 1.0, 0.0], ["muros_irregulares", 50, 100],
		["jarrones_zona", true, false], ["cofres_variados", true, false], ["puertas_sin_tiro", false, true],
		["salas_grandes", "20x16", ""], ["titulo_nivel", "Los arcos", ""], ["muros_interiores", "finos", ""], ["tamano", "auto", ""],
	]
	for p in pruebas:
		var k: String = String(p[0])
		var c: Control = _control(k)
		_poner_en_control(c, p[1])
		await _asentar()
		var par: Dictionary = _ui.get("_par")
		_ok(par.has(k) and str(par[k]) == str(p[1]),"«%s» = %s entra en `_par`" % [k, str(p[1])], str(par.get(k)))
		_ok(String(_ui.get("_texto").text).contains('"%s"' % k), "«%s» sale en la línea `; generador` del texto" % k)
		_poner_en_control(c, p[2])
		await _asentar()
		_ok(not (_ui.get("_par") as Dictionary).has(k), "«%s» devuelto a su valor de serie sale de `_par`" % k, str((_ui.get("_par") as Dictionary).get(k)))
		_ok(String(_ui.get("_texto").text) == base_texto, "«%s» devuelto a su valor de serie: el texto del mapa queda IDÉNTICO al de antes" % k)
	# Un mapa abierto con un avanzado lo enseña en su control (y con su tipo, para que el texto no cambie).
	_ui.set("_par", _par_con(_ui.get("_par"), {"rio_sinuoso": 35.0, "recolectables": 2.0, "salas_grandes": "10x8", "ancho": 80, "alto": 70, "densidad_salas": 0.4}))
	_ui.call("_poner_controles")
	_ui.set("_sucio", true)
	await _asentar()
	_ok((_control("rio_sinuoso") as SpinBox).value == 35.0 and (_control("salas_grandes") as LineEdit).text == "10x8", "un mapa con avanzados los enseña en sus controles")
	# Y se pueden usar de verdad: salas grandes talla una sala «grande», que sale en la leyenda de roles.
	var hay_grande: bool = false
	for s in (_ui.get("_mapa") as Dictionary)["salas"]:
		hay_grande = hay_grande or String(s["rol"]) == "grande"
	_ok(hay_grande, "«Salas grandes» 10x8 talla de verdad una sala con papel «grande»", "avisos: " + " | ".join(PackedStringArray((_ui.get("_mapa") as Dictionary)["avisos"])))


func _poner_en_control(c: Control, v: Variant) -> void:
	if c is SpinBox:
		(c as SpinBox).value = float(v)
	elif c is CheckBox:
		(c as CheckBox).button_pressed = bool(v)
		(c as CheckBox).toggled.emit(bool(v))
	elif c is LineEdit:
		(c as LineEdit).text = String(v)
		(c as LineEdit).text_changed.emit(String(v))
	elif c is OptionButton:
		var ob: OptionButton = c
		for i in ob.item_count:
			if String(ob.get_item_metadata(i)) == String(v):
				ob.select(i)
				ob.item_selected.emit(i)


# --- 5 · menú «Abrir mapa generado» ---

func _menu_abrir() -> void:
	var nombres: PackedStringArray = _ui.call("_mapas_abribles")
	_ok(nombres.size() > 0, "el menú «Abrir» tiene mapas (%d)" % nombres.size())
	var copias: PackedStringArray = PackedStringArray()
	var temporales: PackedStringArray = PackedStringArray()
	for n in nombres:
		if n.contains("_copia_"):
			copias.append(n)
		if n.begins_with("CatComp") or n.begins_with("CatDemo"):
			temporales.append(n)
	_ok(copias.is_empty() and temporales.is_empty(), "el menú no lista copias ni temporales", ", ".join(copias + temporales))
	# Hay copias de verdad en la carpeta (si no, la comprobación anterior no demostraría nada).
	var en_disco: int = 0
	var d: DirAccess = DirAccess.open(Exportador.DIR_MAPAS)
	for f in d.get_files():
		if f.contains("_copia_") and f.ends_with(".txt"):
			en_disco += 1
	_ok(en_disco > 0, "en la carpeta hay %d copias `_copia_` que el menú ha ignorado" % en_disco)
	_ok(bool(_ui.call("_es_temporal_o_copia", "CatComp75868_P3")) and bool(_ui.call("_es_temporal_o_copia", "Bosque_01_copia_20261016_191143")) and not bool(_ui.call("_es_temporal_o_copia", "Bosque_02")),
		"el filtro reconoce `CatComp…_P…` y `…_copia_…`, y deja pasar un nivel de verdad")
	# Ordenados por fecha de modificación, el más reciente arriba.
	var orden_ok: bool = true
	for i in range(nombres.size() - 1):
		orden_ok = orden_ok and FileAccess.get_modified_time(Exportador.ruta_mapa(nombres[i])) >= FileAccess.get_modified_time(Exportador.ruta_mapa(nombres[i + 1]))
	_ok(orden_ok, "el menú está ordenado por fecha de modificación, el más reciente primero")
	# Se llena al desplegarlo (about_to_popup) con lo mismo.
	var menu: PopupMenu = (_ui.get("_abrir") as MenuButton).get_popup()
	menu.clear()
	(_ui.get("_abrir") as MenuButton).about_to_popup.emit()
	var textos: PackedStringArray = PackedStringArray()
	for i in menu.item_count:
		textos.append(menu.get_item_text(i))
	_ok(textos == nombres, "al desplegar el menú se vuelve a llenar con los mapas del disco", "%d en el menú, %d en el disco" % [textos.size(), nombres.size()])
	# Elegir una entrada del menú abre ese mapa.
	menu.id_pressed.emit(menu.get_item_id(0))
	await _asentar()
	_ok(String((_ui.get("_par") as Dictionary)["nombre"]) == nombres[0], "elegir la primera entrada abre «%s»" % nombres[0])


# --- 4 · recargar el catálogo ---

func _recargar_catalogo() -> void:
	var antes: int = Catalogo.todos().size()
	var pincel: OptionButton = _ui.get("_pincel")
	var items_antes: int = pincel.item_count
	pincel.select(2)
	_ui.get("_vista").set("pincel", ".")
	_ui.call("_recargar_catalogo")
	await _asentar()
	await _asentar()
	_ok(Catalogo.todos().size() == antes and antes > 0, "recargar el catálogo vuelve a leer las %d plantillas" % antes, str(Catalogo.todos().size()))
	_ok(pincel.item_count == items_antes, "…y los pinceles de puzle siguen siendo los mismos (%d)" % items_antes)
	_ok(pincel.selected == 2 and String(_ui.get("_vista").get("pincel")) == ".", "…y el pincel elegido se conserva")
	var hay_boton: bool = false
	for h in (_ui.get("_lista_puzles") as VBoxContainer).get_children():
		hay_boton = hay_boton or (h is Button and (h as Button).text == "Recargar catálogo")
	_ok(hay_boton, "la pestaña «Puzles» tiene el botón «Recargar catálogo» (tras regenerar)")
	_ok(not (_ui.get("_mapa") as Dictionary).is_empty() and (_ui.get("_mapa") as Dictionary).has("errores"), "el mapa se regenera tras recargar")


# --- 7 y 9 · letras y colores ---

func _colores_y_letras() -> void:
	var ui_script: Script = _ui.get_script()
	var iconos: Dictionary = ui_script.get_script_constant_map()["ICONOS"]
	var roles: Dictionary = ui_script.get_script_constant_map()["ROLES"]
	var letra_chaman: String = String(iconos["chaman"][0])
	var chocan: PackedStringArray = PackedStringArray()
	for t in iconos:
		if t != "chaman" and String(iconos[t][0]) == letra_chaman:
			chocan.append(String(t))
	_ok(chocan.is_empty(), "la letra del chamán («%s») no la usa ningún otro icono" % letra_chaman, ", ".join(chocan))
	_ok(not "#.~SWATgRcvGxm,".contains(letra_chaman), "…ni es una letra del plano")
	for rol in ["campamento", "jefe", "grande", "cabana"]:
		_ok(roles.has(rol), "ROLES tiene «%s» (color propio y entrada en la leyenda)" % rol)
	var colores: Dictionary = {}
	var repetidos: PackedStringArray = PackedStringArray()
	for rol in roles:
		var col: String = (roles[rol][1] as Color).to_html(false)
		if colores.has(col):
			repetidos.append("%s = %s" % [rol, colores[col]])
		colores[col] = rol
	_ok(repetidos.is_empty(), "ningún papel de sala repite color", ", ".join(repetidos))
