extends "res://herramientas/escenario_base.gd"
## MODO GRABACIÓN DEL LIBRO VERDE (8/12/2026) sin ventana. Carga `laboratorios/LabLibroRojo.tscn` (el mismo LibroRojo que montan los kits de demo).
##   godot --headless --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/prueba_libro_verde_grabar.gd
## Comprueba: G con el libro abierto enciende/apaga la grabación; ← / → cambian el gesto (con vuelta); un gesto dibujado suma una muestra al gesto elegido y no escribe
## nada en la página; un gesto inválido no se guarda; Retroceso quita la última; Supr×2 borra todas (una sola no); 1/2/3 no pasan página mientras se graba; cerrar el
## libro apaga la grabación; y con la grabación apagada el libro reconoce y escribe como siempre.
## PROTEGE `nucleo/gesture_library.tres` (las muestras de Pablo): el libro graba en una biblioteca PROPIA de la prueba y sin guardar en disco; aun así se leen sus bytes al
## empezar y se comprueba, y si hiciera falta se restauran, al acabar.

const RUTA_LAB: String = "res://laboratorios/LabLibroRojo.tscn"
var _lr: LibroRojo = null
var _bytes_biblioteca: PackedByteArray = PackedByteArray()


func _trazos(nombre: String, escala: float = 120.0) -> Array:
	var c: Vector2 = _lr.zona_trazado()["centro"]
	var salida: Array = []
	for poli in LibroRojo.polilineas(nombre):
		var pts := PackedVector2Array()
		for q in poli:
			pts.append(c + (q as Vector2) * escala)
		var denso := PackedVector2Array([pts[0]])
		for j in range(1, pts.size()):
			for k in range(1, 9):
				denso.append(pts[j - 1].lerp(pts[j], float(k) / 8.0))
		salida.append(denso)
	return salida


func _pulsar_tecla(k: Key) -> void:
	_tecla(k, true)
	await avanzar(2)
	_tecla(k, false)
	await avanzar(2)


## Dibuja con el ratón de verdad (los eventos de `_gui_input`) y espera la pausa que cierra el gesto.
func _dibujar(trazos: Array) -> void:
	for t in trazos:
		var pts: PackedVector2Array = t
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = pts[0]
		_lr._gui_input(ev)
		for p in pts:
			var mv := InputEventMouseMotion.new()
			mv.position = p
			_lr._gui_input(mv)
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.pressed = false
		up.position = pts[pts.size() - 1]
		_lr._gui_input(up)
		await avanzar(1)
	# El libro pausa el árbol y el Reloj de la base se para con él: se espera por fotogramas (30 fps fijos).
	await avanzar(int(ceil((LibroRojo.PAUSA_GESTO + 0.4) * 30.0)))


func _ficha() -> Dictionary:
	return lanzador.pages[lanzador.page]


func _estado_pagina() -> String:
	return "%s | %s" % [str(lanzador._gesture_name_of(_ficha()["element"])), str(_lr.glifos_en_huecos())]


func _escenario() -> void:
	_bytes_biblioteca = FileAccess.get_file_as_bytes(GestureLibrary.PATH)
	_ok("0 se leen los bytes de gesture_library.tres para protegerlos", _bytes_biblioteca.size() > 0, "%d bytes" % _bytes_biblioteca.size())
	await _cuerpo()
	# Pase lo que pase: el archivo de Pablo queda como estaba.
	var despues: PackedByteArray = FileAccess.get_file_as_bytes(GestureLibrary.PATH)
	if despues != _bytes_biblioteca and _bytes_biblioteca.size() > 0:
		var f: FileAccess = FileAccess.open(GestureLibrary.PATH, FileAccess.WRITE)
		if f != null:
			f.store_buffer(_bytes_biblioteca)
			f.close()
		_ok("Z la prueba NO debía tocar gesture_library.tres (se ha restaurado)", false)
	_ok("Z gesture_library.tres idéntico byte a byte al empezar", FileAccess.get_file_as_bytes(GestureLibrary.PATH) == _bytes_biblioteca)


