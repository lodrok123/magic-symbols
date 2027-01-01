extends SceneTree
## SOLO CAPTURA (31/12, Tipi y Collo en la cancela de Monte Sumicio), con la cámara del juego. CON VENTANA:
##   godot --fixed-fps 30 --resolution 1280x720 --path . --script res://herramientas/captura_sumicio_guardias.gd -- --dir=C:/carpeta/

var _dir := "user://captura_sumicio_guardias/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_dir)
	Partida.carpeta = "user://captura_sumicio_guardias"
	Flags.nuevo()
	Misiones.nuevo()
	_fotos.call_deferred()


func _esperar(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("FOTO ", nombre)


func _poner(v: Node, p: Vector3) -> void:
	p.y = Terreno3D.y_pies(Terreno3D.celda_de(p))
	v._mid.position = p
	v._mid.pj.position = p
	v._mid.pj.girar_hacia(Vector3.FORWARD, 1.0, TAU)


func _fotos() -> void:
	change_scene_to_file("res://escenas/PruebaMonteSumicio.tscn")
	while current_scene == null or current_scene.get_node_or_null("Visita") == null or current_scene.get_node("Visita")._guardia == null:
		await process_frame
	var v := current_scene.get_node("Visita")
	var cancela: Vector3 = current_scene.get_node("Maqueta").guardia.global_position
	var lanz: Node = get_first_node_in_group("spellcaster")
	var reloj := Time.get_ticks_msec()
	while lanz != null and not v._mid.puede_lanzar() and Time.get_ticks_msec() - reloj < 40000:
		await process_frame
	_poner(v, cancela + Vector3(0.0, 0.0, 5.0))
	await _esperar(90)
	await _foto("1_llegada")
	_poner(v, cancela + Vector3(0.0, 0.0, 2.2))
	await _esperar(60)
	await _foto("2_ante_la_cancela")
	v._interactuar()
	await _esperar(10)
	await _foto("3_hablando")
	# La escolta, con Mid detrás.
	var n := 0
	var hecha := 0
	while int(v._fase) == v.Fase.ESCOLTA and n < 3000:
		if v._espera_cancela <= 0.0:
			_poner(v, v._guardia.position + Vector3(0.0, 0.0, 2.0))
		await process_frame
		n += 1
		if (hecha == 0 and n == 75) or (hecha == 1 and v._guardia.position.z < 33.0) or (hecha == 2 and v._guardia.position.z < 23.0):
			hecha += 1
			await _foto("4_escolta_%d" % hecha)
	await _esperar(30)
	await _foto("5_en_la_torre")
	_poner(v, cancela + Vector3(0.0, 0.0, 3.0))
	await _esperar(90)
	await _foto("6_despues_de_abrir")
	quit()
