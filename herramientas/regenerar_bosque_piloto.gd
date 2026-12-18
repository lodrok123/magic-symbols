extends SceneTree
## Regenera el lote `bosque_piloto` (BosquePiloto01…) con el generador de mapas (17/12/2026, rebakeo tras el plan de capacidades).
##   godot --headless --path . --script res://herramientas/regenerar_bosque_piloto.gd [-- --solo-comprobar]
## Las mejoras del plan (Capacidades3D) se montan al cargar el nivel: regenerar solo confirma que el mapa sigue saliendo igual y válido.

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var r: Dictionary = Lotes.exportar_lote("bosque_piloto", {"escribir": not args.has("--solo-comprobar")})
	for inf in r["niveles"]:
		print("%s: %s %s" % [String(inf["nombre"]), String(inf["estado"]), String(inf["error"])])
		for a in inf["avisos"]:
			print("  aviso: ", a)
	for e in r["errores"]:
		print("ERROR: ", e)
	print("Escritos: ", r["escritos"])
	print("FALLOS: %d" % (r["errores"] as Array).size())
	quit(0 if bool(r["ok"]) else 1)
