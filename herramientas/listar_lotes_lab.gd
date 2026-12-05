extends "res://herramientas/escenario_base.gd"
## Lista las piezas del decorado (lotes) de una escena de laboratorio, con cuántas hay y su ruta. Para elegir qué retocar.
##   Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/listar_lotes_lab.gd -- escena=res://laboratorios/LabCamaraPerspectivaPruebaA3D.tscn


func _escenario() -> void:
	var escena: String = "res://laboratorios/LabCamaraPerspectivaPruebaA3D.tscn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
	Engine.set_meta("lab_sin_raton", true)
	await cargar(escena, false)
	var lotes: Dictionary = maqueta.get("_lotes")
	var ids: Array = lotes.keys()
	ids.sort()
	for id in ids:
		print("LOTE %-40s %4d" % [str(id), (lotes[id] as Array).size()])
