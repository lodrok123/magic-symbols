extends "res://herramientas/captura_salas_montados.gd"
## 8/12/2026 · ¿SE VE TODA LA SALA DESDE LA ENTRADA? (Pablo, sobre mojados_y_debiles: «Es importante el tamaño de la sala para poder ver si seria
## visible todo desde una posición inicial»). Con la jugadora en la entrada (casilla transitable más cercana al centro del borde sur de la sala) y la
## cámara normal ya asentada, proyecta las cuatro esquinas de la sala (zona `de=` del vigía, o la caja de piezas) y la posición de cada enemigo, y dice
## qué queda fuera de la pantalla. NECESITA VENTANA.
##   godot --path . --script res://herramientas/medir_vista_sala.gd -- PtCombate2 [solo=<id>,<id>]


func _escenario() -> void:
	kit_de_pruebas = true
	var nivel: String = ""
	var solo: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = Array(a.trim_prefix("solo=").split(","))
		elif a.begins_with("Pt"):
			nivel = a
	var salas: Array = _salas(nivel)
	var zonas: Dictionary = _zonas_vigia(nivel)
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/Prueba%s.tscn" % nivel, true)
	if maqueta == null:
		return
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	var vista: Rect2 = Rect2(Vector2.ZERO, Vector2(root.get_viewport().get_visible_rect().size))
	for s in salas:
		var id: String = String(s["id"])
		if not solo.is_empty() and not solo.has(id):
			continue
		var r: Rect2i = zonas.get(id, (s["piezas"] as Rect2i) if s.has("piezas") else s["rect"])
		var entrada: Vector2i = _entrada(r)
		colocar_jugador(entrada)
		# 11/12 (MS-341): `sale` de serie → sus enemigos salen al encuentro y se plantan (~SALE_MAX_S): se mide cuando ya están plantados o peleando.
		await avanzar_s(6.0)
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://output/vista_%s.jpg" % id), 0.85)
		var fuera: Array = []
		var esquinas: Array = [r.position, Vector2i(r.end.x - 1, r.position.y), Vector2i(r.position.x, r.end.y - 1), r.end - Vector2i.ONE]
		var nombres: Array = ["esquina NO", "esquina NE", "esquina SO", "esquina SE"]
		for i in range(4):
			var p: Vector3 = Terreno3D.centro_de(esquinas[i], Terreno3D.y_pies(esquinas[i]))
			if cam.is_position_behind(p) or not vista.has_point(cam.unproject_position(p)):
				fuera.append(nombres[i])
		var enemigos: int = 0
		for e in get_nodes_in_group("combate3d"):
			var n3: Node3D = e as Node3D
			if n3 == null or not r.has_point(Terreno3D.celda_de(n3.global_position)):
				continue
			enemigos += 1
			if cam.is_position_behind(n3.global_position) or not vista.has_point(cam.unproject_position(n3.global_position)):
				fuera.append("%s en %s" % [n3.name, Terreno3D.celda_de(n3.global_position)])
		# Cuántas casillas caben en pantalla a la altura de la jugadora (ancho × alto, aproximado).
		var c0: Vector2 = cam.unproject_position(Terreno3D.centro_de(entrada, Terreno3D.y_pies(entrada)))
		var c1: Vector2 = cam.unproject_position(Terreno3D.centro_de(entrada + Vector2i(1, 0), Terreno3D.y_pies(entrada)))
		var c2: Vector2 = cam.unproject_position(Terreno3D.centro_de(entrada + Vector2i(0, -1), Terreno3D.y_pies(entrada)))
		var casillas := Vector2(vista.size.x / maxf(1.0, c0.distance_to(c1)), vista.size.y / maxf(1.0, c0.distance_to(c2)))
		print("VISTA %s: sala %d×%d, entrada %s, %d enemigos, en pantalla caben ~%.1f×%.1f casillas · %s" % [
			id, r.size.x, r.size.y, entrada, enemigos, casillas.x, casillas.y, ("FUERA: " + ", ".join(fuera)) if not fuera.is_empty() else "se ve todo"])


## Zona exacta de las salas de combate: `de=a,b..c,d` del vigía (ya en coordenadas del mapa).
func _zonas_vigia(nivel: String) -> Dictionary:
	var res: Dictionary = {}
	var nodo_a_id: Dictionary = {}
	var texto: String = FileAccess.get_file_as_string(RUTA_MAPA % nivel)
	for linea in texto.split("\n"):
		if String(linea).begins_with("; generador "):
			var g: Variant = JSON.parse_string(String(linea).trim_prefix("; generador "))
			if g is Dictionary:
				for n in ((g as Dictionary).get("receta", {}) as Dictionary).get("nodos", []):
					if (n as Dictionary).has("plantilla"):
						nodo_a_id[String(n["id"])] = String(n["plantilla"])
	var re: RegEx = RegEx.create_from_string("^; pieza cat(\\w+?)_\\S+ vigia .*de=(-?\\d+),(-?\\d+)\\.\\.(-?\\d+),(-?\\d+)")
	for linea in texto.split("\n"):
		var m: RegExMatch = re.search(String(linea))
		if m != null and nodo_a_id.has(m.get_string(1)):
			var a := Vector2i(m.get_string(2).to_int(), m.get_string(3).to_int())
			var b := Vector2i(m.get_string(4).to_int(), m.get_string(5).to_int())
			res[nodo_a_id[m.get_string(1)]] = Rect2i(a.min(b), (a - b).abs() + Vector2i.ONE)
	return res


func _entrada(r: Rect2i) -> Vector2i:
	var objetivo := Vector2(r.get_center().x, r.end.y - 2)   # ya dentro: el vigía despierta a los suyos
	var mejor: Vector2i = r.get_center()
	var d_mejor: float = INF
	for y in range(r.position.y, r.end.y + 2):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			if Caminos3D.transitable(c) and Vector2(c).distance_to(objetivo) < d_mejor:
				d_mejor = Vector2(c).distance_to(objetivo)
				mejor = c
	return mejor
