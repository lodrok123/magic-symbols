extends SceneTree
## 01/01/2027 (MS-1145) · Fotos de la lección de agua con la cámara del juego: las tres paradas antes, a medias y resueltas, y la línea de rocas desde arriba.
##   godot --fixed-fps 30 --path . --script res://herramientas/captura_leccion_agua.gd -- salida=C:/ruta/carpeta [solo=norte]   (norte: el tapón de rocas de detrás de la torre)

const LeccionAgua = preload("res://nucleo/leccion_agua.gd")
const Probar = preload("res://herramientas/probar_leccion_agua.gd")

var _salida := "user://capturas_leccion/"


func _initialize() -> void:
	_correr.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_salida.path_join(nombre + ".png"))
	print("foto ", nombre)


func _lec() -> Node:
	return current_scene.get_node("LeccionAguaExterior")


func _suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, Terreno3D.y_pies(Terreno3D.celda_de(p)) + Terreno3D.realce_en(p), p.z)


func _montar(donde: String, mid_en: Vector3) -> void:
	Probar.preparar_partida(donde)
	change_scene_to_file("res://escenas/PruebaMonteSumicio.tscn")
	await process_frame
	for i in 900:
		await process_frame
		var v: Node = current_scene.get_node_or_null("Visita") if current_scene != null else null
		if v != null and v.get("_mid") != null and v.is_physics_processing():
			break
	await _frames(40)
	var visita: Node = current_scene.get_node("Visita")
	Atuendos.poner(visita._mid.pj, "atuendo_sumicio")
	Probar.poner_paginas(get_first_node_in_group("spellcaster"))
	CicloDia3D.HORA = 12.0
	Probar._poner(visita._mid, _suelo(mid_en))


## Marimanta, ya en su parada.
func _colocar_marimanta() -> void:
	for i in 600:
		if _lec().marimanta != null:
			break
		await process_frame
	_lec().colocar_en_parada()
	await _frames(100)


func _correr() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("salida="):
			_salida = a.trim_prefix("salida=")
	DirAccess.make_dir_recursive_absolute(_salida)
	Partida.carpeta = "user://partidas_captura_leccion_agua/"
	Partida.AUTOGUARDADO = false
	LeccionAgua.activa = true

	await _montar("torre", Vector3(22.6, 0.0, 1.3))
	await _frames(60)
	await _foto("norte_0_oeste")
	Probar._poner(current_scene.get_node("Visita")._mid, _suelo(Vector3(30.0, 0.0, 1.3)))
	await _frames(60)
	await _foto("norte_1_este")
	Probar._poner(current_scene.get_node("Visita")._mid, _suelo(Vector3(24.0, 0.0, 16.6)))
	await _frames(60)
	await _foto("norte_2_desde_la_puerta")
	if OS.get_cmdline_user_args().has("solo=norte"):
		quit()
		return

	await _montar("torre", Vector3(27.6, 0.0, 17.6))
	await _colocar_marimanta()
	var visita: Node = current_scene.get_node("Visita")
	var casa: Node3D = current_scene.get_node("Maqueta").torre
	print("hueco de la puerta de la torre: ", casa.to_global(visita._hueco_puerta(casa)))
	await _foto("torre_1_antes")
	_lec().lumbres[0].apagar_llama()
	await _frames(45)
	await _foto("torre_2_medias")
	_lec().lumbres[1].apagar_llama()
	_lec().lumbres[2].apagar_llama()
	await _frames(45)
	await _foto("torre_3_resuelto")

	await _montar("corral", Vector3(42.1, 0.0, 43.0))
	await _colocar_marimanta()
	await _foto("corral_1_antes")
	_lec().abrevadero.llenar_chorro(1.0, "agua")
	await _frames(45)
	await _foto("corral_2_medias")
	_lec().abrevadero.llenar_chorro(2.0, "agua")
	await _frames(240)
	await _foto("corral_3_resuelto")

	await _montar("camino", Vector3(32.6, 0.0, 54.6))
	await _colocar_marimanta()
	await _foto("camino_1_antes")
	var arriba := Camera3D.new()
	arriba.fov = 50.0
	current_scene.add_child(arriba)
	arriba.look_at_from_position(Vector3(35.6, 34.0, 78.0), Vector3(35.6, 1.0, 57.0))
	var de_juego := root.get_camera_3d()
	arriba.make_current()
	await _frames(10)
	await _foto("camino_0_linea_desde_arriba")
	de_juego.make_current()
	_lec().pena.calentar()
	await _frames(30)
	await _foto("camino_2_medias")
	_lec().pena.romper()
	await _frames(150)
	await _foto("camino_3_resuelto")
	LeccionAgua.activa = false
	quit(0)
