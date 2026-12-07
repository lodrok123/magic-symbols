extends SceneTree
## 7/12/2026 · Cueva_Terrafina rehecha como pasillo con ramales (lote `cueva_terrafina`, receta herramientas/generador_mapas/recetas/cueva_terrafina.json).
## Sin --exportar, comprueba el montaje sin escribir nada. Con --buscar, prueba semillas desde la del lote hasta que el recorrido quepa y la deja en el lote.
##   godot --headless --path . --script res://herramientas/generar_cueva_terrafina.gd [-- --exportar] [--buscar]
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const LOTE := "res://herramientas/generador_mapas/lotes/cueva_terrafina.json"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var exportar: bool = args.has("--exportar")
	if args.has("--buscar"):
		var lote: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LOTE))
		var s0: int = int(lote["niveles"][0]["parametros"]["semilla"])
		for s in range(s0, s0 + 60):
			lote["niveles"][0]["parametros"]["semilla"] = s
			_escribir(lote)
			var r0: Dictionary = Lotes.exportar_lote("cueva_terrafina", {"escribir": false, "recolocar": true})
			if r0["ok"]:
				print("SEMILLA BUENA ", s)
				break
			print("semilla ", s, ": ", (r0["errores"] as Array).front() if not (r0["errores"] as Array).is_empty() else "")
	var r: Dictionary = Lotes.exportar_lote("cueva_terrafina", {"escribir": exportar, "recolocar": true})
	for nivel in r["niveles"]:
		print(nivel["nombre"], ": ", nivel["estado"], " ", nivel["error"])
	for error in r["errores"]:
		print("FALLO: ", error)
	print("ARCHIVOS ESCRITOS: ", (r["escritos"] as Array).size())
	quit(0 if r["ok"] else 1)


func _escribir(lote: Dictionary) -> void:
	var f := FileAccess.open(LOTE, FileAccess.WRITE)
	f.store_string(JSON.stringify(lote, " ", false) + "\n")
	f.close()
