extends SceneTree
## REGENERAR TODOS LOS NIVELES GENERADOS (3/12/2026, fase 4 del generador: «una sola fuente de verdad»). Recorre los .txt con la marca del generador (y los niveles
## de los lotes de herramientas/generador_mapas/lotes/), los regenera con el código de hoy y su plano (los de un lote, con su lote y sus retoques encima) y dice,
## por nivel: igual / cambia (qué: casillas, piezas que aparecen o desaparecen, puzles que cambian de sala…) / huérfanos / a mano / error.
##   godot --headless --path . --script res://herramientas/regenerar_niveles.gd -- --solo-comprobar           no escribe ningún nivel (es lo de serie)
##   godot --headless --path . --script res://herramientas/regenerar_niveles.gd -- --escribir                 escribe los que cambian
##   … -- --lote=bosque          solo los niveles de ese lote          … -- --recolocar     vuelve a colocar los puzles con la receta de cada lote
##   … -- --solo=PtFuego,PtHielo solo esos niveles (por nombre, separados por comas; se puede juntar con --lote)
## Con --escribir, la copia de lo anterior va a output/copias_niveles/<fecha>/ (no a mapas/: no ensucia el menú «Abrir»). El informe, siempre, en
## output/regenerar_niveles_<fecha>.md. Solo genera TEXTO: no carga escenas (las ruinas grandes pesan 8-9 GB al cargarlas).

const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")


func _initialize() -> void:
	var opciones: Dictionary = {"escribir": false}
	for a in OS.get_cmdline_user_args():
		if a == "--escribir":
			opciones["escribir"] = true
		elif a == "--solo-comprobar":
			opciones["escribir"] = false
		elif a == "--recolocar":
			opciones["recolocar"] = true
		elif a.begins_with("--lote="):
			opciones["lote"] = a.substr(7)
		elif a.begins_with("--solo="):
			opciones["solo"] = Array(a.substr(7).split(",", false))
	var t0: int = Time.get_ticks_msec()
	var r: Dictionary = Exportador.regenerar_todos(opciones)
	for inf in r["niveles"]:
		print("%-24s %-9s %s" % [String(inf["nombre"]), String(inf["estado"]), String(inf["error"])])
		for l in inf["resumen"]:
			print("    · %s" % String(l))
		if not (inf["retoques"] as Array).is_empty():
			print("    · retoques del .txt que se conservan: %s" % ", ".join(PackedStringArray(inf["retoques"])))
		for h in inf["huerfanos"]:
			print("    · HUÉRFANO %s %s: %s" % [String(h.get("tipo", "")), String(h.get("clave", "")), String(h.get("motivo", ""))])
		for a in inf["avisos"]:
			print("    · aviso: %s" % String(a))
	print("Resumen: %s" % str(r["cuenta"]))
	if bool(opciones["escribir"]):
		print("Escritos: %d archivos; copias en %s" % [(r["escritos"] as Array).size(), Exportador.dir_copias_hoy()])
	for e in r["errores"]:
		print("ERROR al escribir: %s" % String(e))
	print("Informe: %s (%d ms)" % [String(r["informe"]), Time.get_ticks_msec() - t0])
	var errores: int = int(r["cuenta"].get("error", 0)) + (r["errores"] as Array).size()
	print("FALLOS: %d" % errores)
	quit(1 if errores > 0 else 0)
