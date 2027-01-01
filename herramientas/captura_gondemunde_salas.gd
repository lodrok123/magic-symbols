extends "res://herramientas/captura_salas_montados.gd"
## 22/12/2026 · Fotos de los subniveles de Gondemunde (docs/conceptos/gondemunde_subniveles/juego/): <sala>.jpg (la sala entera) y <sala>_cerca.jpg (la cámara de la jugadora).
## NECESITA VENTANA. Un nivel por proceso:
##   godot --path . --script res://herramientas/captura_gondemunde_salas.gd -- nivel=GondPrision [solo=gs_ronda,gs_cal]
## En GondPrision hace además `aljibe` (vacío) y `galeria`.


func _escenario() -> void:
	Partida.AUTOGUARDADO = false           # con ventana se autoguardaría en la partida de verdad
	kit_de_pruebas = true
	DIR = "res://docs/conceptos/gondemunde_subniveles/juego"
	var nivel: String = "GondCasas"
	var solo: Array = []
	var json: String = "res://docs/conceptos/gondemunde_subniveles/salas.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nivel="):
			nivel = a.trim_prefix("nivel=")
		elif a.begins_with("json="):
			json = a.trim_prefix("json=")
		elif a.begins_with("dir="):
			DIR = a.trim_prefix("dir=")
		elif a.begins_with("solo="):
			solo = Array(a.trim_prefix("solo=").split(","))
	var salas: Array = []
	for s in JSON.parse_string(FileAccess.get_file_as_string(json)):
		if String(s["nivel"]) == nivel:
			salas.append([String(s["cid"]), Rect2i(int(s["x"]), int(s["y"]), int(s["w"]), int(s["h"]))])
	if nivel == "GondPrision":
		salas.append(["aljibe", Rect2i(21, 2, 11, 9)])
		salas.append(["galeria", Rect2i(2, 18, 16, 8)])
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/Prueba%s.tscn" % nivel, true)
	if maqueta == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for s in salas:
		if not solo.is_empty() and not solo.has(s[0]):
			continue
		var r: Rect2i = s[1]
		var pie: Vector2i = _casilla_libre(Rect2i(r.position + Vector2i(0, r.size.y - 3), Vector2i(r.size.x, 2)))
		colocar_jugador(pie)
		jugador.set("vida", 99999.0)
		await avanzar_s(4.0)
		_ocultar_paneles()
		await _foto_amplia(r, "%s/%s.jpg" % [DIR, s[0]])
		await _foto_normal("%s/%s_cerca.jpg" % [DIR, s[0]])
		print("sala ", s[0])
	quit(0)
