extends "res://herramientas/prueba_tutorial_terrafina.gd"
## Fotos de cada paso del tutorial de Terra Fina (hace el mismo recorrido que la prueba). Necesita ventana:
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_tutorial_terrafina -Ventana -Segundos 900
## Van a output/tutorial_terrafina/ (con `-Extra "--dir=C:/ruta/"`, a esa). No escribe en la partida de Pablo.

var _dir := "res://output/tutorial_terrafina/"


func _preparar_carpeta() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6).trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	Partida.carpeta = "user://captura_tutorial_terrafina/"


func _foto(nombre: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var bien := root.get_texture().get_image().save_png(_dir + nombre + ".png") == OK
	_ok("foto " + nombre, bien)
