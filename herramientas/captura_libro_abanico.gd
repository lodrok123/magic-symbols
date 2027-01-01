extends "res://herramientas/escenario_base.gd"
## CAPTURA del esquema del libro con Haz + Repetición (29/12/2026, MS-1110; presentacion/ui/casillas_hechizo.gd): un haz, dos y tres. CON ventana:
##   godot --fixed-fps 60 --path . --script res://herramientas/captura_libro_abanico.gd -- <carpeta>

const PAGINAS: Array = [
	["1_un_haz", "fuego", ["linea_x"]],
	["2_una_repeticion", "fuego", ["linea_x", "repeticion"]],
	["3_dos_repeticiones", "fuego", ["linea_x", "repeticion", "repeticion"]],
	["4_agua_larga", "agua", ["linea_x", "linea_x", "repeticion"]]]


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	var carpeta: String = args[0] if args.size() > 0 else ProjectSettings.globalize_path("user://libro_abanico")
	DirAccess.make_dir_recursive_absolute(carpeta)
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1600, 900)
	kit_de_pruebas = false
	await cargar("res://escenas/PruebaPtNuevos1.tscn", false)
	await avanzar(20)
	for g in ["linea_x", "repeticion"]:
		Repertoire.unlock_sigil(g)
	Repertoire.max_sigils_per_page = 4
	lanzador.select_page(0)
	lanzador.libro_rojo.abrir()
	for p in PAGINAS:
		lanzador.clear_sequence()
		lanzador.place_element(String(p[1]))
		for g in p[2]:
			lanzador.place_sigil(String(g))
		await avanzar(150)                         # que se apague el resalte de lo recién escrito
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(carpeta.path_join(String(p[0]) + ".png"))
		print("CAPTURA ", p[0], "  ", lanzador.resumen_pagina(lanzador.page).get("clave", ""))
	_ok("capturas hechas", true)
