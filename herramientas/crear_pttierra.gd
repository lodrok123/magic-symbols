extends SceneTree
## 19/12/2026 · Crea (o regenera) el nivel de playtest PtTierra: los puzles de la tanda `docs/conceptos/tierra_identidad` (las diez láminas aceptadas por Pablo),
## montados como plantillas `tierra_*` según van saliendo las fases (docs/MONTAJE_TIERRA_2026-12-19.md). Lote herramientas/generador_mapas/lotes/pt_tierra.json.
##   godot --headless --path . --script res://herramientas/crear_pttierra.gd
## Escribe mundo/datos_nivel/mapas/PtTierra.txt y escenas/PruebaPtTierra.tscn. Las fotos del nivel 2, después:
##   godot --path . --script res://herramientas/captura_salas_montados.gd -- PtTierra dir=res://docs/conceptos/tierra_identidad/juego

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var r: Dictionary = Lotes.exportar_lote("pt_tierra", {})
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
