extends SceneTree
## PRUEBA de la INTERFAZ del generador de mapas (2/12/2026, fase 0 · higiene; 3/12, fase 1 · que retocar sea barato: candado del plano, dados por etapa,
## acciones de sala, retoques sin sitio, abrir/exportar y «Jugar desde aquí»). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_generador_ui.gd
## Instancia la herramienta tal como la abre GENERADOR_MAPAS.cmd y la maneja llamando a sus funciones y a sus controles (los mismos que toca una persona).
## NO escribe nada en el proyecto (no exporta; «Jugar desde aquí» escribe su copia temporal TmpJugar_* y la prueba la borra). Cada línea es `OK …` o `FALLO …`; al final `FALLOS: N`.
## Tampoco se ve sin ventana (3/12): el aspecto del candado, del rayado y del punto de cada sala, ni que el menú de clic derecho se dibuje junto al ratón.
## 3/12 (FASE 2, «el recorrido lo dibuja Pablo»): `_fase2` maneja el algoritmo «Recorrido», el editor del recorrido (añadir, unir, cierre, borrar, deshacer,
## validación en vivo), guardar y abrir recetas y mapas, el plano fijado, «Ver recorrido» y los lugares únicos. Escribe UNA receta temporal
## (recetas/PruebaUITmp.json) y la borra. Sin ventana no se ve el lienzo (cajas, líneas, iconos) ni se arrastra con el ratón: se llama a sus funciones.
## 3/12 (FASE 3, «plantillas que rinden más»): `_fase3` maneja las tres alternativas del panel de sala, «Reflejar» por sala, la dificultad del reparto, el editor de
## plantillas (texto, hallazgos en vivo, pinceles sobre la vista previa normal y reflejada, guardar, guardar como, nueva, probar, volver) y «Comprobar plantillas»
## (comparado con el script de consola, que se lanza como otro proceso). Crea plantillas TEMPORALES `zz_prueba_ui_<pid>*` en el catálogo y las borra al acabar,
## con sus copias de output/copias_plantillas/ y el nivel TmpPlantilla_*. Sin ventana no se ve la vista previa ni las miniaturas (ver captura_generador_fase3.gd).
## 3/12 (PASO 2, «una sola biblioteca con filtros»): `_paso2` maneja la BIBLIOTECA (biblioteca.gd): que lo lista todo, que cada faceta filtra y cuenta lo mismo que
## `Catalogo.valores_de_faceta`, que «sin indicar» no esconde nada, la búsqueda, el orden con sala (= `alternativas_detalle`, y las tres alternativas son sus tres
## primeros), que poner un puzle, un lugar, un enemigo y un cofre desde ella da lo mismo que el camino de antes (con sala, en la mano y arrastrando), que el pincel solo
## lleva herramientas, que el editor del recorrido elige la plantilla de una caja con ella y su RENDIMIENTO con 500 plantillas falsas en memoria (copias de las de
## verdad con otro id; no se escribe nada en catalogo/). UMBRAL de rendimiento: filtrar + preparar las filas que se ven, de media MENOS DE 40 ms por cambio de filtro
## y ninguno de más de 150 ms (medido el 3/12 en la máquina «pablo»: ver la línea de la prueba). Sin ventana no se ve la lista dibujada (captura_generador_biblioteca.gd).
## 3/12 (PASOS 3 y 4, «seleccionar y luego actuar» y retoques menores): `_paso3` elige nada, una sala, un objeto, una pieza y una puerta y mira que el inspector
## enseñe lo suyo con su origen y que el menú de clic derecho ofrezca EXACTAMENTE las mismas acciones; quita un enemigo del generador, cambia el premio del
## tesoro, nombra una sala, mueve una pieza y cambia una clave por el formulario (y una clave inválida se rechaza con su motivo a la vista); todo eso sobrevive a
## «Todo el contenido» con la forma bloqueada y a exportar → abrir; «Volver a automático» deshace cada retoque; deshacer y rehacer de cada acción; los pinceles
## de terreno; «Borrar retoques» con confirmación; los huérfanos nuevos en «Retoques sin sitio»; y que ya no existen las pestañas y controles que sustituye.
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
	if OS.get_environment("SOLO_PASO3") != "":
		# 3/12: con SOLO_PASO3=1 en el entorno, solo los pasos 3 y 4 (para ir rápido mientras se trabaja en ellos; la red completa es sin la variable).
		await _frames(3)
		await _paso3()
		print("%d comprobaciones en %d ms (SOLO_PASO3)" % [_hechas, Time.get_ticks_msec() - t0])
		print("FALLOS: %d" % _fallos)
		quit(1 if _fallos > 0 else 0)
		return
	await _frames(3)
	_ok(int((_ui.get("_par") as Dictionary).get("v", 1)) == 2, "fase 1: un mapa nuevo de la herramienta lleva `v: 2` (un dado por etapa)")
	await _abrir_mapa_antiguo()
	await _deshacer_y_rehacer()
	await _trazo_un_solo_paso()
	await _teclas()
	await _nada_se_pierde()
	await _avanzado()
	await _fase1()
	await _menu_abrir()
	await _recargar_catalogo()
	await _colores_y_letras()
	await _fase2()
	await _fase3()
	await _paso1()
	await _paso1b()
	await _paso2()
	await _paso3()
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


## 3/12: deja la herramienta en un mapa limpio: esos parámetros (sobre los de ahora), sin retoques, con el plano LIBRE y sin nada de la fase 1.
func _limpiar(cambios: Dictionary) -> void:
	var par: Dictionary = _par_con(_ui.call("_foto")["par"], cambios)
	for k in ["semillas", "tiradas", "salas_fijas", "salas_vacias", "retoques_sin_sitio", "piezas_mano", "quitados", "premios", "nombres_salas", "espejos"]:      # 3/12 (paso 4): y los retoques finos
		par.erase(k)
	for k in (_ui.get("_avanzados") as Dictionary):          # (y los avanzados a su valor de serie: los recolectables, por ejemplo, no se fijan con la sala)
		if not cambios.has(k):
			par.erase(k)
	_ui.set("_par", par)
	for k in ["_retoques", "_enlaces", "_puzles", "_movidos"]:
		(_ui.get(k) as Dictionary).clear()
	for k in ["_anadidos", "_apariciones"]:
		(_ui.get(k) as Array).clear()
	_ui.set("_plano", {})
	_ui.set("_sala_sel", -1)
	_ui.call("_poner_controles")
	_ui.call("_actualizar_candado")
	_ui.set("_sucio", true)
	await _asentar()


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
	for n in ["CuevaPrueba", "PtCombate1", "BosqueGen01"]:     # 3/12: antes MazmorraGen y Bosque01demo (borrados); CuevaPrueba es también «salas», cueva y sin `v`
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
	# 3/12: el valor de serie lo dice SERIE_RUINAS de la herramienta (otra sesión de hoy encendió `ruinas_completas` de serie, a petición de Pablo; antes era «no»).
	var serie_r: Dictionary = _ui.get_script().get_script_constant_map()["SERIE_RUINAS"]
	_ok((_control("ruinas_interior") as CheckBox).button_pressed == bool(serie_r["ruinas_interior"]) and (_control("ruinas_completas") as CheckBox).button_pressed == bool(serie_r["ruinas_completas"]),
		"las casillas de ruinas salen con su valor de serie (interior %s, completas %s)" % ["sí" if bool(serie_r["ruinas_interior"]) else "no", "sí" if bool(serie_r["ruinas_completas"]) else "no"])
	# Abrir no cambia nada: el texto que da la herramienta es el mismo que regenera el exportador a partir de los parámetros guardados en el archivo.
	# (No se compara con el archivo tal cual: un mapa viejo puede salir distinto si el generador ha cambiado desde que se exportó.)
	var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa(elegido))
	_ok(Exportador._sin_fecha(String(_ui.get("_texto").text)).strip_edges() == Exportador._sin_fecha(Exportador._regenerado(texto)).strip_edges(),
		"el texto que saldría de «%s» abierto es idéntico al que regenera el exportador desde sus parámetros" % elegido)


# --- 2 · deshacer y rehacer ---

func _deshacer_y_rehacer() -> void:
	# Un mapa limpio con semilla fija (3/12: y con un dado por etapa, como los mapas nuevos).
	await _limpiar({"algoritmo": "salas", "nombre": "PruebaUI", "semilla": 21, "enemigos": 1.0, "ruinas_interior": true, "v": 2})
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
	# 3) F5 (3/12, fase 1: el trazo de 1) fijó el plano, así que F5 es «Otra tirada de contenido»: no pregunta y no se pierde nada)
	_ok(not (_ui.get("_plano") as Dictionary).is_empty(), "el primer retoque a mano (pintar) fijó el plano solo")
	_ui.call("_otra_semilla")
	_ok(not (_ui.get("_tras_perder") as Callable).is_valid(), "con el plano fijado, F5 no pregunta")
	var d: Dictionary = await _asentar()
	_ok(int((_ui.get("_par") as Dictionary)["semilla"]) == 21 and (_ui.get("_retoques") as Dictionary).has(celda) and int(((_ui.get("_par") as Dictionary).get("semillas", {}) as Dictionary).get("enemigos", 0)) == 1,
		"F5 con el plano fijado: misma semilla, el retoque sigue y cada dado de etapa sube a 1")
	_ok((_ui.get("_deshacer") as Array).size() == 3, "«Otra tirada de contenido» es un paso", str((_ui.get("_deshacer") as Array).size()))
	# Deshacer tres veces: d → c → b → a, exactos, y los controles al valor restaurado.
	_ui.call("_deshacer_paso")
	var d1: Dictionary = await _asentar()
	_ok(_texto_de(d1) == _texto_de(c), "deshacer «otra tirada» deja el estado exacto de antes (semilla %d, sin tiradas)" % int((c["par"] as Dictionary)["semilla"]))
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


# --- 3 · nada se pierde (3/12, fase 1: sustituye al aviso «se perderían retoques» de la fase 0) ---

## Con el plano LIBRE y retoques (solo pasa tras soltar el candado), cambiar la forma o la semilla ya no pregunta ni borra: lo de cada sala se lleva a la sala del
## mismo sitio y lo demás espera en «Retoques sin sitio». Todo se cuenta: cada retoque está en el estado nuevo o en la lista.
func _nada_se_pierde() -> void:
	await _limpiar({"algoritmo": "salas", "semilla": 21, "ancho": 52, "alto": 52, "nombre": "PruebaUI", "v": 2})
	_ok(String(_ui.call("_texto_recuento")) == "", "sin retoques, el recuento está vacío")
	(_control("ancho") as SpinBox).value = 56
	await _asentar()
	_ok(not (_ui.get("_tras_perder") as Callable).is_valid() and int((_ui.get("_par") as Dictionary)["ancho"]) == 56, "sin retoques, cambiar el ancho no pregunta")
	# Retoques puestos por código (como si se hubiera soltado el candado): tres casillas, dos puzles a mano, una tirada, una sala vacía y un enemigo añadido.
	var ids: Array = Catalogo.todos().keys()
	ids.sort()
	var ret: Dictionary = _ui.get("_retoques")
	for i in range(3):
		ret[_casilla_libre(10 + i * 4)] = "#"
	var salas: Array = (_ui.get("_mapa") as Dictionary)["salas"]
	var libres: Array = salas.filter(func(s: Dictionary) -> bool: return String(s["rol"]) == "")
	_ok(libres.size() >= 4, "hay 4 salas libres para los retoques de sala (%d)" % libres.size())
	if libres.size() < 4:
		return
	(_ui.get("_puzles") as Dictionary)[int(libres[0]["id"])] = String(ids[0])
	(_ui.get("_puzles") as Dictionary)[int(libres[1]["id"])] = String(ids[1])
	var par: Dictionary = _ui.get("_par")
	par["tiradas"] = {str(int(libres[2]["id"])): 2}
	par["salas_vacias"] = [int(libres[3]["id"])]
	_ui.get("_anadidos").append({"que": "enemigo", "tipo": "limo", "c": _casilla_libre(40)})
	_ui.set("_sucio", true)
	var ant: Dictionary = await _asentar()
	var r: Dictionary = _ui.call("_recuento_retoques")
	_ok(int(r["casillas"]) == 3 and int(r["anadidos"]) == 1 and int(r["salas"]) == 2, "el recuento cuenta los retoques por tipo (también las salas con tirada o vacías)", str(r))
	var txt: String = _ui.call("_texto_recuento")
	_ok(txt.contains("3 casillas pintadas") and txt.contains("1 objeto añadido"), "el texto lo dice con palabras: «%s»" % txt)
	# Cambiar el ancho: NO pregunta y no se pierde nada.
	(_control("ancho") as SpinBox).value = 64
	_ok(not (_ui.get("_tras_perder") as Callable).is_valid(), "cambiar el ancho con retoques ya no pregunta (no se pierde nada)")
	await _asentar()
	par = _ui.get("_par")
	_ok(int(par["ancho"]) == 64, "el ancho cambia")
	var sin: Array = par.get("retoques_sin_sitio", [])
	var por_tipo: Dictionary = {}
	for h in sin:
		por_tipo[String(h["tipo"])] = int(por_tipo.get(String(h["tipo"]), 0)) + 1
	var casillas_ok: bool = false
	for h in sin:
		casillas_ok = casillas_ok or (String(h["tipo"]) == "casillas" and (h["valor"] as Dictionary).size() == 3)
	_ok(casillas_ok and (_ui.get("_retoques") as Dictionary).is_empty(), "las 3 casillas pintadas esperan en «Retoques sin sitio» (no se aplican al plano nuevo)", str(por_tipo))
	var n_pz: int = (_ui.get("_puzles") as Dictionary).size() + int(por_tipo.get("puzle", 0))
	var n_tir: int = (par.get("tiradas", {}) as Dictionary).size() + int(por_tipo.get("tirada", 0))
	var n_vac: int = (par.get("salas_vacias", []) as Array).size() + int(por_tipo.get("vacia", 0))
	_ok(n_pz == 2 and n_tir == 1 and n_vac == 1, "los 2 puzles a mano, la tirada y la sala vacía siguen: en su sala nueva o en «sin sitio» (puzles %d, tiradas %d, vacías %d)" % [n_pz, n_tir, n_vac])
	var n_an: int = (_ui.get("_anadidos") as Array).size() + int(por_tipo.get("anadido", 0))
	_ok(n_an == 1, "el enemigo añadido sigue (en el mapa o en «sin sitio»)")
	var panel: VBoxContainer = _ui.get("_panel_sin_sitio")
	_ok(panel.visible and _textos_de(panel).contains("RETOQUES SIN SITIO (%d)" % (sin.size() + (_ui.call("_puzles_sin_sitio") as Array).size())), "el panel derecho enseña «Retoques sin sitio (N)»")
	# «Volver a aplicar» las casillas: vuelven a los retoques y salen de la lista.
	var i_cas: int = -1
	for i in range(sin.size()):
		if String(sin[i]["tipo"]) == "casillas":
			i_cas = i
	_ui.call("_recolocar_sin_sitio", i_cas)
	await _asentar()
	_ok((_ui.get("_retoques") as Dictionary).size() == 3 and not (_ui.get("_plano") as Dictionary).is_empty(), "«Volver a aplicar» devuelve las 3 casillas (y, como es un retoque, fija el plano)")
	# «Quitar» uno: sale de la lista.
	var antes_n: int = (_ui.call("_sin_sitio") as Array).size()
	if antes_n > 0:
		_ui.call("_quitar_sin_sitio", 0)
		await _asentar()
	_ok(antes_n == 0 or (_ui.call("_sin_sitio") as Array).size() == antes_n - 1, "«Quitar» saca un retoque de la lista")
	# Y todo se recupera con deshacer.
	for i in range(3 if antes_n > 0 else 2):
		_ui.call("_deshacer_paso")
		await _asentar()
	_ok(_texto_de(_ui.call("_foto")) == _texto_de(ant), "Ctrl+Z (tres veces) vuelve al estado exacto de antes de cambiar el ancho")
	_ok(int(_valor_de(_control("ancho"))) == 56, "…y el control «Ancho» a 56")
	# Un cambio que NO es de forma (enemigos) no pregunta.
	(_control("enemigos") as SpinBox).value = 0.5
	_ok(not (_ui.get("_tras_perder") as Callable).is_valid(), "un cambio de contenido (enemigos) no pregunta")
	await _asentar()


## Todo el texto de las etiquetas de un panel (para buscar en él).
func _textos_de(n: Node) -> String:
	var t: String = ""
	if n is Label:
		t += (n as Label).text + "\n"
	elif n is Button:
		t += (n as Button).text + "\n"
	for h in n.get_children():
		t += _textos_de(h)
	return t


# --- 8 · pestaña «Avanzado» ---

func _avanzado() -> void:
	await _limpiar({"algoritmo": "salas", "semilla": 21, "ancho": 40, "alto": 34, "nombre": "PruebaUI"})       # (3/12: con el plano libre)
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
	var menu: PopupMenu = _ui.get("_abrir")            # 11/12: submenú «Abrir mapa generado» de «Archivo ▾»
	menu.clear()
	menu.about_to_popup.emit()
	var textos: PackedStringArray = PackedStringArray()
	for i in menu.item_count:
		textos.append(menu.get_item_text(i))
	_ok(textos == nombres, "al desplegar el menú se vuelve a llenar con los mapas del disco", "%d en el menú, %d en el disco" % [textos.size(), nombres.size()])
	# Elegir una entrada del menú abre ese mapa.
	menu.id_pressed.emit(menu.get_item_id(0))
	await _asentar()
	_ok(String((_ui.get("_par") as Dictionary)["nombre"]) == nombres[0], "elegir la primera entrada abre «%s»" % nombres[0])
	# 31/12: el panel conoce todos los kits del juego (faltaban «bosque01», «bosque02», «canouro_fuego» y «pasadizo»: al abrir un mapa con uno de ellos enseñaba otro).
	var kits: Array = []
	for campo_k in (_ui.get_script() as Script).get_script_constant_map()["CAMPOS"]:
		if String(campo_k.get("k", "")) == "kit":
			kits = (campo_k["op"] as Array).map(func(o: Array) -> String: return String(o[0]))
	var sin_opcion: Array = Lanzador3D.PROGRESIONES.keys().filter(func(k: Variant) -> bool: return not kits.has(String(k)))
	_ok(sin_opcion.is_empty(), "el panel ofrece todos los kits de `PROGRESIONES`", "faltan %s" % str(sin_opcion))
	# 31/12: un mapa con un kit propio de `PROGRESIONES` (no solo el que casualmente sea el más reciente) enseña ESE kit en su control.
	_ok(nombres.has("Bosque01Prototipo01") and bool(_ui.call("_abrir_mapa", "Bosque01Prototipo01")), "abrir «Bosque01Prototipo01» (kit «bosque01») no falla")
	await _asentar()
	_controles_cuadran("tras abrir «Bosque01Prototipo01»")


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
	_ok(pincel.item_count == items_antes, "…y los pinceles siguen siendo los mismos (%d)" % items_antes)
	_ok(pincel.selected == 2 and String(_ui.get("_vista").get("pincel")) == ".", "…y el pincel elegido se conserva")
	# 3/12 (paso 2): «Recargar catálogo» está en el menú «⋯» de la biblioteca (antes, botón suelto de la pestaña «Puzles»): pulsarlo recarga de verdad.
	var bib: Control = _ui.get("_biblio")
	var pm: PopupMenu = (bib.get("_menu") as MenuButton).get_popup()
	var hay_item: bool = pm.get_item_index(0) >= 0 and pm.get_item_text(pm.get_item_index(0)) == "Recargar catálogo"
	var n_antes: int = (bib.get("entradas") as Array).size()
	bib.set("entradas", [])
	pm.id_pressed.emit(0)
	await _asentar()
	_ok(hay_item and (bib.get("entradas") as Array).size() == n_antes and n_antes > 0, "el menú «⋯» de la biblioteca tiene «Recargar catálogo» y rehace la biblioteca (%d entradas)" % n_antes)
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


# --- fase 1 (3/12): candado del plano, dados por etapa, acciones de sala, jugar desde aquí ---

## Los objetos del mapa como texto «tipo@x,y», ordenados; `rect` para quedarse con los de dentro (o, con `fuera`, con los de fuera).
func _objetos(rect: Rect2i = Rect2i(), fuera: bool = false) -> Array:
	var res: Array = []
	for o in (_ui.get("_mapa") as Dictionary)["objetos"]:
		var c: Vector2i = o["c"]
		if rect.size != Vector2i.ZERO and rect.has_point(c) == fuera:
			continue
		res.append("%s@%d,%d" % [String(o["tipo"]), c.x, c.y])
	res.sort()
	return res


## El PLANO que se ve: pared, agua o suelo por casilla (sin las letras de objetos: S, W, A, T… son contenido). Con `solo_pared`, solo pared o no, y sin
## contar las salas de `fuera` (las de puzle: una plantilla puede excavar su sala).
func _salas_txt() -> String:
	var t: PackedStringArray = PackedStringArray()
	for s in (_ui.get("_mapa") as Dictionary)["salas"]:
		t.append("%d %s" % [int(s["id"]), str(s["rect"])])
	return " | ".join(t)


## Dónde difieren dos planos guardados con `_filas()` (para la ayuda de un fallo).
func _dif_filas(a: String, b: String) -> String:
	var fa: PackedStringArray = a.split("\n")
	var fb: PackedStringArray = b.split("\n")
	var d: PackedStringArray = PackedStringArray()
	for y in range(mini(fa.size(), fb.size())):
		for x in range(mini(fa[y].length(), fb[y].length())):
			if fa[y][x] != fb[y][x]:
				d.append("(%d,%d) %s→%s" % [x, y, fa[y][x], fb[y][x]])
	return "%d casillas: %s" % [d.size(), " ".join(d.slice(0, 10))]


func _sin_cerrojos(l: Array) -> Array:
	return l.filter(func(x: String) -> bool: return not x.begins_with("cerrojo"))


## Una comprobación de algo que depende del MOTOR (no de la interfaz): se dice, pero no cuenta como fallo de esta prueba.
func _aviso(bien: bool, texto: String) -> void:
	print(("OK    " if bien else "AVISO (motor) NO se cumple: ") + texto)


func _filas(solo_pared: bool = false, fuera: Array = []) -> String:
	var m: Dictionary = _ui.get("_mapa")
	var t: PackedStringArray = PackedStringArray()
	var y: int = 0
	for f in m["filas"]:
		var l: String = ""
		for x in range(String(f).length()):
			var ch: String = String(f)[x]
			var tapada: bool = false
			for r in fuera:
				tapada = tapada or (r as Rect2i).grow(1).has_point(Vector2i(x, y))
			l += "?" if tapada else ("#" if ch == "#" else ("~" if ch == "~" and not solo_pared else "."))
		t.append(l)
		y += 1
	return "\n".join(t)


## Lo mismo que `_filas(true, fuera)` sobre un plano guardado antes con `_filas()`.
func _filas_de(guardado: String, fuera: Array) -> String:
	var t: PackedStringArray = PackedStringArray()
	var y: int = 0
	for f in guardado.split("\n"):
		var l: String = ""
		for x in range(f.length()):
			var tapada: bool = false
			for r in fuera:
				tapada = tapada or (r as Rect2i).grow(1).has_point(Vector2i(x, y))
			l += "?" if tapada else ("#" if f[x] == "#" else ".")
		t.append(l)
		y += 1
	return "\n".join(t)


func _sala(id: int) -> Dictionary:
	for s in (_ui.get("_mapa") as Dictionary)["salas"]:
		if int(s["id"]) == id:
			return s
	return {}


## Una sala sin papel, sin puzle (ni a mano ni repartido) y con enemigos (si hay alguna así), que no esté en `menos`.
func _sala_con_enemigos(menos: Array = []) -> int:
	var m: Dictionary = _ui.get("_mapa")
	var mejor: int = -1
	for s in m["salas"]:
		var id: int = int(s["id"])
		if String(s["rol"]) != "" or (m["puzles"] as Dictionary).has(id) or menos.has(id):
			continue
		var hay: bool = false
		for o in m["objetos"]:
			hay = hay or ((s["rect"] as Rect2i).has_point(o["c"]) and ["guerrero", "arquero"].has(String(o["tipo"])))
		if hay:
			return id
		if mejor < 0:
			mejor = id
	return mejor


