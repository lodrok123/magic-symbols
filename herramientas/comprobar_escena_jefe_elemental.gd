extends SceneTree
## 1/12 (Juego): ¿la escena de prueba PruebaPtJefeElemental crea de verdad al elemental JEFE desde la pieza `elemental_jefe` del mapa? Sin ventana:
##   godot --headless --path . --script res://herramientas/comprobar_escena_jefe_elemental.gd

const ESCENA: String = "res://escenas/PruebaPtJefeElemental.tscn"


func _initialize() -> void:
	var fallos: int = 0
	var ps: PackedScene = load(ESCENA)
	if ps == null:
		print("FALLO no carga la escena " + ESCENA)
		quit(1)
		return
	root.add_child(ps.instantiate())
	for i in 30:
		await process_frame
	var jefes: Array = []
	var normales: int = 0
	for n in get_nodes_in_group("combate3d"):
		var c: Combate3D = n as Combate3D
		if c == null or not c.elemental:
			continue
		if c._jefe_elem != null:
			jefes.append(c)
		else:
			normales += 1
	var ok: bool = jefes.size() == 1 and normales == 0
	print(("OK    " if ok else "FALLO ") + "la escena crea un elemental y es jefe  jefes %d, normales %d" % [jefes.size(), normales])
	if not ok:
		fallos += 1
	if jefes.size() == 1:
		var j: Combate3D = jefes[0]
		var celda: Vector2i = Terreno3D.celda_de(j.position)
		var bien_puesto: bool = celda == Vector2i(15, 7)
		print(("OK    " if bien_puesto else "FALLO ") + "está en su casilla del mapa (15,7)  " + str(celda))
		if not bien_puesto:
			fallos += 1
		var barra: bool = j._jefe_capa == null and j._jefe_elem.presentacion != null
		print(("OK    " if barra else "FALLO ") + "una sola barra (la de la presentación)")
		if not barra:
			fallos += 1
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)
