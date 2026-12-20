extends "res://herramientas/escenario_base.gd"
## 21/12/2026 · A/B DEL ASPECTO DEL HAZ DE GAS EN EL JUEGO (HazGas.ATACANTE_EN_JUEGO). CON VENTANA, a tiempo fijo:
##   godot --fixed-fps 30 --path . --resolution 1600x900 -s res://herramientas/captura_ab_hazgas.gd -- etiqueta=on|off|off2 [escena=res://escenas/PruebaBosqueProto02.tscn] [casilla=66,55] [salida=output/ab_tirones/hazgas]
## Pone a la jugadora en la casilla y espera a que nazca el primer «HazGas…» (un haz de agua o fuego del nivel); medio segundo de juego después (frames fijos)
## saca la foto <salida>/hazgas_<etiqueta>.png. Compara con `herramientas/comparar_fotos_ab.py`.


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/PruebaBosqueProto02.tscn"
	var etiqueta: String = "on"
	var salida: String = "output/ab_tirones/hazgas"
	var casilla := Vector2i(66, 55)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("etiqueta="):
			etiqueta = a.substr(9)
		elif a.begins_with("salida="):
			salida = a.substr(7)
		elif a.begins_with("casilla="):
			var xy: PackedStringArray = a.substr(8).split(",")
			casilla = Vector2i(int(xy[0]), int(xy[1]))
	var carpeta: String = ProjectSettings.globalize_path("res://").path_join(salida)
	DirAccess.make_dir_recursive_absolute(carpeta)
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	colocar_jugador(casilla)
	var gas: Node = null
	for i in 900:
		await process_frame
		var h: Array = root.find_children("HazGas*", "Node3D", true, false)
		if not h.is_empty():
			gas = h[0]
			break
	if gas == null:
		print("@@HAZ no nació ningún haz en 900 fotogramas")
		return
	print("@@HAZ nació %s tras %d fotogramas" % [gas.name, Engine.get_process_frames()])
	for i in 15:
		await process_frame
	var img: Image = root.get_texture().get_image()
	var ruta: String = carpeta.path_join("hazgas_%s.png" % etiqueta)
	img.save_png(ruta)
	print("@@HAZ %s -> %s · hijos del haz: %d" % [etiqueta, ruta, gas.find_children("*", "", true, false).size()])
