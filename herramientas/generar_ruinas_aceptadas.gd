extends SceneTree
## 6/12/2026 · Ruinas generadas solas con SOLO puzles aceptados en playtest (lote `ruinas_aceptadas`). Sin --exportar, comprueba el montaje sin escribir niveles.
## Al acabar dice qué plantillas del catálogo ha repartido el generador y cuántas son salas combinadas (cb_* / cd_*, de tools/combinar_puzles.py).
##   godot --headless --path . --script res://herramientas/generar_ruinas_aceptadas.gd [-- --exportar]
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var exportar: bool = OS.get_cmdline_user_args().has("--exportar")
	var resultado: Dictionary = Lotes.exportar_lote("ruinas_aceptadas", {"escribir": exportar})
	for nivel in resultado["niveles"]: print(nivel["nombre"], ": ", nivel["estado"], " ", nivel["error"])
	for error in resultado["errores"]: print("FALLO: ", error)
	if exportar and resultado["ok"]:
		var texto: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/RuinasAceptadas01.txt")
		# el mapa exportado no guarda el nombre de la plantilla: cada sala de puzle deja sus piezas con el prefijo catsN_ (se cuentan las salas y se listan sus piezas)
		var re := RegEx.create_from_string("(?m)^; pieza (cats\\d+)_(\\w+) (\\w+)")
		var salas: Dictionary = {}
		for m in re.search_all(texto):
			var k: String = m.get_string(1)
			if not salas.has(k): salas[k] = []
			(salas[k] as Array).append(m.get_string(3))
		print("SALAS DE PUZLE: ", salas.size())
		for k in salas: print("  ", k, ": ", ", ".join(PackedStringArray(salas[k])))
	print("ARCHIVOS ESCRITOS: ", (resultado["escritos"] as Array).size())
	print("TOTAL DE FALLOS: ", (resultado["errores"] as Array).size())
	quit(0 if resultado["ok"] else 1)