## Una casilla para hacer clic en la sala `id` y elegir la SALA: la más cercana a su centro sin nada encima (3/12, paso 3: un clic sobre un objeto elige el objeto,
## no la sala; antes era el centro sin más).
func _centro(id: int) -> Vector2i:
	var r: Rect2i = _sala(id)["rect"]
	var cen: Vector2i = r.position + r.size / 2
	var celdas: Array = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			celdas.append(Vector2i(x, y))
	celdas.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - cen).length_squared() < (b - cen).length_squared() or ((a - cen).length_squared() == (b - cen).length_squared() and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	for c in celdas:
		var s: Dictionary = _ui.call("_seleccion_en", c)
		if String(s.get("clase", "")) == "sala" and int(s.get("sala", -1)) == id:
			return c
	return cen


func _fase1() -> void:
	await _limpiar({"algoritmo": "salas", "semilla": 21, "ancho": 64, "alto": 52, "nombre": "PruebaUI", "v": 2, "enemigos": 1.5, "puzles": 2, "charcas": 30})
	_ui.get("_deshacer").clear()
	_ui.get("_rehacer").clear()
	var f0: Dictionary = await _asentar()
	var filas0: String = _filas()
	# 1 · v2: los dados y las acciones de sala están encendidos; el aviso de mapa antiguo, oculto.
	# 11/12: los dados por etapa están en el menú «⚄ Una parte ▾» de la barra de abajo (`_dado`, `_texto_dado`… lo despliegan y pulsan como una persona).
	_ok(_entradas_dados() == 7 and not _dado_apagado("enemigos") and not (_ui.get("_aviso_v") as Control).visible, "con v2 hay 7 dados por etapa encendidos y no sale el aviso de mapa antiguo")
	_ok(_ayuda_dado("puzles").contains("barreras"), "la ayuda del dado de puzles avisa de que las barreras dependen de los puzles")
	# 2 · el candado: fijarlo, y los controles de forma se apagan con su ayuda.
	# 3/12 (paso 1): el candado se llama «Forma libre» / «Forma bloqueada» y el F5 es el dado de todo («⚄ Todo: otro mapa» / «⚄ Todo el contenido»).
	_ok(String((_ui.get("_btn_candado") as Button).text).contains("Forma libre") and String((_ui.get("_btn_semilla") as Button).text).begins_with("⚄ Todo: otro mapa"), "al empezar: «Forma libre» y «⚄ Todo: otro mapa»")
	(_ui.get("_btn_candado") as Button).pressed.emit()
	await _asentar()
	_ok(not (_ui.get("_plano") as Dictionary).is_empty() and String((_ui.get("_btn_candado") as Button).text).contains("Forma bloqueada"), "el botón del candado bloquea la forma y lo dice («Forma bloqueada»)")
	_ok(String((_ui.get("_btn_semilla") as Button).text).begins_with("⚄ Todo el contenido"), "con la forma bloqueada, el dado de todo pasa a «⚄ Todo el contenido»")
	_ok(not (_control("ancho") as SpinBox).editable and (_control("algoritmo") as OptionButton).disabled and String(_control("semilla").tooltip_text).begins_with("La forma está bloqueada"),
		"los controles de forma se apagan, con la ayuda «la forma está bloqueada…»")
	_ok((_control("muros_interiores") as OptionButton).disabled, "…también los avanzados que cambian el plano (muros interiores)")
	_ok(_filas() == filas0, "fijar el plano no cambia el mapa")
	(_control("ancho") as SpinBox).value = 60
	await _asentar()
	_ok(_filas() == filas0 and int((_ui.get("_par") as Dictionary)["ancho"]) == 64 and int(_valor_de(_control("ancho"))) == 64, "con el plano fijado, cambiar una clave de forma no cambia las filas (y el control vuelve a su valor)",
		"filas iguales: %s · ancho en par %d · control %d" % [str(_filas() == filas0), int((_ui.get("_par") as Dictionary)["ancho"]), int(_valor_de(_control("ancho")))])
	# 4 · F5 con el plano fijado: mismas filas y retoques, otro contenido.
	var obj0: Array = _objetos()
	var plano_h: int = (_ui.get("_plano") as Dictionary).hash()
	var salas0: String = _salas_txt()
	_ui.call("_unhandled_key_input", _tecla(KEY_F5, false, false))
	await _asentar()
	_ok(((_ui.get("_mapa") as Dictionary)["plano"] as Dictionary).hash() == plano_h and int((_ui.get("_par") as Dictionary)["semilla"]) == 21, "F5 con el plano fijado genera con el MISMO plano y la misma semilla")
	_ok(_salas_txt() == salas0, "…y las salas (sitio, tamaño y número) son las mismas")
	_ok(_objetos() != obj0, "…y sí el contenido")
	# 5 · dado de enemigos: no cambia los puzles.
	var pz0: String = var_to_str((_ui.get("_mapa") as Dictionary)["puzles"])
	var filas_f5: String = _filas()
	var enem0: Array = _objetos().filter(func(t: String) -> bool: return t.begins_with("guerrero") or t.begins_with("arquero"))
	_dado("enemigos")
	await _asentar()
	var enem1: Array = _objetos().filter(func(t: String) -> bool: return t.begins_with("guerrero") or t.begins_with("arquero"))
	_aviso(_filas() == filas_f5, "el dado de enemigos tampoco mueve el agua de las charcas (%s)" % _dif_filas(filas_f5, _filas()))
	_ok(var_to_str((_ui.get("_mapa") as Dictionary)["puzles"]) == pz0 and _filas(true) == _filas_de(filas_f5, []), "el dado de enemigos no cambia los puzles ni las paredes",
		"puzles %s → %s · plano igual: %s" % [pz0.replace("\n", " "), str((_ui.get("_mapa") as Dictionary)["puzles"]), _dif_filas(filas_f5, _filas())])
	_ok(enem1 != enem0 and _texto_dado("enemigos").contains("tirada 2"), "…cambia los enemigos y el botón enseña la tirada (2)")
	_dado("enemigos", true)
	await _asentar()
	_ok(int(((_ui.get("_par") as Dictionary).get("semillas", {}) as Dictionary).get("enemigos", 0)) == 0, "«↺ Enemigos a la tirada de serie» devuelve el dado de enemigos a la de serie")
	# 5b · elegir una sala con un clic (pincel «ninguno»): sale su panel.
	var sa: int = _sala_con_enemigos()
	_ok(sa >= 0, "hay una sala libre con enemigos (%d)" % sa)
	var vista: Control = _ui.get("_vista")
	vista.set("pincel", "")
	var e: float = float(vista.get("escala"))
	var o: Vector2 = vista.get("origen")
	var clic: InputEventMouseButton = InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.position = o + (Vector2(_centro(sa)) + Vector2(0.5, 0.5)) * e
	vista.call("_gui_input", clic)
	await _asentar()
	_ok(int(_ui.get("_sala_sel")) == sa and int(vista.get("sala_sel")) == sa, "un clic izquierdo con el pincel «ninguno» elige la sala (borde azul)")
	var panel: String = _textos_de(_ui.get("_panel_sala"))
	_ok(panel.contains("SALA %d" % sa) and panel.contains("⚄ Dado de la sala") and panel.contains("Elegir puzle…") and panel.contains("Dejar vacía") and panel.contains("Fijar sala") and panel.contains("Jugar desde aquí"),
		"el panel «Sala N» tiene sus acciones")
	# Clic derecho SIN arrastrar: su menú. Con arrastre: no (mueve la vista).
	_ui.set("_menu_sala_id", -1)
	var der: InputEventMouseButton = clic.duplicate()
	der.button_index = MOUSE_BUTTON_RIGHT
	# 3/12 (fase 3): el panel de la sala ha crecido (las tres alternativas) y la vista se ha vuelto a encajar: la casilla se busca otra vez.
	der.position = (vista.get("origen") as Vector2) + (Vector2(_centro(sa)) + Vector2(0.5, 0.5)) * float(vista.get("escala"))
	vista.call("_gui_input", der)
	var der_suelta: InputEventMouseButton = der.duplicate()
	der_suelta.pressed = false
	vista.call("_gui_input", der_suelta)
	await _frames(2)
	_ok(int(_ui.get("_menu_sala_id")) == sa and (_ui.get("_menu_sala") as PopupMenu).item_count >= 6, "clic derecho sin arrastrar abre el menú de la sala (%d opciones)" % (_ui.get("_menu_sala") as PopupMenu).item_count)
	(_ui.get("_menu_sala") as PopupMenu).hide()
	_ui.set("_menu_sala_id", -1)
	var origen_antes: Vector2 = vista.get("origen")
	vista.call("_gui_input", der)
	var arrastre: InputEventMouseMotion = InputEventMouseMotion.new()
	arrastre.position = der.position + Vector2(30, 0)
	arrastre.relative = Vector2(30, 0)
	vista.call("_gui_input", arrastre)
	var der_lejos: InputEventMouseButton = der_suelta.duplicate()
	der_lejos.position = arrastre.position
	vista.call("_gui_input", der_lejos)
	await _frames(2)
	_ok(int(_ui.get("_menu_sala_id")) == -1 and vista.get("origen") != origen_antes, "arrastrando con el botón derecho se mueve la vista y NO sale el menú")
	vista.set("origen", origen_antes)
	# 6 · «Otra tirada» de una sala: solo cambia lo de esa sala.
	var rect_a: Rect2i = _sala(sa)["rect"]
	var fuera0: Array = _sin_cerrojos(_objetos(rect_a, true))
	var cerrojos0: Array = _objetos(rect_a, true).filter(func(x: String) -> bool: return x.begins_with("cerrojo"))
	var cerrojos_igual: bool = true
	var dentro0: Array = _objetos(rect_a, false)
	var cambio_dentro: bool = false
	var fuera_igual: bool = true
	for i in range(3):
		_ui.call("_accion_sala", sa, "tirada")
		await _asentar()
		fuera_igual = fuera_igual and _sin_cerrojos(_objetos(rect_a, true)) == fuera0
		cerrojos_igual = cerrojos_igual and _objetos(rect_a, true).filter(func(x: String) -> bool: return x.begins_with("cerrojo")) == cerrojos0
		cambio_dentro = cambio_dentro or _objetos(rect_a, false) != dentro0
	_ok(fuera_igual, "«Otra tirada» de la sala %d no cambia nada fuera de ella (3 tiradas; sin contar cerrojos de puertas)" % sa)
	_aviso(cerrojos_igual, "«Otra tirada» de la sala %d tampoco cambia los cerrojos de otras puertas (el motor decide «se cierra» con cupo global)" % sa)
	_ok(cambio_dentro, "…y sí lo de dentro")
	_ok(int(((_ui.get("_par") as Dictionary)["tiradas"] as Dictionary)[str(sa)]) == 3 and int(((vista.get("estado_salas") as Dictionary).get(sa, {}) as Dictionary).get("tirada", 0)) == 3,
		"la tirada queda en `tiradas` y la vista la marca (punto con el 3)")
	# 7 · «Elegir puzle…» (3/12, paso 2: antes «Otro puzle ▾»): la biblioteca, filtrada por «cabe en esta sala»; un clic pone exactamente la plantilla elegida.
	var sb: int = _sala_con_enemigos([sa])
	_ui.call("_elegir_puzle_para", sb)
	var bib: Control = _ui.get("_biblio")
	var elegido: String = ""
	var usadas: Array = []
	var pz_mapa: Dictionary = (_ui.get("_mapa") as Dictionary)["puzles"]
	for k in pz_mapa:
		if int(k) != sb:
			usadas.append(String(pz_mapa[k]))
	var repite: bool = false
	var vista_b: Array = bib.call("visibles")
	for en in vista_b:
		if int(bib.call("usada_en", en)) < 0:
			repite = repite or usadas.has(String(en["id"]))
			if elegido == "" and String(en["id"]) != String(pz_mapa.get(sb, "")):
				elegido = String(en["id"])
	_ok(elegido != "" and not repite and int(_ui.get("_sala_sel")) == sb, "«Elegir puzle…» de la sala %d: la biblioteca ofrece %d plantillas; las que usan otras salas van marcadas" % [sb, vista_b.size()])
	_ok(String(bib.call("marcas", vista_b[0])).begins_with("✔") or String(bib.call("marcas", vista_b[0])).begins_with("○") or String(bib.call("marcas", vista_b[0])).begins_with("✎"),
		"…con su marca de validación delante («%s»)" % String(bib.call("marcas", vista_b[0])))
	bib.call("elegir", bib.call("entrada", elegido))
	await _asentar()
	_ok(String(((_ui.get("_mapa") as Dictionary)["puzles"] as Dictionary).get(sb, "")) == elegido and String((_ui.get("_puzles") as Dictionary).get(sb, "")) == elegido, "un clic en la biblioteca pone exactamente «%s» en la sala %d" % [elegido, sb])
	# 8 · «Dejar vacía»: ni enemigos, ni charca, ni braseros, ni jarrones.
	var sc: int = _sala_con_enemigos([sa, sb])
	_ui.call("_accion_sala", sc, "vaciar")
	await _asentar()
	var quedan: Array = _objetos(_sala(sc)["rect"], false).filter(func(t: String) -> bool:
		return t.begins_with("guerrero") or t.begins_with("arquero") or t.begins_with("brasero") or t.begins_with("jarron"))
	_ok(quedan.is_empty() and ((_ui.get("_par") as Dictionary)["salas_vacias"] as Array).has(sc), "«Dejar vacía» deja la sala %d sin enemigos, braseros ni jarrones" % sc, str(quedan))
	_ok(bool(((vista.get("estado_salas") as Dictionary).get(sc, {}) as Dictionary).get("vacia", false)), "…y la vista la raya")
	# 9 · «Fijar» resiste una tirada global.
	var sd: int = _sala_con_enemigos([sa, sb, sc])
	_ui.call("_accion_sala", sd, "fijar")
	await _asentar()
	var dentro_d: Array = _objetos(_sala(sd)["rect"], false)
	var todo_antes: Array = _objetos()
	for grupo in ["campamentos", "cofres", "enemigos", "charcas", "decorado"]:
		_dado(grupo)
		await _asentar()
	_ok(_objetos() != todo_antes, "los dados de campamentos, cofres, enemigos, charcas y decorado cambian el mapa…")
	_ok(_objetos(_sala(sd)["rect"], false) == dentro_d, "…pero no la sala fijada %d" % sd, "%s → %s" % [str(dentro_d), str(_objetos(_sala(sd)["rect"], false))])
	_dado("barreras")
	await _asentar()
	_aviso(_objetos(_sala(sd)["rect"], false) == dentro_d, "la sala fijada %d resiste también el dado de BARRERAS" % sd)
	_ui.call("_otra_tirada_contenido")
	await _asentar()
	_aviso(_objetos(_sala(sd)["rect"], false) == dentro_d, "la sala fijada %d resiste también «Otra tirada de contenido» (con puzles y barreras)" % sd)
	_ok(bool(((vista.get("estado_salas") as Dictionary).get(sd, {}) as Dictionary).get("fija", false)), "la vista pone el candado a la sala fijada")
	var f_final: Dictionary = await _asentar()
	# 13 · deshacer y rehacer de todo lo anterior (cada acción, un paso), hasta el estado del principio, y vuelta.
	var pasos: int = (_ui.get("_deshacer") as Array).size()
	for i in range(pasos):
		_ui.call("_deshacer_paso")
		await _asentar()
	_ok(_ui.call("_firma", _ui.call("_foto")) == _ui.call("_firma", f0) and (_ui.get("_plano") as Dictionary).is_empty() and _filas() == filas0,
		"deshacer %d pasos vuelve al principio: plano libre, sin tiradas, sin salas fijas ni vacías" % pasos)
	for i in range(pasos):
		_ui.call("_rehacer_paso")
		await _asentar()
	_ok(_ui.call("_firma", _ui.call("_foto")) == _ui.call("_firma", f_final), "rehacer %d pasos vuelve al final: plano fijado, dados, tirada, puzle, sala vacía y sala fijada" % pasos)
	# 11 · exportar → abrir conserva todo (sin escribir: el texto que se exportaría, abierto con `_abrir_texto`). Con un retoque sin sitio de verdad.
	var sin: Array = [{"tipo": "tirada", "sala": 99, "valor": 4, "motivo": "prueba"}]
	(_ui.get("_par") as Dictionary)["retoques_sin_sitio"] = sin
	_ui.set("_sucio", true)
	await _asentar()
	var texto: String = String((_ui.get("_texto") as TextEdit).text)
	_ok(texto.contains("; plano v1 ") and texto.contains("\"retoques_sin_sitio\"") and texto.contains("\"salas_fijas\"") and texto.contains("\"salas_vacias\"") and texto.contains("\"tiradas\"") and texto.contains("\"semillas\""),
		"el texto exportado lleva el plano (`; plano`), las semillas, las tiradas, las salas fijas y vacías y los retoques sin sitio")
	var par_antes: Dictionary = (_ui.get("_par") as Dictionary).duplicate(true)
	var plano_antes: int = (_ui.get("_plano") as Dictionary).hash()
	await _limpiar({"algoritmo": "salas", "semilla": 5, "ancho": 40, "alto": 34})
	_ok(bool(_ui.call("_abrir_texto", texto, "PruebaUI")), "abrir ese texto no falla")
	await _asentar()
	var par_abierto: Dictionary = _ui.get("_par")
	var igual: bool = true
	for k in ["semillas", "tiradas", "salas_fijas", "salas_vacias", "retoques_sin_sitio", "v"]:
		igual = igual and var_to_str(par_abierto.get(k)) == var_to_str(par_antes.get(k))
	_ok(igual, "abrir recupera semillas, tiradas, salas fijas y vacías, retoques sin sitio y `v` tal cual", "%s | %s" % [var_to_str(par_abierto.get("salas_fijas")), var_to_str(par_antes.get("salas_fijas"))])
	_ok(not (_ui.get("_plano") as Dictionary).is_empty() and String((_ui.get("_btn_candado") as Button).text).contains("Forma bloqueada"), "…y el plano, con el candado cerrado como estaba («Forma bloqueada»)")
	var t_ab: PackedStringArray = Exportador._sin_fecha(String((_ui.get("_texto") as TextEdit).text)).split("\n")
	var t_ex: PackedStringArray = Exportador._sin_fecha(texto).split("\n")
	var dif: String = ""
	for i in range(mini(t_ab.size(), t_ex.size())):
		if t_ab[i] != t_ex[i] and dif == "":
			dif = "línea %d: «%s» ≠ «%s»" % [i, t_ab[i].left(300), t_ex[i].left(300)]
	_ok(t_ab == t_ex, "el mapa abierto da el MISMO texto que el exportado (plano, contenido y retoques idénticos)", dif)
	_ok(_textos_de(_ui.get("_panel_sin_sitio")).contains("Tirada 4 de la sala 99"), "el retoque sin sitio sale en su lista, dicho con palabras")
	# 12 · «Jugar desde aquí»: la copia temporal con la S en la sala pedida; el nivel real no se toca.
	var real: String = Exportador.ruta_mapa("PruebaUI")
	var real_existe: bool = FileAccess.file_exists(real)
	var real_t: int = FileAccess.get_modified_time(real) if real_existe else 0
	var sj: int = _sala_con_enemigos()
	var r: Dictionary = _ui.call("_preparar_jugar_desde", sj)
	_ok(bool(r["ok"]), "«Jugar desde aquí» (sala %d) prepara la copia temporal" % sj, String(r.get("error", "")))
	if bool(r["ok"]):
		var tmp_texto: String = FileAccess.get_file_as_string(String(r["mapa"]))
		_ok(tmp_texto != "" and FileAccess.file_exists(String(r["escena"])), "escribe %s y %s" % [String(r["mapa"]).get_file(), String(r["escena"]).get_file()])
		# La S que leerá el juego: la letra del plano de la copia (las filas de arriba, antes de las líneas `;`).
		var s_pos: Vector2i = Vector2i(-1, -1)
		var n_s: int = 0
		var y_f: int = 0
		for linea in tmp_texto.split("\n"):
			if linea.begins_with(";"):
				break
			if linea.contains("S"):
				s_pos = Vector2i(linea.find("S"), y_f)
				n_s += linea.count("S")
			y_f += 1
		_ok(n_s == 1, "la copia tiene una sola S")
		_ok((_sala(sj)["rect"] as Rect2i).has_point(s_pos), "en la copia, la S está en la sala %d (%d, %d)" % [sj, s_pos.x, s_pos.y])
		_ok(String(r["nombre"]).begins_with("TmpJugar") and bool(_ui.call("_es_temporal_o_copia", String(r["nombre"]))) and not (_ui.call("_mapas_abribles") as PackedStringArray).has(String(r["nombre"])),
			"la copia no sale en «Abrir»")
		_ok(FileAccess.file_exists(real) == real_existe and (not real_existe or FileAccess.get_modified_time(real) == real_t), "el nivel real «PruebaUI» no se ha tocado")
		var r2: Dictionary = _ui.call("_preparar_jugar_desde", _sala_con_enemigos([sj]))
		_ok(bool(r2["ok"]) and FileAccess.file_exists(String(r2["mapa"])), "volver a usarlo rehace la copia (borra la anterior)")
		_ui.call("_borrar_temporal_jugar")
		_ok(not FileAccess.file_exists(String(r2["mapa"])) and not FileAccess.file_exists(String(r2["escena"])) and not FileAccess.file_exists(String(r2["escena"]) + ".uid"),
			"al cerrar la herramienta (`_borrar_temporal_jugar`) se borran el .txt, la .tscn y su .uid")
	# 10 · soltar el candado con retoques pide confirmación; luego otra semilla reancla o manda a «sin sitio» sin perder nada.
	_ui.call("_al_pulsar_candado")
	var dlg: ConfirmationDialog = _ui.get("_confirmar_perder")
	_ok((_ui.get("_tras_perder") as Callable).is_valid() and dlg.dialog_text.contains("retoques") and dlg.dialog_text.contains("plano nuevo"), "soltar el candado con retoques pide confirmación («…se intentarán llevar al plano nuevo»)")
	_contestar(false)
	await _asentar()
	_ok(not (_ui.get("_plano") as Dictionary).is_empty(), "al cancelar, el plano sigue fijado")
	_ui.call("_al_pulsar_candado")
	_contestar(true)
	await _asentar()
	_ok((_ui.get("_plano") as Dictionary).is_empty() and (_control("ancho") as SpinBox).editable, "al seguir, el plano queda libre y los controles de forma se encienden")
	par_antes = (_ui.get("_par") as Dictionary).duplicate(true)
	var n_antes: int = (_ui.get("_puzles") as Dictionary).size() + (par_antes.get("tiradas", {}) as Dictionary).size() + (par_antes.get("salas_fijas", {}) as Dictionary).size() + (par_antes.get("salas_vacias", []) as Array).size() + (par_antes.get("retoques_sin_sitio", []) as Array).size()
	_ui.call("_otra_semilla")
	await _asentar()
	var par_d: Dictionary = _ui.get("_par")
	_ok(int(par_d["semilla"]) != int(par_antes["semilla"]) and _filas() != filas0, "con el plano libre, F5 hace otro plano")
	var n_despues: int = (_ui.get("_puzles") as Dictionary).size() + (par_d.get("tiradas", {}) as Dictionary).size() + (par_d.get("salas_fijas", {}) as Dictionary).size() + (par_d.get("salas_vacias", []) as Array).size()
	var sin_d: Array = par_d.get("retoques_sin_sitio", [])
	var de_sala: int = 0
	for h in sin_d:
		de_sala += 1 if ["puzle", "tirada", "fija", "vacia", "titulo"].has(String(h["tipo"])) else 0
	_ok(n_despues + de_sala == n_antes, "otra semilla con retoques por sala: cada uno está en su sala nueva o en «sin sitio» (%d antes = %d llevados + %d sin sitio)" % [n_antes, n_despues, de_sala])
	# 5c · en el bosque las salas son claros: elegir y fijar funciona igual.
	await _limpiar({"algoritmo": "bosque", "semilla": 8, "ancho": 40, "alto": 40, "claros": 5, "nombre": "PruebaUI", "v": 2})
	var claro: int = -1
	for s in (_ui.get("_mapa") as Dictionary)["salas"]:
		if ["", "puzle", "combate"].has(String(s["rol"])) and claro < 0:
			claro = int(s["id"])
	_ui.call("_al_clicar_sala", _centro(claro))
	_ok(claro >= 0 and int(_ui.get("_sala_sel")) == claro, "en el bosque, un clic en un claro lo elige (claro %d)" % claro)
	var dentro_cl: Array = _objetos(_sala(claro)["rect"], false)
	_ui.call("_accion_sala", claro, "fijar")
	await _asentar()
	for grupo in ["campamentos", "cofres", "enemigos", "charcas", "decorado"]:
		_dado(grupo)
		await _asentar()
	_ok(_objetos(_sala(claro)["rect"], false) == dentro_cl and not (_ui.get("_plano") as Dictionary).is_empty(), "…y fijarlo resiste los dados de campamentos, cofres, enemigos, charcas y decorado (y fijó el plano)",
		"%s → %s" % [str(dentro_cl), str(_objetos(_sala(claro)["rect"], false))])
	# 1 · un mapa antiguo (sin `v`): aviso, dados apagados con su porqué, y «Pasar a dados por etapa» con confirmación.
	await _limpiar({"algoritmo": "salas", "semilla": 21, "ancho": 40, "alto": 34})
	(_ui.get("_par") as Dictionary).erase("v")
	_ui.call("_actualizar_candado")
	_ui.set("_sucio", true)
	await _asentar()
	_ok((_ui.get("_aviso_v") as Control).visible and _dado_apagado("puzles") and String((_ui.get("_btn_dados") as MenuButton).tooltip_text).begins_with("APAGADO"), "sin `v: 2`: aviso de mapa antiguo y dados apagados, con la ayuda que dice por qué")
	_ui.call("_pedir_v2")
	_ok(dlg.dialog_text.contains("CAMBIA UNA VEZ"), "«Pasar a dados por etapa» explica antes que el reparto cambiará una vez")
	_contestar(true)
	await _asentar()
	_ok(int((_ui.get("_par") as Dictionary).get("v", 1)) == 2 and not (_ui.get("_aviso_v") as Control).visible and not _dado_apagado("puzles"), "al aceptar, el mapa pasa a `v: 2` y los dados se encienden")


# --- fase 2 (3/12): el recorrido lo dibuja Pablo ---

const RUTA_GENERADOR: String = "res://herramientas/generador_mapas/generador_mazmorra.gd"


func _receta_ui() -> Dictionary:
	var r: Variant = (_ui.get("_par") as Dictionary).get("receta", {})
	return r if r is Dictionary else {}


func _nodos_ui() -> Array:
	return _receta_ui().get("nodos", [])


func _uniones_ui() -> Array:
	return _receta_ui().get("uniones", [])


static func _iguales(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify(Exportador._enteros(a), "", true) == JSON.stringify(Exportador._enteros(b), "", true)


func _errores_mapa() -> PackedStringArray:
	return (_ui.get("_mapa") as Dictionary)["errores"]


func _culpables() -> Dictionary:
	return (_ui.get("_editor").call("validacion") as Dictionary)["culpables"]


## Las líneas del mapa sin la de los parámetros (que lleva la receta, `pos` incluidas).
static func _lineas_sin_generador(m: Dictionary) -> String:
	var l: PackedStringArray = PackedStringArray()
	for x in m["lineas"]:
		if not String(x).begins_with("; generador"):
			l.append(String(x))
	return "\n".join(l)


func _fase2() -> void:
	var Gen: GDScript = load(RUTA_GENERADOR)
	var ed = _ui.get("_editor")
	# 31/12: se parte de un mapa SIN receta y con el kit de serie: la receta y el kit del último mapa abierto (el más reciente del disco, cambia de un día a otro) no se arrastran a esta fase.
	(_ui.get("_par") as Dictionary).erase("receta")
	await _limpiar({"algoritmo": "salas", "semilla": 5, "ancho": 40, "alto": 34, "nombre": "PruebaUI", "v": 2, "kit": "pruebas"})
	# 1 · elegir «Recorrido».
	_ui.call("_cambio", "algoritmo", "recorrido")         # (lo mismo que el desplegable; al final se elige también desde él)
	await _asentar()
	var par: Dictionary = _ui.get("_par")
	_ok(not _receta_ui().is_empty() and bool(par.get("tamano_auto", false)), "fase 2: elegir «Recorrido» pone una receta nueva y el tamaño automático")
	_ok(bool(ed.visible), "…y abre el editor del recorrido")
	_ok((_control("lado_min").get_parent() as Control).visible and not (_control("n_salas").get_parent() as Control).visible and (_control("tamano_auto").get_parent() as Control).visible,
		"con «Recorrido» se ven «Lado mínimo», «Lado máximo» y «Tamaño automático», y no los campos de «Una página»")
	_ok(_errores_mapa().is_empty(), "la receta nueva (inicio + sala) genera sin errores", str(_errores_mapa()))
	_controles_cuadran("fase 2 · recorrido")
	# 2 · cargar una receta guardada.
	_ok(bool(_ui.call("_elegir_receta", "prueba_carcel")), "elegir la receta guardada «prueba_carcel»")
	await _asentar()
	var m: Dictionary = _ui.get("_mapa")
	_ok(_errores_mapa().is_empty() and Exportador.validar(m).is_empty(), "«prueba_carcel» genera sin errores y el mapa pasa la validación", str(_errores_mapa()) + str(Exportador.validar(m)))
	_ok(_iguales(_receta_ui(), Exportador.leer_receta("prueba_carcel")) and String(_ui.get("_receta_nombre")) == "prueba_carcel", "…la receta del mapa es la del archivo y el desplegable la nombra")
	_ok(_iguales(ed.receta, _receta_ui()), "…y el editor enseña esa receta")
	var dep: Dictionary = _ui.get("_gen").call("dependencias")
	_ok(bool(dep["valida"]) and (dep["orden"] as Array).size() == 6, "dependencias(): receta válida y 6 nodos en el orden del recorrido", str(dep["orden"]))
	_ok(ed.orden == dep["orden"], "el editor numera las cajas con orden_recorrido() (1º = «%s»)" % (String(dep["orden"][0]) if not (dep["orden"] as Array).is_empty() else "?"))
	# 3 · añadir, unir, cierre y borrar desde las funciones del editor.
	ed.seleccionar_nada()
	var n0: int = _nodos_ui().size()
	var u0: int = _uniones_ui().size()
	var id_c: String = ed.anadir_nodo("combate")
	await _asentar()
	var ultimo: Dictionary = _nodos_ui().back()
	_ok(id_c != "" and _nodos_ui().size() == n0 + 1 and String(ultimo["id"]) == id_c and String(ultimo["tipo"]) == "combate" and ultimo.get("pos") is Array,
		"«+ Combate» añade una caja (con su `pos`) a la receta del mapa", str(ultimo))
	_ok((_culpables()["nodos"] as Dictionary).has(id_c), "la validación en vivo marca la caja suelta («no está unida al inicio»)", str(_culpables()["nodos"]))
	var todas_pos: bool = true
	for nd in _nodos_ui():
		todas_pos = todas_pos and (nd as Dictionary).get("pos") is Array
	_ok(todas_pos, "tras la primera edición, todas las cajas guardan su `pos` (prueba_carcel no las traía)")
	_ok(bool(ed.unir("tesoro", id_c)), "unir «tesoro» con la caja nueva")
	await _asentar()
	var un: Dictionary = _uniones_ui().back()
	_ok(_uniones_ui().size() == u0 + 1 and String(un["de"]) == "tesoro" and String(un["a"]) == id_c, "…la unión entra en la receta", str(un))
	_ok(not (_culpables()["nodos"] as Dictionary).has(id_c) and _errores_mapa().is_empty(), "…la caja ya no está suelta y el mapa genera sin errores", str(_errores_mapa()))
	var k_n: int = _uniones_ui().size() - 1
	_ok(bool(ed.poner_cierre(k_n, "cerrojo")), "poner «cerrojo» en esa unión")
	await _asentar()
	_ok(String(_uniones_ui()[k_n].get("cierre", "")) == "cerrojo", "…cambia el cierre en la receta")
	var dep2: Dictionary = _ui.get("_gen").call("dependencias")
	var puesta: bool = false
	for u in dep2["uniones"]:
		if String(u["de"]) == "tesoro" and String(u["a"]) == id_c:
			puesta = String(u["cierre"]) == "cerrojo" and bool(u["puesta"])
	_ok(puesta, "…y el mapa lleva de verdad ese cerrojo (dependencias: puesta)")
	_ok(bool(ed.borrar_nodo(id_c)), "borrar la caja nueva")
	await _asentar()
	var menciona: bool = false
	for u in _uniones_ui():
		menciona = menciona or String(u["de"]) == id_c or String(u["a"]) == id_c
	_ok(_nodos_ui().size() == n0 and _uniones_ui().size() == u0 and not menciona, "…la quita de la receta con sus uniones")
	# 4 · deshacer y rehacer del editor (funciones y teclas con el foco en el lienzo).
	_ok(bool(ed.deshacer()), "deshacer en el editor")
	await _asentar()
	_ok(_nodos_ui().size() == n0 + 1 and _uniones_ui().size() == u0 + 1, "…vuelve la caja borrada con su unión")
	_ok(bool(ed.rehacer()), "rehacer en el editor")
	await _asentar()
	_ok(_nodos_ui().size() == n0, "…la vuelve a borrar")
	var tecla: InputEventKey = InputEventKey.new()
	tecla.keycode = KEY_Z
	tecla.ctrl_pressed = true
	tecla.pressed = true
	ed._lienzo._gui_input(tecla)
	await _asentar()
	_ok(_nodos_ui().size() == n0 + 1, "Ctrl+Z con el foco en el lienzo deshace en el recorrido")
	tecla.keycode = KEY_Y
	ed._lienzo._gui_input(tecla)
	await _asentar()
	_ok(_nodos_ui().size() == n0, "Ctrl+Y con el foco en el lienzo rehace")
	_ok(int(ed.max_pasos) == int(_ui.get_script().get_script_constant_map()["MAX_PASOS_DESHACER"]), "el deshacer del editor tiene el mismo tope que la herramienta (%d)" % int(ed.max_pasos))
	# 5 · la validación marca al culpable: dos inicios y la llave detrás de su propia puerta.
	ed.seleccionar_nada()
	var id_i: String = ed.anadir_nodo("inicio")
	await _asentar()
	var cn: Dictionary = _culpables()["nodos"]
	_ok(cn.has("inicio") and cn.has(id_i), "dos inicios: la validación marca las dos cajas de inicio", str(cn))
	ed.deshacer()
	await _asentar()
	var k_llave: int = -1
	for k in range(_uniones_ui().size()):
		if String(_uniones_ui()[k].get("cierre", "")) == "llave":
			k_llave = k
	ed.poner_cierre(k_llave, "llave", "tesoro")
	await _asentar()
	var cu: Dictionary = _culpables()["uniones"]
	var dice_detras: bool = false
	for t in cu.get(k_llave, []):
		dice_detras = dice_detras or String(t).contains("DETRÁS")
	_ok(k_llave >= 0 and dice_detras, "llave dentro de la sala que cierra: la validación marca la UNIÓN culpable («queda DETRÁS»)", str(cu))
	var i_lista: int = -1
	var lista: Array = _culpables()["lista"]
	for i in range(lista.size()):
		if int(lista[i]["union"]) == k_llave and i_lista < 0:
			i_lista = i
	ed._al_elegir_error(i_lista)
	_ok(i_lista >= 0 and int(ed.sel_union) == k_llave, "clic en ese error de la lista = elegir la unión culpable")
	ed.deshacer()
	await _asentar()
	_ok(_culpables()["lista"].is_empty() and _errores_mapa().is_empty(), "deshacer deja la receta otra vez sin errores", str(_culpables()["lista"]))
	# 6 · el generador ignora `pos`.
	var par_p: Dictionary = (_ui.get("_par") as Dictionary).duplicate(true)
	var sin_pos: Dictionary = par_p.duplicate(true)
	for nd in (sin_pos["receta"] as Dictionary)["nodos"]:
		(nd as Dictionary).erase("pos")
	var m1: Dictionary = Gen.new().generar(par_p)
	var m2: Dictionary = Gen.new().generar(sin_pos)
	_ok(m1["filas"] == m2["filas"] and var_to_str(m1["objetos"]) == var_to_str(m2["objetos"]) and _lineas_sin_generador(m1) == _lineas_sin_generador(m2),
		"el generador ignora `pos`: mismo plano, objetos y líneas con y sin las posiciones del editor")
	# 7 · guardar y volver a abrir una receta y un mapa de recorrido.
	var tmp: String = "PruebaUITmp"
	_ok(bool(_ui.call("_guardar_receta_como", tmp)), "«Guardar como…» escribe la receta (%s)" % Exportador.ruta_receta(tmp))
	_ok(_iguales(Exportador.leer_receta(tmp), _receta_ui()) and String(_ui.get("_receta_nombre")) == tmp, "…al leerla es la misma (con sus `pos`) y el desplegable la nombra")
	var texto: String = (_ui.get("_texto") as TextEdit).text
	var receta_mapa: Dictionary = _receta_ui().duplicate(true)
	_ui.call("_poner_receta_desde_fuera", (load("res://herramientas/generador_mapas/editor_recorrido.gd") as GDScript).call("receta_nueva"), "")
	await _asentar()
	_ok(_nodos_ui().size() == 2, "«Nueva» deja una receta de dos cajas")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Exportador.ruta_receta(tmp)))
	_ok(bool(_ui.call("_abrir_texto", texto, "PruebaUI")), "abrir el .txt de un mapa de recorrido (con su receta ya borrada del disco)")
	await _asentar()
	_ok(_iguales(_receta_ui(), receta_mapa) and _iguales(ed.receta, receta_mapa), "…recupera la receta entera del .txt (también en el editor)")
	_ok(Exportador._sin_fecha((_ui.get("_texto") as TextEdit).text).strip_edges() == Exportador._sin_fecha(texto).strip_edges(), "…y el mapa sale igual, línea a línea")
	# 8 · el plano fijado: los cambios de forma se rechazan; títulos y cierres no.
	_ui.call("_al_pulsar_candado")
	await _asentar()
	_ok(not (_ui.get("_plano") as Dictionary).is_empty() and bool(ed.plano_fijado) and bool(ed._banner.visible), "con el plano fijado, el editor lo sabe y lo avisa arriba")
	var r_antes: Dictionary = _receta_ui().duplicate(true)
	_ok(String(ed.anadir_nodo("libre")) == "" and _iguales(_receta_ui(), r_antes), "…añadir una caja se rechaza (cambia la forma)")
	_ok(String(ed._estado.text).contains("bloqueada"), "…y dice por qué («la forma está bloqueada…»)")
	_ok(bool(ed.cambiar_nodo("pelea", "titulo", "La guardia")), "…cambiar un título sí se puede")
	await _asentar()
	_ok(String(_nodos_ui()[3].get("titulo", "")) == "La guardia" and not ((_ui.get("_mapa") as Dictionary)["plano"] as Dictionary).is_empty() and _errores_mapa().is_empty(),
		"…y el mapa sale del plano fijado, sin errores", str(_errores_mapa()))
	var k_cg: int = -1
	for k in range(_uniones_ui().size()):
		if String(_uniones_ui()[k]["de"]) == "carcel" and String(_uniones_ui()[k]["a"]) == "pelea":
			k_cg = k
	_ok(bool(ed.poner_cierre(k_cg, "cerrojo")), "…y poner un cerrojo en una unión también (no cambia el plano)")
	await _asentar()
	var dep3: Dictionary = _ui.get("_gen").call("dependencias")
	var puesta3: bool = false
	for u in dep3["uniones"]:
		if String(u["de"]) == "carcel" and String(u["a"]) == "pelea":
			puesta3 = bool(u["puesta"])
	_ok(puesta3 and _errores_mapa().is_empty() and not ((_ui.get("_mapa") as Dictionary)["plano"] as Dictionary).is_empty(), "…el plano fijado lleva ese cerrojo puesto, sin errores", str(_errores_mapa()))
	_ui.call("_soltar_plano")
	await _asentar()
	# 9 · «Ver recorrido», con receta y sin ella.
	_ui.call("_al_ver_recorrido", true)
	await _asentar()
	var rec: Dictionary = (_ui.get("_vista") as Control).get("recorrido")
	var nums: Array = []
	for nd in rec.get("nodos", []):
		nums.append(int(nd.get("num", 0)))
	nums.sort()
	_ok((rec.get("nodos", []) as Array).size() == _nodos_ui().size() and nums.front() == 1 and nums.back() == _nodos_ui().size() and (rec.get("aristas", []) as Array).size() == _uniones_ui().size(),
		"«Ver recorrido» con receta: una chapa por caja numerada 1º…%dº y una línea por unión" % _nodos_ui().size(), str(nums))
	var cierres: Array = []
	for ar in rec["aristas"]:
		cierres.append(String(ar["cierre"]))
	_ok(cierres.has("barrera") and cierres.has("llave") and (rec["abre"] as Array).size() == 2, "…con el icono de la barrera y de la llave, y una flecha de lo que abre cada una", str(cierres))
	for prueba in [["salas", {"semilla": 21, "ancho": 48, "alto": 40, "barreras": 2, "llave": true, "tesoro": true}], ["cueva", {"semilla": 3, "ancho": 40, "alto": 34}],
			["bosque", {"semilla": 8, "ancho": 40, "alto": 40, "claros": 5}], ["pagina", {"semilla": 4, "ancho": 40, "alto": 34, "n_salas": 8}]]:
		_ui.call("_cambio", "algoritmo", String(prueba[0]))
		await _asentar()
		await _limpiar(prueba[1])
		var rec2: Dictionary = (_ui.get("_vista") as Control).get("recorrido")
		var n_sal: int = ((_ui.get("_mapa") as Dictionary)["salas"] as Array).size()
		var n_num: int = 0
		var cie: Array = []
		for nd in rec2.get("nodos", []):
			n_num += 1 if int(nd.get("num", 0)) > 0 else 0
		for ar in rec2.get("aristas", []):
			if String(ar["cierre"]) != "" and not cie.has(String(ar["cierre"])):
				cie.append(String(ar["cierre"]))
		_ok(not rec2.is_empty() and n_num > 0 and _receta_ui().is_empty(),"«Ver recorrido» sin receta (%s): no rompe; %d salas, %d numeradas, %d líneas, cierres %s" % [String(prueba[0]), n_sal, n_num,
			(rec2.get("aristas", []) as Array).size(), str(cie)])
		if String(prueba[0]) == "salas":
			_ok(cie.has("llave"), "…en «salas» con tesoro y llave, la línea de la puerta con llave lleva su candado", str(cie))
	_ui.call("_al_ver_recorrido", false)
	_ok(((_ui.get("_vista") as Control).get("recorrido") as Dictionary).is_empty(), "apagar «Ver recorrido» lo quita de la vista")
	# 10 · lugares únicos a mano en un mapa sin receta (pestaña Puzles).
	await _limpiar({"algoritmo": "pagina", "semilla": 4, "ancho": 60, "alto": 50, "n_salas": 8, "lado_min": 6, "lado_max": 14})
	var tl: Vector2i = ed.tam_lugar("lugar_carcel_sumicia")
	_ok(tl.x > 0 and tl.y > 0, "el tamaño de la cárcel (lugar que toma su plano de un mapa a mano) se resuelve: %d × %d" % [tl.x, tl.y])
	# 3/12 (paso 2): los lugares son la clase «Lugar» de la biblioteca (antes, sección «LUGARES ÚNICOS» de la pestaña Puzles); la cárcel no sale entre los puzles.
	var bib_l: Control = _ui.get("_biblio")
	bib_l.call("poner_clases", ["lugar"])
	var en_lugar: bool = (bib_l.call("visibles") as Array).any(func(en: Dictionary) -> bool: return String(en["id"]) == "lugar_carcel_sumicia")
	bib_l.call("poner_clases", ["puzle"])
	var en_puzle: bool = (bib_l.call("visibles") as Array).any(func(en: Dictionary) -> bool: return String(en["id"]) == "lugar_carcel_sumicia")
	_ok(en_lugar and not en_puzle, "biblioteca: la cárcel sale en la clase «Lugar» y no entre los puzles")
	var grande: int = -1
	var area: int = 0
	for s in (_ui.get("_mapa") as Dictionary)["salas"]:
		var r: Rect2i = s["rect"]
		if String(s["rol"]) == "" and r.size.x * r.size.y > area:
			area = r.size.x * r.size.y
			grande = int(s["id"])
	# Desde la biblioteca, con la sala elegida (el mismo camino que `_lugar_poner`).
	_ui.call("_al_clicar_sala", _centro(grande))
	bib_l.call("elegir", bib_l.call("entrada", "lugar_carcel_sumicia"))
	await _asentar()
	var m3: Dictionary = _ui.get("_mapa")
	var puesto: bool = false
	for lp in m3.get("lugares", []):
		puesto = puesto or (String(lp["plantilla"]) == "lugar_carcel_sumicia" and int(lp["sala"]) == grande)
	var dicho: bool = false
	for a in m3["avisos"]:
		dicho = dicho or String(a).contains("lugar_carcel_sumicia")
	_ok(String((_ui.get("_puzles") as Dictionary).get(grande, "")) == "lugar_carcel_sumicia" and (puesto or dicho), "poner la cárcel desde la biblioteca en la sala %d: %s" % [grande, "puesta" if puesto else "no cabe y el aviso lo dice"])
	_ui.set("_sala_sel", -1)
	_ui.call("_refrescar_sala")
	# 11 · la receta de ejemplo de la demo, en tres semillas.
	var rec_e: Dictionary = Exportador.leer_receta("ejemplo_ruinas")
	var an: Dictionary = Gen.call("analizar_receta", rec_e)
	_ok(bool(an["valida"]), "«ejemplo_ruinas» es una receta válida", str(an["errores"]))
	var tipos: Array = []
	var cierres_e: Array = []
	for nd in rec_e.get("nodos", []):
		tipos.append(String(nd["tipo"]))
	for u in rec_e.get("uniones", []):
		cierres_e.append(String(u.get("cierre", "")))
	_ok(["inicio", "puzle", "combate", "lugar", "tesoro", "salida"].all(func(t: String) -> bool: return tipos.has(t)) and cierres_e.has("barrera") and cierres_e.has("llave"),
		"…enseña todas las piezas: inicio, puzle, combate, lugar, tesoro, salida, barrera y llave")
	for sem in [1, 2, 3]:
		var par_e: Dictionary = Gen.call("parametros_defecto")
		par_e.merge({"algoritmo": "recorrido", "semilla": sem, "receta": rec_e, "tamano_auto": true, "v": 2, "nombre": "EjemploRuinas", "estilo": "ruinas", "luz": "mazmorra"}, true)
		var me: Dictionary = Gen.new().generar(par_e)
		_ok((me["errores"] as PackedStringArray).is_empty() and Exportador.validar(me).is_empty(), "«ejemplo_ruinas» genera sin errores con la semilla %d (%d × %d)" % [sem, int(me["ancho"]), int(me["alto"])],
			str(me["errores"]) + str(Exportador.validar(me)))
	# …y desde la herramienta, eligiendo el algoritmo en su desplegable (como lo hace una persona) y la receta en el suyo.
	await _limpiar({"semilla": 2})
	var ob_alg: OptionButton = _control("algoritmo")
	for i in range(ob_alg.item_count):
		if String(ob_alg.get_item_metadata(i)) == "recorrido":
			ob_alg.select(i)
			ob_alg.item_selected.emit(i)
	await _asentar()
	var sel: OptionButton = _ui.get("_sel_receta")
	for i in range(sel.item_count):
		if String(sel.get_item_metadata(i)) == "ejemplo_ruinas":
			sel.select(i)
			sel.item_selected.emit(i)
	await _asentar()
	_ok(_iguales(_receta_ui(), rec_e) and _errores_mapa().is_empty() and Exportador.validar(_ui.get("_mapa")).is_empty(), "desde los desplegables: «Recorrido» + «ejemplo_ruinas» genera sin errores", str(_errores_mapa()))
	_controles_cuadran("fase 2 · ejemplo_ruinas")


