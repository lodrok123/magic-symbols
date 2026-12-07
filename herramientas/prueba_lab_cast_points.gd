extends SceneTree
## PRUEBA del modo CAST POINTS del lab de VFX (7/12, laboratorios/lab_cast_points_vfx.gd), sin ventana:
##   0  Ctrl+P lo pone y lo quita; con el argumento «cast-points» el lab arranca con él puesto y la cámara libre
##   A  para cada familia (bola, zona, pilar, muro, barrera, onda, haz): apuntar crea la carga en la mano libre; soltar hace el gesto de CastPoints.POR_FAMILIA;
##      en su instante el hechizo nace en el cast point (la marca amarilla queda ahí) y sale el efecto; la bola es la MISMA carga, que sale volando
##   B  pausa (K) congela el gesto; J avanza un paso; L cámara lenta
##   C  Espacio una vez apunta y la carga se queda en bucle (sin sostener la tecla); otra vez dispara; Retroceso cancela
##   godot --headless --path . --script res://herramientas/prueba_lab_cast_points.gd

var _lab: Node3D = null
var _fallos: int = 0


func _initialize() -> void:
	_correr()


func _ok(n: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + n + ("  " + info if info != "" else ""))
	if not bien:
		_fallos += 1


func _seg(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _correr() -> void:
	await process_frame
	_lab = (load("res://laboratorios/LabVfxComparativa3D.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_lab)
	await _seg(0.5)
	const Modo = preload("res://laboratorios/lab_cast_points_vfx.gd")
	var ev := InputEventKey.new()
	ev.keycode = KEY_P
	ev.ctrl_pressed = true
	ev.pressed = true
	_lab._unhandled_input(ev)
	await process_frame
	var m: Node = Modo.de(_lab)
	_ok("0 Ctrl+P pone el modo y la cámara libre", m != null and int(_lab.get("camara_actual")) == (_lab.get("CAMARAS") as Array).find("libre"))
	if m == null:
		quit(1)
		return
	_ok("0 el panel enseña el modo", String((_lab.get("_panel") as Label).text).contains("MODO CAST POINTS"))
	for i in CastPoints.FAMILIAS.size():
		var fam: String = String(CastPoints.FAMILIAS[i])
		m.call("elegir", i)
		var esperado: String = String(CastPoints.POR_FAMILIA[fam])
		_ok("A %s: usa el gesto de la tabla del juego (%s)" % [fam, esperado], String(m.call("id")) == esperado)
		m.call("empezar_apuntar")
		await process_frame
		var carga: Node3D = m.get("_carga")
		_ok("A %s: apuntar crea la carga, en la mano libre" % fam, carga != null and is_instance_valid(carga) and bool(carga.call("esta_cargando")) and carga.global_position.distance_to(m.call("mano_libre")) < 0.05)
		await _seg(0.4)
		var n_ef: int = (_lab.get("_efectos") as Node3D).get_child_count()
		m.call("soltar_apuntar")
		await process_frame
		_ok("A %s: soltar empieza el gesto %s" % [fam, esperado], String(m.get("estado")) == "gesto" and String((_lab.call("estado_gesto") as Dictionary)["id"]) == esperado, str(_lab.call("estado_gesto")))
		var t: float = 0.0
		while String(m.get("estado")) == "gesto" and t < 4.0:
			await process_frame
			t += 1.0 / 60.0
		var u: Dictionary = m.get("ultimo")
		var nacio: MeshInstance3D = m.get("_marca_nacio")
		_ok("A %s: nace en el instante y la marca amarilla queda en el cast point" % fam, not u.is_empty() and String(u["id"]) == esperado and nacio.visible and nacio.global_position.distance_to(u["punto"]) < 0.001, str(u))
		var origen: String = String(CastPoints.datos(esperado)["origen"])
		if origen == "mano_libre":
			_ok("A %s: con origen en la mano nace a ≤ 0,15 u de la mano libre" % fam, float(u["dist_mano"]) <= 0.15, "%.3f" % float(u["dist_mano"]))
		if fam == "haz":
			_ok("A haz (fuego): la carga estalla con su destello en el cast point, no sale volando", carga != null and is_instance_valid(carga) and carga.get_node_or_null("Destello") != null and not bool(carga.get("proyectil")) and carga.global_position.distance_to(u["punto"]) < 0.001)
		if fam == "bola":
			_ok("A bola: sale la MISMA carga volando", carga != null and is_instance_valid(carga) and bool(carga.get("proyectil")))
		else:
			var ef: Node3D = _lab.get("ultimo_efecto")
			_ok("A %s: sale el efecto de su figura" % fam, (_lab.get("_efectos") as Node3D).get_child_count() >= n_ef and ef != null and ef != carga)
			if ef != null and ["zona", "pilar", "muro", "barrera"].has(fam):
				var dst: Vector3 = m.call("destino_figura")
				_ok("A %s: la figura se planta en el destino (una casilla delante), no a los pies" % fam, Vector2(ef.global_position.x, ef.global_position.z).distance_to(Vector2(dst.x, dst.z)) < 0.01 and dst.distance_to(Vector3.ZERO) > 1.0)
		await _seg(0.6)
	# --- B · pausa, paso y cámara lenta ---
	m.call("elegir", 2)
	m.call("lanzar_sin_carga")
	await process_frame
	await process_frame
	var k := InputEventKey.new()
	k.keycode = KEY_K
	k.pressed = true
	_lab._unhandled_input(k)
	await process_frame                                 # el time_scale nuevo vale desde el fotograma siguiente
	await process_frame
	var ap: AnimationPlayer = (_lab.get("_pj") as Pj3D)._ap
	var pos0: float = ap.current_animation_position
	await _seg(0.3)
	_ok("B K pausa: el gesto no avanza", bool(m.get("pausa")) and is_equal_approx(ap.current_animation_position, pos0) and Engine.time_scale == 0.0, "%.4f → %.4f" % [pos0, ap.current_animation_position])
	var j := InputEventKey.new()
	j.keycode = KEY_J
	j.pressed = true
	_lab._unhandled_input(j)
	await process_frame
	await process_frame
	await process_frame
	_ok("B J avanza un paso y vuelve a parar", ap.current_animation_position > pos0 and Engine.time_scale == 0.0, "%.4f → %.4f" % [pos0, ap.current_animation_position])
	_lab._unhandled_input(k)
	var l := InputEventKey.new()
	l.keycode = KEY_L
	l.pressed = true
	_lab._unhandled_input(l)
	_ok("B L cámara lenta ×0,25", is_equal_approx(Engine.time_scale, 0.25))
	_lab._unhandled_input(l)
	_lab._unhandled_input(l)                            # ×0,1 → ×1
	# --- C · Espacio una vez = apuntar con la carga en bucle; otra vez = disparar; Retroceso cancela ---
	while String(m.get("estado")) != "quieto":
		await process_frame
	await _seg(0.5)
	m.call("elegir", 0)
	var sp := InputEventKey.new()
	sp.keycode = KEY_SPACE
	sp.pressed = true
	_lab._unhandled_input(sp)
	await process_frame
	var cb: Node3D = m.get("_carga")
	_ok("C Espacio (1.ª) apunta y empieza la carga", String(m.get("estado")) == "apuntando" and cb != null and bool(cb.call("esta_cargando")))
	var conv: Node = cb.get_node_or_null("Carga/Convergencia") if cb != null else null
	await _seg(2.5)
	var ch1: Array = conv.call("estado_chispas") if conv != null and is_instance_valid(conv) else []
	await _seg(0.2)
	var ch2: Array = conv.call("estado_chispas") if conv != null and is_instance_valid(conv) else []
	_ok("C sin tocar nada, a los 2,7 s sigue apuntando y la carga en bucle (llena, cargando y con las chispas cayendo)", String(m.get("estado")) == "apuntando" and is_instance_valid(cb) and bool(cb.call("esta_cargando"))
		and float(cb.call("progreso_carga")) >= 0.999 and ch1.size() > 0 and ch1.size() == ch2.size() and str(ch1[0]["pos"]) != str(ch2[0]["pos"]), "chispas %d" % ch1.size())
	_lab._unhandled_input(sp)
	await process_frame
	_ok("C Espacio (2.ª) dispara: empieza el gesto", String(m.get("estado")) == "gesto")
	while String(m.get("estado")) != "quieto":
		await process_frame
	await _seg(0.5)
	_lab._unhandled_input(sp)
	await process_frame
	var cc: Node3D = m.get("_carga")
	var bs := InputEventKey.new()
	bs.keycode = KEY_BACKSPACE
	bs.pressed = true
	_lab._unhandled_input(bs)
	await _seg(0.4)
	_ok("C Retroceso deja de apuntar sin lanzar y apaga la carga", String(m.get("estado")) == "quieto" and (cc == null or not is_instance_valid(cc)) and m.get("_carga") == null)
	_lab._unhandled_input(ev)
	await process_frame
	_ok("0 Ctrl+P lo quita y el tiempo vuelve a ×1", Modo.de(_lab) == null or (Modo.de(_lab) as Node).is_queued_for_deletion() and is_equal_approx(Engine.time_scale, 1.0))
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
