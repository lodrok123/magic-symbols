extends "res://herramientas/escenario_base.gd"
## CAPTURAS DE LA TORRE DE VIGILANCIA del puesto (19/12/2026) en la cabaña pintada, con la cámara del juego. NECESITA VENTANA:
##   godot --path . --script res://herramientas/cabana_kit/captura_torre.gd
## Salida: docs/conceptos/cabana_guardabosques/torre/<foto>.jpg

const DIR := "res://docs/conceptos/cabana_guardabosques/torre/"
## [foto, casilla de la jugadora, vista: "juego" | "conjunto" | "torre"]
const FOTOS: Array = [
	["1_conjunto", Vector2i(13, 14), "conjunto"],
	["2_junto_a_la_torre", Vector2i(8, 12), "juego"],
	["3_senda_oeste", Vector2i(5, 12), "juego"],
	["4_patio", Vector2i(12, 12), "juego"],
	["5_llegada", Vector2i(12, 16), "juego"],
	["6_torre_de_cerca", Vector2i(9, 13), "torre"],
]


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/CabanaPintada.tscn", false)
	await avanzar(40)
	var torre: Node = maqueta.find_child("cab_torre", true, false)
	_ok("la torre está en el nivel", torre != null)
	if torre != null:
		_ok("la torre trae sus módulos", torre.find_children("*", "MeshInstance3D", true, false).size() >= 30, "mallas: %d" % torre.find_children("*", "MeshInstance3D", true, false).size())
	for cl in root.find_children("*", "CanvasLayer", true, false):
		if cl != maqueta._acabado_bosque.diorama:
			cl.visible = false
	var pintura = maqueta.get_node("Pintura")
	for f in FOTOS:
		colocar_jugador(f[1])
		await avanzar(75)
		pintura.conjunto(f[2] != "juego")
		if f[2] == "torre":
			var foco := Vector3(8.5 * Terreno3D.casilla, 3.6, 9.5 * Terreno3D.casilla)
			pintura.vista.rotation_degrees = Vector3(-18, 22, 0)
			pintura.vista.global_position = foco + pintura.vista.global_basis.z * 15.0
			pintura.vista.make_current()
		await avanzar(10)
		var ruta: String = DIR + f[0] + ".jpg"
		_ok(ruta, root.get_texture().get_image().save_jpg(ruta, 0.92) == OK)
	pintura.conjunto(false)
