extends "res://herramientas/escenario_base.gd"
## 7/12/2026 (Pablo: «revisa el tamaño de los elementos sin glifos, son ahora demasiado grandes»): CAPTURAS (con ventana) del toque de fuego, del toque de agua y de la piedra
## de tierra, con la cámara del juego, para comparar tamaños. No es una prueba.
##   Godot.exe --path . --script res://herramientas/captura_sin_glifos.gd -- <carpeta>
## Escribe <carpeta>/fuego.png, agua.png y tierra.png. Mapa: PtNuevos1 (sala abierta).

const C_JUGADORA: Vector2i = Vector2i(10, 6)
var _dir: String = ""


func _pagina_sola(elemento: String) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = 100.0


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(nombre + ".png"))
	print("captura ", _dir.path_join(nombre + ".png"))


func _escenario() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ProjectSettings.globalize_path("user://captura_sin_glifos")
	DirAccess.make_dir_recursive_absolute(_dir)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtNuevos1.tscn")
	if lanzador == null or jugador == null:
		_ok("escena preparada", false)
		return
	Repertoire.unlock_element("tierra")
	lanzador.lanzamiento_inteligente = false
	for g in get_nodes_in_group("combate3d"):
		g.set("quieto", true)
	for caso in [["fuego", 0.35], ["agua", 0.35], ["tierra", 1.2]]:
		colocar_jugador(C_JUGADORA)
		await avanzar(20)
		_pagina_sola(String(caso[0]))
		lanzador.lanzar_pagina_ya(0, jugador.position, Vector3.RIGHT)
		await avanzar_s(float(caso[1]))
		await _foto(String(caso[0]))
		await avanzar_s(9.0)
	_ok("capturas hechas", true)
