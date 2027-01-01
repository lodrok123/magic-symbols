extends SceneTree
## SOLO CAPTURA (01/01/2027, MS-1145): la hoja cosida de Marimanta, con la cámara del juego. CON VENTANA:
##   godot --fixed-fps 30 --resolution 1280x720 --path . --script res://herramientas/captura_hoja_cosida.gd -- --dir=C:/carpeta/

const LeccionAgua = preload("res://nucleo/leccion_agua.gd")

var _dir := "user://captura_hoja_cosida/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_dir)
	Partida.carpeta = "user://captura_hoja_cosida/"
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
	# La Fraga andada, para que el mapa de la escena sea el suyo.
	Flags.i().poner(EncargoMarimanta.RECIBIDO)
	change_scene_to_file("res://escenas/PruebaBosqueProto02.tscn")
	await _esperar(90)
	var cola: Array = [Vector2i(82, 5)]
	var vistas := {Vector2i(82, 5): true}
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		Cartografia.registrar(c)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not vistas.has(n) and not Terreno3D.bloqueada(n) and not Terreno3D.es_vacio(n) and not Terreno3D.es_agua(n):
				vistas[n] = true
				cola.append(n)
	print("cartografiado ", Cartografia.porcentaje(), " %")
	change_scene_to_file("res://escenas/PruebaMonteSumicio.tscn")
	while current_scene == null or current_scene.get_node_or_null("Visita") == null or current_scene.get_node("Visita")._guardia == null:
		await process_frame
	var v := current_scene.get_node("Visita")
	var maq := current_scene.get_node("Maqueta")
	var lanz := get_first_node_in_group("spellcaster") as Lanzador3D
	var reloj := Time.get_ticks_msec()
	while not v._mid.puede_lanzar() and Time.get_ticks_msec() - reloj < 40000:
		await process_frame
	Flags.i().poner(CeremoniaCofre3D.FLAG_VISTA)
	for p in LeccionAgua.PASOS:
		Flags.i().poner(String(p))
	LeccionAgua.activa = true
	v._entrar(maq.torre, true)
	v._sala_torre.ir_a_planta(4)
	for i in v.AUDIENCIA.size():
		v._hablar_con_marimanta()
	v._mid.position = maq.cofre.global_position + Vector3(0, 0, 1.0)
	v._entregar_uniforme()
	while String(v._cofre_agua.estado_nombre()) == "apareciendo":
		await process_frame
	EncargoMarimanta.dar_sello_agua()
	Flags.i().poner(EncargoMarimanta.COFRE_AGUA)
	v._cofre_agua.abrir_ya()
	for f in EncargoMarimanta.PASOS:
		Flags.i().poner(String(f))
	EncargoMarimanta.sincronizar()
	v._mid.position = maq.marimanta.global_position + Vector3(0.5, 0, 1.4)
	v._mid.pj.position = v._mid.position
	v._posicion_en_torre = v._mid.position
	v._sala_torre.seguir(v._mid.position, 0.0, true)
	v._dialogo.text = ""
	await _esperar(90)
	await _foto("0_antes")
	v._interactuar()
	var h: Node = v._hoja
	if h == null:
		print("NO HAY ESCENA")
		quit(1)
		return
	for par: Array in [[1.4, "1a_dejando"], [1.95, "1_cuaderno"], [3.4, "2a_salen"], [5.4, "2_tres_cosas"], [7.2, "3a_libro"], [7.85, "3_hoja_entrando"], [9.2, "4a_cosiendo"],
			[9.75, "4_puntadas"], [10.1, "4b_destello"], [10.8, "4c_hoja"], [11.5, "5a_cierra"]]:
		while h.t < float(par[0]):
			await process_frame
		await _foto(String(par[1]))
	while v._hoja != null:
		await process_frame
	await _esperar(40)
	await _foto("5_final")
	var libro: Node = lanz.libro_rojo
	libro.abrir()
	await _esperar(12)
	await _foto("6_libro_latido")
	quit()