# --- fase 3 (3/12): plantillas que rinden más ---

const EditorPlantilla = preload("res://herramientas/generador_mapas/editor_plantilla.gd")
const DIR_COPIAS_PL: String = "res://output/copias_plantillas/"


## La plantilla temporal: 6 × 5 de suelo, asimétrica (un charco en x = 3 de la fila de abajo) para notar el espejo; brasero (letra T) y un bloque (pieza).
## Sin paredes: así cabe en cualquier sala corriente sin partirla.
func _texto_zz(cid: String, extra: String = "; espejo no") -> String:
	return "\n".join(PackedStringArray(["; catalogo " + cid, "; titulo Prueba de la interfaz (temporal)", "; tipo premio", "; validacion pendiente", "; necesita -", "; dificultad 2", extra,
		"......", "......", "..T...", "......", "...~..", "; pieza blq bloque 4 2 material=piedra"])) + "\n"


func _escribir(ruta: String, texto: String) -> void:
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	f.store_string(texto)
	f.close()


## Borra las plantillas temporales `prefijo*` del catálogo y sus copias, y el nivel de «Probar esta plantilla».
func _borrar_zz(prefijo: String) -> void:
	for carpeta in [Catalogo.carpeta, DIR_COPIAS_PL]:
		var d: DirAccess = DirAccess.open(String(carpeta))
		if d == null:
			continue
		for f in d.get_files():
			if f.begins_with(prefijo):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(String(carpeta) + f))
	EditorPlantilla.borrar_temporales()
	_ui.call("_recargar_catalogo")


## La fila `y` del plano en el texto del editor.
func _fila_texto(ed: Node, y: int) -> String:
	var filas: Array = ed.call("lineas_del_plano")
	return (ed.get("codigo") as CodeEdit).get_line(int(filas[y])) if y < filas.size() else ""


