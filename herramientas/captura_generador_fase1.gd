extends SceneTree
## CAPTURA de la herramienta del generador de mapas tras la fase 1 (3/12/2026, «que retocar sea barato»): un mapa con el PLANO FIJADO (botón dorado
## abajo), una sala ELEGIDA con su panel «Sala N» abierto a la derecha, una sala FIJADA (candado), una VACÍA (rayado) y otra con tirada propia (punto).
## Necesita ventana:
##   godot --path . --script res://herramientas/captura_generador_fase1.gd
## Escribe docs/capturas/generador_fase1.png. No exporta nada.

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
	par["nombre"] = "MapaFase1"
	par["ancho"] = 56
	par["alto"] = 44
	par["enemigos"] = 1.5
	par["puzles"] = 2
	par["charcas"] = 30
	par["v"] = 2
	ui.set("_par", par)
	ui.call("_poner_controles")
	ui.set("_sucio", true)
	await _frames(10)
	ui.call("_al_pulsar_candado")                 # el plano, fijado
	await _frames(10)
	# Tres salas libres (sin papel ni puzle): una fijada, una vacía y una con tirada propia; la elegida, la primera.
	var m: Dictionary = ui.get("_mapa")
	var libres: Array = []
	for s in m["salas"]:
		if String(s["rol"]) == "" and not (m["puzles"] as Dictionary).has(int(s["id"])):
			libres.append(int(s["id"]))
	if libres.size() >= 3:
		ui.call("_accion_sala", libres[0], "fijar")
		await _frames(6)
		ui.call("_accion_sala", libres[1], "vaciar")
		await _frames(6)
		ui.call("_accion_sala", libres[2], "tirada")
		await _frames(6)
		ui.call("_al_clicar_sala", _centro(ui, libres[0]))
	await _frames(20)
	ui.get("_vista").call("ajustar")
	await _frames(10)
	_guardar("res://docs/capturas/generador_fase1.png")
	quit()


func _centro(ui: Node, id: int) -> Vector2i:
	for s in (ui.get("_mapa") as Dictionary)["salas"]:
		if int(s["id"]) == id:
			var r: Rect2i = s["rect"]
			return r.position + r.size / 2
	return Vector2i(-1, -1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _guardar(ruta: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(ruta))
	print("captura: ", ruta)
