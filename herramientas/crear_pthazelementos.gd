extends SceneTree
## 18/12/2026 · Crea (o regenera) el nivel de revisión PtHazElementos: los cinco puzles de agua y tierra de la tanda `docs/conceptos/haz_por_elemento`
## (aceptados por Pablo en el chat) montados como plantillas `hz_*`. Lote herramientas/generador_mapas/lotes/revision_haz_por_elemento.json.
##   godot --headless --path . --script res://herramientas/crear_pthazelementos.gd
## Escribe mundo/datos_nivel/mapas/PtHazElementos.txt y escenas/PruebaPtHazElementos.tscn. Las fotos del nivel 2, después:
##   godot --path . --script res://herramientas/captura_salas_montados.gd -- PtHazElementos dir=res://docs/conceptos/haz_por_elemento/juego

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var r: Dictionary = Lotes.exportar_lote("revision_haz_por_elemento", {})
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
