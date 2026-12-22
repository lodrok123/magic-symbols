extends "res://herramientas/captura_salas_montados.gd"
## 22/12/2026: las fotos del juego (nivel 2 del laboratorio de conceptos) de los tres puzles de física del Bosque 02. Sus zonas del mapa llevan el nombre de
## los puzles que había antes, así que aquí el encuadre y el sitio de la jugadora van a mano.
##   godot --path . --script res://herramientas/captura_puzles_fisica.gd [-- dir=<carpeta>]

const SALAS: Array = [
	["polvora_rodante", Rect2i(56, 5, 9, 12), Vector2i(60, 14)],
	["tope_placa", Rect2i(30, 68, 12, 10), Vector2i(35, 74)],
	["poza_mecha", Rect2i(11, 72, 11, 8), Vector2i(18, 77)]]


func _escenario() -> void:
	DIR = "res://docs/conceptos/fisica_ruta/juego"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			DIR = a.trim_prefix("dir=")
	Flags.nuevo()
	Estado.nuevo()
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaBosqueProto02.tscn", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for k in SALAS:
		colocar_jugador(k[2])
		await avanzar_s(4.0)
		_ocultar_paneles()
		await _foto_amplia(k[1], "%s/%s.jpg" % [DIR, k[0]])
		await _foto_normal("%s/%s_cerca.jpg" % [DIR, k[0]])
	_ok("tres salas fotografiadas", true)
