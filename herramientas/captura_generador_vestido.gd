extends SceneTree
## CAPTURA de la CAPA DEL VESTIDO en el generador (11/12/2026; tarjeta «Generador: ver y retocar el vestido (atrezo y antorchas) desde la herramienta»).
## Abre CuevaTerrafinaRecorrido01, enciende «Vestido» y, SOLO EN MEMORIA (no exporta ni toca el mapa), quita el vestido de una casilla, mueve otra y deja una
## sin vestir, para que se vean la cruz, la raya y el rayado. Dos fotos en Documents\magic-symbols\revision_generador_vestido_2026-12-11\:
##   1_mapa_con_vestido.png   el mapa entero con la capa;
##   2_casilla_elegida.png    de cerca, una casilla elegida con su inspector y la ficha.
## Necesita ventana:
##   godot --path . --script res://herramientas/captura_generador_vestido.gd

const ESCENA: String = "res://herramientas/generador_mapas/GeneradorMapas.tscn"
const SALIDA: String = "C:/Users/pablo/Documents/magic-symbols/revision_generador_vestido_2026-12-11/"


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	root.get_window().size = Vector2i(1800, 1000)
	DirAccess.make_dir_recursive_absolute(SALIDA)
	var ui: Node = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(ui)
	await _frames(20)
	ui.call("_abrir_mapa", "CuevaTerrafinaRecorrido01")
	await _asentar(ui)
	var cb: CheckBox = ui.get("_cb_ver_vestido")
	cb.button_pressed = true
	await _frames(4)
	var vista: Control = ui.get("_vista")
	vista.call("ajustar")
	await _frames(6)
	await _guardar(SALIDA + "1_mapa_con_vestido.png")
	# Tres retoques cerca unos de otros, en la sala con nombre más grande del camino.
	var m: Dictionary = ui.get("_mapa")
	var cuenta: Dictionary = {}
	for v in m["vestido"]:
		if String(v["antorcha"]) == "":
			cuenta[v["c"]] = int(cuenta.get(v["c"], 0)) + 1
	var casillas: Array = cuenta.keys().filter(func(c: Vector2i) -> bool: return int(cuenta[c]) >= 2)
	casillas.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y * 1000 + a.x < b.y * 1000 + b.x)
	var c1: Vector2i = casillas[casillas.size() / 2]
	var c2 := Vector2i(-1, -1)
	var c3 := Vector2i(-1, -1)
	for c in cuenta:
		if c != c1 and (c as Vector2i).distance_to(c1) <= 4.0:
			if c2.x < 0:
				c2 = c
			elif c3.x < 0:
				c3 = c
	var en1: Array = (ui.call("_vestido_en", c1) as Array).map(func(v: Dictionary) -> String: return String(v["id"]))
	ui.call("_quitar_vestido", en1)
	await _asentar(ui)
	if c3.x >= 0:
		ui.call("_poner_sin_vestir", c3, true)
		await _asentar(ui)
	var filas: PackedStringArray = (ui.get("_mapa") as Dictionary)["filas"]
	var con_objeto: Dictionary = {}
	for o in (ui.get("_mapa") as Dictionary)["objetos"]:
		con_objeto[o["c"]] = true
	var destino := Vector2i(-1, -1)
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var d := c2 + Vector2i(dx, dy)
			if d.y > 0 and d.y < filas.size() and d.x > 0 and d.x < filas[d.y].length() and filas[d.y][d.x] == "." and not con_objeto.has(d) and (ui.call("_vestido_en", d) as Array).is_empty() and d != c1 and d != c3 and destino.x < 0 and absi(dx) + absi(dy) >= 2:
				destino = d
	if c2.x >= 0 and destino.x >= 0:
		ui.call("_mover_vestido", c2, destino)
		await _asentar(ui)
	ui.call("_seleccionar", ui.call("_sel_vestido", c1))
	await _frames(4)
	# De cerca, centrado en la casilla elegida.
	vista.set("escala", 30.0)
	vista.set("origen", (vista.size * 0.5 - (Vector2(c1) + Vector2(0.5, 0.5)) * 30.0).floor())
	vista.queue_redraw()
	await _frames(4)
	vista.call("mostrar_ficha_en", destino if destino.x >= 0 else c1)
	await _frames(6)
	await _guardar(SALIDA + "2_casilla_elegida.png")
	print("casilla elegida %s (quitada) · movida %s → %s · sin vestir %s" % [str(c1), str(c2), str(destino), str(c3)])
	print("recuento: ", ui.call("_texto_recuento"))
	quit()


func _asentar(ui: Node) -> void:
	await _frames(2)
	if bool(ui.get("_sucio")):
		ui.call("_regenerar")
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _guardar(ruta: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(ruta)
	print("guardada ", ruta)
