extends "res://herramientas/prueba_cueva_terrafina.gd"
## La misma prueba del nivel rehecho (piezas, suelo, paredes, colisión y que se llega ANDANDO a cada sala), pero con la escena completa
## escenas/CuevaTerraFina.tscn (9/12/2026): comprueba que el vestido del piloto (atrezo, hitos, antorchas) no tapa ningún puzle ni camino.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cueva_terra_fina_escena.gd [-- rapido]


func _cargar_nivel(nombre: String) -> void:
	await cargar("res://escenas/CuevaTerraFina.tscn", false)
	# el suelo y el vestido del piloto se montan después del velo
	var reglas: Node = maqueta.get_node_or_null("Reglas") if maqueta != null else null
	var t0: int = Time.get_ticks_msec()
	while reglas != null and (reglas.get("lab") == null or not bool(reglas.get("lab").get("listo"))) and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	await avanzar(30)
	await _preparar_nivel(nombre)
