extends SceneTree
## CAPTURAS de la herramienta del generador de mapas tras la fase 3 (3/12/2026, «plantillas que rinden más»). Necesita ventana:
##   godot --path . --script res://herramientas/captura_generador_fase3.gd
## Escribe:
##   · docs/capturas/generador_fase3_sala.png: un mapa con una sala ELEGIDA y su panel con las TRES ALTERNATIVAS dibujadas, «Más…» y «Reflejar (este ↔ oeste)».
##   · docs/capturas/generador_fase3.png: el EDITOR DE PLANTILLAS con una plantilla real del catálogo abierta (texto, hallazgos, vista previa reflejada y un
##     cambio hecho con el pincel, SIN GUARDAR: no se escribe nada en el catálogo).
## No exporta nada ni toca el catálogo.

const ESCENA: String = "res://herramientas/generador_mapas/GeneradorMapas.tscn"
const PLANTILLA: String = "braseros_premio"


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	root.get_window().size = Vector2i(1900, 1060)
	var ui: Node = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(ui)
	await _frames(20)
	var par: Dictionary = ui.get("_par")
	par["algoritmo"] = "salas"
	par["semilla"] = 21
	par["nombre"] = "MapaFase3"
	par["ancho"] = 64
	par["alto"] = 52
	par["enemigos"] = 1.5
	par["puzles"] = 2
	par["charcas"] = 30
	par["v"] = 2
	ui.set("_par", par)
	ui.call("_poner_controles")
	ui.set("_sucio", true)
	await _frames(10)
	# La sala libre (sin papel) con más alternativas, elegida: su panel enseña las tres primeras.
	var m: Dictionary = ui.get("_mapa")
	var mejor: int = -1
	var n_mejor: int = -1
	for s in m["salas"]:
		if String(s["rol"]) != "":
			continue
		var n: int = (ui.get("_gen").alternativas_para(int(s["id"])) as Array).size()
		if n > n_mejor:
			n_mejor = n
			mejor = int(s["id"])
	if mejor >= 0:
		ui.call("_al_clicar_sala", _centro(ui, mejor))
	await _frames(20)
	ui.get("_vista").call("ajustar")
	await _frames(10)
	_guardar("res://docs/capturas/generador_fase3_sala.png")
	# El editor con una plantilla real, reflejada y con un cambio de pincel sin guardar.
	ui.call("_editar_plantilla", PLANTILLA)
	await _frames(10)
	var ed: Node = ui.get("_editor_pl")
	(ed.get("cb_reflejada") as CheckBox).button_pressed = true
	await _frames(5)
	var tw: int = int((ed.get("analisis") as Dictionary).get("ancho", 0))
	ed.call("elegir_pincel", "~")
	for x in range(1, mini(3, tw)):
		ed.call("pintar", ed.call("casilla_en_mapa", Vector2i(x, 1)))
	await _frames(5)
	ed.call("refrescar_ya")
	ed.get("vista").call("ajustar")
	await _frames(20)
	_guardar("res://docs/capturas/generador_fase3.png")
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
