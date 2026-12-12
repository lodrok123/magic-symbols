extends SceneTree
## Pasa el mapa del muestrario de reactivos por el lector del juego (`Puzle3D.parsear`) y enseña sus avisos. Rápido y sin cargar la escena.
##   godot --headless --path . --script res://herramientas/matriz_reactivos/validar_mapa.gd

func _initialize() -> void:
	var f: FileAccess = FileAccess.open("res://mundo/datos_nivel/mapas/MuestrarioReactivos.txt", FileAccess.READ)
	var r: Dictionary = Puzle3D.parsear(f.get_as_text())
	var avisos: Array = r.get("avisos", [])
	for a in avisos:
		print("AVISO ", a)
	print("piezas: %d   avisos: %d" % [(r.get("piezas", []) as Array).size(), avisos.size()])
	quit(1 if avisos.size() > 0 else 0)
