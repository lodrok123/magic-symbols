extends "res://herramientas/escenario_base.gd"
## Prueba sin ventana de la sala de escaleras del lab de cámara (4/12/2026): la jugadora sube ANDANDO (con W, en el modo A mirando al norte)
## las dos escaleras, llega al piso 1 (nivel 3) y al piso 2 (nivel 6), y los pies suben sin saltos (medido por distancia recorrida, no por
## fotograma: sin ventana los fotogramas duran muy poco).
##   Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/prueba_escaleras_lab.gd


func _subir(desde: Vector2i, filas: int, etiqueta: String, nivel_esperado: int) -> void:
	colocar_jugador(desde)
	await avanzar(5)
	maqueta.set("_giro_cam", 0.0)
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_W
	tecla.physical_keycode = KEY_W
	tecla.pressed = true
	Input.parse_input_event(tecla)
	var objetivo_fila: int = desde.y - filas
	var antes: Vector3 = jugador.position
	var pendiente_max: float = 0.0       # subida (u) por unidad recorrida en el plano
	var inicio: float = reloj.t
	while reloj.t - inicio < 8.0:
		await process_frame
		var ahora: Vector3 = jugador.position
		var plano: float = Vector2(ahora.x - antes.x, ahora.z - antes.z).length()
		if plano > 0.05:
			pendiente_max = maxf(pendiente_max, absf(ahora.y - antes.y) / plano)
			antes = ahora
		if Terreno3D.celda_de(ahora).y <= objetivo_fila:
			break
	await avanzar_s(0.3)
	tecla.pressed = false
	Input.parse_input_event(tecla)
	await avanzar(5)
	var c: Vector2i = Terreno3D.celda_de(jugador.position)
	_ok("%s: llega arriba andando (casilla %s, nivel %d)" % [etiqueta, str(c), Terreno3D.altura_en(c)], Terreno3D.altura_en(c) == nivel_esperado,
		"y %.2f · suelo %.2f" % [jugador.position.y, Terreno3D.y_pies(c)])
	# La rampa de un peldaño sube 1,035 u en 2,3 u (pendiente 0,45); un escalón de golpe daría pendientes de 10 o más.
	_ok("%s: los pies suben sin saltos (pendiente máx. %.2f)" % [etiqueta, pendiente_max], pendiente_max < 1.0)


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	await cargar("res://laboratorios/LabCamaraPerspectivaEscaleras3D.tscn", false)
	_ok("1 la sala monta pisos y escaleras del pack", Terreno3D.altura_en(Vector2i(14, 8)) == 2 and Terreno3D.altura_en(Vector2i(8, 3)) == 4
		and Terreno3D.rampas_acotadas.size() == 8 and maqueta.find_children("*", "", true, false).any(func(n): return n.scene_file_path.ends_with("lost_stair_b.tscn")))
	maqueta.call("fijar_modo", 1, 3)
	await avanzar_s(1.0)
	await _subir(Vector2i(11, 13), 5, "2 escalera 1 (al piso 1)", 2)
	await _subir(Vector2i(7, 9), 5, "3 escalera 2 (al piso 2)", 4)
	# Detrás del piso 1 (abajo, al norte) mirando al norte: ¿qué acerca la cámara?
	colocar_jugador(Vector2i(14, 5))
	maqueta.set("_giro_cam", 0.0)
	maqueta.set("_camara_salto", true)
	await avanzar_s(1.5)
	var cam: Camera3D = maqueta.get("_camara")
	var tam: Vector2 = root.get_viewport().get_visible_rect().size
	var py: float = cam.unproject_position(jugador.position).y / tam.y
	var extra: float = float(maqueta.get("_elev_extra"))
	var fr: float = float(maqueta.get("_fraccion_pared"))
	_ok("4 detrás del piso 1 la cámara SUBE en vez de acercarse: +%.0f°, distancia al %.0f %%, pies al %.0f %% del alto" % [extra, fr * 100.0, py * 100.0],
		extra > 0.5 and fr > 0.9 and py < 0.9)
	# Y al volver a campo abierto vuelve a su picado.
	colocar_jugador(Vector2i(17, 13))
	await avanzar_s(3.0)
	_ok("5 en campo abierto vuelve a su picado (+%.1f°)" % float(maqueta.get("_elev_extra")), float(maqueta.get("_elev_extra")) < 0.5)
