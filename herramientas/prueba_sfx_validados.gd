extends SceneTree
var fallos: int = 0
func ok(b: bool, texto: String) -> void:
	print(("OK " if b else "FALLO ") + texto)
	if not b: fallos += 1
func _elegido(cfg: Dictionary, nombre: String, archivo: String) -> void:
	var usa: Array = Sfx.archivos_de(cfg)
	var hay: bool = ResourceLoader.exists("res://audio/" + archivo)
	ok(bool(cfg.get("validado", false)) and (usa.has(archivo) if hay else usa == cfg["f"]), "elegido en la lámina: %s → %s" % [nombre, usa])
	for a in usa:
		ok(load("res://audio/" + String(a)) is AudioStream, "se carga " + String(a))
func _gota(mundo: Node3D) -> void:
	var b := Combate3D.Botin3D.new()
	b.tipo = Combate3D.Botin3D.TIPO_TINTA
	b.valor = 4.0
	mundo.add_child(b)
	b._coger()
func _initialize() -> void: call_deferred("probar")
func probar() -> void:
	Estado.nuevo()
	Flags.nuevo()
	var ui := TiendaUI.new()
	root.add_child(ui)
	await process_frame
	Estado.i().oro = 50
	Tiendas.abrir("alquimista")
	await process_frame
	Sfx.REGISTRAR = true
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	ok(ui.comprar(), "compra real realizada")
	ok(Sfx.veces("comprar") == 1 and Sfx.veces("moneda") == 0, "la tienda usa el sonido elegido al comprar")
	ui.cambiar_modo(true)
	await process_frame
	Sfx._ultima.clear()
	ok(ui.vender(), "venta real realizada")
	ok(Sfx.veces("comprar") == 2 and Sfx.veces("moneda") == 0, "la tienda usa el mismo sonido elegido al vender")
	ui.cerrar()
	ui.queue_free()
	ok(Sfx.archivos_de(Sfx.CATALOGO["comprar"]) == ["kenney_comprar_0.ogg"], "compra: solo variante 1")
	ok(Sfx.archivos_de(Sfx.CATALOGO["ui_tick"]) == ["kenney_clic_1.ogg"], "menú: solo clic 2")
	ok(Sfx.archivos_de(Sfx.CATALOGO["recoger"]) == ["kenney_recoger_0.ogg"], "recogida: solo clic 1")
	ok(absf(db_to_linear(float(Sfx.CATALOGO["comprar"]["db"]) + 8.0) - 0.8) < 0.0001, "compra: amplitud anterior multiplicada por 0,8")
	for archivo in Sfx.archivos_de(Sfx.CATALOGO["pagina"]):
		var s: AudioStream = load("res://audio/" + String(archivo))
		ok(s != null and s.get_length() <= 0.4, "recorte de página menor que la animación: " + String(archivo))
	var l := Lanzador3D.new()
	root.add_child(l)
	for elemento in ["fuego", "agua", "hielo", "rayo", "viento", "tierra"]:
		Sfx._ultima.clear()
		Sfx.vaciar_registro()
		l._sonar_fase_v2("carga", elemento)
		ok(Sfx.veces(elemento + "_carga") == 1 and Sfx.veces("conjuro_arcano") == 0, elemento + ": carga elemental sin escritura al lanzar desde la página")
	l.queue_free()
	# 22/12: lo elegido en la lámina de estridentes. Los `sn_*` no viajan en git: sin ellos suena el respaldo «f».
	for par in [["amb_pajaros", "sn_amb_pajaros_0.ogg"], ["tinta_sube", "sn_tinta_sube_0.ogg"], ["brasero_linde_paso", "sn_brasero_linde_paso_0.ogg"], ["aviso_ataque", "sn_aviso_ataque_0.ogg"],
			["arco", "lc_arco_0.ogg"], ["secado", "lc_secado_0.ogg"], ["reja_hierro", "kenney_reja_hierro_0.ogg"]]:
		_elegido(Sfx.CATALOGO[par[0]], par[0], par[1])
	for par in [["conversacion_voz", "sn_conversacion_voz_0.ogg"], ["arco", "lc_arco_0.ogg"]]:
		_elegido(Sfx3D.CATALOGO[par[0]], "3D " + String(par[0]), par[1])
	# 22/12 (Pablo): la tinta no suena en cada gota; una recogida sutil por tanda.
	var mundo := Node3D.new()
	root.add_child(mundo)
	Sfx._ultima.clear()
	Sfx.vaciar_registro()
	Combate3D.Botin3D._ultima_tinta_ms = -100000
	for i in 5:
		_gota(mundo)
		await create_timer(0.1).timeout
	ok(Sfx.veces("recoger_tinta") == 1, "tinta: cinco gotas seguidas suenan una vez (%d)" % Sfx.veces("recoger_tinta"))
	Combate3D.Botin3D._ultima_tinta_ms = Time.get_ticks_msec() - Combate3D.Botin3D.TANDA_TINTA_MS - 1
	_gota(mundo)
	ok(Sfx.veces("recoger_tinta") == 2, "tinta: pasada la tanda, la siguiente vuelve a sonar")
	mundo.queue_free()
	Sfx.REGISTRAR = false
	print("TOTAL DE FALLOS: ", fallos)
	quit(1 if fallos else 0)
