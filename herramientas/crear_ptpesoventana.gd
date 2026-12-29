extends SceneTree
## 29/12/2026 · Crea (o regenera) el nivel PtPesoVentana: «El peso tras la ventana» (plantilla `b2_peso_lejos`, tanda criba_2112), suelto y con el libro
## del Bosque 02, para que Pablo lo juegue antes de decidir si entra en la ruta. Lote herramientas/generador_mapas/lotes/revision_b2_peso_lejos.json;
## para jugarlo, tools/probar_peso_ventana.cmd.
##   godot --headless --path . --script res://herramientas/crear_ptpesoventana.gd

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var r: Dictionary = Lotes.exportar_lote("revision_b2_peso_lejos", {})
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
