extends SceneTree
## CAPTURA de la herramienta del generador de mapas tras la fase 0 (2/12/2026): la pestaña «Avanzado» a la vista, con una sala de campamento y otra de
## jefe resaltadas en el plano. Necesita ventana:
##   godot --path . --script res://herramientas/captura_generador_fase0.gd
## Escribe docs/capturas/generador_fase0.png. No exporta nada.

const ESCENA: String = "res://herramientas/generador_mapas/GeneradorMapas.tscn"


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	root.get_window().size = Vector2i(1800, 1000)
	var ui: Node = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(ui)
	await _frames(20)
	var par: Dictionary = ui.get("_par")
	par["algoritmo"] = "pagina"
	par["semilla"] = 7
	par["nombre"] = "MapaFase0"
	par["ancho"] = 56
	par["alto"] = 46
	par["n_salas"] = 9
	par["campamentos"] = 1
	par["sala_jefe"] = "jefe_golem"
	par["muros_interiores"] = "finos"
	par["rio_sinuoso"] = 40
	par["recolectables"] = 1.0
	par["salas_grandes"] = "9x7"
	ui.set("_par", par)
	ui.call("_poner_controles")
	ui.set("_sucio", true)
	await _frames(30)
	var pestanas: TabContainer = ui.get("_pestanas")
	for i in pestanas.get_tab_count():
		if pestanas.get_tab_title(i) == "Avanzado":
			pestanas.current_tab = i
	await _frames(20)
	_guardar("res://docs/capturas/generador_fase0.png")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _guardar(ruta: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(ruta))
	print("captura: ", ruta)
