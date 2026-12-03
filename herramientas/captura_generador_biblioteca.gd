extends SceneTree
## CAPTURA de la BIBLIOTECA del generador de mapas (3/12/2026, paso 2 de docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md): una sala elegida, la pestaña
## «Biblioteca» filtrada por «Familia: braseros» (con la faceta abierta y su recuento) y la ficha sobre una fila de la lista.
##   docs/capturas/generador_biblioteca.png
## Necesita ventana:
##   godot --path . --script res://herramientas/captura_generador_biblioteca.gd
## No exporta nada.

const ESCENA: String = "res://herramientas/generador_mapas/GeneradorMapas.tscn"


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	root.get_window().size = Vector2i(1800, 1000)
	var ui: Node = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(ui)
	await _frames(20)
	var par: Dictionary = ui.get("_par")
	par["algoritmo"] = "salas"
	par["semilla"] = 21
	par["nombre"] = "MapaBiblioteca"
	par["ancho"] = 52
	par["alto"] = 40
	par["enemigos"] = 1.5
	par["puzles"] = 2
	par["charcas"] = 30
	par["solo_aceptados"] = false
	par["v"] = 2
	ui.set("_par", par)
	ui.call("_poner_controles")
	ui.set("_sucio", true)
	await _frames(10)
	# La sala corriente más grande, elegida.
	var m: Dictionary = ui.get("_mapa")
	var sala: int = -1
	var area: int = 0
	for s in m["salas"]:
		var r: Rect2i = s["rect"]
		if String(s["rol"]) == "" and r.size.x * r.size.y > area:
			area = r.size.x * r.size.y
			sala = int(s["id"])
	var r_s: Rect2i = ui.call("_sala_por_id", sala)["rect"]
	ui.call("_al_clicar_sala", r_s.position + r_s.size / 2)
	await _frames(4)
	# La biblioteca: «Elegir puzle…» sin «cabe» (para que se vean también los que no caben) y «Familia: braseros» con su faceta abierta.
	ui.call("_ir_a_biblioteca")
	var bib: Control = ui.get("_biblio")
	bib.call("poner_clases", ["puzle"])
	bib.call("poner_filtro", "familia", ["braseros"])
	bib.call("abrir_faceta", "familia", true)
	bib.call("abrir_faceta", "tamano", true)
	await _frames(8)
	var vista: Control = ui.get("_vista")
	vista.call("ajustar")
	await _frames(6)
	# La ficha sobre la segunda fila.
	bib.call("mostrar_ficha_fila", 1)
	await _frames(6)
	_guardar("res://docs/capturas/generador_biblioteca.png")
	var filas: Array = bib.call("visibles")
	print("sala %d · %d braseros en la lista · ficha de «%s»:" % [sala, filas.size(), String(filas[1]["titulo"]) if filas.size() > 1 else "?"])
	print(bib.call("texto_ficha", filas[1]) if filas.size() > 1 else "")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _guardar(ruta: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(ruta))
	print("captura: ", ruta)
