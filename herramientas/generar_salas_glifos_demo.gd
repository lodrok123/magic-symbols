extends SceneTree
## Revisión: solo construir; --exportar escribe los 24 nuevos niveles PtGlifos.
## El sistema de lotes preserva los retoques como en los demás playtests.
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var opciones: Dictionary = {"escribir": OS.get_cmdline_user_args().has("--exportar")}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("solo="):
			opciones["solo"] = arg.substr(5)
	var r: Dictionary = Lotes.exportar_lote("glifos_demo", opciones)
	for inf in r["niveles"]:
		print("%s: %s %s" % [inf["nombre"], inf["estado"], inf["error"]])
	for error in r["errores"]:
		print("ERROR: ", error)
	print("ARCHIVOS ESCRITOS: ", (r["escritos"] as Array).size())
	print("TOTAL DE FALLOS: ", (r["errores"] as Array).size())
	quit(0 if bool(r["ok"]) else 1)
