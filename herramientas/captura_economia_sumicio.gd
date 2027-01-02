extends SceneTree
## SOLO CAPTURA (2/1/2027, la economía de prueba de Monte Sumicio), con la cámara del juego. CON VENTANA:
##   godot --fixed-fps 30 --resolution 1280x720 --path . --script res://herramientas/captura_economia_sumicio.gd -- --dir=C:/carpeta/

const Probar = preload("res://escenas/probar_economia_sumicio.gd")

var _dir := "user://captura_economia_sumicio/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_dir)
	Partida.carpeta = "user://captura_economia_sumicio"
	Partida.AUTOGUARDADO = false
	Probar.preparar_partida()
	_fotos.call_deferred()


func _esperar(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("FOTO ", nombre)


func _mid_en(mid: Jugador3D, p: Vector3, hacia: Vector3) -> void:
	var q := Vector3(p.x, Terreno3D.y_pies(Terreno3D.celda_de(p)) + Terreno3D.realce_en(p), p.z)
	mid.pj.position = q
	mid.position = q
	mid.mirar_hacia(hacia)


func _fotos() -> void:
	change_scene_to_file("res://escenas/PruebaMonteSumicio.tscn")
	while current_scene == null or current_scene.get_node_or_null("Visita") == null or current_scene.get_node("Visita")._guardia == null:
		await process_frame
	var v := current_scene.get_node("Visita")
	var lanz := get_first_node_in_group("spellcaster") as Lanzador3D
	var reloj := Time.get_ticks_msec()
	while not v._mid.puede_lanzar() and Time.get_ticks_msec() - reloj < 40000:
		await process_frame
	Probar.poner_libro(lanz)
	Atuendos.poner(v._mid.pj, "atuendo_sumicio")
	CicloDia3D.HORA = 12.0
	var eco := current_scene.get_node("EconomiaSumicio")
	var olla: Reactivo3D = eco.olla
	var o := olla.global_position
	_mid_en(v._mid, o + Vector3(-1.9, 0.0, 0.45), Vector3.RIGHT)
	await _esperar(150)
	await _foto("eco_olla_apagada")
	olla.encender_llama()
	await _esperar(120)
	await _foto("eco_olla_encendida")
	# La tienda.
	Tiendas.abrir("sumicio")
	await _esperar(40)
	for n in root.find_children("*", "CanvasLayer", true, false):
		if n is TiendaUI and n.abierta:
			n.elegir(5)          # la zanahoria: baja la lista y quedan a la vista las dos verduras
			await _esperar(30)
			await _foto("eco_tienda")
			n.cerrar()
	paused = false
	await _esperar(10)
	for par in [[0, "eco_setas"], [2, "eco_setas_2"]]:
		var s: Node3D = eco.setas[par[0]]
		_mid_en(v._mid, s.global_position + Vector3(0.6, 0.0, 1.3), Vector3.FORWARD)
		await _esperar(150)
		await _foto(par[1])
	quit()
