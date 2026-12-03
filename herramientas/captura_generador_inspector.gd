extends SceneTree
## CAPTURA del INSPECTOR del generador de mapas (3/12/2026, pasos 3 y 4 de docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md):
##   docs/capturas/generador_inspector.png        una pieza de un puzle elegida (anillo blanco en el mapa) con su origen, sus acciones y el formulario de sus claves
##   docs/capturas/generador_inspector_cofre.png  el cofre del tesoro elegido, con su premio (retoque `premios`) y su origen
## Necesita ventana:
##   godot --path . --script res://herramientas/captura_generador_inspector.gd
## No exporta nada.

const ESCENA: String = "res://herramientas/generador_mapas/GeneradorMapas.tscn"


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	root.get_window().size = Vector2i(1800, 1000)
	var ui: Node = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(ui)
	await _frames(20)
	# El mismo mapa que la prueba del paso 3: una puerta que abre la pieza de un puzle y la sala del tesoro.
	var par: Dictionary = ui.get("_par")
	par.merge({"algoritmo": "salas", "semilla": 21, "ancho": 60, "alto": 50, "nombre": "MapaInspector", "v": 2, "enemigos": 1.5, "puzles": 2, "barreras": 2,
		"b_braseros": true, "b_placa": true, "b_puente": false, "b_precipicio": false, "charcas": 0, "tesoro": true, "llave": false, "estilo": "cueva", "rotulo": true}, true)
	ui.set("_par", par)
	ui.call("_poner_controles")
	ui.set("_sucio", true)
	await _frames(10)
	var m: Dictionary = ui.get("_mapa")
	# Una pieza de puzle con claves ya puestas (la que más tenga), elegida.
	var mejor: Dictionary = {}
	var n_mejor: int = -1
	for o in m["objetos"]:
		var id: String = String(o.get("id", ""))
		if not id.begins_with("cats"):
			continue
		var info: Dictionary = (ui.get("_gen") as RefCounted).call("claves_de_pieza", id)
		if not info.is_empty() and bool(info["retocable"]) and (info["claves"] as Dictionary).size() > n_mejor:
			n_mejor = (info["claves"] as Dictionary).size()
			mejor = o
	ui.call("_al_clicar_sala", mejor["c"])
	ui.call("_al_soltar", mejor["c"])
	await _frames(6)
	var vista: Control = ui.get("_vista")
	vista.set("arrastre_de", Vector2i(-1, -1))
	vista.call("ajustar")
	await _frames(6)
	_guardar("res://docs/capturas/generador_inspector.png")
	print("pieza: %s · %d claves · acciones %s" % [String(mejor.get("id", "")), n_mejor, str((ui.get("_insp") as Control).call("ids_acciones"))])
	# El cofre del tesoro, con un premio elegido a mano.
	var tes: Dictionary = {}
	for o in m["objetos"]:
		if String(o["tipo"]) == "cofre_tesoro":
			tes = o
	ui.call("_al_clicar_sala", tes["c"])
	ui.call("_al_soltar", tes["c"])
	await _frames(4)
	var posibles: Array = (ui.get("_gen") as RefCounted).call("premios_posibles", String(tes["id"]))
	if posibles.size() > 3:
		ui.call("_poner_premio", String(tes["id"]), String(posibles[3]["premio"]))
	await _frames(8)
	ui.call("_al_clicar_sala", tes["c"])
	ui.call("_al_soltar", tes["c"])
	vista.set("arrastre_de", Vector2i(-1, -1))
	await _frames(6)
	_guardar("res://docs/capturas/generador_inspector_cofre.png")
	print("cofre «%s» · origen «%s»" % [String(tes["id"]), String((ui.get("_insp") as Control).get("origen_visto"))])
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _guardar(ruta: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(ruta))
	print("captura: ", ruta)
