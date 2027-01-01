extends SceneTree
## SOLO CAPTURA (31/12, la ceremonia del agua y la cuarta página), con la cámara del juego. CON VENTANA:
##   godot --fixed-fps 30 --resolution 1280x720 --path . --script res://herramientas/captura_sumicio_agua.gd -- --dir=C:/carpeta/

var _dir := "user://captura_sumicio_agua/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_dir)
	Partida.carpeta = "user://captura_sumicio_agua"
	Partida.AUTOGUARDADO = false
	Flags.nuevo()
	Estado.nuevo()
	Misiones.nuevo()
	_fotos.call_deferred()


func _esperar(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("FOTO ", nombre)


func _fotos() -> void:
	change_scene_to_file("res://escenas/PruebaMonteSumicio.tscn")
	while current_scene == null or current_scene.get_node_or_null("Visita") == null or current_scene.get_node("Visita")._guardia == null:
		await process_frame
	var v := current_scene.get_node("Visita")
	var maq := current_scene.get_node("Maqueta")
	var lanz := get_first_node_in_group("spellcaster") as Lanzador3D
	var reloj := Time.get_ticks_msec()
	while not v._mid.puede_lanzar() and Time.get_ticks_msec() - reloj < 40000:
		await process_frame
	# La página 1, con su hechizo de fuego, como llegaría ella.
	lanz.select_page(0)
	lanz.place_element("fuego")
	lanz.place_sigil("flecha")
	v._entrar(maq.torre, true)
	v._sala_torre.ir_a_planta(4)
	for i in v.AUDIENCIA.size():
		v._hablar_con_marimanta()
	v._mid.position = maq.cofre.global_position + Vector3(0, 0, 1.0)
	v._entregar_uniforme()
	while String(v._cofre_agua.estado_nombre()) == "apareciendo":
		await process_frame
	v._mid.position = v._nodo_cofre_agua.global_position + Vector3(0, 0, 1.2)
	v._mid.pj.position = v._mid.position
	v._sala_torre.seguir(v._mid.position, 0.0, true)
	v._dialogo.text = ""
	await _esperar(90)
	await _foto("1_cofre_antes")
	v._interactuar()
	var c: CeremoniaCofre3D = v._ceremonia
	c.dibujo_en_prueba = true
	while c.fase_anticipacion != "tiembla":
		await process_frame
	await _esperar(10)
	await _foto("2a_temblor")
	while c.fase_anticipacion != "estallido":
		await process_frame
	await _esperar(5)
	await _foto("2_estallido")
	await _esperar(30)
	await _foto("2b_runa")
	while c.dibujo != "dibujando":
		await process_frame
	await _esperar(30)
	await _foto("3a_por_dibujar")
	var hecha := false
	for n in 600:
		if c.dibujo != "dibujando":
			break
		var i: int = c._trazo_i
		c._repasar(c._punto_guia(i, c._trazo_s + 0.02 if not (c._mios[i] as PackedVector2Array).is_empty() else 0.0))
		if not hecha and c.escritura > 0.6:
			hecha = true
			await _foto("3_dibujando")
		await process_frame
	while not c.esperando_input:
		await process_frame
	await _esperar(120)
	await _foto("4_lamina")
	c.continuar()
	while v._ceremonia != null:
		await process_frame
	await _esperar(60)
	await _foto("5_despues")
	for i in v.ENCARGO.size():
		v._marimanta_despues()
		if i == 2:
			await _esperar(20)
			await _foto("6_encargo")
	for f in EncargoMarimanta.PASOS:
		Flags.i().poner(String(f))
	EncargoMarimanta.sincronizar()
	for i in v.ENTREGA.size():
		v._marimanta_despues()
	await _esperar(40)
	await _foto("7_entrega")
	var libro: Node = lanz.libro_rojo
	libro.abrir()
	await _esperar(12)
	await _foto("8_libro_latido")
	await _esperar(90)
	await _foto("9_libro_cuarta")
	quit()