func _fase3() -> void:
	var zz: String = "zz_prueba_ui_%d" % OS.get_process_id()
	_borrar_zz(zz)
	var ruta_zz: String = Catalogo.carpeta + zz + ".txt"
	_escribir(ruta_zz, _texto_zz(zz))
	_ui.call("_recargar_catalogo")
	_ok(Catalogo.todos().has(zz), "fase 3: plantilla temporal «%s» en el catálogo" % zz)
	await _limpiar({"algoritmo": "salas", "semilla": 21, "ancho": 64, "alto": 52, "nombre": "PruebaUI", "v": 2, "enemigos": 1.5, "puzles": 2, "charcas": 30})
	(_ui.get("_par") as Dictionary).erase("receta")
	(_ui.get("_par") as Dictionary)["solo_aceptados"] = false       # (la temporal está «pendiente»; alguna prueba anterior deja «solo aceptados»)
	_ui.set("_sucio", true)
	await _asentar()
	# 1 · TRES ALTERNATIVAS en el panel de la sala: las tres primeras de `alternativas_para`; un clic pone esa.
	var sa: int = _sala_con_enemigos()
	_ui.set("_sala_sel", sa)
	_ui.call("_refrescar_sala")
	var gen: RefCounted = _ui.get("_gen")
	var esperadas: Array = (gen.alternativas_para(sa) as Array).slice(0, 3)
	var botones: Array = _ui.get("_btns_alt")
	var tres: Array = (_ui.call("_tres_alternativas", sa) as Array).map(func(d: Dictionary) -> String: return String(d["id"]))
	var textos_ok: bool = botones.size() == esperadas.size()
	for i in range(mini(botones.size(), esperadas.size())):
		textos_ok = textos_ok and String((botones[i] as Button).text).contains(String(Catalogo.todos()[esperadas[i]]["titulo"])) and (botones[i] as Button).icon != null
	_ok(esperadas.size() > 0 and tres == esperadas and textos_ok, "panel de la sala %d: tres alternativas = las tres primeras de `alternativas_para` (%s), con título y dibujo" % [sa, str(esperadas)], str(tres))
	_ok(_textos_de(_ui.get("_panel_sala")).contains("TRES ALTERNATIVAS") and _ui.get("_btn_elegir_pz") != null and String((botones[0] as Button).text).contains("dificultad"),
		"…con su rótulo, la dificultad en cada una y «Elegir puzle…» (3/12, paso 2: en lugar de «Más…»)")
	var elegir: int = -1
	for i in range(botones.size()):
		if not (botones[i] as Button).disabled and elegir < 0:
			elegir = i
	if elegir >= 0:
		var cid_e: String = String(esperadas[elegir])
		(botones[elegir] as Button).pressed.emit()
		await _asentar()
		_ok(String(((_ui.get("_mapa") as Dictionary)["puzles"] as Dictionary).get(sa, "")) == cid_e and String((_ui.get("_puzles") as Dictionary).get(sa, "")) == cid_e,
			"un clic en la alternativa «%s» la pone en la sala %d" % [cid_e, sa])
	# «Elegir puzle…» (3/12, paso 2: lo que era «Más…»): todas las que caben, en el orden de la sala; las que usa otra sala, detrás y con «la usa la sala N».
	(_ui.get("_btn_elegir_pz") as Button).pressed.emit()
	var bib3: Control = _ui.get("_biblio")
	var vista3: Array = bib3.call("visibles")
	var usada_bien: bool = true
	var n_usadas: int = 0
	var vista_usada: bool = false
	for en in vista3:
		if int(bib3.call("usada_en", en)) >= 0:
			n_usadas += 1
			vista_usada = true
			usada_bien = usada_bien and String(bib3.call("texto_ficha", en)).contains("La usa la sala %d" % int(bib3.call("usada_en", en)))
		else:
			usada_bien = usada_bien and not vista_usada            # ninguna libre detrás de una usada
	_ok(vista3.size() >= botones.size() and usada_bien, "«Elegir puzle…» lista %d plantillas; las %d que usa otra sala van detrás y su ficha dice «La usa la sala N»" % [vista3.size(), n_usadas])
	# 2 · REFLEJAR por sala: automático / sí / no escriben `espejos`.
	_ui.set("_sala_sel", sa)
	_ui.call("_refrescar_sala")
	var sel: OptionButton = _ui.get("_sel_espejo")
	var pz_sa: String = String(((_ui.get("_mapa") as Dictionary)["puzles"] as Dictionary).get(sa, ""))
	var reflejable: bool = Catalogo.todos().has(pz_sa) and Catalogo.se_puede_reflejar(Catalogo.todos()[pz_sa])
	_ok(sel != null and sel.disabled == not reflejable, "«Reflejar (este ↔ oeste)» de la sala %d: %s («%s»)" % [sa, "encendido" if reflejable else "apagado", pz_sa])
	if reflejable:
		var bien_e: bool = true
		for paso in [[1, true], [2, false], [0, null]]:
			sel = _ui.get("_sel_espejo")
			sel.select(int(paso[0]))
			sel.item_selected.emit(int(paso[0]))
			await _asentar()
			var esp: Variant = ((_ui.get("_par") as Dictionary).get("espejos", {}) as Dictionary).get(str(sa))
			var m_esp: bool = bool(((_ui.get("_mapa") as Dictionary).get("espejos", {}) as Dictionary).get(sa, false))
			bien_e = bien_e and esp == paso[1] and (paso[1] == null or m_esp == bool(paso[1])) and (_ui.get("_sel_espejo") as OptionButton).selected == int(paso[0])
		_ok(bien_e and not (_ui.get("_par") as Dictionary).has("espejos"), "los tres estados escriben `espejos` (sí = true y la sala sale reflejada; no = false; automático = sin la clave)")
	# Una plantilla que NO se refleja (`; espejo no`): el control, apagado y con el motivo.
	var sz: int = -1
	for s in (_ui.get("_mapa") as Dictionary)["salas"]:
		if sz < 0 and int(s["id"]) != sa and ((_ui.get("_gen") as RefCounted).alternativas_para(int(s["id"])) as Array).has(zz):
			sz = int(s["id"])
	_ui.call("_accion_sala", sz, "puzle", zz)
	await _asentar()
	var puesta_zz: bool = String(((_ui.get("_mapa") as Dictionary)["puzles"] as Dictionary).get(sz, "")) == zz
	_ui.set("_sala_sel", sz)
	_ui.call("_refrescar_sala")
	sel = _ui.get("_sel_espejo")
	_ok(puesta_zz and sel.disabled and sel.tooltip_text.contains("espejo no"), "con una plantilla que no se refleja (`; espejo no`) el control queda apagado y dice por qué (sala %d)" % sz,
		"puesta %s · %s · avisos %s · par %s" % [str(puesta_zz), sel.tooltip_text, str((_ui.get("_mapa") as Dictionary)["avisos"]), JSON.stringify(_ui.get("_par"))])
	_ok(_textos_de(_ui.get("_panel_sala")).contains("Abrir en el editor de plantillas"), "…y el panel ofrece «Abrir en el editor de plantillas»")
	_ui.call("_accion_sala", sz, "quitar_puzle")
	await _asentar()
	# 3 · DIFICULTAD del reparto: 2..2 con «solo con dificultad» → solo la temporal (la única con `; dificultad 2`); 3..3 → ninguna; 1..5 sin «solo» → sin claves.
	await _limpiar({"algoritmo": "salas", "semilla": 21, "ancho": 64, "alto": 52, "nombre": "PruebaUI", "v": 2, "enemigos": 1.5, "puzles": 2, "charcas": 30, "solo_aceptados": false})
	var sin_filtro: int = ((_ui.get("_mapa") as Dictionary)["puzles"] as Dictionary).size()
	_ui.call("_poner_dificultad", 2, 2, true)
	await _asentar()
	var pz2: Dictionary = (_ui.get("_mapa") as Dictionary)["puzles"]
	var todas_2: bool = not pz2.is_empty()
	for k in pz2:
		todas_2 = todas_2 and int(Catalogo.todos().get(String(pz2[k]), {}).get("dificultad", 0)) == 2
	_ok(todas_2 and var_to_str((_ui.get("_par") as Dictionary).get("dificultad")) == var_to_str([2, 2]), "dificultad 2-2 «solo con dificultad»: el reparto solo pone plantillas de dificultad 2 (%s; sin filtro, %d)" % [str(pz2.values()), sin_filtro],
		str((_ui.get("_mapa") as Dictionary)["avisos"]))
	# 10/12: la dificultad «vacía» se busca en el catálogo (antes se suponía la 3, que ya tienen varias plantillas): la primera de 1..5 que ninguna plantilla lleva.
	var d_vacia: int = 0
	for d in range(5, 0, -1):
		var hay: bool = false
		for cid in Catalogo.todos():
			hay = hay or int(Catalogo.todos()[cid].get("dificultad", 0)) == d
		if not hay:
			d_vacia = d
			break
	if d_vacia > 0:
		_ui.call("_poner_dificultad", d_vacia, d_vacia, true)
		await _asentar()
		_ok(((_ui.get("_mapa") as Dictionary)["puzles"] as Dictionary).is_empty(), "dificultad %d-%d «solo con dificultad»: ninguna plantilla la tiene, el reparto no pone ninguna" % [d_vacia, d_vacia])
	else:
		_ok(true, "todas las dificultades 1..5 tienen plantillas: no hay una «vacía» que probar (se prueba el filtro 2-2 de arriba)")
	_ui.call("_poner_dificultad", 1, 5, false)
	await _asentar()
	_ok(not (_ui.get("_par") as Dictionary).has("dificultad") and not (_ui.get("_par") as Dictionary).has("solo_con_dificultad") and ((_ui.get("_mapa") as Dictionary)["puzles"] as Dictionary).size() == sin_filtro,
		"de 1 a 5 sin «solo»: sin filtro (las claves se quitan y el reparto vuelve a ser el de antes)")
	# 3/12 (paso 2): la dificultad del reparto sigue en la pestaña (plegado de abajo); las acciones del catálogo, en el menú «⋯» de la biblioteca.
	var acc_menu: PackedStringArray = PackedStringArray()
	_textos_visibles((_ui.get("_biblio").get("_menu") as MenuButton).get_popup(), acc_menu)
	var menu_cat: String = "\n".join(acc_menu)
	_ok(_textos_de(_ui.get("_lista_puzles")).contains("DIFICULTAD DEL REPARTO") and menu_cat.contains("Comprobar plantillas") and menu_cat.contains("Nueva plantilla…") and menu_cat.contains("Recargar catálogo")
		and menu_cat.contains("editor de plantillas"), "la pestaña Biblioteca tiene la dificultad del reparto; su menú «⋯», recargar, «Nueva plantilla…», «Comprobar plantillas» y abrir en el editor")
	await _editor_de_plantillas(zz, ruta_zz)
	await _comprobar_desde_ui()
	_borrar_zz(zz)
	_ok(not FileAccess.file_exists(ruta_zz) and not Catalogo.todos().has(zz), "las plantillas temporales, sus copias y el nivel de prueba se han borrado")
	_regenerar_niveles()


# --- fase 4 (3/12): «Regenerar niveles…» y los lotes al exportar ---

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


## Las huellas (fecha y tamaño) de todo lo que hay en las carpetas de niveles y de lotes: para ver que «comprobar» no escribe nada.
func _huellas() -> Dictionary:
	var h: Dictionary = {}
	for carpeta in [Exportador.DIR_MAPAS, Exportador.DIR_ESCENAS, "res://herramientas/generador_mapas/lotes/"]:
		for f in DirAccess.get_files_at(String(carpeta)):
			var r: String = String(carpeta) + f
			h[r] = "%d|%d" % [FileAccess.get_modified_time(r), FileAccess.get_file_as_bytes(r).size()]
	return h


func _borrar_nivel_tmp(nombre: String) -> void:
	for carpeta in [Exportador.DIR_MAPAS, Exportador.DIR_ESCENAS, Lotes.dir_copias()]:
		if not DirAccess.dir_exists_absolute(String(carpeta)):
			continue
		for f in DirAccess.get_files_at(String(carpeta)):
			if String(f).begins_with(nombre) or String(f).begins_with("Prueba" + nombre):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(String(carpeta) + f))


func _regenerar_niveles() -> void:
	var tmp: String = "TmpRegen%d" % OS.get_process_id()
	_borrar_nivel_tmp(tmp)
	var m: Dictionary = Generador.new().generar({"algoritmo": "salas", "semilla": 3, "ancho": 30, "alto": 26, "nombre": tmp, "v": 2})
	var ex: Dictionary = Exportador.exportar(m)
	var ruta: String = Exportador.ruta_mapa(tmp)
	_ok(bool(ex["ok"]), "fase 4: nivel temporal %s exportado" % tmp, String(ex.get("error", "")))
	# Un retoque «a mano» del .txt que el generador no reproduce: al regenerarlo, cambia.
	var lineas: PackedStringArray = FileAccess.get_file_as_string(ruta).split("\n")
	for i in range(1, lineas.size()):
		if lineas[i].begins_with(";"):
			break
		var k: int = lineas[i].find(".")
		if k >= 0:
			lineas[i] = lineas[i].substr(0, k) + "#" + lineas[i].substr(k + 1)
			break
	_escribir(ruta, "\n".join(lineas))
	var tocado: String = FileAccess.get_file_as_string(ruta)
	_ui.call("_abrir_regenerar")
	var antes: Dictionary = _huellas()
	var lotes: PackedStringArray = Lotes.lotes()
	var de_lote: Array = []
	if not lotes.is_empty():
		for e in Lotes.leer_lote(lotes[0]).get("niveles", []):
			if de_lote.size() < 2:
				de_lote.append(String(e["nombre"]))
		var r1: Dictionary = _ui.call("_regen_comprobar_ya", lotes[0], de_lote)
		_ok((r1["niveles"] as Array).size() == de_lote.size() and var_to_str(_huellas()) == var_to_str(antes), "«Regenerar niveles…» en modo COMPROBAR sobre el lote «%s» (%s): da su estado y no escribe nada (huellas iguales)" % [lotes[0], ", ".join(PackedStringArray(de_lote))])
	var r2: Dictionary = _ui.call("_regen_comprobar_ya", "", [tmp])
	var est: String = String(((r2["niveles"] as Array)[0] as Dictionary).get("estado", "")) if not (r2["niveles"] as Array).is_empty() else ""
	_ok(est == "cambia" and FileAccess.get_file_as_string(ruta) == tocado and var_to_str(_huellas()) == var_to_str(antes), "el nivel temporal retocado sale «cambia» (con su resumen) y sigue sin escribirse nada")
	var lista: VBoxContainer = _ui.get("_regen_lista")
	var cb: CheckBox = null
	for c in lista.find_children("*", "CheckBox", true, false):
		if String((c as CheckBox).get_meta("nivel", "")) == tmp:
			cb = c
	_ok(cb != null and not cb.button_pressed and _textos_de(lista).contains("cambia"), "la tabla lo enseña con su estado, SIN marcar")
	if cb == null:
		_borrar_nivel_tmp(tmp)
		return
	cb.button_pressed = true
	_ui.call("_pedir_escribir_marcados")
	var dlg: ConfirmationDialog = _ui.get("_regen_confirmar")
	_ok(dlg.dialog_text.contains("1 nivel") and dlg.dialog_text.contains("copias_niveles"), "«Escribir los marcados» pide confirmación: cuántos y dónde queda la copia («%s»)" % dlg.dialog_text.split("\n")[0])
	dlg.hide()
	var w: Dictionary = _ui.call("_escribir_marcados")
	var copia: bool = false
	for f in DirAccess.get_files_at(Lotes.dir_copias()):
		copia = copia or String(f).begins_with(tmp)
	_ok((w["errores"] as Array).is_empty() and FileAccess.get_file_as_string(ruta) != tocado and copia, "…y al aceptar escribe el nivel y deja copia del anterior en %s" % Lotes.dir_copias(), str(w["errores"]))
	_ok(not (_ui.call("_mapas_abribles") as PackedStringArray).has(tmp), "«Abrir mapa generado» no lista el nivel temporal")
	# (7) Al exportar: un nivel de un lote dice qué haría el lote; uno suelto, nada.
	if not de_lote.is_empty():
		var aviso: String = _ui.call("_aviso_lote", String(de_lote[0]))
		_ok(aviso.contains("lote «%s»" % lotes[0]),"al exportar un nivel del lote «%s» se dice en la barra qué haría el lote con él (%s)" % [lotes[0], String((_ui.get("_ultimo_lote") as Dictionary).get("estado", "?"))])
	_ok(String(_ui.call("_aviso_lote", tmp)) == "", "…y nada si el nivel no es de ningún lote")
	_borrar_nivel_tmp(tmp)
	_ok(not FileAccess.file_exists(ruta), "el nivel temporal y sus copias se han borrado")


func _editor_de_plantillas(zz: String, ruta_zz: String) -> void:
	var ed: Node = _ui.get("_editor_pl")
	var codigo: CodeEdit = ed.get("codigo")
	_ok(bool(_ui.call("_editar_plantilla", zz)) and (ed as Control).visible and not (_ui.get("_cuerpo") as Control).visible, "«Editar plantilla» abre el editor en lugar del mapa")
	_ok(codigo.text == FileAccess.get_file_as_string(ruta_zz) and not bool(ed.call("hay_cambios")), "…con el texto del archivo, sin cambios")
	var info: Dictionary = (ed.get("mapa") as Dictionary).get("plantilla", {})
	_ok(String(info.get("error", "x")) == "" and (ed.get("sitio") as Vector2i).x >= 0, "la vista previa monta la plantilla en un mapa de prueba y se sabe dónde ha caído (%s)" % str(ed.get("sitio")), String(info.get("error", "")))
	# Hallazgos en vivo: con un error escrito, tras el retraso, sale en la lista y su línea se marca.
	var bien: String = codigo.text
	codigo.text = bien.replace("; tipo premio", "; tipo raro")
	codigo.text_changed.emit()
	await create_timer(0.5).timeout
	var lista: ItemList = ed.get("lista_hall")
	var i_err: int = -1
	for i in range(lista.item_count):
		if lista.get_item_text(i).contains("raro") and i_err < 0:
			i_err = i
	var n_tipo: int = 3
	_ok(i_err >= 0 and lista.get_item_text(i_err).begins_with("✖") and codigo.get_line_gutter_text(n_tipo - 1, int(ed.get("_gutter"))) == "✖",
		"al escribir `; tipo raro`, tras el retraso sale «✖ línea 3…» en los hallazgos y la línea queda marcada en el margen")
	lista.item_selected.emit(i_err)
	_ok(codigo.get_caret_line() == n_tipo - 1, "un clic en el hallazgo lleva a su línea")
	var antes_t: int = FileAccess.get_modified_time(ruta_zz)
	var r_mal: String = ed.call("guardar")
	_ok(r_mal.begins_with("NO se guarda") and FileAccess.get_file_as_string(ruta_zz) == bien and FileAccess.get_modified_time(ruta_zz) == antes_t, "«Guardar» con errores no escribe y dice por qué («%s»)" % r_mal.left(80))
	codigo.text = bien
	ed.call("refrescar_ya")
	# Pinceles: «#» sobre la casilla (1, 1) del texto.
	ed.call("elegir_pincel", "#")
	var c11: Vector2i = ed.call("casilla_en_mapa", Vector2i(1, 1))
	var filas_m: PackedStringArray = (ed.get("mapa") as Dictionary)["filas"]
	var era: String = filas_m[c11.y][c11.x] if c11.x >= 0 else "?"
	ed.call("pintar", c11)
	_ok(era == "." and _fila_texto(ed, 1) == ".#...." and _fila_texto(ed, 0) == "......", "el pincel «# Pared» sobre la casilla (1, 1) de la vista cambia esa letra del plano en el texto («%s»)" % _fila_texto(ed, 1))
	codigo.text = bien.replace("; espejo no", "; espejo si")
	ed.call("refrescar_ya")
	var cb: CheckBox = ed.get("cb_reflejada")
	cb.button_pressed = true
	await _frames(1)
	var info_r: Dictionary = (ed.get("mapa") as Dictionary).get("plantilla", {})
	var s_r: Vector2i = ed.get("sitio")
	# Reflejada, el charco de abajo (x = 3 del texto) se ve en la columna 2 de la plantilla: lo comprobamos en el MAPA, no con la cuenta del editor.
	var fm: PackedStringArray = (ed.get("mapa") as Dictionary)["filas"]
	var hueco_visto: bool = s_r.x >= 0 and fm[s_r.y + 4][s_r.x + 2] == "~" and fm[s_r.y + 4][s_r.x + 3] != "~" and fm[s_r.y + 2][s_r.x + 3] == "T"
	_ok(bool(info_r.get("espejo", false)) and hueco_visto, "«Reflejada»: la vista previa sale en espejo (el charco de x = 3 del texto se ve en la columna 2 y el brasero de x = 2, en la 3)")
	ed.call("elegir_pincel", "~")
	var c41: Vector2i = ed.call("casilla_en_mapa", Vector2i(4, 1))
	ed.call("pintar", c41)
	_ok(c41 == s_r + Vector2i(1, 1) and _fila_texto(ed, 1) == "....~.", "pintar agua sobre la vista REFLEJADA (columna 1) cambia la casilla espejo del texto, (4, 1) («%s»)" % _fila_texto(ed, 1))
	ed.call("elegir_pincel", "borrar")
	ed.call("pintar", ed.call("casilla_en_mapa", Vector2i(4, 3)))
	_ok(_fila_texto(ed, 3) == ".... .", "«Borrar» pone un espacio («no tocar»)")
	# Clic sin pincel sobre la pieza: selecciona su línea.
	cb.button_pressed = false
	codigo.text = bien
	ed.call("refrescar_ya")
	ed.call("elegir_pincel", "")
	var n_blq: int = int(ed.call("elegir_en", ed.call("casilla_en_mapa", Vector2i(4, 2))))
	_ok(n_blq > 0 and codigo.get_line(n_blq - 1).begins_with("; pieza blq") and codigo.get_caret_line() == n_blq - 1, "sin pincel, un clic sobre la pieza de la vista previa selecciona su línea `; pieza` (línea %d)" % n_blq)
	# Guardar sin errores: escribe, hace copia, recarga el catálogo y regenera el mapa.
	codigo.text = bien.replace("Prueba de la interfaz (temporal)", "Prueba guardada")
	ed.call("refrescar_ya")
	_ui.set("_sucio", false)
	var r_bien: String = ed.call("guardar")
	var copias: int = 0
	for f in DirAccess.get_files_at(DIR_COPIAS_PL):
		copias += 1 if String(f).begins_with(zz) else 0
	_ok(r_bien == "" and FileAccess.get_file_as_string(ruta_zz) == codigo.text and String(Catalogo.todos()[zz]["titulo"]) == "Prueba guardada" and copias >= 1 and bool(_ui.get("_sucio")),
		"«Guardar» sin errores escribe, deja copia, recarga el catálogo y pide regenerar el mapa", r_bien)
	await _asentar()
	# «Probar esta plantilla»: prepara el nivel temporal y no toca nada más.
	var t_zz: int = FileAccess.get_modified_time(ruta_zz)
	var real: String = Exportador.ruta_mapa("PruebaUI")
	var real_t: int = FileAccess.get_modified_time(real) if FileAccess.file_exists(real) else 0
	var rp: Dictionary = ed.call("preparar_prueba")
	var nombre_p: String = String(rp.get("nombre", ""))
	_ok(bool(rp["ok"]) and FileAccess.file_exists(String(rp["mapa"])) and FileAccess.file_exists(String(rp["escena"])) and nombre_p.begins_with("TmpPlantilla_"), "«Probar esta plantilla» prepara el nivel temporal %s (mapa y escena)" % nombre_p, String(rp.get("error", "")))
	_ok(FileAccess.get_modified_time(ruta_zz) == t_zz and (not FileAccess.file_exists(real) or FileAccess.get_modified_time(real) == real_t) and bool(_ui.call("_es_temporal_o_copia", nombre_p)) and not (_ui.call("_mapas_abribles") as PackedStringArray).has(nombre_p),
		"…sin tocar la plantilla ni el nivel real, y «Abrir» no lo lista")
	EditorPlantilla.borrar_temporales()
	_ok(not FileAccess.file_exists(String(rp.get("mapa", "x"))) and not FileAccess.file_exists(String(rp.get("escena", "x"))), "`borrar_temporales` (al cerrar la herramienta) quita ese nivel")
	# «Guardar como nueva…»: no pisa una que existe; con un id nuevo, la crea.
	var r_como_mal: String = ed.call("guardar_como", zz)
	var zz_b: String = zz + "_b"
	var r_como: String = ed.call("guardar_como", zz_b)
	_ok(r_como_mal.contains("ya hay") and r_como == "" and FileAccess.file_exists(Catalogo.carpeta + zz_b + ".txt") and Catalogo.todos().has(zz_b) and codigo.text.contains("; catalogo " + zz_b) and String(ed.get("id")) == zz_b,
		"«Guardar como nueva…» no pisa una que existe y con otro id la crea (y el editor sigue con la nueva)", "%s | %s" % [r_como_mal, r_como])
	# «Nueva plantilla…»: cabecera correcta y plano de 7 × 7; sin errores; aún sin guardar.
	var zz_c: String = zz + "_c"
	_ok(bool(_ui.call("_nueva_plantilla", zz_c)), "«Nueva plantilla…» la abre en el editor")
	var t_nueva: String = codigo.text
	var plano7: bool = (ed.call("lineas_del_plano") as Array).size() == 7
	for y in range(7):
		plano7 = plano7 and _fila_texto(ed, y) == "......."
	_ok(t_nueva.contains("; catalogo " + zz_c) and t_nueva.contains("; titulo ") and t_nueva.contains("; tipo premio") and t_nueva.contains("; validacion pendiente") and plano7
		and (ed.call("errores") as PackedStringArray).is_empty() and bool(ed.call("hay_cambios")) and not FileAccess.file_exists(Catalogo.carpeta + zz_c + ".txt"),
		"…con `; catalogo`, `; titulo`, `; tipo`, `; validacion pendiente` y un plano de 7 × 7, sin errores y sin escribir nada todavía")
	_ok(String(ed.call("empezar_nueva", zz)).contains("ya hay") and String(ed.get("id")) == zz_c, "no deja crear una nueva con el id de una que existe (y el editor sigue como estaba)")
	# «Volver al mapa» con cambios sin guardar: pregunta; al aceptar, vuelve.
	ed.call("pedir_cerrar")
	var dlg: ConfirmationDialog = ed.get("_dlg_salir")
	_ok((ed as Control).visible and dlg.dialog_text.contains("sin guardar"), "«Volver al mapa» con cambios sin guardar pregunta antes («%s»)" % dlg.dialog_text.split("\n")[0])
	dlg.confirmed.emit()
	dlg.hide()
	_ok(not (ed as Control).visible and (_ui.get("_cuerpo") as Control).visible and (_ui.get("_pie") as Control).visible, "al aceptar, vuelve al mapa")


