extends "res://herramientas/capturas_gatipedro.gd"
## 27/12/2026 · CAPTURAS DE LA SAL COMO PARED y de la huida, en la sala PtGatipedro. NECESITA VENTANA:
##   godot --path . --fixed-fps 30 --resolution 1600x900 --script res://herramientas/capturas_gatipedro_sal.gd
## Deja en docs/conceptos/gatipedro/en_juego/ las s01…s08. Los gatos deciden solos: aquí solo se les coloca y se les asusta.


func _escenario() -> void:
	kit_de_pruebas = false
	root.get_window().size = Vector2i(1600, 900)
	await _huida_y_sal()
	await _pasillo()
	await _copia()


func _sala() -> void:
	if maqueta != null:
		maqueta.free()
		await avanzar(5)
	await cargar(ESCENA, true)
	await avanzar(20)
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sala = maqueta.get_node("Gatipedro")
	gatos.clear()
	for g in sala.gatos():
		gatos[g.apodo] = g
	await avanzar_s(3.0)
	maqueta.set("_hud_oculto", true)
	var texto_cam: CanvasItem = maqueta.get("_hud_cp") as CanvasItem
	if texto_cam != null:
		texto_cam.visible = false


func _andar(g: Gatopedro3D, hasta: float) -> void:
	var a: Vector3 = g.position - jugador.position
	a.y = 0.0
	if a.length() <= hasta:
		return
	var p: Vector3 = jugador.position + a.normalized() * 1.1 / 30.0
	jugador.position = p
	(jugador.get("pj") as Node3D).position = p


## Como `_hasta`, con Mid andando hacia él mientras tanto.
func _hasta_andando(g: Gatopedro3D, cond: Callable, max_s: float) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		if cond.call():
			return true
		await process_frame
		_andar(g, 2.0)
	return false


func _raya(celdas: Array) -> void:
	for c in celdas:
		var s := SalNivel.new()
		s.celda = c
		s.forma = "ranura"
		s.dir_txt = "e"
		s.position = _centro(c)
		maqueta.add_child(s)


## Huida en la sala grande hacia una raya de sal: la tira de fotogramas seguidos, el frenazo y la reacción.
func _huida_y_sal() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["hambriento"]
	_raya([Vector2i(20, 3), Vector2i(20, 4), Vector2i(20, 5)])
	_reponer(g, Vector2i(15, 4), Vector3(-1, 0, 0))
	await _jugadora(Vector2i(13, 4))
	await avanzar_s(3.5)                       # que se vaya el rótulo de la zona
	g.golpe(Hechizo.construir(FUEGO, {}), Vector3.RIGHT)
	_ok("s01 arranca a correr", await _hasta(func() -> bool: return g.moviendo == 2, 4.0))
	var del_juego: Camera3D = root.get_viewport().get_camera_3d()
	var cam: Camera3D = _camara_propia(32.0)
	var trozos: Array = []
	for i in range(8):
		var foco: Vector3 = g.position + Vector3(0.0, 0.5, 0.0)
		cam.global_position = foco + Vector3(0.0, 0.6, 0.8).normalized() * 8.0
		cam.look_at(foco)
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_viewport().get_texture().get_image()
		var trozo: Image = img.get_region(Rect2i(img.get_width() / 2 - 300, img.get_height() / 2 - 225, 600, 450))
		trozo.resize(400, 300, Image.INTERPOLATE_LANCZOS)
		trozos.append(trozo)
	del_juego.current = true
	cam.queue_free()
	_rejilla(trozos, "s01_huida_ocho_fotogramas_seguidos", 4)
	_ok("s02 llega a la sal y se frena", await _hasta(func() -> bool: return g.moviendo == 0 and g.position.x > _centro(Vector2i(18, 4)).x, 6.0),
		str(Terreno3D.celda_de(g.position)))
	await _capturar_en("s02_frena_ante_la_raya", _centro(Vector2i(20, 4)) + Vector3(-1.0, 0.3, 0), 8.0)
	_ok("s03 reacciona a la sal", await _hasta_andando(g, func() -> bool: return g.actuacion.secuencia == "sal" and g.actuacion.fotograma >= 18, 14.0),
		"%s %d en %s" % [g.actuacion.secuencia, g.actuacion.fotograma, str(Terreno3D.celda_de(g.position))])
	await _capturar_en("s03_reaccion_a_la_sal", g.position + Vector3(0.6, 0.5, 0), 4.5)


## El pasillo del aguador: acorralado, estornudo, sal diluida y cruzada.
func _pasillo() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["aguador"]
	var sal: SalNivel = SalNivel.en(self, Vector2i(29, 8))
	var detras := Vector3(-1, 0, 0.45)
	await _jugadora(Vector2i(25, 8))
	var t0: float = reloj.t
	while reloj.t - t0 < 12.0 and not g._acorralado:
		await process_frame
		_andar(g, 2.0)
	_ok("s04 acorralado", g._acorralado, str(Terreno3D.celda_de(g.position)))
	await _capturar_en("s04_acorralado_entre_sal_y_mid", g.position.lerp(jugador.position, 0.4) + Vector3(0, 0.4, 0), 9.0, detras)
	await _hasta_andando(g, func() -> bool: return g.actuacion.secuencia == "estornudo" and g.actuacion.fotograma >= 29, 14.0)
	_ok("s05 estornuda sobre la sal", g.actuacion.secuencia == "estornudo", "%s %d" % [g.actuacion.secuencia, g.actuacion.fotograma])
	await _capturar_en("s05_estornudo_sobre_la_sal", g.position + Vector3(1.0, 0.4, 0), 8.0, detras)
	await _hasta_andando(g, func() -> bool: return sal.diluida and Terreno3D.celda_de(g.position).x >= 29, 16.0)
	_ok("s06 cruza la sal diluida", sal.diluida and Terreno3D.celda_de(g.position).x >= 29, str(Terreno3D.celda_de(g.position)))
	await _capturar_en("s06_cruza_la_sal_diluida", _centro(Vector2i(29, 8)) + Vector3(0, 0.4, 0), 8.0, detras)


## La copia de la pesadilla cruza la sal; el real, al lado, no.
func _copia() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["hambriento"]
	_raya([Vector2i(19, 3), Vector2i(19, 4), Vector2i(19, 5)])
	_reponer(g, Vector2i(18, 4), Vector3(1, 0, 0))
	_quieto(g, true)
	await _jugadora(Vector2i(15, 4))
	var copia: GatipedroCopia = GatipedroCopia.crear(g, Vector3.RIGHT)
	g.habilidades.copia = copia
	_ok("s07 la copia llega a la sal", await _hasta(func() -> bool: return is_instance_valid(copia) and copia.position.x >= _centro(Vector2i(19, 4)).x - 0.3, 4.0))
	await _capturar_en("s07_copia_sobre_la_sal", _centro(Vector2i(19, 4)) + Vector3(-0.5, 0.4, 0), 7.0)
	await avanzar(8)
	await _capturar_en("s08_copia_ya_al_otro_lado", _centro(Vector2i(19, 4)) + Vector3(0.0, 0.4, 0), 8.0)
