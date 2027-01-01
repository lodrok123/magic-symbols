extends SceneTree
## Guarda lo que MurosPiezas no quiere calcular en cada carga: las huellas en planta de las piezas (presentacion/muros_piezas_huellas.res) y el
## plan de la cueva con su roca de fondo (presentacion/muros_piezas_cache.res). Hay que rehacerlo si cambia el mapa, un modelo cv_*, la escena
## de la cueva o las reglas de presentacion/muros_piezas_cueva.gd.
##   powershell -File tools\gd_claude.ps1 generar_huellas_muros

func _initialize() -> void:
	await process_frame
	var muros: Node = (load("res://presentacion/muros_piezas_cueva.gd") as GDScript).new()
	var r := Resource.new()
	r.set_meta("huellas", muros.huellas_de_los_modelos())
	var e: int = ResourceSaver.save(r, muros.HUELLAS)
	muros.free()
	if e == OK:
		var guion: GDScript = load("res://presentacion/muros_piezas_cueva.gd")
		guion.sin_cache = true
		Engine.set_meta("lab_sin_raton", true)
		Flags.nuevo()
		Estado.nuevo()
		var cueva: Node = (load("res://escenas/TerrafinaC.tscn") as PackedScene).instantiate()
		root.add_child(cueva)
		var m: Node = cueva.get_node("MurosPiezas")
		while not m.listo:
			await process_frame
		e = m.guardar_cache()
	print("OK    huellas guardadas" if e == OK else "FALLO no se han podido guardar las huellas (%d)" % e)
	print("FALLOS: %d" % int(e != OK))
	quit(int(e != OK))
