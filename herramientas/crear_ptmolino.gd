extends SceneTree
## 31/12/2026 · Crea (o regenera) el nivel PtMolino: «El molino: la compuerta atada» (plantilla `gm_molino`, versión de la rueda seca), suelto y con
## fuego, agua, flecha y línea en el libro (kit proto_bosques), para que Pablo lo juegue. No está en la ruta. Lote herramientas/generador_mapas/lotes/revision_gm_molino.json;
## para jugarlo, tools/probar_molino.cmd.
##   godot --headless --path . --script res://herramientas/crear_ptmolino.gd

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var r: Dictionary = Lotes.exportar_lote("revision_gm_molino", {})
	for inf in r["niveles"]:
		print("%s: %s %s" % [String(inf["nombre"]), String(inf["estado"]), String(inf["error"])])
		for l in inf["resumen"]:
			print("  · ", l)
		for a in inf["avisos"]:
			print("  aviso: ", a)
	for e in r["errores"]:
		print("ERROR: ", e)
	print("Escritos: ", r["escritos"])
	print("FALLOS: %d" % (r["errores"] as Array).size())
	quit(0 if bool(r["ok"]) else 1)
