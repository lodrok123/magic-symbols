extends SceneTree
## 22/12/2026 · Crea (o regenera) el nivel PtCuestasRuinas: rampas, pesos y caídas en ruinas (plantillas `cr_*`), para Gondemunde y Ruinas 02. Lote herramientas/generador_mapas/lotes/revision_cuestas_ruinas.json;
## para jugarlos, tools/probar_puzles_cuestas_ruinas.cmd.
##   godot --headless --path . --script res://herramientas/crear_ptcuestas_ruinas.gd

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var r: Dictionary = Lotes.exportar_lote("revision_cuestas_ruinas", {})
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
