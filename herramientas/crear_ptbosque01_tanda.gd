extends SceneTree
## 17/12/2026 · Crea (o regenera) el nivel de revisión PtBosque01Tanda: los cinco puzles de la tanda `docs/conceptos/bosque01_sin_flecha` (aceptada en el
## laboratorio de conceptos) montados como plantillas `b1_*`. Lote herramientas/generador_mapas/lotes/revision_bosque01_sin_flecha.json.
##   godot --headless --path . --script res://herramientas/crear_ptbosque01_tanda.gd
## Escribe mundo/datos_nivel/mapas/PtBosque01Tanda.txt y escenas/PruebaPtBosque01Tanda.tscn. Las fotos del nivel 2, después:
##   godot --path . --script res://herramientas/captura_salas_montados.gd -- PtBosque01Tanda dir=res://docs/conceptos/bosque01_sin_flecha/juego

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var r: Dictionary = Lotes.exportar_lote("revision_bosque01_sin_flecha", {})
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
