extends SceneTree
## 22/12/2026 · Crea (o regenera) los niveles PtQuimicaCueva, PtQuimicaBosque y PtQuimicaRuinas: los once puzles de química del entorno (plantillas `qe_*`),
## por bioma. Lote herramientas/generador_mapas/lotes/revision_quimica.json; para jugarlos, tools/probar_quimica_puzles.cmd.
##   godot --headless --path . --script res://herramientas/crear_ptquimica.gd
## Fotos del nivel 2 del laboratorio de conceptos, después (una vez por nivel):
##   godot --path . --script res://herramientas/captura_salas_montados.gd -- PtQuimicaCueva dir=res://docs/conceptos/quimica_2212/juego

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var r: Dictionary = Lotes.exportar_lote("revision_quimica", {})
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
