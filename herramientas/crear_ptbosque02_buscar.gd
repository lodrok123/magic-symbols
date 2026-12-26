extends SceneTree
## 18/12/2026 · Crea (o regenera) el nivel de revisión PtBosque02Buscar: el farol que no para (`buscar_farol_movil`, aceptado) y el puzle nuevo de buscar del
## Bosque 02 (`b2_farol_ruina`, opción A de Pablo: farol en vía dentro de la ruina). Lote herramientas/generador_mapas/lotes/revision_bosque02_buscar.json.
##   godot --headless --path . --script res://herramientas/crear_ptbosque02_buscar.gd
## Escribe mundo/datos_nivel/mapas/PtBosque02Buscar.txt y escenas/PruebaPtBosque02Buscar.tscn. Las fotos del nivel 2, después:
##   godot --path . --script res://herramientas/captura_salas_montados.gd -- PtBosque02Buscar dir=res://docs/conceptos/bosque02_buscar/juego

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _initialize() -> void:
	var r: Dictionary = Lotes.exportar_lote("revision_bosque02_buscar", {})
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
