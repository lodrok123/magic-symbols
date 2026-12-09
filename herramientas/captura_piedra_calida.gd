extends "res://herramientas/escenario_base.gd"
## Capturas de la PIEDRA CÁLIDA de Terra Fina (7/12/2026). NECESITA VENTANA. Una pasada por fuerza (variable PIEDRA_CALIDA):
##   set PIEDRA_CALIDA=0 & godot --path . --resolution 1600x900 -s res://herramientas/captura_piedra_calida.gd -- sufijo=antes
##   set PIEDRA_CALIDA=1 & godot ... -- sufijo=despues
## Salida: docs/capturas/piedra_calida_2026-12-07/<sala>_<sufijo>.png
const DIR := "res://docs/capturas/piedra_calida_2026-12-07"
const SALAS: Array = [["01_boca", Vector2i(10, 49)], ["02_galeria", Vector2i(25, 38)], ["03_reles", Vector2i(42, 18)], ["04_braseros", Vector2i(55, 18)],
	["05_linea", Vector2i(64, 16)], ["06_cristal", Vector2i(64, 10)]]


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	var sufijo := "x"
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("sufijo="):
			sufijo = String(a).substr(7)
	await cargar("res://escenas/PruebaCueva_Terrafina.tscn", false, 2400)
	if maqueta == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(120)
	for s in SALAS:
		colocar_jugador(s[1])
		await avanzar(150)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		_ok(s[0], img != null and img.save_png(ProjectSettings.globalize_path("%s/%s_%s.png" % [DIR, s[0], sufijo])) == OK)
