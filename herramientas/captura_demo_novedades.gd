extends "res://herramientas/captura_salas_montados.gd"
## 15/12/2026 · Fotos de la DEMO DE NOVEDADES (escenas/PruebaDemoNovedades.tscn): una amplia y una «cerca» por estación, en output/demo_novedades/.
## NECESITA VENTANA.   godot --path . --script res://herramientas/captura_demo_novedades.gd

const DIR_FOTOS: String = "res://output/demo_novedades"
## nombre, zona (casillas) y casilla donde se pone la jugadora para la foto de cerca
const ESTACIONES: Array = [
	["1_claro", Rect2i(36, 7, 12, 9), Vector2i(43, 11)],
	["2_foso", Rect2i(24, 7, 13, 10), Vector2i(30, 11)],
	["3_campamento", Rect2i(10, 7, 15, 11), Vector2i(19, 12)],
	["4_torno", Rect2i(0, 6, 11, 9), Vector2i(6, 12)],
	["5_final", Rect2i(0, 0, 11, 7), Vector2i(5, 4)],
	["6_mazo", Rect2i(18, 17, 11, 9), Vector2i(21, 20)],
	["7_balsa", Rect2i(36, 15, 13, 13), Vector2i(42, 25)],
]


func _escenario() -> void:
	kit_de_pruebas = false
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaDemoNovedades.tscn", false, 3000)
	if maqueta == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_FOTOS))
	jugador.set("vida", 9999.0)
	await avanzar_s(4.0)
	for e in ESTACIONES:
		_ocultar_paneles()
		await _foto_amplia(e[1], "%s/%s.jpg" % [DIR_FOTOS, e[0]])
		colocar_jugador(e[2])
		await avanzar_s(1.5)
		_ocultar_paneles()
		await _foto_normal("%s/%s_cerca.jpg" % [DIR_FOTOS, e[0]])
		print("estación %s" % e[0])
