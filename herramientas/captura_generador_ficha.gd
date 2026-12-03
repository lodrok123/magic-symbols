extends SceneTree
## CAPTURA de la herramienta del generador de mapas tras los pasos 1 y 1b (3/12/2026, docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md): la FICHA que sale al
## dejar el ratón quieto sobre el mapa. Dos imágenes, con la leyenda plegada (detrás de «?»):
##   docs/capturas/generador_ficha.png       → sobre un goblin enlazado a un cofre (el cofre aparece al vencerlo)
##   docs/capturas/generador_ficha_sala.png  → sobre una sala con puzle
## Necesita ventana:
##   godot --path . --script res://herramientas/captura_generador_ficha.gd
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
	par["nombre"] = "MapaFicha"
	par["ancho"] = 52
	par["alto"] = 40
	par["enemigos"] = 1.5
	par["puzles"] = 2
	par["charcas"] = 30
	par["v"] = 2
	ui.set("_par", par)
	ui.call("_poner_controles")
	ui.set("_sucio", true)
	await _frames(10)
	# Un cofre común añadido a mano que aparece al vencer a un goblin del generador.
	var m: Dictionary = ui.get("_mapa")
	var goblin: Dictionary = {}
	for o in m["objetos"]:
		if ["guerrero", "arquero"].has(String(o["tipo"])) and not String(o.get("id", "")).begins_with("cat") and goblin.is_empty():
			goblin = o
	var cg: Vector2i = goblin["c"]
	var cofre_c: Vector2i = _libre_cerca(m, cg)
	var anad: Array = ui.get("_anadidos")
	anad.append({"que": "cofre", "tipo": "comun", "premio": "", "c": cofre_c})
	(ui.get("_apariciones") as Array).append({"cofre": "a%d" % (anad.size() - 1), "enemigos": [String(ui.call("_extremo_de", goblin))]})
	ui.set("_sucio", true)
	await _frames(10)
	var vista: Control = ui.get("_vista")
	vista.call("ajustar")
	await _frames(6)
	vista.call("mostrar_ficha_en", cg)
	await _frames(6)
	_guardar("res://docs/capturas/generador_ficha.png")
	print(ui.call("texto_ficha", ui.call("describir_en", cg)))
	# La ficha de una sala con puzle (en una casilla suya sin nada encima).
	m = ui.get("_mapa")
	var cs: Vector2i = Vector2i(-1, -1)
	for sid in (m["puzles"] as Dictionary):
		if cs.x < 0:
			cs = _suelo_de_sala(ui, m, int(sid))
	if cs.x < 0:
		cs = _suelo_de_sala(ui, m, int(m["salas"][1]["id"]))
	vista.get("ficha").call("fuera")
	vista.call("mostrar_ficha_en", cs)
	await _frames(6)
	_guardar("res://docs/capturas/generador_ficha_sala.png")
	print(ui.call("texto_ficha", ui.call("describir_en", cs)))
	quit()


## Una casilla de suelo libre cerca de `c` (para el cofre).
func _libre_cerca(m: Dictionary, c: Vector2i) -> Vector2i:
	var ocup: Dictionary = {}
	for o in m["objetos"]:
		ocup[o["c"]] = true
	for r in range(2, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q: Vector2i = c + Vector2i(dx, dy)
				if q.x > 0 and q.y > 0 and q.x < int(m["ancho"]) - 1 and q.y < int(m["alto"]) - 1 and String(m["filas"][q.y])[q.x] == "." and not ocup.has(q):
					return q
	return c + Vector2i(1, 0)


func _suelo_de_sala(ui: Node, m: Dictionary, id: int) -> Vector2i:
	var ocup: Dictionary = {}
	for o in m["objetos"]:
		ocup[o["c"]] = true
	for s in m["salas"]:
		if int(s["id"]) != id:
			continue
		var r: Rect2i = s["rect"]
		var centro: Vector2i = r.position + r.size / 2
		var mejor: Vector2i = Vector2i(-1, -1)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var q: Vector2i = Vector2i(x, y)
				if String(m["filas"][y])[x] == "." and not ocup.has(q) and (mejor.x < 0 or (q - centro).length_squared() < (mejor - centro).length_squared()):
					mejor = q
		return mejor
	return Vector2i(-1, -1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _guardar(ruta: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(ruta))
	print("captura: ", ruta)
