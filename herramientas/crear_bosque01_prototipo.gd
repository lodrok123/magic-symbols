extends SceneTree
## Crea (o regenera) el PROTOTIPO del Bosque 01 del 17/12/2026 (lote herramientas/generador_mapas/lotes/bosque01_prototipo.json, receta bosque01_prototipo).
##   godot --headless --path . --script res://herramientas/crear_bosque01_prototipo.gd                    escribe el mapa y la escena
##   … -- --buscar           prueba semillas 1-300 hasta que el mapa pase la validación y la guarda en el lote
##   godot --headless --path . --script res://herramientas/crear_bosque01_prototipo.gd -- --solo-comprobar  genera sin escribir (avisos y resumen)
## Escribe mundo/datos_nivel/mapas/Bosque01Prototipo01.txt y su escena. Solo genera texto: no carga escenas. Es el Bosque 01 de la ruta de la demo (31/12/2026).

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--buscar") and not _buscar():
		print("FALLOS: 1")
		quit(1)
		return
	var r: Dictionary = Lotes.exportar_lote("bosque01_prototipo", {"escribir": not args.has("--solo-comprobar")})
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


func _buscar() -> bool:
	var lote: Dictionary = Lotes.leer_lote("bosque01_prototipo")
	var entrada: Dictionary = lote["niveles"][0]
	var ultimo: String = ""
	var cuenta: Dictionary = {}
	for sem in range(1, 301):
		var par: Dictionary = Lotes.parametros_lote(entrada, lote)
		par["semilla"] = sem
		var m: Dictionary = Generador.new().generar(par)
		if (m["errores"] as Array).is_empty():
			print("semilla %d: pasa la validación" % sem)
			(entrada["parametros"] as Dictionary)["semilla"] = float(sem)
			var err: String = Lotes.escribir_lote("bosque01_prototipo", lote)
			if err != "":
				print("ERROR al guardar el lote: ", err)
				return false
			return true
		ultimo = str(m["errores"])
		cuenta[ultimo] = int(cuenta.get(ultimo, 0)) + 1
	for k in cuenta:
		print("  %d × %s" % [int(cuenta[k]), k])
	print("ERROR: ninguna semilla de 1 a 300 vale; la última: ", ultimo)
	return false