## «Comprobar plantillas» da lo mismo que herramientas/comprobar_plantillas.gd, lanzado como otro proceso de verdad.
func _comprobar_desde_ui() -> void:
	var r: Dictionary = _ui.call("_comprobar_plantillas")
	var c: Dictionary = r["cuenta"]
	var mio: String = "%d plantillas, %d ERROR, %d AVISO, %d NOTA" % [int(r["n"]), int(c["ERROR"]), int(c["AVISO"]), int(c["NOTA"])]
	var salida: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://herramientas/comprobar_plantillas.gd"], salida, true)
	var suyo: String = ""
	for bloque in salida:
		for l in String(bloque).split("\n"):
			if l.begins_with("--- ") and l.contains(" plantillas, "):
				suyo = l.substr(4, l.find(" (") - 4)
	_ok(suyo != "" and suyo == mio, "«Comprobar plantillas» da el mismo recuento que el script de consola («%s»)" % mio, "script: «%s»" % suyo)
	var lista: VBoxContainer = _ui.get("_lista_comprobar")
	var boton: Button = null
	for b in lista.find_children("*", "Button", true, false):
		if (b as Button).text == "Abrir en el editor" and boton == null:
			boton = b
	_ok(boton != null and _textos_de(lista).contains("ERROR"), "…con los hallazgos agrupados por plantilla y «Abrir en el editor» en cada uno")
	if boton != null:
		boton.pressed.emit()
		var ed: Control = _ui.get("_editor_pl")
		_ok(ed.visible and Catalogo.todos().has(String(ed.get("id"))), "«Abrir en el editor» abre esa plantilla («%s»)" % String(ed.get("id")))
		ed.call("pedir_cerrar")
		if ed.visible:
			(ed.get("_dlg_salir") as ConfirmationDialog).confirmed.emit()


# =====================================================================================================================
#  Pasos 1 y 1b (3/12, docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md): un nombre por cosa, controles que no mienten, la ficha, la leyenda y los iconos
#  Sin ventana no se ve la ficha dibujada ni la leyenda (ver herramientas/captura_generador_ficha.gd); sí su texto, su sitio y cuándo sale.
# =====================================================================================================================

## Todo el texto que puede leer Pablo en un nodo y lo que cuelga de él (también lo oculto: pestañas, menús, diálogos, ayudas).
func _textos_visibles(n: Node, acc: PackedStringArray) -> void:
	if n is Label:
		acc.append((n as Label).text)
	if n is Button:
		acc.append((n as Button).text)
	if n is Control:
		acc.append((n as Control).tooltip_text)
	if n is LineEdit:
		acc.append((n as LineEdit).placeholder_text)
	if n is RichTextLabel:
		acc.append((n as RichTextLabel).get_parsed_text())
	if n is PopupMenu:
		for i in (n as PopupMenu).item_count:
			acc.append((n as PopupMenu).get_item_text(i))
			acc.append((n as PopupMenu).get_item_tooltip(i))
	if n is OptionButton:
		for i in (n as OptionButton).item_count:
			acc.append((n as OptionButton).get_item_text(i))
			acc.append((n as OptionButton).get_item_tooltip(i))
	if n is ItemList:
		for i in (n as ItemList).item_count:
			acc.append((n as ItemList).get_item_text(i))
			acc.append((n as ItemList).get_item_tooltip(i))
	if n is AcceptDialog:
		acc.append((n as AcceptDialog).dialog_text)
		acc.append((n as AcceptDialog).title)
	if n is TabContainer:
		for i in (n as TabContainer).get_tab_count():
			acc.append((n as TabContainer).get_tab_title(i))
	for h in n.get_children(true):
		_textos_visibles(h, acc)


## Los textos de la interfaz que dicen «nodo», «Sala libre» o «Plano libre» (lo que el paso 1 quita).
func _textos_prohibidos(cuando: String) -> PackedStringArray:
	var acc: PackedStringArray = PackedStringArray()
	_textos_visibles(_ui, acc)
	var re: RegEx = RegEx.create_from_string("(?i)\\bnodos?\\b")
	var mal: PackedStringArray = PackedStringArray()
	for t in acc:
		var b: String = t.to_lower()
		if re.search(t) != null or b.contains("sala libre") or b.contains("salas libres") or b.contains("plano libre") or b.contains("plano fijado"):
			mal.append("%s: «%s»" % [cuando, t.replace("\n", " ").substr(0, 120)])
	return mal


func _apagado(c: Control) -> bool:
	if c is SpinBox:
		return not (c as SpinBox).editable
	if c is LineEdit:
		return not (c as LineEdit).editable
	if c is BaseButton:
		return (c as BaseButton).disabled
	return false


func _paso1() -> void:
	# Sin ventana, la ventana de serie es tan estrecha que la vista y el lienzo se quedan con 0 píxeles de ancho: se agranda para poder medir dónde sale la ficha.
	root.get_window().size = Vector2i(1800, 1000)
	await _frames(4)
	await _limpiar({"algoritmo": "salas", "semilla": 21, "ancho": 52, "alto": 44, "nombre": "PruebaUI", "v": 2})
	var mal_textos: PackedStringArray = _textos_prohibidos("mapa de salas")
	# A · controles que la receta anula: encendidos sin receta; con receta, apagados, en gris y con la ayuda que dice por qué.
	var anulados: Array = ["tesoro", "llave", "barreras", "b_braseros", "b_placa", "b_puente", "b_precipicio", "salida_a"]
	var encendidos: bool = true
	for k in anulados:
		encendidos = encendidos and not _apagado(_control(k)) and String(_ui.call("motivo_anulado", k)) == ""
	_ok(encendidos, "paso 1: sin receta, tesoro, llave, barreras (y las cuatro de debajo) y salidas están encendidos")
	_poner_en_control(_control("algoritmo"), "recorrido")
	await _asentar()
	var mal_a: PackedStringArray = PackedStringArray()
	for k in anulados:
		var c: Control = _control(k)
		var et: Label = (_ui.get("_etiquetas") as Dictionary).get(k)
		if not _apagado(c) or not c.tooltip_text.begins_with("APAGADO: Con receta") or et == null or not et.has_theme_color_override("font_color"):
			mal_a.append("%s (apagado %s · ayuda «%s»)" % [k, str(_apagado(c)), c.tooltip_text.substr(0, 40)])
	_ok(mal_a.is_empty(), "paso 1: con receta, los %d campos que el motor ignora están apagados, en gris y con su motivo" % anulados.size(), "; ".join(mal_a))
	_ok(String(_control("tesoro").tooltip_text).contains("el tesoro lo pone su caja"), "…la ayuda del tesoro: «Con receta, el tesoro lo pone su caja…»")
	_ok(_apagado(_control("ancho")) and String(_control("ancho").tooltip_text).contains("Tamaño automático"), "…y con «Tamaño automático», el ancho y el alto también")
	_ok(not _apagado(_control("enemigos")) and not _apagado(_control("puzles")), "…los que sí cuentan con receta (enemigos, puzles repartidos solos) siguen encendidos")
	# B · un solo camino para cerrar el editor del recorrido: el de su cabecera. El de la pestaña Mapa solo abre.
	var ed: Control = _ui.get("_editor")
	var btn: Button = _ui.get("_btn_editar")
	_ok(ed.visible and btn.disabled and btn.tooltip_text.contains("Cerrar editor"), "paso 1: con el editor abierto, «Editar recorrido» está apagado y dice que se cierra desde su cabecera")
	btn.pressed.emit()
	await _frames(2)
	_ok(ed.visible, "…pulsarlo no lo cierra")
	ed.emit_signal("cerrar_pedido")
	await _frames(2)
	_ok(not ed.visible and not btn.disabled and btn.text == "Editar recorrido", "«Cerrar editor» (cabecera) lo cierra y el botón vuelve a abrir")
	btn.pressed.emit()
	await _frames(2)
	_ok(ed.visible, "…y «Editar recorrido» lo abre otra vez")
	# C · un error del motor que dice «nodo», dicho con «caja» en el editor (una caja de puzle con un filtro que no cumple nadie).
	var id_pz: String = String(ed.call("anadir_nodo", "puzle"))
	ed.call("cambiar_nodo", id_pz, "filtro", {"necesita": "fuego+agua+tierra+viento+rayo+hielo", "tipo": "combate"})
	await _asentar()
	await _asentar()
	var crudos: Array = []
	for x in (ed.call("validacion") as Dictionary)["culpables"]["lista"]:
		crudos.append(String(x["texto"]))
	var con_nodo: Array = crudos.filter(func(t: String) -> bool: return t.contains("nodo"))
	var lista: ItemList = ed.get("_lista_err")
	var dichos: String = ""
	for i in lista.item_count:
		dichos += lista.get_item_text(i) + "\n"
	_ok(not con_nodo.is_empty(), "el motor da un error que dice «nodo» (%d de %d)" % [con_nodo.size(), crudos.size()], " | ".join(PackedStringArray(crudos)))
	_ok(not dichos.contains("nodo") and dichos.contains("caja"), "…y la lista del editor lo dice con «caja»", dichos.replace("\n", " | "))
	# D · la ficha del editor: sobre una caja y sobre una unión.
	ed.call("seleccionar_nada")
	await _frames(3)
	ed.call("encajar")
	await _frames(2)
	var lienzo: Control = ed.get("_lienzo")
	var p_caja: Vector2 = lienzo.call("a_pantalla", ed.call("pos_de", "inicio"))
	var f_caja: String = String(ed.call("describir_lienzo", p_caja))
	_ok(f_caja.begins_with("Entrada · Inicio") and f_caja.ends_with("caja «inicio»") and f_caja.contains("— «"), "paso 1b: la ficha de una caja dice su tipo, sus uniones con su cierre y su nombre corto", f_caja.replace("\n", " | "))
	var p_pz: Vector2 = lienzo.call("a_pantalla", ed.call("pos_de", id_pz))
	var f_pz: String = String(ed.call("describir_lienzo", p_pz))
	_ok(f_pz.contains("puzle por filtro") and f_pz.contains("✖") and not f_pz.contains("nodo"), "…la de una caja con error dice su filtro y su error (con «caja»)", f_pz.replace("\n", " | "))
	var p_u: Vector2 = lienzo.call("a_pantalla", ed.call("_medio_union", 0))
	var f_u: String = String(ed.call("describir_lienzo", p_u))
	_ok(f_u.begins_with("Unión «") and f_u.contains("cierre:"), "…y la de una unión, su cierre", f_u.replace("\n", " | "))
	var ficha_ed: Control = lienzo.get("ficha")
	_ok(bool(ficha_ed.call("mostrar", p_caja)) and Rect2(Vector2.ZERO, lienzo.size).encloses(ficha_ed.call("rect")) and not (ficha_ed.call("rect") as Rect2).intersects(ed.call("zona_lienzo", p_caja)),
		"…y sale dentro del lienzo, sin tapar la caja", "ficha %s · caja %s · lienzo %s" % [str(ficha_ed.call("rect")), str(ed.call("zona_lienzo", p_caja)), str(lienzo.size)])
	ficha_ed.call("fuera")
	ed.call("seleccionar_nodo", id_pz)
	mal_textos.append_array(_textos_prohibidos("recorrido con una caja elegida"))
	ed.call("seleccionar_union", 0)
	mal_textos.append_array(_textos_prohibidos("recorrido con una unión elegida"))
	var resumen: String = (_ui.get("_resumen") as RichTextLabel).get_parsed_text()
	_ok(not resumen.contains("nodo"), "el resumen del mapa dice los errores del motor sin «nodo»", resumen.substr(0, 200))
	# E · lo del estilo: las paredes de cueva solo con estilo cueva; las de ruinas, solo con ruinas.
	await _limpiar({"algoritmo": "salas", "semilla": 21, "ancho": 52, "alto": 44, "nombre": "PruebaUI", "v": 2, "estilo": "cueva"})
	var fila_paredes: Control = _control("paredes").get_parent()
	var fila_ruinas: Control = _control("ruinas_interior").get_parent()
	var con_cueva: bool = fila_paredes.visible and not fila_ruinas.visible
	_poner_en_control(_control("estilo"), "ruinas")
	await _asentar()
	_ok(con_cueva and not fila_paredes.visible and fila_ruinas.visible, "paso 1: «Paredes (cueva)» solo se ve con estilo cueva y las casillas de ruinas solo con ruinas")
	_poner_en_control(_control("estilo"), "cueva")
	await _asentar()
	# F · el resto de la interfaz, con una sala elegida y la leyenda abierta.
	var sa: int = _sala_con_enemigos()
	if sa >= 0:
		_ui.call("_al_clicar_sala", _centro(sa))
		await _asentar()
	_ui.call("_mostrar_leyenda", true)
	mal_textos.append_array(_textos_prohibidos("mapa con una sala elegida y la leyenda abierta"))
	_ui.call("_mostrar_leyenda", false)
	_ok(mal_textos.is_empty(), "paso 1: ningún texto de la interfaz (etiquetas, botones, ayudas, menús, listas, diálogos) dice «nodo», «Sala libre» ni «Plano libre/fijado»",
		" || ".join(mal_textos.slice(0, 8)))
	# G · los nombres paralelos del contenido.
	var rot: Dictionary = _ui.get("_rotulos")
	_ok(String(rot["puzles"]) == "Puzles repartidos solos" and String(rot["barreras"]) == "Pasos cerrados (barreras)" and String(rot["b_braseros"]) == "se abren con braseros"
		and String(rot["b_puente"]) == "pueden ser puentes" and String(rot["b_precipicio"]) == "pueden ser precipicios", "paso 1: el contenido con nombres paralelos («Puzles repartidos solos», «Pasos cerrados (barreras)», «· se abren con braseros»…)")


## Una casilla de una sala sin nada encima (ni objeto, ni puerta, ni pared): para la ficha de la sala.
func _casilla_de_sala(id: int) -> Vector2i:
	var m: Dictionary = _ui.get("_mapa")
	var ocup: Dictionary = {}
	for o in m["objetos"]:
		ocup[o["c"]] = true
	for pu in m["puertas"]:
		ocup[pu["c"]] = true
	var r: Rect2i = _sala(id)["rect"]
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c: Vector2i = Vector2i(x, y)
			if String(m["filas"][y])[x] == "." and not ocup.has(c) and int((_ui.get("_gen") as RefCounted).call("sala_en", c)) == id:
				return c
	return Vector2i(-1, -1)


func _objeto_donde(filtro: Callable) -> Dictionary:
	for o in (_ui.get("_mapa") as Dictionary)["objetos"]:
		if bool(filtro.call(o)):
			return o
	return {}


func _paso1b() -> void:
	# Un mapa con barrera (un puzle que abre una puerta), tesoro, charcas y enemigos: se prueban semillas hasta que haya una barrera con activador.
	var barrera: Dictionary = {}
	for sem in [21, 22, 23, 24, 25, 26, 27, 28]:
		await _limpiar({"algoritmo": "salas", "semilla": sem, "ancho": 60, "alto": 50, "nombre": "PruebaUI", "v": 2, "enemigos": 1.5, "puzles": 2, "barreras": 2,
			"b_braseros": true, "b_placa": true, "b_puente": false, "b_precipicio": false, "charcas": 60, "tesoro": true, "llave": true, "estilo": "cueva"})
		for en in (_ui.get("_mapa") as Dictionary)["enlaces"]:
			if String(en.get("de_id", "")).begins_with("cat") and not bool(en.get("aparece", false)) and (en["de"] as Vector2i).x >= 0:
				barrera = en
		if not barrera.is_empty():
			break
	_ok(not barrera.is_empty(), "paso 1b: hay un mapa con una barrera que abre la pieza de un puzle")
	var m: Dictionary = _ui.get("_mapa")
	var gen: RefCounted = _ui.get("_gen")
	# 1 · un enemigo automático.
	var en_auto: Dictionary = _objeto_donde(func(o: Dictionary) -> bool: return (["guerrero", "arquero"].has(String(o["tipo"])) and not o.has("anadido") and int(gen.call("sala_en", o["c"])) >= 0
		and not String(o.get("id", "")).begins_with("cat")))
	var c_auto: Vector2i = en_auto.get("c", Vector2i(-1, -1))
	var d: Dictionary = _ui.call("describir_en", c_auto)
	_ok(String(d["clase"]) == "objeto" and String(d["nombre"]).begins_with("Goblin") and String(d["origen"]) == "automatico" and int(d["sala"]) == int(gen.call("sala_en", c_auto)),
		"paso 1b: un goblin automático: objeto «%s», sala %d, «%s»" % [String(d["nombre"]), int(d["sala"]), String(d["origen_dicho"])])
	# 2 · uno añadido a mano (limo de agua: su variante sale de la línea de su pieza) y un cofre que aparece al vencer al goblin de arriba.
	var anad: Array = _ui.get("_anadidos")
	anad.append({"que": "enemigo", "tipo": "limo_agua", "c": _casilla_libre(30)})
	anad.append({"que": "cofre", "tipo": "comun", "premio": "", "c": _casilla_libre(45)})
	(_ui.get("_apariciones") as Array).append({"cofre": "a%d" % (anad.size() - 1), "enemigos": [String(_ui.call("_extremo_de", en_auto))]})
	_ui.set("_sucio", true)
	await _asentar()
	var limo: Dictionary = _objeto_donde(func(o: Dictionary) -> bool: return o.has("anadido") and String(o["tipo"]) == "limo")
	d = _ui.call("describir_en", limo.get("c", Vector2i(-1, -1)))
	_ok(String(d["nombre"]) == "Lesma de agua" and String(d["icono"]) == "limo_agua" and String(d["origen"]) == "mano" and String(d["origen_dicho"]).contains("añadido"),
		"…un limo de agua añadido a mano: «%s», icono «%s», «%s»" % [String(d["nombre"]), String(d["icono"]), String(d["origen_dicho"])])
	var cofre: Dictionary = _objeto_donde(func(o: Dictionary) -> bool: return o.has("anadido") and String(o["tipo"]) == "cofre_comun")
	d = _ui.call("describir_en", cofre.get("c", Vector2i(-1, -1)))
	var enl: String = " | ".join(d["enlaces"])
	_ok(String(d["nombre"]).begins_with("Cofre común · premio:") and enl.contains("aparece al vencer a: goblin") and enl.contains("de la sala %d" % int(gen.call("sala_en", c_auto))),
		"…un cofre que aparece al vencer: «%s» · %s" % [String(d["nombre"]), enl])
	d = _ui.call("describir_en", c_auto)
	_ok(" | ".join(d["enlaces"]).contains("al vencerlo aparece: cofre común"), "…y el goblin lo dice al revés: %s" % " | ".join(d["enlaces"]))
	# 3 · uno movido a mano.
	var en_mov: Dictionary = _objeto_donde(func(o: Dictionary) -> bool: return (["guerrero", "arquero"].has(String(o["tipo"])) and not o.has("anadido") and o["c"] != c_auto
		and not String(o.get("id", "")).begins_with("cat")))
	var c0: Vector2i = en_mov.get("c", Vector2i(-1, -1))
	_ui.call("_mover_elemento", c0, c0 + Vector2i(1, 0))
	await _asentar()
	var c_mov: Vector2i = (_ui.get("_movidos") as Dictionary).get(c0, Vector2i(-1, -1))
	d = _ui.call("describir_en", c_mov)
	_ok(c_mov.x >= 0 and String(d["origen"]) == "mano" and String(d["origen_dicho"]).contains("movido") and String(d["origen_dicho"]).contains("(%d, %d)" % [c0.x, c0.y]),
		"…un goblin movido a mano: «%s»" % String(d["origen_dicho"]))
	# 4 · la pieza de un puzle que abre una barrera, y la barrera.
	m = _ui.get("_mapa")
	for en in m["enlaces"]:
		if String(en.get("a_id", "")) == String(barrera.get("a_id", "")):
			barrera = en
	d = _ui.call("describir_en", barrera.get("de", Vector2i(-1, -1)))
	enl = " | ".join(d["enlaces"])
	_ok(String(d["nombre"]).begins_with("Puzle: ") and String(d["nombre"]).contains("pieza «") and enl.contains("abre: ") and String(d["origen"]) == "automatico",
		"…la pieza activadora de un puzle: «%s» · %s · %s" % [String(d["nombre"]), enl, String(d["origen_dicho"])])
	d = _ui.call("describir_en", barrera.get("a", Vector2i(-1, -1)))
	enl = " | ".join(d["enlaces"])
	_ok(String(d["clase"]) == "cierre" and enl.contains("la abre: ") and enl.contains("de la sala %d" % int(_ui.call("sala_de_casilla", barrera["de"]))), "…y la barrera: «%s» · %s" % [String(d["nombre"]), enl])
	# 5 · una sala con papel (el tesoro) y una sala fijada.
	var s_tes: int = -1
	for s in m["salas"]:
		if String(s["rol"]) == "tesoro":
			s_tes = int(s["id"])
	var c_tes: Vector2i = _casilla_de_sala(s_tes) if s_tes >= 0 else Vector2i(-1, -1)
	d = _ui.call("describir_en", c_tes)
	var txt_tes: String = String(_ui.call("texto_ficha", d))
	_ok(String(d["clase"]) == "sala" and int(d["sala"]) == s_tes and String(d["papel"]) == "tesoro" and txt_tes.begins_with("Sala %d · tesoro" % s_tes) and txt_tes.contains("decide: automático"),
		"…la sala del tesoro: %s" % txt_tes.replace("\n", " | "))
	var s_fij: int = _sala_con_enemigos([s_tes])
	_ui.call("_accion_sala", s_fij, "fijar")
	await _asentar()
	d = _ui.call("describir_en", _casilla_de_sala(s_fij))
	var txt_fij: String = String(_ui.call("texto_ficha", d))
	_ok(bool(d["fijada"]) and String(d["origen"]) == "mano" and txt_fij.contains("fijada") and int(d["enemigos"]) > 0 and String(d["papel"]) == "sala corriente",
		"…una sala fijada: %s" % txt_fij.replace("\n", " | "))
	# 6 · el terreno: una pared, agua y una casilla pintada a mano.
	m = _ui.get("_mapa")
	var c_pared: Vector2i = Vector2i(-1, -1)
	var c_agua: Vector2i = Vector2i(-1, -1)
	var c_pasillo: Vector2i = Vector2i(-1, -1)
	var ocup: Dictionary = {}
	for o in m["objetos"]:
		ocup[o["c"]] = true
	for pu in m["puertas"]:
		ocup[pu["c"]] = true
	for y in range(2, int(m["alto"]) - 2):
		for x in range(2, int(m["ancho"]) - 2):
			var ch: String = String(m["filas"][y])[x]
			var cc: Vector2i = Vector2i(x, y)
			if ch == "#" and c_pared.x < 0 and int(gen.call("sala_en", cc)) < 0:
				c_pared = cc
			elif ch == "~" and c_agua.x < 0 and not ocup.has(cc):
				c_agua = cc
			elif (ch == "." or ch == "g") and c_pasillo.x < 0 and not ocup.has(cc) and int(gen.call("sala_en", cc)) < 0:
				c_pasillo = cc            # (con «Pintar terreno», los pasillos son de tierra pisada, `g`)
	d = _ui.call("describir_en", c_pared)
	_ok(String(d["clase"]) == "terreno" and String(d["terreno"]) == "pared" and not bool(d["pintada"]), "…una pared: «%s», %s" % [String(d["nombre"]), String(d["origen_dicho"])])
	d = _ui.call("describir_en", c_agua)
	_ok(c_agua.x >= 0 and String(d["terreno"]) == "agua honda" and not bool(d["pintada"]), "…una casilla de agua (de una charca): terreno «%s»" % String(d["terreno"]))
	(_ui.get("_retoques") as Dictionary)[c_pasillo] = "~"
	_ui.set("_sucio", true)
	await _asentar()
	d = _ui.call("describir_en", c_pasillo)
	var txt_p: String = String(_ui.call("texto_ficha", d))
	_ok(c_pasillo.x >= 0 and bool(d["pintada"]) and String(d["terreno"]) == "agua honda" and String(d["origen"]) == "mano" and txt_p.contains("pintada a mano"),
		"…una casilla pintada a mano: %s" % txt_p.replace("\n", " | "))
	# 7 · la línea de abajo dice lo mismo, en corto; y la ficha sale dentro de la vista, sin tapar la casilla, y al ratón quieto.
	_ui.call("_al_pasar", c_auto)
	var corto: String = String(_ui.call("texto_corto", _ui.call("describir_en", c_auto)))
	_ok(corto != "" and String((_ui.get("_bajo_cursor") as Label).text) == corto and corto.contains("Goblin"), "paso 1b: la línea de abajo usa la misma descripción, en corto («%s»)" % corto)
	var vista: Control = _ui.get("_vista")
	var ficha: Control = vista.get("ficha")
	var hecha: bool = bool(vista.call("mostrar_ficha_en", c_auto))
	var r_f: Rect2 = ficha.call("rect")
	var r_c: Rect2 = vista.call("rect_de_celda", c_auto)
	_ok(hecha and ficha.visible and Rect2(Vector2.ZERO, vista.size).encloses(r_f) and not r_f.intersects(r_c) and String(ficha.call("texto")) == String(_ui.call("texto_ficha", _ui.call("describir_en", c_auto))),
		"…la ficha sale con ese texto, dentro de la vista y sin tapar la casilla (ficha %s · casilla %s · vista %s)" % [str(r_f), str(r_c), str(vista.size)])
	ficha.call("fuera")
	var mov: InputEventMouseMotion = InputEventMouseMotion.new()
	mov.position = r_c.get_center()
	vista.call("_gui_input", mov)
	await _frames(1)
	var antes: bool = ficha.visible
	await create_timer(0.45).timeout
	await _frames(2)
	var despues: bool = ficha.visible
	vista.notification(Control.NOTIFICATION_MOUSE_EXIT)
	_ok(not antes and despues and not ficha.visible, "…sale tras ~250 ms con el ratón quieto (antes no: %s, después: %s) y se va al salir de la vista" % [str(antes), str(despues)])
	# 8 · la leyenda: plegada; con «?», solo lo que hay en el mapa.
	var panel: Control = _ui.get("_panel_leyenda")
	var cerrada: bool = not panel.visible
	_pulsar_menu(_ui.get("_menu_ver"), "Leyenda")
	await _frames(2)
	var g: Dictionary = _ui.call("leyenda_presente")
	var claves_mapa: Dictionary = {}
	for k in (_ui.get("_iconos_obj") as Array):
		claves_mapa[String(k)] = true
	var sobran: PackedStringArray = PackedStringArray()
	var listadas: Dictionary = {}
	for grupo in ["enemigos", "objetos", "cierres"]:
		for e in g[grupo]:
			if String(e["modo"]) == "icono":
				listadas[String(e["clave"])] = true
				if not claves_mapa.has(String(e["clave"])):
					sobran.append(String(e["clave"]))
	var faltan: PackedStringArray = PackedStringArray()
	for k in claves_mapa:
		if not listadas.has(k):
			faltan.append(String(k))
	var roles_mapa: Dictionary = {}
	for s in m["salas"]:
		roles_mapa["rol:" + String(s["rol"]) if (_ui.get_script().get_script_constant_map()["ROLES"] as Dictionary).has(String(s["rol"])) else "rol:"] = true
	for e in g["salas"]:
		if String(e["clave"]).begins_with("rol:") and not roles_mapa.has(String(e["clave"])):
			sobran.append(String(e["clave"]))
	var letras: String = "".join(PackedStringArray(m["filas"]))
	for e in g["terreno"]:
		var ch2: String = String(e["clave"]).substr(8)
		if not letras.contains(ch2) and ch2 != ".":
			sobran.append(String(e["clave"]))
	_ok(cerrada and panel.visible and sobran.is_empty() and faltan.is_empty() and not listadas.has("coca"),
		"paso 1b: la leyenda está plegada; con «?» lista SOLO lo que hay en el mapa (%d iconos, %d entradas de sala)" % [listadas.size(), (g["salas"] as Array).size()],
		"sobran: %s · faltan: %s" % [", ".join(sobran), ", ".join(faltan)])
	_ok(_textos_de(panel).contains("ENEMIGOS") and _textos_de(panel).contains("TERRENO"), "…agrupada (salas · enemigos · objetos · cierres · terreno)")
	_pulsar_menu(_ui.get("_menu_ver"), "Leyenda")
	await _frames(2)
	_ok(not panel.visible, "…y «?» otra vez la pliega")
	# 9 · los iconos: ninguna pareja de letra y color repetida (ni entre variantes) y ninguna letra del plano (g, v, #, c).
	var consts: Dictionary = _ui.get_script().get_script_constant_map()
	var todos: Dictionary = (consts["ICONOS"] as Dictionary).duplicate()
	todos.merge(consts["ICONOS_VARIANTES"])
	var vistos: Dictionary = {}
	var repes: PackedStringArray = PackedStringArray()
	var del_plano: PackedStringArray = PackedStringArray()
	for t in todos:
		var par_lc: String = "%s|%s" % [String(todos[t][0]), (todos[t][1] as Color).to_html(false)]
		if vistos.has(par_lc):
			repes.append("%s = %s" % [t, vistos[par_lc]])
		vistos[par_lc] = t
		if ["g", "v", "#", "c"].has(String(todos[t][0])):
			del_plano.append("%s «%s»" % [t, String(todos[t][0])])
	_ok(repes.is_empty() and del_plano.is_empty(), "paso 1b: %d iconos (con variantes): ninguno repite letra y color, y ninguno usa g, v, # ni c" % todos.size(), ", ".join(repes + del_plano))
	_ok(String(_ui.call("clave_icono", {"tipo": "verraco", "id": "x"})) == "verraco" and (consts["ICONOS_VARIANTES"] as Dictionary).has("verraco_madera") and (consts["ICONOS_VARIANTES"] as Dictionary).has("limo_brasa"),
		"…los dos jabalíes y los limos con costra tienen su variante")


