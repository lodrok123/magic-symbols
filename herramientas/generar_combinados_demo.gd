extends SceneTree
## 6/12/2026 · Nivel de muestra de las salas combinadas (tools/combinar_puzles.py). Sin --exportar, comprueba el montaje sin escribir niveles.
##   godot --headless --path . --script res://herramientas/generar_combinados_demo.gd [-- --exportar]
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var exportar: bool = OS.get_cmdline_user_args().has("--exportar")
	var resultado: Dictionary = Lotes.exportar_lote("combinados_demo", {"escribir": exportar})
	if exportar and resultado["ok"]:
		var error: String = _rotular()
		if error != "":
			resultado["errores"].append(error)
			resultado["ok"] = false
	for nivel in resultado["niveles"]: print(nivel["nombre"], ": ", nivel["estado"], " ", nivel["error"])
	for error in resultado["errores"]: print("FALLO: ", error)
	print("ARCHIVOS ESCRITOS: ", (resultado["escritos"] as Array).size())
	print("TOTAL DE FALLOS: ", (resultado["errores"] as Array).size())
	quit(0 if resultado["ok"] else 1)


## El post-paso zonas_playtest solo lee puzles_mano, no salas de receta: los rótulos de Alt + número salen de los anclajes exportados
## (misma técnica que generar_ruinas_assets_demo.gd).
func _rotular() -> String:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://herramientas/generador_mapas/propuestas/combinados_demo_2026-12-06.json"))
	var ruta: String = "res://mundo/datos_nivel/mapas/PtCombinados.txt"
	var texto: String = FileAccess.get_file_as_string(ruta)
	var total: int = 0
	var salas: Array = datos["salas"]
	for i in range(salas.size()):
		var sala: Dictionary = salas[i]
		var origen := Vector2i.ZERO
		var encontrado: bool = false
		for pieza in sala["piezas"]:
			var patron := RegEx.create_from_string("(?m)^; pieza cats%d_%s \\w+ (\\d+) (\\d+)" % [i + 1, String(pieza["id"])])
			var m: RegExMatch = patron.search(texto)
			if m == null: continue
			origen = Vector2i(m.get_string(1).to_int() - int(pieza["x"]), m.get_string(2).to_int() - int(pieza["y"]))
			encontrado = true
			break
		if not encontrado: return "No se encuentra el anclaje exportado de " + String(sala["id"])
		var fin := origen + Vector2i(int(sala.get("ancho", 3)) - 1, int(sala.get("alto", 3)) - 1)
		var rotulo: String = String(sala["titulo"]).replace(" ", "_").replace(",", "")
		texto += "; zona %d,%d..%d,%d mazmorra_techada mezcla=0.5 nombre=pt_%s rotulo=%d._%s\n" % [origen.x, origen.y, fin.x, fin.y, String(sala["id"]), i + 1, rotulo]
		total += 1
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null: return "No se puede escribir " + ruta
	archivo.store_string(texto)
	print("SALAS ROTULADAS PARA ALT + NUMERO: ", total)
	return ""