func _cuerpo() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_LAB, false)
	if lanzador == null:
		return
	for _i in range(60):                       # el lab abre el libro en cuanto se levanta el velo
		if paused:
			break
		await process_frame
	_lr = get_first_node_in_group("spellcaster").get_tree().root.find_child("LibroRojo", true, false) as LibroRojo
	_ok("1 el lab monta el libro y lo abre", _lr != null and _lr.abierto)
	if _lr == null:
		return
	_ok("1 la grabación está disponible (jugando desde el repo)", LibroRojo.grabacion_disponible(), "editor=%s" % str(OS.has_feature("editor")))
	# Biblioteca propia y sin disco: la de Pablo no se toca.
	var bib := GestureLibrary.new()
	_lr.biblioteca = bib
	_lr.guardar_en_disco = false
	lanzador.select_page(0)
	lanzador.clear_sequence()
	_lr.elegir_destino("nucleo")
	_ok("1 empieza sin grabar", not _lr.grabando)
	# Referencia (sin tocar la grabación): ¿pasa 2 de página en ESTE lab? Así el caso 8 compara con lo que el libro ya hacía antes.
	var n_pag0: int = mini(Repertoire.pages_available(Grimorio.PAGES), lanzador.pages.size())
	await _pulsar_tecla(KEY_2)
	var pasa_en_lab: bool = lanzador.page == 1
	print("INFO 1 en el lab, con el libro abierto y sin grabar, 2 %s de página (%d disponibles)" % ["PASA" if pasa_en_lab else "NO pasa", n_pag0])
	lanzador.select_page(0)

	# 2 · G con el libro abierto enciende y apaga; empieza en el primer glifo de la demo.
	await _pulsar_tecla(KEY_G)
	_ok("2 G enciende la grabación", _lr.grabando and _lr.abierto)
	_ok("2 empieza en el primer glifo de la demo (flecha)", _lr.grab_gesto() == String(LibroRojo.UNIVERSO_DEMO_GLIFOS[0]), _lr.grab_gesto())
	await _pulsar_tecla(KEY_G)
	_ok("2 G otra vez la apaga", not _lr.grabando and _lr.abierto)
	await _pulsar_tecla(KEY_G)
	_ok("2 y se vuelve a encender", _lr.grabando)
	_ok("2 el libro sigue abierto y el juego pausado", _lr.abierto and paused)

	# 3 · ← / → cambian el gesto, con vuelta.
	var n_grab: int = GestureLibrary.RECORDABLE.size()
	var idx0: int = GestureLibrary.RECORDABLE.find(_lr.grab_gesto())
	await _pulsar_tecla(KEY_RIGHT)
	_ok("3 → pasa al siguiente", _lr.grab_gesto() == GestureLibrary.RECORDABLE[(idx0 + 1) % n_grab], _lr.grab_gesto())
	await _pulsar_tecla(KEY_LEFT)
	await _pulsar_tecla(KEY_LEFT)
	_ok("3 ← vuelve y retrocede uno", _lr.grab_gesto() == GestureLibrary.RECORDABLE[posmod(idx0 - 1, n_grab)], _lr.grab_gesto())
	for _i in range(n_grab):
		await _pulsar_tecla(KEY_RIGHT)
	_ok("3 dar toda la vuelta con → deja el mismo gesto", _lr.grab_gesto() == GestureLibrary.RECORDABLE[posmod(idx0 - 1, n_grab)])
	# Se elige «fuego» yendo con las flechas (el primero de RECORDABLE).
	var seguridad: int = 0
	while _lr.grab_gesto() != "fuego" and seguridad < n_grab + 2:
		await _pulsar_tecla(KEY_RIGHT)
		seguridad += 1
	_ok("3 con las flechas se llega a «fuego» (con vuelta)", _lr.grab_gesto() == "fuego")
	await _pulsar_tecla(KEY_LEFT)
	_ok("3 ← desde el primero da la vuelta al último", _lr.grab_gesto() == GestureLibrary.RECORDABLE[n_grab - 1], _lr.grab_gesto())
	await _pulsar_tecla(KEY_RIGHT)
	_ok("3 y → desde el último vuelve a fuego", _lr.grab_gesto() == "fuego")

	# 4 · Un gesto dibujado suma una muestra y NO escribe en la página.
	var antes_pagina: String = _estado_pagina()
	_ok("4 «fuego» empieza sin muestras en la biblioteca de prueba", bib.sample_count("fuego") == 0)
	await _dibujar(_trazos("fuego"))
	_ok("4 un gesto dibujado suma una muestra a «fuego»", bib.sample_count("fuego") == 1, "%d" % bib.sample_count("fuego"))
	_ok("4 y se apunta cuántos trazos tiene", int(bib.trazos.get("fuego", 0)) == LibroRojo.polilineas("fuego").size(), str(bib.trazos))
	_ok("4 no se escribe nada en la página", _estado_pagina() == antes_pagina, _estado_pagina())
	_ok("4 ni empieza la tinta de escritura", not _lr.escribiendo())
	_ok("4 el trazo se limpia tras guardar", _lr._trazos.is_empty() and _lr._trazo.is_empty())
	await _dibujar(_trazos("fuego", 100.0))
	_ok("4 una segunda muestra", bib.sample_count("fuego") == 2, "%d" % bib.sample_count("fuego"))
	# Otro gesto con la flecha →.
	await _pulsar_tecla(KEY_RIGHT)
	var otro: String = _lr.grab_gesto()
	await _dibujar(_trazos("flecha"))
	_ok("4 la muestra va al gesto elegido (%s), no a otro" % otro, bib.sample_count(otro) == 1 and bib.sample_count("fuego") == 2, "%s=%d fuego=%d" % [otro, bib.sample_count(otro), bib.sample_count("fuego")])
	_ok("4 la página sigue igual", _estado_pagina() == antes_pagina)
	# Gesto inválido: un punto suelto.
	var c: Vector2 = _lr.zona_trazado()["centro"]
	var total_antes: int = bib.sample_count(otro)
	_lr._trazos = [PackedVector2Array([c])]               # un solo punto: `normalize` lo da por inválido
	var guardo_invalido: bool = _lr.cerrar_gesto()
	_ok("4 un gesto inválido no se guarda", not guardo_invalido and bib.sample_count(otro) == total_antes, _lr.aviso)

	# 5 · Retroceso quita la última; Supr×2 borra todas.
	await _pulsar_tecla(KEY_LEFT)             # de vuelta a fuego (2 muestras)
	_ok("5 de vuelta en fuego", _lr.grab_gesto() == "fuego")
	await _pulsar_tecla(KEY_BACKSPACE)
	_ok("5 Retroceso quita la última muestra", bib.sample_count("fuego") == 1, "%d" % bib.sample_count("fuego"))
	_ok("5 y no vacía la página ni cierra el libro", _estado_pagina() == antes_pagina and _lr.abierto and _lr.grabando)
	await _dibujar(_trazos("fuego"))
	await _dibujar(_trazos("fuego"))
	_ok("5 hay 3 muestras", bib.sample_count("fuego") == 3, "%d" % bib.sample_count("fuego"))
	await _pulsar_tecla(KEY_DELETE)
	_ok("5 Supr una sola vez no borra (queda armado)", bib.sample_count("fuego") == 3)
	await _pulsar_tecla(KEY_DELETE)
	_ok("5 Supr dos veces seguidas borra todas", bib.sample_count("fuego") == 0 and not bib.templates.has("fuego"), "%d" % bib.sample_count("fuego"))
	_ok("5 las de otro gesto siguen", bib.sample_count(otro) == 1)
	await _dibujar(_trazos("fuego"))
	await _pulsar_tecla(KEY_DELETE)
	await _pulsar_tecla(KEY_RIGHT)            # cambiar de gesto desarma el borrado
	await _pulsar_tecla(KEY_LEFT)
	await _pulsar_tecla(KEY_DELETE)
	_ok("5 cambiar de gesto entre dos Supr desarma el borrado", bib.sample_count("fuego") == 1, "%d" % bib.sample_count("fuego"))

	# 6 · Mientras se graba, 1/2/3 no pasan página.
	var pagina: int = lanzador.page
	await _pulsar_tecla(KEY_2)
	await _pulsar_tecla(KEY_3)
	_ok("6 mientras se graba, 2 y 3 no pasan página", lanzador.page == pagina and _lr.grabando, "página %d" % (lanzador.page + 1))

	# 7 · Cerrar el libro apaga la grabación.
	await _pulsar_tecla(KEY_ESCAPE)
	_ok("7 Escape cierra el libro y apaga la grabación", not _lr.abierto and not _lr.grabando and not paused)
	_lr.abrir()
	_ok("7 al reabrir el libro, la grabación sigue apagada", _lr.abierto and not _lr.grabando)
	await _pulsar_tecla(KEY_G)
	_ok("7 G enciende", _lr.grabando)
	_lr.cerrar()
	_ok("7 cerrar() también la apaga", not _lr.grabando)
	await avanzar(2)

	# 8 · Con la grabación apagada el libro reconoce y escribe como siempre; G cerrado no hace nada del libro.
	await _pulsar_tecla(KEY_G)
	_ok("8 con el libro cerrado, G no enciende la grabación", not _lr.grabando and not _lr.abierto)
	_lr.abrir()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	_lr.elegir_destino("nucleo")
	var n_antes: int = bib.sample_count("fuego")
	var ok_f: bool = _lr.cerrar_gesto(_trazos("fuego"))
	_ok("8 sin grabar, fuego en el núcleo entra en la página", ok_f and lanzador._gesture_name_of(_ficha()["element"]) == "fuego", lanzador.feedback_text)
	_ok("8 y no suma muestras", bib.sample_count("fuego") == n_antes)
	_lr.elegir_destino("hueco:0")
	await _pulsar_tecla(KEY_BACKSPACE)
	_ok("8 sin grabar, Retroceso no toca las muestras", bib.sample_count("fuego") == n_antes)
	await _pulsar_tecla(KEY_2)
	var n_pag: int = mini(Repertoire.pages_available(Grimorio.PAGES), lanzador.pages.size())
	_ok("8 sin grabar, 2 hace lo mismo que antes de grabar (pasa página si pasaba)", (lanzador.page == 1) == pasa_en_lab or n_pag < 2, "página %d de %d · abierto %s grabando %s dibujando %s accion %s" % [lanzador.page + 1, n_pag, str(_lr.abierto), str(_lr.grabando), str(_lr._dibujando), str(InputMap.has_action("pagina_2"))])
	lanzador.select_page(0)
	lanzador.clear_sequence()
	_lr.cerrar()