# --- paso 2 (3/12): una sola biblioteca con filtros ---

const Biblioteca = preload("res://herramientas/generador_mapas/biblioteca.gd")
const Gen2 = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")


func _ids(l: Array) -> Array:
	return l.map(func(en: Dictionary) -> String: return String(en["id"]))


## Quita los valores con 0 (la biblioteca enseña «sin indicar» aunque nadie lo tenga) para comparar con `valores_de_faceta`.
func _sin_ceros(d: Dictionary) -> Dictionary:
	var r: Dictionary = {}
	for k in d:
		if int(d[k]) > 0:
			r[String(k)] = int(d[k])
	return r


## La foto de lo que hay puesto a mano y de los objetos del mapa (para comparar el camino de la biblioteca con el de antes).
func _huella_puesta() -> String:
	var f: Dictionary = _ui.call("_foto")
	return var_to_str([f["puzles"], f["anadidos"], _objetos()])


func _paso2() -> void:
	await _limpiar({"algoritmo": "salas", "semilla": 21, "ancho": 64, "alto": 52, "nombre": "PruebaUI", "v": 2, "enemigos": 1.5, "puzles": 2, "charcas": 30, "solo_aceptados": false})
	(_ui.get("_par") as Dictionary).erase("receta")
	_ui.set("_sala_sel", -1)
	_ui.set("_sucio", true)
	await _asentar()
	_ui.call("_refrescar_sala")
	var bib: Control = _ui.get("_biblio")
	var cat: Dictionary = Catalogo.todos()
	var niveles: Array = _ui.call("_niveles_juego")
	# 1 · lo lista TODO: catálogo + campamento + jefes + enemigos + cofres + barril + una salida por nivel.
	var total: int = cat.size() + 1 + Gen2.JEFES.size() + Gen2.ORDEN_ENEMIGOS.size() + Gen2.ORDEN_COFRES.size() + 1 + niveles.size()
	bib.call("poner_solo_kit", false)
	bib.call("poner_clases", [])
	bib.call("poner_busca", "")
	bib.set("filtro", {})
	bib.call("filtrar")
	_ok((bib.get("entradas") as Array).size() == total and (bib.call("visibles") as Array).size() == total,
		"paso 2: la biblioteca lista todo: %d = %d plantillas + campamento + %d jefes + %d enemigos + %d cofres + barril + %d salidas" % [total, cat.size(), Gen2.JEFES.size(), Gen2.ORDEN_ENEMIGOS.size(), Gen2.ORDEN_COFRES.size(), niveles.size()],
		str((bib.call("visibles") as Array).size()))
	# 2 · las facetas plegadas al empezar, y solo las de la clase elegida.
	var nueva: Control = Biblioteca.new()
	root.add_child(nueva)
	nueva.call("poner_catalogo", cat, niveles)
	var plegadas: bool = true
	for f in (nueva.get("_plegables") as Dictionary):
		plegadas = plegadas and bool(((nueva.get("_plegables") as Dictionary)[f] as FoldableContainer).folded)
	nueva.call("poner_clases", ["enemigo"])
	var vis_en: Array = nueva.call("facetas_visibles")
	nueva.call("poner_clases", ["puzle"])
	var vis_pz: Array = nueva.call("facetas_visibles")
	_ok(plegadas and (nueva.get("clases") as Array) == ["puzle"] and vis_en == ["familia", "bioma"] and vis_pz.has("elementos") and vis_pz.has("tipo") and not vis_en.has("tipo"),
		"al empezar: clase «Puzle», todas las facetas plegadas; con «Enemigo» solo familia y bioma; con «Puzle», también tipo, elementos…", "%s / %s" % [str(vis_en), str(vis_pz)])
	nueva.queue_free()
	# 3 · cada faceta: su recuento = `valores_de_faceta` (con puzle + lugar = todo el catálogo, sin «solo con el kit») y al marcar un valor quedan justo esas.
	bib.call("poner_clases", ["puzle", "lugar"])
	var rec: Dictionary = bib.call("recuentos")
	var mal_rec: PackedStringArray = PackedStringArray()
	var mal_fil: PackedStringArray = PackedStringArray()
	for f in ["tipo", "familia", "elementos", "bioma", "dificultad", "validacion", "solo_mano"]:
		var suyo: Dictionary = _sin_ceros(rec.get(f, {}))
		var del_cat: Dictionary = Catalogo.valores_de_faceta(f)
		if JSON.stringify(suyo, "", true) != JSON.stringify(_sin_ceros(del_cat), "", true):       # (claves ordenadas: el orden de llegada no cuenta)
			mal_rec.append("%s: %s ≠ %s" % [f, JSON.stringify(suyo, "", true), JSON.stringify(_sin_ceros(del_cat), "", true)])
		for v in suyo:
			bib.call("poner_filtro", f, [v])
			var quedan: Array = bib.call("visibles")
			var todas_pasan: bool = quedan.all(func(en: Dictionary) -> bool: return Catalogo.pasa_facetas(en["e"], {f: [v]}))
			if quedan.size() != int(suyo[v]) or not todas_pasan:
				mal_fil.append("%s=%s: %d (esperadas %d)" % [f, v, quedan.size(), int(suyo[v])])
			bib.call("poner_filtro", f, [])
	_ok(mal_rec.is_empty(), "las 7 facetas del catálogo cuentan lo mismo que `Catalogo.valores_de_faceta` (tipo, familia, elementos, bioma, dificultad, validación, solo a mano)", "; ".join(mal_rec))
	_ok(mal_fil.is_empty(), "…y marcar cualquiera de sus valores deja justo esas plantillas (y todas pasan `Catalogo.pasa_facetas`)", "; ".join(mal_fil))
	var t_sum: int = 0
	for v in (rec.get("tamano", {}) as Dictionary):
		t_sum += int(rec["tamano"][v])
	_ok(t_sum == cat.size(), "el tamaño (pequeño, mediano, grande) reparte todo el catálogo (%d)" % t_sum)
	# Los recuentos se actualizan al filtrar: con «Familia: braseros», el de elementos cuenta solo braseros.
	bib.call("poner_filtro", "familia", ["braseros"])
	var n_br: int = (bib.call("visibles") as Array).size()
	var fuego_br: int = int(((bib.call("recuentos") as Dictionary).get("elementos", {}) as Dictionary).get("fuego", 0))
	var fuego_esp: int = (bib.call("visibles") as Array).filter(func(en: Dictionary) -> bool: return ((en["v"] as Dictionary)["elementos"] as Array).has("fuego")).size()
	_ok(n_br > 0 and fuego_br == fuego_esp, "con «Familia: braseros» (%d) el chip «Fuego» cuenta solo los braseros con fuego (%d)" % [n_br, fuego_br])
	bib.call("poner_filtro", "familia", [])
	# 4 · «sin indicar» siempre sale y no esconde nada por defecto.
	var chips: Dictionary = bib.get("_chips")
	var sin_bioma: int = cat.keys().filter(func(cid: String) -> bool: return (cat[cid].get("bioma", []) as Array).is_empty()).size()
	var vistas_sin: int = (bib.call("visibles") as Array).filter(func(en: Dictionary) -> bool: return ((en["v"] as Dictionary)["bioma"] as Array).has(Catalogo.SIN_INDICAR)).size()
	_ok((chips["bioma"] as Dictionary).has(Catalogo.SIN_INDICAR) and (chips["dificultad"] as Dictionary).has(Catalogo.SIN_INDICAR) and sin_bioma > 0 and vistas_sin == sin_bioma
		and (bib.call("visibles") as Array).size() == cat.size(), "«sin indicar» sale en bioma y dificultad, y sin filtro no esconde nada (%d plantillas sin bioma, todas en la lista)" % sin_bioma)
	# 5 · la búsqueda: por título y por lo que pide.
	var con_pide: String = ""
	for cid in cat:
		if con_pide == "" and String(cat[cid].get("pide", "")).length() > 12 and not Catalogo.es_lugar(cat[cid]):
			con_pide = String(cid)
	var trozo_pide: String = String(cat[con_pide]["pide"]).substr(0, 12).to_lower()
	bib.call("poner_busca", trozo_pide)
	var por_pide: bool = _ids(bib.call("visibles")).has(con_pide)
	var trozo_tit: String = String(cat[con_pide]["titulo"]).to_upper()
	bib.call("poner_busca", trozo_tit)
	var por_tit: bool = _ids(bib.call("visibles")).has(con_pide)
	bib.call("poner_busca", "goblin con escudo")
	bib.call("poner_clases", [])
	var por_enemigo: bool = _ids(bib.call("visibles")).has("goblin_escudo")
	bib.call("poner_busca", "")
	_ok(por_pide and por_tit and por_enemigo, "la búsqueda encuentra «%s» por lo que pide («%s») y por su título (en mayúsculas), y un enemigo por su nombre" % [con_pide, trozo_pide])
	# 6 · recuerda el último filtro por clase.
	bib.call("poner_clases", ["puzle"])
	bib.call("poner_filtro", "familia", ["braseros"])
	bib.call("poner_clases", ["enemigo"])
	var en_enemigo: Dictionary = (bib.get("filtro") as Dictionary).duplicate()
	bib.call("poner_clases", ["puzle"])
	_ok(en_enemigo.is_empty() and var_to_str(bib.get("filtro")) == var_to_str({"familia": ["braseros"]}), "recuerda el filtro de cada clase (puzle: braseros; enemigo: ninguno)")
	bib.call("poner_filtro", "familia", [])
	bib.call("poner_solo_kit", true)
	# 7 · el pincel solo lleva herramientas.
	var pincel: OptionButton = _ui.get("_pincel")
	var metas: Array = []
	for i in pincel.item_count:
		metas.append(String(pincel.get_item_metadata(i)))
	# 3/12 (paso 3): «enlazar» y «mover» ya no son pinceles (son acciones del inspector): el pincel solo pinta terreno.
	_ok(metas == ["", "#", ".", "~", "g", "R", ",", "v", "borrar"], "el pincel ya no tiene entradas de plantilla ni «enlazar»/«mover»: %d (elegir, pared, suelo, agua, camino, losa, hierba, hierba alta, goma)" % metas.size(), str(metas))
	pincel.select(4)
	pincel.item_selected.emit(4)
	var cel_t: Vector2i = _casilla_libre(5)
	_ui.call("_al_pintar", cel_t)
	await _asentar()
	_ok(String((_ui.get("_retoques") as Dictionary).get(cel_t, "")) == "g", "el pincel «camino» pinta un retoque de terreno («g»)")
	(_ui.get("_retoques") as Dictionary).erase(cel_t)
	pincel.select(0)
	pincel.item_selected.emit(0)
	_ui.set("_sucio", true)
	await _asentar()
	# 8 · con sala: el orden es el de `alternativas_detalle` y las tres alternativas son sus tres primeros.
	var sa: int = _sala_con_enemigos()
	_ui.call("_al_clicar_sala", _centro(sa))
	await _frames(1)
	(_ui.get("_btn_elegir_pz") as Button).pressed.emit()
	var gen: RefCounted = _ui.get("_gen")
	var det: Array = gen.alternativas_detalle(sa)
	var esperado: Array = Biblioteca.orden_de_sala(det).map(func(d: Dictionary) -> String: return String(d["id"]))
	var visto: Array = _ids(bib.call("visibles"))
	var tres: Array = (_ui.call("_tres_alternativas", sa) as Array).map(func(d: Dictionary) -> String: return String(d["id"]))
	var alt_para: Array = (gen.alternativas_para(sa) as Array).slice(0, 3)
	var botones: Array = _ui.get("_btns_alt")
	var botones_bien: bool = botones.size() == tres.size()
	for i in range(mini(botones.size(), tres.size())):
		botones_bien = botones_bien and String((botones[i] as Button).text).contains(String(cat[tres[i]]["titulo"]))
	_ok(not esperado.is_empty() and visto == esperado, "con la sala %d elegida, «Elegir puzle…»: la lista (%d) sigue el orden de `alternativas_detalle` (las libres y luego las que usa otra sala)" % [sa, visto.size()],
		"%s ≠ %s" % [str(visto.slice(0, 5)), str(esperado.slice(0, 5))])
	_ok(tres == visto.slice(0, tres.size()) and tres == alt_para and botones_bien, "…y las tres alternativas del panel son sus tres primeros (%s) = `alternativas_para`" % str(tres))
	# 9 · poner desde la biblioteca = el camino de antes. Puzle (con sala): = «Otro puzle» (`_accion_sala`).
	var f0: Dictionary = _ui.call("_foto")
	var cid_p: String = ""
	for id in visto:
		if cid_p == "" and int(bib.call("usada_en", bib.call("entrada", id))) < 0 and String(((_ui.get("_mapa") as Dictionary)["puzles"] as Dictionary).get(sa, "")) != id:
			cid_p = String(id)
	bib.call("elegir", bib.call("entrada", cid_p))
	await _asentar()
	var por_bib: String = _huella_puesta()
	var recientes_ok: bool = (bib.get("recientes") as Array).size() > 0 and String((bib.get("recientes") as Array)[0]) == cid_p
	_ui.call("_aplicar_foto", f0)
	await _asentar()
	_ui.call("_accion_sala", sa, "puzle", cid_p)
	await _asentar()
	_ok(por_bib == _huella_puesta() and String((_ui.get("_puzles") as Dictionary).get(sa, "")) == cid_p, "poner el puzle «%s» desde la biblioteca (sala %d elegida) da lo mismo que «Otro puzle» de antes" % [cid_p, sa])
	_ok(recientes_ok, "…y queda el primero en «Recientes»")
	# Enemigo y cofre con sala: en el centro de la sala = el clic de las pestañas de antes en esa casilla.
	var centro_s: Vector2i = (_sala(sa)["rect"] as Rect2i).get_center()
	var vista: Control = _ui.get("_vista")
	for prueba in [["goblin_escudo", "enemigo"], ["cofre_epico", "cofre"]]:
		_ui.call("_aplicar_foto", f0)
		await _asentar()
		_ui.call("_al_clicar_sala", _centro(sa))
		bib.call("elegir", bib.call("entrada", String(prueba[0])))
		await _asentar()
		var h_bib: String = _huella_puesta()
		_ui.call("_aplicar_foto", f0)
		await _asentar()
		_ui.call("_herramienta", "")
		if String(prueba[1]) == "enemigo":
			_ui.set("_en_tipo", "goblin_escudo")
			_ui.call("_herramienta", "poner:enemigo")
		else:
			_ui.set("_co_calidad", "epico")
			_ui.set("_co_premio", String((Gen2.COFRES["epico"]["premios"] as Dictionary).keys()[0]))
			_ui.call("_herramienta", "poner:cofre")
		_ui.call("_al_clicar", centro_s)
		_ui.call("_herramienta", "")
		await _asentar()
		_ok(h_bib == _huella_puesta() and (_ui.get("_anadidos") as Array).size() == 1, "poner «%s» desde la biblioteca (sala elegida, en su centro) da lo mismo que el clic de la pestaña de antes" % String(prueba[0]),
			"%s\n≠\n%s" % [h_bib, _huella_puesta()])
	# Lugar con sala: = `_lugar_poner`.
	_ui.call("_aplicar_foto", f0)
	await _asentar()
	var lugares: Array = cat.keys().filter(func(cid: String) -> bool: return Catalogo.es_lugar(cat[cid]))
	if not lugares.is_empty():
		_ui.call("_al_clicar_sala", _centro(sa))
		bib.call("elegir", bib.call("entrada", String(lugares[0])))
		await _asentar()
		var h_l: String = _huella_puesta()
		_ui.call("_aplicar_foto", f0)
		await _asentar()
		_ui.call("_lugar_poner", String(lugares[0]), sa)
		await _asentar()
		_ok(h_l == _huella_puesta() and String((_ui.get("_puzles") as Dictionary).get(sa, "")) == String(lugares[0]), "poner el lugar «%s» desde la biblioteca da lo mismo que «Lugares únicos» de antes" % String(lugares[0]))
	# 10 · SIN sala: en la mano. El siguiente clic lo pone; sigue en la mano; Esc lo suelta. Arrastrar y soltar también pone.
	_ui.call("_aplicar_foto", f0)
	await _asentar()
	_ui.set("_sala_sel", -1)
	_ui.call("_refrescar_sala")
	bib.call("elegir", bib.call("entrada", "limo_agua"))
	var en_mano: bool = String((_ui.get("_mano") as Dictionary).get("id", "")) == "limo_agua" and String(vista.get("pincel")) == "poner:enemigo" and (bib.get("_aviso") as Control).visible
	var c1: Vector2i = _casilla_libre(3)
	var c2: Vector2i = _casilla_libre(30)
	_ui.call("_al_clicar", c1)
	_ui.call("_al_clicar", c2)
	await _asentar()
	var dos: int = (_ui.get("_anadidos") as Array).filter(func(a: Dictionary) -> bool: return String(a["tipo"]) == "limo_agua").size()
	var esc: InputEventKey = InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	_ui.call("_unhandled_key_input", esc)
	_ok(en_mano and dos == 2 and (_ui.get("_mano") as Dictionary).is_empty() and String(vista.get("pincel")) == "" and not (bib.get("_aviso") as Control).visible,
		"sin sala, un clic en la biblioteca lo deja EN LA MANO; dos clics en el mapa ponen dos; Esc lo suelta")
	var en_cofre: Dictionary = bib.call("entrada", "cofre_comun")
	var pos_px: Vector2 = (vista.get("origen") as Vector2) + (Vector2(c1) + Vector2(0.5, 0.5)) * float(vista.get("escala"))
	var acepta: bool = bool(vista.call("_can_drop_data", pos_px, {"biblioteca": en_cofre}))
	vista.call("_drop_data", pos_px, {"biblioteca": en_cofre})
	await _asentar()
	_ok(acepta and (_ui.get("_anadidos") as Array).any(func(a: Dictionary) -> bool: return String(a["que"]) == "cofre" and String(a["tipo"]) == "comun"), "arrastrar «Cofre común» de la lista y soltarlo en el mapa lo pone")
	# Un puzle en la mano: el clic en una sala lo pone ahí.
	_ui.call("_aplicar_foto", f0)
	await _asentar()
	bib.call("elegir", bib.call("entrada", cid_p))
	var pincel_cat: String = String(vista.get("pincel"))
	_ui.call("_al_clicar", _centro(sa))
	await _asentar()
	_ok(pincel_cat == "poner:catalogo" and String((_ui.get("_puzles") as Dictionary).get(sa, "")) == cid_p, "un puzle en la mano: el clic en la sala %d lo pone en ella" % sa)
	_ui.call("_soltar_mano")
	# 11 · el editor del recorrido elige la plantilla de una caja con la biblioteca (no con un desplegable de todo el catálogo). Con la forma libre (si no, no se añaden cajas).
	await _limpiar({"algoritmo": "salas", "semilla": 21, "ancho": 52, "alto": 44, "nombre": "PruebaUI", "v": 2})
	_poner_en_control(_control("algoritmo"), "recorrido")
	await _asentar()
	var ed: Control = _ui.get("_editor")
	if not ed.visible:
		(_ui.get("_btn_editar") as Button).pressed.emit()
		await _frames(2)
	var id_caja: String = String(ed.call("anadir_nodo", "puzle"))
	ed.call("seleccionar_nodo", id_caja)
	await _frames(2)
	var props: VBoxContainer = ed.get("_props")
	var btn_elegir: Button = null
	var desplegable_grande: bool = false
	for b in props.find_children("*", "Button", true, false):
		if (b as Button).text == "Elegir…" and btn_elegir == null:
			btn_elegir = b
	for ob in props.find_children("*", "OptionButton", true, false):
		desplegable_grande = desplegable_grande or (ob as OptionButton).item_count > 20
	_ok(btn_elegir != null and not desplegable_grande, "la caja de puzle del editor del recorrido tiene «Elegir…» y ningún desplegable con el catálogo")
	if btn_elegir != null:
		btn_elegir.pressed.emit()
		var destino: String = String(_ui.get("_destino_caja"))
		var clases_b: Array = bib.get("clases")
		bib.call("elegir", bib.call("entrada", "goblin_escudo"))          # de otra clase: no vale
		var sigue: bool = String(_ui.get("_destino_caja")) == id_caja and String((ed.call("nodo", id_caja) as Dictionary).get("plantilla", "")) == ""
		bib.call("elegir", bib.call("entrada", cid_p))
		await _asentar()
		_ok(destino == id_caja and clases_b == ["puzle"] and sigue and String((ed.call("nodo", id_caja) as Dictionary).get("plantilla", "")) == cid_p and String(_ui.get("_destino_caja")) == "",
			"«Elegir…» abre la biblioteca con «Puzle»; un enemigo no vale; el clic en «%s» se lo pone a la caja «%s»" % [cid_p, id_caja])
	_ui.get("_editor").emit_signal("cerrar_pedido")
	# 12 · RENDIMIENTO con 500 plantillas falsas (copias en memoria de las de verdad con otro id; nada se escribe en catalogo/).
	var falso: Dictionary = {}
	var reales: Array = cat.keys()
	var n: int = 0
	while falso.size() < 500:
		var e: Dictionary = (cat[reales[n % reales.size()]] as Dictionary).duplicate()
		e["id"] = "falsa_%03d" % n
		e["titulo"] = "%s (copia %d)" % [String(e["titulo"]), n]
		falso[e["id"]] = e
		n += 1
	var grande: Control = Biblioteca.new()
	grande.size = Vector2(480, 900)
	root.add_child(grande)
	var t_cargar: int = Time.get_ticks_usec()
	grande.call("poner_catalogo", falso, niveles)
	t_cargar = Time.get_ticks_usec() - t_cargar
	await _frames(2)
	var lst: Control = grande.get("lista")
	lst.size = Vector2(480, 600)
	var cambios: Array = [["busca", "brasero"], ["busca", ""], ["faceta", "familia", ["braseros"]], ["faceta", "elementos", ["fuego"]], ["faceta", "familia", []], ["faceta", "elementos", []],
		["clases", ["puzle", "lugar", "jefe", "enemigo", "objeto", "salida"]], ["kit", false], ["busca", "agua"], ["busca", ""], ["clases", ["puzle"]], ["kit", true]]
	var tiempos: Array = []
	for cb in cambios:
		var t0: int = Time.get_ticks_usec()
		match String(cb[0]):
			"busca":
				grande.call("poner_busca", String(cb[1]))
			"faceta":
				grande.call("poner_filtro", String(cb[1]), cb[2])
			"clases":
				grande.call("poner_clases", cb[1])
			"kit":
				grande.call("poner_solo_kit", bool(cb[1]))
		var vv: Vector2i = lst.call("visibles")
		for i in range(vv.x, vv.y):
			grande.call("_mini", (lst.get("filas") as Array)[i])         # pintar: las miniaturas de las filas que se ven (lo caro; el resto es texto)
		tiempos.append((Time.get_ticks_usec() - t0) / 1000.0)
	var media: float = 0.0
	var peor: float = 0.0
	for t in tiempos:
		media += float(t) / tiempos.size()
		peor = maxf(peor, float(t))
	var n_vis: int = (grande.call("visibles") as Array).size()
	_ok((grande.get("entradas") as Array).size() >= 500 and media < 40.0 and peor < 150.0, "RENDIMIENTO con 500 plantillas falsas (%d entradas): filtrar y preparar la lista, media %.1f ms y peor %.1f ms en %d cambios (umbral 40 / 150 ms); cargarlas %.0f ms; %d controles en la lista (virtual) para %d filas filtradas" % [
		(grande.get("entradas") as Array).size(), media, peor, tiempos.size(), t_cargar / 1000.0, lst.get_child_count(), n_vis], str(tiempos))
	grande.queue_free()
	_ui.call("_recargar_catalogo")
	await _asentar()


