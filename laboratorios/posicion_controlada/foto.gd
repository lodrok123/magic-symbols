extends RefCounted
## `-- --foto=<carpeta>`: juega cinco momentos y guarda las capturas (hace falta ventana).

var sala: Node3D
var carpeta: String


func sacar(sala_: Node3D, carpeta_: String) -> void:
	sala = sala_
	carpeta = carpeta_
	DirAccess.make_dir_recursive_absolute(carpeta)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.remove_absolute(sala.registro.ruta)
	sala.registro.cargar()
	await _espera(1.0)
	await _guardar("1_base")
	# Apuntando a distancia en la variante B.
	sala.elegir_variante("B")
	sala.cargar_receta(0)
	sala.empezar("tecla")
	sala.cursor = Vector2i(2, -1) + Vector2i(-2, -1)
	await _espera(0.4)
	await _guardar("2_apuntando")
	sala.cursor = Vector2i(0, 0)
	sala.soltar("tecla")
	await _espera(1.6)
	await _guardar("3_pilar_bajo_los_pies")
	sala.reiniciar()
	sala.cargar_receta(4)
	sala.mirada = 3
	sala.andar(Vector2i.DOWN)
	sala.mirada = 0
	await _espera(0.5)
	sala.lanzar(sala.estado["jugadora"] + Vector2i.RIGHT)
	await _espera(1.6)
	await _guardar("4_muro_de_3")
	await _resto()
	sala.elegir_variante("D")
	sala.alternar_tabla()
	await _espera(0.4)
	await _guardar("9_tabla")
	sala.get_tree().quit()


## Lo demás que dibuja la sala, para mirar que cada efecto cae en su marco.
func _resto() -> void:
	for caso: Array in [["5_columna_fuego", 3], ["6_haz", 6], ["7_muro_fuego", 5], ["8_suelo", 8]]:
		sala.reiniciar()
		sala.cargar_receta(caso[1])
		sala.mirada = 0
		var destino: Vector2i = Vector2i(1, 2) if sala.usa_posicion() else Vector2i(1, 0)
		if sala.usa_posicion():
			sala.andar(Vector2i.DOWN)
			sala.andar(Vector2i.DOWN)
			sala.mirada = 0
		if caso[0] == "6_haz":
			sala.mirada = 2
		sala.lanzar(destino)
		await _espera(2.0 if caso[0] == "6_haz" else 1.2)     # el haz tarda en brotar
		await _guardar(caso[0])
	# Los tres retos resueltos de verdad, para que la tabla tenga números.
	sala.elegir_variante("D")
	var retos: Dictionary = sala.Busqueda.retos("D")
	for reto: String in ["brasero", "caja", "subir"]:
		sala.reiniciar()
		for paso: Dictionary in retos[reto]["pasos"]:
			await _paso(paso)
		await _espera(0.4)


func _paso(paso: Dictionary) -> void:
	if paso.has("andar"):
		sala.andar(paso["andar"])
		await _espera(0.2)
	elif paso.has("esperar"):
		await _espera(15.0)
	else:
		sala.glifos = (paso["lanzar"] as Dictionary).duplicate()
		sala.elemento = paso["elemento"]
		sala.mirada = sala.Mundo.DIRS.find(paso["dir"])
		sala.lanzar(paso["casilla"])
		await _espera(0.9)


func _espera(s: float) -> void:
	await sala.get_tree().create_timer(s).timeout


func _guardar(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	sala.get_viewport().get_texture().get_image().save_png(carpeta.path_join(nombre + ".png"))
