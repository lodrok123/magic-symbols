extends "res://herramientas/captura_salas_montados.gd"
## 16/12/2026 · Foto del FOSO de DemoNovedades con la cámara del juego, en seco y con el puente a ras (output/demo_novedades/foso_*.jpg). NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_demo_foso.gd


func _escenario() -> void:
	kit_de_pruebas = false
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaDemoNovedades.tscn", false, 3000)
	if maqueta == null:
		return
	jugador.set("vida", 9999.0)
	colocar_jugador(Vector2i(30, 12))
	await avanzar_s(4.0)
	_ocultar_paneles()
	await _foto_normal("res://output/demo_novedades/foso_seco.jpg")
	_ok("se lanza agua a la tinaja", lanzar_a_celda("agua", ["flecha"], Vector2i(28, 9), Vector2i(30, 9)))
	await avanzar_s(35.0)
	colocar_jugador(Vector2i(30, 12))
	await avanzar_s(1.5)
	_ocultar_paneles()
	await _foto_normal("res://output/demo_novedades/foso_lleno.jpg")
	colocar_jugador(Vector2i(6, 12))
	await avanzar_s(1.5)
	_ocultar_paneles()
	await _foto_normal("res://output/demo_novedades/torno_foso.jpg")