# --- pasos 3 y 4 (3/12): el inspector de la selección y los retoques menores ---

func _sel_ui() -> Dictionary:
	return _ui.get("_sel")


func _insp_ui() -> Control:
	return _ui.get("_insp")


## Un clic izquierdo con el pincel «elegir» en `c` (y soltar en la misma casilla: es un clic, no un arrastre).
func _elegir(c: Vector2i) -> void:
	_ui.call("_al_clicar_sala", c)
	_ui.call("_al_soltar", c)
	(_ui.get("_vista") as Control).set("arrastre_de", Vector2i(-1, -1))


## Las acciones que ofrece el inspector y las del menú de clic derecho sobre `c` (el menú se abre como con el ratón y se cierra): [inspector, menú].
func _acciones_ambos(c: Vector2i) -> Array:
	_ui.call("_al_menu_sala", c, Vector2(10, 10))
	var menu: Array = _ui.call("ids_menu")
	(_ui.get("_menu_sala") as PopupMenu).hide()
	return [_insp_ui().call("ids_acciones"), menu]


## Pulsa el botón de una acción del inspector (false si no está o está apagado).
func _pulsar(id: String) -> bool:
	var b: Button = (_insp_ui().get("botones_accion") as Dictionary).get(id)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


## Un control del inspector por su tipo y lo que dice su ayuda o su texto de ejemplo.
func _control_insp(tipo: String, con: String) -> Control:
	for n in _insp_ui().find_children("*", tipo, true, false):
		var c: Control = n
		if c.tooltip_text.contains(con) or (c is LineEdit and (c as LineEdit).placeholder_text.contains(con)):
			return c
	return null


func _boton_insp(texto: String) -> Button:
	for n in _insp_ui().find_children("*", "Button", true, false):
		if (n as Button).text.begins_with(texto):
			return n
	return null


func _firma_ui() -> String:
	return String(_ui.call("_firma", _ui.call("_foto")))


## Deshace y rehace el último paso y comprueba que se vuelve exactamente a `antes` y a `despues`.
func _deshacer_rehacer(antes: String, despues: String, que: String) -> void:
	_ui.call("_deshacer_paso")
	await _asentar()
	await _asentar()
	var a: bool = _firma_ui() == antes
	_ui.call("_rehacer_paso")
	await _asentar()
	await _asentar()
	_ok(a and _firma_ui() == despues, "deshacer y rehacer: %s" % que, "deshacer vuelve: %s · rehacer vuelve: %s" % [str(a), str(_firma_ui() == despues)])


## La línea `; pieza <id> …` del texto del mapa ("" si no está).
func _linea_pieza(id: String) -> String:
	for l in String((_ui.get("_texto") as TextEdit).text).split("\n"):
		if l.begins_with("; pieza %s " % id):
			return l
	return ""


## Casillas de suelo de la sala `id` sin nada encima (ni objeto ni puerta) que la herramienta elige como la sala.
func _libres_de_sala(id: int, max_n: int = 12) -> Array:
	var m: Dictionary = _ui.get("_mapa")
	var ocup: Dictionary = {}
	for o in m["objetos"]:
		ocup[o["c"]] = true
	for pu in m["puertas"]:
		ocup[pu["c"]] = true
	var r: Rect2i = _sala(id)["rect"]
	var res: Array = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c: Vector2i = Vector2i(x, y)
			if res.size() < max_n and ".gR,v".contains(String(m["filas"][y])[x]) and not ocup.has(c) and int((_ui.get("_gen") as RefCounted).call("sala_en", c)) == id:
				res.append(c)
	return res


func _par_ui() -> Dictionary:
	return _ui.get("_par")


func _paso3() -> void:
	root.get_window().size = Vector2i(1800, 1000)
	await _frames(2)
	var barrera: Dictionary = {}
	for sem in [21, 22, 23, 24, 25, 26, 27, 28]:
		await _limpiar({"algoritmo": "salas", "semilla": sem, "ancho": 60, "alto": 50, "nombre": "PruebaUI", "v": 2, "enemigos": 1.5, "puzles": 2, "barreras": 2,
			"b_braseros": true, "b_placa": true, "b_puente": false, "b_precipicio": false, "charcas": 0, "tesoro": true, "llave": false, "estilo": "cueva", "rotulo": true})
		for en in (_ui.get("_mapa") as Dictionary)["enlaces"]:
			if String(en.get("de_id", "")).begins_with("cat") and not bool(en.get("aparece", false)) and (en["de"] as Vector2i).x >= 0 and String(en.get("a_id", "")) != "":
				barrera = en
		if not barrera.is_empty():
			break
	_ok(not barrera.is_empty(), "paso 3: hay un mapa con una puerta que abre la pieza de un puzle")
	_ui.get("_deshacer").clear()
	_ui.get("_rehacer").clear()
	var insp: Control = _insp_ui()
	var m: Dictionary = _ui.get("_mapa")
	var gen: RefCounted = _ui.get("_gen")
	# A · lo que ya no existe.
	var pest: TabContainer = _ui.get("_pestanas")
	var titulos: Array = []
	for i in pest.get_tab_count():
		titulos.append(pest.get_tab_title(i))
	var textos: PackedStringArray = PackedStringArray()
	_textos_visibles(_ui, textos)
	var todo: String = "\n".join(textos)
	_ok(titulos == ["Mapa", "Biblioteca", "Avanzado"] and not _ui.has_method("_refrescar_enemigos") and not _ui.has_method("_refrescar_cofres") and not _ui.has_method("_refrescar_salidas")
		and not _ui.has_method("_enlazar_en") and not _ui.has_method("_al_agarrar"), "paso 3: ya no existen las pestañas Enemigos, Cofres y Salidas (quedan %s) ni el pincel «enlazar» o «mover»" % str(titulos))
	_ok(not todo.contains("MOVER UN ENEMIGO") and not todo.contains("(elige cuál)") and not todo.contains("PUESTOS A MANO") and not todo.contains("REPARTIDOS SOLOS") and not todo.contains("Mover a…")
		and not todo.contains("pincel «enlazar»") and not todo.contains("pincel «mover»") and not todo.contains("pestaña «Cofres»"),
		"…ni «Mover enemigo», ni las listas «Puestos a mano / Repartidos solos / Mover a…» de la biblioteca, ni textos que manden a ellos")
	# B · nada elegido (clic en una pared fuera de las salas): el NIVEL.
	var c_pared: Vector2i = Vector2i(-1, -1)
	for y in range(2, int(m["alto"]) - 2):
		for x in range(2, int(m["ancho"]) - 2):
			if c_pared.x < 0 and String(m["filas"][y])[x] == "#" and int(gen.call("sala_en", Vector2i(x, y))) < 0 and int(_ui.call("_objeto_en", Vector2i(x, y))) < 0:
				c_pared = Vector2i(x, y)
	_elegir(c_pared)
	var t_niv: String = _textos_de(insp)
	var am: Array = _acciones_ambos(c_pared)
	_ok(String(_sel_ui()["clase"]) == "nivel" and t_niv.contains("NIVEL «PruebaUI»") and t_niv.contains("LO PUESTO A MANO") and t_niv.contains("kit:"),
		"paso 3: clic fuera de todo → el inspector enseña el NIVEL (nombre, kit, rótulo y lo puesto a mano)", t_niv.substr(0, 160))
	_ok(am[0] == am[1] and not (am[0] as Array).is_empty(), "…y el menú de clic derecho ofrece las mismas acciones que el inspector: %s" % str(am[0]), "menú %s" % str(am[1]))
	# C · una sala.
	var sa: int = _sala_con_enemigos()
	var c_sa: Vector2i = _centro(sa)
	_elegir(c_sa)
	var t_sa: String = _textos_de(insp)
	am = _acciones_ambos(c_sa)
	_ok(String(_sel_ui()["clase"]) == "sala" and int(_sel_ui()["sala"]) == sa and t_sa.contains("SALA %d" % sa) and String(insp.get("origen_visto")) == "automático" and t_sa.contains("LO QUE HAY EN LA SALA") and t_sa.contains("Goblin"),
		"…clic en el suelo de la sala %d → la sala, con su origen («%s») y lo que hay dentro, agrupado" % [sa, String(insp.get("origen_visto"))])
	_ok(am[0] == am[1] and (am[0] as Array).has("dado") and (am[0] as Array).has("jugar"), "…menú = inspector en la sala: %s" % str(am[0]), "menú %s" % str(am[1]))
	# Clic en un chip de «lo que hay» elige esa cosa.
	var chip: Button = null
	for b in insp.find_children("*", "Button", true, false):
		if chip == null and (b as Button).tooltip_text.begins_with("Goblin"):
			chip = b
	var hubo_chip: bool = chip != null                 # (el inspector se rehace al elegir: el botón ya no existe después)
	if chip != null:
		chip.pressed.emit()
		await _frames(1)
	_ok(hubo_chip and String(_sel_ui()["clase"]) == "objeto" and String(_sel_ui()["nombre"]).begins_with("Goblin"), "…y un clic en su fila «Goblin… ×N» elige ese goblin",
		"chip %s · elegido %s" % [str(hubo_chip), str(_sel_ui())])
	# D · un objeto (un goblin que puso el generador).
	var gob: Dictionary = _objeto_donde(func(o: Dictionary) -> bool: return (["guerrero", "arquero"].has(String(o["tipo"])) and not o.has("anadido") and not String(o.get("id", "")).begins_with("cat")
		and int(gen.call("sala_en", o["c"])) >= 0))
	_elegir(gob["c"])
	am = _acciones_ambos(gob["c"])
	_ok(String(_sel_ui()["clase"]) == "objeto" and String(insp.get("origen_visto")) == "automático" and (am[0] as Array).has("mover") and (am[0] as Array).has("quitar") and am[0] == am[1],
		"…un goblin del generador → objeto «%s», «automático», con mover y quitar; menú = inspector (%s)" % [String(_sel_ui()["nombre"]), str(am[0])], "menú %s" % str(am[1]))
	# E · una pieza de un puzle (la que abre la puerta).
	_elegir(barrera["de"])
	am = _acciones_ambos(barrera["de"])
	var campos: Dictionary = insp.get("campos")
	_ok(String(_sel_ui()["clase"]) == "pieza" and not campos.is_empty() and String(insp.get("origen_visto")) == "automático" and am[0] == am[1] and (am[0] as Array).has("mover"),
		"…la pieza «%s» → su formulario (%d claves: %s) y sus acciones; menú = inspector (%s)" % [String(_sel_ui().get("id", "")), campos.size(), ", ".join(PackedStringArray(campos.keys())).substr(0, 80), str(am[0])], "menú %s" % str(am[1]))
	# F · la puerta: qué la abre (clic → elige el activador) y «Enlazar con otro activador…».
	_elegir(barrera["a"])
	var t_pu: String = _textos_de(insp)
	am = _acciones_ambos(barrera["a"])
	var fila_abre: Button = _boton_insp("→ la abre:")
	_ok(String(_sel_ui()["clase"]) == "cierre" and fila_abre != null and (am[0] as Array).has("enlazar") and am[0] == am[1], "…la puerta → cierre, con «%s» y «Enlazar con otro activador…»; menú = inspector (%s)" % [fila_abre.text if fila_abre != null else "?", str(am[0])],
		t_pu.substr(0, 200) + " · menú " + str(am[1]))
	if fila_abre != null:
		fila_abre.pressed.emit()
		await _frames(1)
	_ok(_sel_ui().get("c", Vector2i(-1, -1)) == barrera["de"], "…clic en esa fila elige lo que la abre (%s)" % str(barrera["de"]))
	# G · enlazar a mano y volver a automático.
	_elegir(barrera["a"])
	var id_puerta: String = String(_sel_ui()["pieza"])
	var f_antes: String = _firma_ui()
	_pulsar("enlazar")
	var eligiendo: bool = String((_ui.get("_eligiendo") as Dictionary).get("para", "")) == "enlace"
	_ui.call("_al_clicar_sala", barrera["de"])
	await _asentar()
	await _asentar()
	var f_enl: String = _firma_ui()
	_elegir(barrera["a"])
	_ok(eligiendo and String((_ui.get("_enlaces") as Dictionary).get(id_puerta, "")) != "" and String(insp.get("origen_visto")) == "a mano: enlace cambiado" and (insp.call("ids_acciones") as Array).has("volver_auto"),
		"paso 3: «Enlazar con otro activador…» + clic en el activador → enlace a mano («%s» → «%s»), con su chip y «Volver a automático»" % [id_puerta, String((_ui.get("_enlaces") as Dictionary).get(id_puerta, ""))])
	await _deshacer_rehacer(f_antes, f_enl, "enlazar una puerta")
	_elegir(barrera["a"])
	_pulsar("volver_auto")
	await _asentar()
	_ok(not (_ui.get("_enlaces") as Dictionary).has(id_puerta), "…«Volver a automático» quita el enlace a mano")
	# H · QUITAR un enemigo que puso el generador (`quitados`).
	var quitado: String = ""
	var c_quitado: Vector2i = Vector2i(-1, -1)
	var f_q0: String = ""
	m = _ui.get("_mapa")
	for o in (m["objetos"] as Array).duplicate():
		if quitado != "" or not ["guerrero", "arquero"].has(String(o["tipo"])) or o.has("anadido") or String(o.get("id", "")).begins_with("cat"):
			continue
		_elegir(o["c"])
		if String(_sel_ui()["clase"]) != "objeto":
			continue
		var id_q: String = String(_sel_ui()["id"])
		f_q0 = _firma_ui()
		if _pulsar("quitar"):
			await _asentar()
			await _asentar()
			if (_par_ui().get("quitados", []) as Array).has(id_q):
				quitado = id_q
				c_quitado = o["c"]
	var sigue: bool = false
	for o in (_ui.get("_mapa") as Dictionary)["objetos"]:
		sigue = sigue or String((_ui.get("_gen") as RefCounted).call("id_estable", o)) == quitado
	var f_q1: String = _firma_ui()
	_ok(quitado != "" and not sigue and String(_sel_ui()["clase"]) == "nivel" and _textos_de(insp).contains("quitado de"), "paso 4: «Quitar» un goblin del generador → `quitados` [%s]; ya no está y el nivel lo lista" % quitado)
	await _deshacer_rehacer(f_q0, f_q1, "quitar un enemigo del generador")
	# «Volver a poner» (lista del nivel) lo devuelve; Ctrl+Z lo vuelve a quitar (sigue haciendo falta para lo de abajo).
	_ui.call("_seleccionar", {"clase": "nivel"})
	var b_poner: Button = _boton_insp("Volver a poner")
	var hubo_poner: bool = b_poner != null
	if b_poner != null:
		b_poner.pressed.emit()
		await _asentar()
	_ok(hubo_poner and not (_par_ui().get("quitados", []) as Array).has(quitado), "…«Volver a poner» (lista «Lo puesto a mano» del nivel) lo devuelve",
		"botón %s · quitados %s" % [str(hubo_poner), str(_par_ui().get("quitados"))])
	_ui.call("_deshacer_paso")
	await _asentar()
	# I · el PREMIO del tesoro (`premios`).
	var tes: Dictionary = _objeto_donde(func(o: Dictionary) -> bool: return String(o["tipo"]) == "cofre_tesoro")
	_elegir(tes.get("c", Vector2i(-1, -1)))
	var id_tes: String = String(_sel_ui().get("pieza", ""))
	var ob_pr: OptionButton = _control_insp("OptionButton", "retoque `premios`")
	var premio: String = ""
	var f_p0: String = _firma_ui()
	if ob_pr != null and ob_pr.item_count > 2:
		premio = String(ob_pr.get_item_metadata(2))
		ob_pr.select(2)
		ob_pr.item_selected.emit(2)
		await _asentar()
	var f_p1: String = _firma_ui()
	_elegir(tes.get("c", Vector2i(-1, -1)))
	_ok(premio != "" and String((_par_ui().get("premios", {}) as Dictionary).get(id_tes, "")) == premio and _linea_pieza(id_tes).contains("da=" + premio) and String(insp.get("origen_visto")) == "a mano: premio",
		"paso 4: el premio del cofre del tesoro se elige en su inspector → `premios[%s] = %s`, su línea lo da y su chip dice «a mano: premio»" % [id_tes, premio], _linea_pieza(id_tes))
	await _deshacer_rehacer(f_p0, f_p1, "cambiar el premio del tesoro")
	# J · el NOMBRE de una sala (`nombres_salas`).
	_elegir(_centro(sa))
	var le: LineEdit = _control_insp("LineEdit", "sin nombre")
	var hubo_le: bool = le != null
	var f_n0: String = _firma_ui()
	if le != null:
		le.text = "La sala de prueba"
		le.text_submitted.emit(le.text)
		await _asentar()
	var f_n1: String = _firma_ui()
	var zona_n: String = ""
	for l in String((_ui.get("_texto") as TextEdit).text).split("\n"):
		if l.contains("prueba") and not l.begins_with("; generador"):
			zona_n = l
	_ok(hubo_le and String((_par_ui().get("nombres_salas", {}) as Dictionary).get(str(sa), "")) == "La sala de prueba" and String(((_ui.get("_gen") as RefCounted).call("nombres_de_salas") as Dictionary).get(sa, "")) == "La sala de prueba"
		and zona_n != "", "paso 4: el campo «Nombre» de la sala %d → `nombres_salas` y sale en el texto del mapa (rótulo: «%s»)" % [sa, zona_n.substr(0, 120)],
		"campo %s · par %s · motor %s" % [str(hubo_le), str(_par_ui().get("nombres_salas")), str((_ui.get("_gen") as RefCounted).call("nombres_de_salas"))])
	await _deshacer_rehacer(f_n0, f_n1, "nombrar una sala")
	# K · MOVER una pieza de un puzle (`piezas_mano.en`), con «Mover…» y un clic en el mapa. Primero se busca una pieza y una casilla que el motor acepte.
	var pieza: String = ""
	var destino: Vector2i = Vector2i(-1, -1)
	var c_pieza: Vector2i = Vector2i(-1, -1)
	m = _ui.get("_mapa")
	var probadas: int = 0
	for o in (m["objetos"] as Array).duplicate():
		if pieza != "" or probadas >= 6 or not String(o.get("id", "")).begins_with("cats"):
			continue
		var info: Dictionary = (_ui.get("_gen") as RefCounted).call("claves_de_pieza", String(o["id"]))
		if info.is_empty() or not bool(info["retocable"]) or bool(info["en_muro"]) or int(info["sala"]) < 0:
			continue
		probadas += 1
		for t in _libres_de_sala(int(info["sala"]), 6):
			if pieza != "":
				break
			var antes_n: int = (_ui.get("_deshacer") as Array).size()
			_ui.call("_mover_pieza", String(o["id"]), t)
			await _asentar()
			if (_ui.get("_deshacer") as Array).size() > antes_n:
				pieza = String(o["id"])
				destino = t
				c_pieza = o["c"]
				_ui.call("_deshacer_paso")
				await _asentar()
	_ok(pieza != "", "paso 4: hay una pieza de puzle que se puede mover dentro de su sala («%s» → %s)" % [pieza, str(destino)])
	if pieza != "":
		_elegir(c_pieza)
		var f_m0: String = _firma_ui()
		var vista: Control = _ui.get("_vista")
		_pulsar("mover")
		var clic: InputEventMouseButton = InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		clic.pressed = true
		clic.position = (vista.get("origen") as Vector2) + (Vector2(destino) + Vector2(0.5, 0.5)) * float(vista.get("escala"))
		vista.call("_gui_input", clic)
		await _asentar()
		var f_m1: String = _firma_ui()
		var en: Variant = ((_par_ui().get("piezas_mano", {}) as Dictionary).get(pieza, {}) as Dictionary).get("en", [])
		var lin: PackedStringArray = _linea_pieza(pieza).split(" ")
		_ok(en is Array and (en as Array).size() == 2 and int(en[0]) == destino.x and int(en[1]) == destino.y and lin.size() > 5 and int(lin[4]) == destino.x and int(lin[5]) == destino.y
			and String(_sel_ui()["clase"]) == "pieza" and String(_sel_ui()["id"]) == pieza and String(insp.get("origen_visto")) == "a mano: pieza retocada",
			"…«Mover…» + clic en %s → `piezas_mano[%s].en`, su línea va allí, sigue elegida y su chip dice «a mano: pieza retocada»" % [str(destino), pieza], _linea_pieza(pieza))
		await _deshacer_rehacer(f_m0, f_m1, "mover una pieza")
		# Fuera de su sala, no: no se mueve y se dice por qué.
		var fuera: Vector2i = c_pared
		_elegir(destino)
		var n_d: int = (_ui.get("_deshacer") as Array).size()
		_ui.call("_mover_pieza", pieza, fuera)
		await _asentar()
		_ok((_ui.get("_deshacer") as Array).size() == n_d and String((_ui.get("_estado") as Label).text).contains("no se mueve"), "…llevarla fuera de su sala se rechaza sin dejar paso de deshacer y dice por qué («%s»)" % String((_ui.get("_estado") as Label).text).substr(0, 110))
	# L · cambiar una CLAVE por el formulario y M · una clave inválida, con su motivo junto al campo.
	var clave_ok: String = ""
	var valor_ok: String = ""
	var pieza_c: String = ""
	var mala: String = ""
	var motivo_visto: String = ""
	m = _ui.get("_mapa")
	var f_c0: String = ""
	var f_c1: String = ""
	for o in (m["objetos"] as Array).duplicate():
		if clave_ok != "" or not String(o.get("id", "")).begins_with("cats"):
			continue
		_elegir(o["c"])
		if String(_sel_ui()["clase"]) != "pieza":
			continue
		var claves_p: Array = (insp.get("campos") as Dictionary).keys()
		for k in claves_p:
			if clave_ok != "":
				break
			_elegir(o["c"])                              # (cada intento rehace el inspector: los controles, otra vez)
			var cs: Dictionary = insp.get("campos")
			if not cs.has(k):
				continue
			var ctrl: Control = cs[k]["control"]
			var v: String = ""
			var antes_d: int = (_ui.get("_deshacer") as Array).size()
			var f_intento: String = _firma_ui()
			if ctrl is CheckBox:
				v = "no" if (ctrl as CheckBox).button_pressed else "si"
				(ctrl as CheckBox).button_pressed = not (ctrl as CheckBox).button_pressed       # (emite `toggled`, como el clic)
			elif ctrl is OptionButton and (ctrl as OptionButton).item_count > 2:
				var ob: OptionButton = ctrl
				var idx: int = 1 if ob.selected != 1 else 2
				v = String(ob.get_item_metadata(idx))
				ob.select(idx)
				ob.item_selected.emit(idx)
			elif ctrl is SpinBox:
				v = str(int((ctrl as SpinBox).value) + 1)
				(ctrl as SpinBox).value = (ctrl as SpinBox).value + 1.0
			else:
				continue
			await _asentar()
			if (_ui.get("_deshacer") as Array).size() > antes_d:
				clave_ok = String(k)
				valor_ok = v
				pieza_c = String(o["id"])
				f_c0 = f_intento
				f_c1 = _firma_ui()
		# Una clave inválida en esta misma pieza: un número con letras, o un sí/no que no es ni sí ni no.
		if mala == "":
			_elegir(o["c"])
			var cs3: Dictionary = insp.get("campos")
			for k in cs3.keys():
				var cl2: String = String(cs3[k]["clase"])
				if mala == "" and (cl2 == "f" or cl2 == "b"):
					mala = String(k)
					var n_d2: int = (_ui.get("_deshacer") as Array).size()
					var r: String = String(_ui.call("_cambiar_clave", String(_sel_ui()["id"]), String(((_ui.get("_gen") as RefCounted).call("claves_de_pieza", String(_sel_ui()["id"])) as Dictionary)["tipo"]), mala, "abc" if cl2 == "f" else "quizas"))
					await _asentar()
					var lab: Label = ((insp.get("campos") as Dictionary).get(mala, {}) as Dictionary).get("motivo")
					motivo_visto = lab.text if lab != null and lab.visible else ""
					_ok(r != "" and motivo_visto.contains(r.substr(0, 20)) and (_ui.get("_deshacer") as Array).size() == n_d2 and not var_to_str(_par_ui().get("piezas_mano", {})).contains("abc"),
						"paso 4: una clave inválida («%s=%s») se rechaza, no se guarda y su motivo sale junto al campo: «%s»" % [mala, "abc" if cl2 == "f" else "quizas", motivo_visto])
	_ok(clave_ok != "" and String((((_par_ui().get("piezas_mano", {}) as Dictionary).get(pieza_c, {}) as Dictionary).get("claves", {}) as Dictionary).get(clave_ok, "")) == valor_ok and _linea_pieza(pieza_c).contains(" %s=%s" % [clave_ok, valor_ok]),
		"paso 4: cambiar una clave por el formulario → `piezas_mano[%s].claves.%s = %s` y su línea lo lleva" % [pieza_c, clave_ok, valor_ok], _linea_pieza(pieza_c))
	_ok(mala != "", "…(había una clave numérica o de sí/no para probar el rechazo: «%s»)" % mala)
	# Una clave de CASILLAS: «elegir en el mapa» marca y desmarca casillas con clics (se ven en la vista); «Dejar» no cambia nada.
	var con_celdas: String = ""
	var clave_cel: String = ""
	var c_cel: Vector2i = Vector2i(-1, -1)
	for o in (_ui.get("_mapa") as Dictionary)["objetos"]:
		if con_celdas != "" or not String(o.get("id", "")).begins_with("cats"):
			continue
		var info_c: Dictionary = (_ui.get("_gen") as RefCounted).call("claves_de_pieza", String(o["id"]))
		if info_c.is_empty() or not bool(info_c["retocable"]) or int(info_c["sala"]) < 0:
			continue
		for k in (info_c["esquema"] as Dictionary):
			if con_celdas == "" and String(info_c["esquema"][k]) == "celdas":
				con_celdas = String(o["id"])
				clave_cel = String(k)
				c_cel = o["c"]
	if con_celdas != "":
		_elegir(c_cel)
		var f_e0: String = _firma_ui()
		_ui.call("_empezar_casillas", con_celdas, clave_cel)
		var n0: int = (((_ui.get("_eligiendo") as Dictionary).get("celdas", []) as Array)).size()
		var dos: Array = _libres_de_sala(int(((_ui.get("_gen") as RefCounted).call("claves_de_pieza", con_celdas) as Dictionary)["sala"]), 2)
		for c in dos:
			_ui.call("_al_clicar_sala", c)
		var marcadas: int = ((_ui.get("_vista") as Control).get("marcadas") as Array).size()
		var cartel: bool = _textos_de(insp).contains("ELIGIENDO CASILLAS")
		var b_dejar: Button = _boton_insp("Dejar")
		var hubo_dejar: bool = b_dejar != null
		if b_dejar != null:
			b_dejar.pressed.emit()
		await _asentar()
		_ok(cartel and hubo_dejar and marcadas == n0 + dos.size() and (_ui.get("_eligiendo") as Dictionary).is_empty() and _firma_ui() == f_e0,
			"paso 4: «elegir en el mapa» de «%s» (%s): cada clic marca una casilla (%d → %d, en la vista) y «Dejar» no cambia nada" % [clave_cel, con_celdas, n0, marcadas])
	else:
		print("NOTA  ninguna pieza de este mapa tiene una clave de casillas: «elegir en el mapa» NO se ha probado")
	if clave_ok != "":
		await _deshacer_rehacer(f_c0, f_c1, "cambiar una clave por el formulario")
	# «Volver a automático» de la pieza (movida y con una clave): sin retoque y otra vez donde la pone la plantilla. Ctrl+Z la deja otra vez retocada.
	if pieza != "":
		_elegir(_ui.call("_casilla_de_id", pieza))
		var habia_vp: bool = (insp.call("ids_acciones") as Array).has("volver_auto")
		_pulsar("volver_auto")
		await _asentar()
		_ok(habia_vp and not (_par_ui().get("piezas_mano", {}) as Dictionary).has(pieza) and _linea_pieza(pieza).contains(" %d %d" % [c_pieza.x, c_pieza.y]), "«Volver a automático» de la pieza: sin retoque y otra vez en %s" % str(c_pieza), _linea_pieza(pieza))
		_ui.call("_deshacer_paso")
		await _asentar()
	# N · todo eso sobrevive a «Todo el contenido» con la forma bloqueada (lo que ya no encaja, en «Retoques sin sitio», nunca perdido).
	_ok(not (_ui.get("_plano") as Dictionary).is_empty(), "el primer retoque bloqueó la forma")
	# Antes del dado, exportar → abrir con TODOS los retoques finos aplicados (pieza movida, clave, quitado, premio y nombre).
	var texto0: String = String((_ui.get("_texto") as TextEdit).text)
	var par0: Dictionary = _par_ui().duplicate(true)
	_ui.call("_abrir_texto", texto0, "PruebaUI")
	await _asentar()
	await _asentar()
	var igual0: bool = true
	for k in ["piezas_mano", "quitados", "premios", "nombres_salas"]:
		igual0 = igual0 and par0.has(k) and texto0.contains("\"%s\"" % k) and JSON.stringify(par0.get(k), "", true).replace(".0", "") == JSON.stringify(_par_ui().get(k), "", true).replace(".0", "")
	_ok(igual0 and Exportador._sin_fecha(String((_ui.get("_texto") as TextEdit).text)) == Exportador._sin_fecha(texto0),
		"paso 4: exportar → abrir conserva la pieza movida y su clave, el quitado, el premio y el nombre (los cuatro en el texto) y da el mismo texto",
		"%s | %s" % [JSON.stringify(par0.get("piezas_mano")), JSON.stringify(_par_ui().get("piezas_mano"))])
	# La sala de la pieza, con su puzle puesto a mano: así el dado de puzles no se lo cambia (con el puzle repartido solo, otro puzle = la pieza sin sitio, y
	# eso es lo correcto).
	var sala_pieza: int = int(((_ui.get("_gen") as RefCounted).call("claves_de_pieza", pieza if pieza != "" else pieza_c) as Dictionary).get("sala", -1))
	var cid_pieza: String = String(((_ui.get("_mapa") as Dictionary)["puzles"] as Dictionary).get(sala_pieza, ""))
	if cid_pieza != "" and not (_ui.get("_puzles") as Dictionary).has(sala_pieza):
		_ui.call("_accion_sala", sala_pieza, "puzle", cid_pieza)
		await _asentar()
	_ui.call("_otra_tirada_contenido")
	await _asentar()
	await _asentar()
	var g2: RefCounted = _ui.get("_gen")
	var sin: Array = _ui.call("_sin_sitio")
	var en_sin: Callable = func(tipo: String) -> bool:
		return sin.any(func(h: Dictionary) -> bool: return String(h["tipo"]) == tipo)
	var q_ok: bool = (g2.get("quitados_hechos") as Array).has(quitado) or en_sin.call("quitado")
	var p_ok: bool = (g2.get("premios_hechos") as Dictionary).has(id_tes)
	var n_ok: bool = String((g2.call("nombres_de_salas") as Dictionary).get(sa, "")) == "La sala de prueba"
	# La pieza movida puede quedarse sin sitio aunque su sala esté fijada: el dado de decorado puede poner un brasero justo en su casilla nueva (el motor aplica los
	# retoques de pieza al final y no reserva su casilla). Entonces va a «Retoques sin sitio» con el motivo: no se pierde. Se dice cuál de las dos ha pasado.
	var z_aplicada: bool = pieza == "" or (g2.get("piezas_hechas") as Dictionary).has(pieza)
	var z_ok: bool = z_aplicada or en_sin.call("pieza")
	var k_ok: bool = (g2.get("piezas_hechas") as Dictionary).has(pieza_c) or en_sin.call("pieza")
	_ok(q_ok and p_ok and n_ok and z_ok and k_ok, "paso 4: tras «⚄ Todo el contenido» con la forma bloqueada siguen el premio y el nombre; el quitado, la pieza movida y la clave, aplicados o en «Retoques sin sitio» (pieza: %s)" % ("aplicada" if z_aplicada else "sin sitio: " + ", ".join(PackedStringArray(sin.filter(func(h: Dictionary) -> bool: return String(h["tipo"]) == "pieza").map(func(h: Dictionary) -> String: return String(h["motivo"]))))),
		"quitado %s · premio %s · nombre %s · pieza %s · clave %s · sin sitio: %s" % [str(q_ok), str(p_ok), str(n_ok), str(z_ok), str(k_ok), str(sin)])
	# O · exportar → abrir los conserva (el texto que se exportaría, abierto con `_abrir_texto`).
	var texto: String = String((_ui.get("_texto") as TextEdit).text)
	var par_antes: Dictionary = _par_ui().duplicate(true)
	await _limpiar({"algoritmo": "salas", "semilla": 5, "ancho": 40, "alto": 34})
	_ui.call("_abrir_texto", texto, "PruebaUI")
	await _asentar()
	await _asentar()
	var igual: bool = true
	var claves_txt: PackedStringArray = PackedStringArray()
	for k in ["piezas_mano", "quitados", "premios", "nombres_salas", "retoques_sin_sitio"]:
		igual = igual and JSON.stringify(par_antes.get(k), "", true).replace(".0", "") == JSON.stringify(_par_ui().get(k), "", true).replace(".0", "")
		if par_antes.has(k):
			claves_txt.append(k)
			igual = igual and texto.contains("\"%s\"" % k)
	var t_ab: String = Exportador._sin_fecha(String((_ui.get("_texto") as TextEdit).text))
	var l_ab: PackedStringArray = t_ab.split("\n")
	var l_ex: PackedStringArray = Exportador._sin_fecha(texto).split("\n")
	var dif_t: String = ""
	for i in range(mini(l_ab.size(), l_ex.size())):
		if l_ab[i] != l_ex[i] and dif_t == "":
			dif_t = "línea %d: «%s» ≠ «%s»" % [i, l_ab[i].left(400), l_ex[i].left(400)]
	_ok(igual and t_ab == Exportador._sin_fecha(texto) and claves_txt.has("premios") and claves_txt.has("nombres_salas"),
		"paso 4: exportar → abrir conserva los retoques finos que lleva el texto (%s) y da el mismo texto" % ", ".join(claves_txt), "iguales %s · líneas %d / %d · %s" % [str(igual), l_ab.size(), l_ex.size(), dif_t])
	# P · «Volver a automático» deshace cada retoque (el de la pieza, arriba, antes del dado).
	_elegir(_ui.call("_casilla_de_id", id_tes))
	var habia_v: bool = (insp.call("ids_acciones") as Array).has("volver_auto")
	_pulsar("volver_auto")
	await _asentar()
	_ok(habia_v and not (_par_ui().get("premios", {}) as Dictionary).has(id_tes), "«Volver a automático» del tesoro: vuelve a su premio de serie")
	_elegir(_centro(sa))
	_pulsar("volver_auto")
	await _asentar()
	_ok(not (_par_ui().get("nombres_salas", {}) as Dictionary).has(str(sa)) and not (_par_ui().get("salas_fijas", {}) as Dictionary).has(str(sa)), "«Volver a automático» de la sala %d: sin nombre (ni nada más a mano)" % sa)
	# Un movido: arrastrar un goblin y «Volver a automático».
	var gob2: Dictionary = _objeto_donde(func(o: Dictionary) -> bool: return ["guerrero", "arquero"].has(String(o["tipo"])) and not o.has("anadido") and not String(o.get("id", "")).begins_with("cat") and int((_ui.get("_gen") as RefCounted).call("sala_en", o["c"])) >= 0)
	var c_g: Vector2i = gob2.get("c", Vector2i(-1, -1))
	var libres_g: Array = _libres_de_sala(int((_ui.get("_gen") as RefCounted).call("sala_en", c_g)), 4)
	_ui.call("_al_clicar_sala", c_g)
	_ui.call("_al_soltar", libres_g[0] if not libres_g.is_empty() else c_g)
	await _asentar()
	var movido: bool = not (_ui.get("_movidos") as Dictionary).is_empty()
	_ok(movido and String(insp.get("origen_visto")).begins_with("a mano: movido"), "paso 3: arrastrar un goblin (pulsar sobre él y soltar en otra casilla) lo mueve; sigue elegido y su chip dice «%s»" % String(insp.get("origen_visto")))
	_pulsar("volver_auto")
	await _asentar()
	_ok(movido and (_ui.get("_movidos") as Dictionary).is_empty(), "…y «Volver a automático» lo devuelve a su sitio")
	# Q · los pinceles de terreno (camino, losa, hierba, hierba alta) en la barra.
	var pincel: OptionButton = _ui.get("_pincel")
	var mal_p: PackedStringArray = PackedStringArray()
	var libres: Array = _libres_de_sala(_sala_con_enemigos(), 8)
	var k_l: int = 0
	for letra in ["g", "R", ",", "v"]:
		var idx: int = -1
		for i in pincel.item_count:
			if String(pincel.get_item_metadata(i)) == letra:
				idx = i
		if idx < 0 or k_l >= libres.size():
			mal_p.append("%s: sin pincel o sin casilla" % letra)
			continue
		var c_l: Vector2i = libres[k_l]
		k_l += 1
		pincel.select(idx)
		pincel.item_selected.emit(idx)
		_ui.call("_al_pintar", c_l)
		await _asentar()
		var fila: String = String(((_ui.get("_mapa") as Dictionary)["filas"] as PackedStringArray)[c_l.y])
		if String((_ui.get("_retoques") as Dictionary).get(c_l, "")) != letra or fila[c_l.x] != letra:
			mal_p.append("%s en %s: retoque «%s», plano «%s»" % [letra, str(c_l), String((_ui.get("_retoques") as Dictionary).get(c_l, "")), fila[c_l.x]])
	pincel.select(0)
	pincel.item_selected.emit(0)
	_ok(mal_p.is_empty(), "paso 4: los pinceles camino, losa, hierba y hierba alta pintan su letra en el plano (retoque de terreno)", "; ".join(mal_p))
	# R · «Borrar retoques»: pregunta con el recuento; Cancelar no toca nada; Seguir los borra; Ctrl+Z los recupera.
	var f_b0: String = _firma_ui()
	_ui.call("_pedir_borrar_retoques")
	var dlg: ConfirmationDialog = _ui.get("_confirmar_perder")
	var pregunta: String = dlg.dialog_text
	_contestar(false)
	await _asentar()
	var intacto: bool = _firma_ui() == f_b0
	_ui.call("_pedir_borrar_retoques")
	_contestar(true)
	await _asentar()
	var vacio: bool = String(_ui.call("_texto_recuento")) == ""
	_ui.call("_deshacer_paso")
	await _asentar()
	_ok(pregunta.contains("casillas pintadas") and intacto and vacio and _firma_ui() == f_b0, "«Borrar retoques» pregunta con el recuento («%s»); Cancelar no toca nada; Seguir los borra; Ctrl+Z los recupera" % pregunta.split("\n")[0].substr(0, 120))
	# S · los huérfanos nuevos en «Retoques sin sitio»: nombre, quitado, premio, pieza y pincel, con su texto; «Volver a aplicar» y «Quitar».
	var p_h: Dictionary = _par_ui()
	p_h["nombres_salas"] = {"99": "Nadie"}
	p_h["quitados"] = ["1,1:guerrero"]
	p_h["premios"] = {"no_hay": "oro:20"}
	p_h["piezas_mano"] = {"cats99_x": {"en": [2, 2]}}
	var ini: Dictionary = _objeto_donde(func(o: Dictionary) -> bool: return String(o["tipo"]) == "inicio")
	(_ui.get("_retoques") as Dictionary)[ini["c"]] = "g"
	_ui.set("_sucio", true)
	await _asentar()
	await _asentar()
	var tipos_sin: Array = []
	for h in _ui.call("_sin_sitio"):
		tipos_sin.append(String(h["tipo"]))
	var t_sin: String = _textos_de(_ui.get("_panel_sin_sitio"))
	_ok(tipos_sin.has("nombre") and tipos_sin.has("quitado") and tipos_sin.has("premio") and tipos_sin.has("pieza") and tipos_sin.has("pincel") and not _par_ui().has("quitados") and not _par_ui().has("piezas_mano")
		and t_sin.contains("Nombre «Nadie» de la sala 99") and t_sin.contains("Goblin guerrero quitado de (1, 1)") and t_sin.contains("Premio «20 de oro»") and t_sin.contains("Pieza «cats99_x» retocada") and t_sin.contains("pintado a mano en"),
		"paso 4: los huérfanos nuevos (nombre, quitado, premio, pieza, pincel) salen de lo pedido y van a «Retoques sin sitio» con su texto", str(tipos_sin) + " · " + t_sin.replace("\n", " | ").substr(0, 300))
	var n_sin: int = (_ui.call("_sin_sitio") as Array).size()
	var i_q: int = -1
	var lista_sin: Array = _ui.call("_sin_sitio")
	for i in range(lista_sin.size()):
		if String(lista_sin[i]["tipo"]) == "quitado" and String(lista_sin[i]["valor"]) == "1,1:guerrero":
			i_q = i
	_ui.call("_recolocar_sin_sitio", i_q)
	var vuelto: bool = (_par_ui().get("quitados", []) as Array).has("1,1:guerrero")
	await _asentar()
	await _asentar()
	_ok(vuelto and (_ui.call("_sin_sitio") as Array).size() == n_sin, "…«Volver a aplicar» lo devuelve a lo pedido y, como sigue sin encajar, vuelve a la lista",
		"vuelto %s · %d → %s" % [str(vuelto), n_sin, str(_ui.call("_sin_sitio"))])
	_ui.call("_quitar_sin_sitio", 0)
	await _asentar()
	_ok((_ui.call("_sin_sitio") as Array).size() == n_sin - 1, "…y «Quitar» lo saca de la lista")
	(_ui.get("_retoques") as Dictionary).clear()
	_ui.call("_poner_sin_sitio", [])
	_ui.set("_sucio", true)
	await _asentar()


# --- 11/12: los menús de la barra de abajo («⚄ Una parte ▾», «Ver ▾»), desplegados y pulsados como lo haría una persona ---

func _entrada_menu(m: MenuButton, empieza: String) -> int:
	m.about_to_popup.emit()
	var pm: PopupMenu = m.get_popup()
	for i in pm.item_count:
		if pm.get_item_text(i).begins_with(empieza):
			return i
	return -1


func _pulsar_menu(m: MenuButton, empieza: String) -> void:
	var i: int = _entrada_menu(m, empieza)
	if i >= 0 and not m.get_popup().is_item_disabled(i):
		m.get_popup().id_pressed.emit(m.get_popup().get_item_id(i))


func _rotulo_dado(grupo: String) -> String:
	for et in (_ui.get_script() as Script).get_script_constant_map()["ETAPAS_DADO"]:
		if String(et[0]) == grupo:
			return String(et[1])
	return grupo


func _dado(grupo: String, a_cero: bool = false) -> void:
	var m: MenuButton = _ui.get("_btn_dados")
	_pulsar_menu(m, ("↺ %s a la tirada" if a_cero else "⚄ %s · tirada") % _rotulo_dado(grupo))


func _texto_dado(grupo: String) -> String:
	var m: MenuButton = _ui.get("_btn_dados")
	var i: int = _entrada_menu(m, "⚄ %s · tirada" % _rotulo_dado(grupo))
	return m.get_popup().get_item_text(i) if i >= 0 else ""


func _ayuda_dado(grupo: String) -> String:
	var m: MenuButton = _ui.get("_btn_dados")
	var i: int = _entrada_menu(m, "⚄ %s · tirada" % _rotulo_dado(grupo))
	return m.get_popup().get_item_tooltip(i) if i >= 0 else ""


func _dado_apagado(grupo: String) -> bool:
	var m: MenuButton = _ui.get("_btn_dados")
	var i: int = _entrada_menu(m, "⚄ %s · tirada" % _rotulo_dado(grupo))
	return m.disabled or i < 0 or m.get_popup().is_item_disabled(i)


func _entradas_dados() -> int:
	var m: MenuButton = _ui.get("_btn_dados")
	m.about_to_popup.emit()
	var n: int = 0
	for i in m.get_popup().item_count:
		n += 1 if m.get_popup().get_item_text(i).begins_with("⚄ ") else 0
	return n
