extends "res://herramientas/escenario_base.gd"
## MS-57 (7/12/2026): ¿casan los estratos de la tierra (púas de la línea, bola) con los pedruscos grises del bosque? NECESITA VENTANA:
##   Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_estratos_rocas.gd
## Busca en PruebaBosque una roca grande (roca_musgosa / roca_grande / piedra_est_*) con suelo pisable a 3 casillas al sur, pone allí a la jugadora mirando
## al norte y lanza la línea de tierra hacia la roca y, después, la bola. Salida: docs/capturas/estratos_rocas_2026-12-07/*.png.

const DIR: String = "res://docs/capturas/estratos_rocas_2026-12-07/"


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var gi: FileAccess = FileAccess.open(DIR + ".gdignore", FileAccess.WRITE)
	if gi != null:
		gi.close()
	root.get_window().size = Vector2i(1600, 900)
	await cargar(RUTA_BOSQUE, false)
	if maqueta == null:
		return
	for n in root.get_tree().get_nodes_in_group("combate3d"):
		(n as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var roca: Node3D = null
	var celda := Vector2i(-1, -1)
	for n in maqueta.find_children("*", "Node3D", true, false):
		var nombre: String = String((n as Node).name).to_lower()
		if (n as Node).has_meta("id"):
			nombre += " " + String((n as Node).get_meta("id")).to_lower()
		var s: Script = (n as Node).get_script()
		if s != null:
			nombre += " " + s.resource_path.get_file()
		if not (nombre.contains("roca") or nombre.contains("piedra") or nombre.contains("pedrusco")) or nombre.contains("rocas_pequenas"):
			continue
		# Las rocas del bosque van en lotes (MultiMeshInstance3D «lote_piedra_est_*»): se mira cada instancia.
		var puntos: Array = [(n as Node3D).global_position]
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			puntos = []
			for i in mm.instance_count:
				puntos.append((n as Node3D).global_transform * mm.get_instance_transform(i).origin)
		for p in puntos:
			var c: Vector2i = Terreno3D.celda_de(p as Vector3)
			if Terreno3D.pisable(c + Vector2i(0, 3), 0, true, 1, false) and Terreno3D.pisable(c + Vector2i(0, 2), 0, true, 1, false) \
					and Terreno3D.pisable(c + Vector2i(0, 1), 0, true, 1, false):
				roca = n
				celda = c
				break
		if roca != null:
			break
	if roca == null:
		_aviso("no hay roca con suelo libre al sur")
		return
	print("roca ", roca.name, " en ", celda)
	var desde: Vector2i = celda + Vector2i(0, 3)
	colocar_jugador(desde)
	await avanzar_s(1.0)
	await _foto("0_roca")
	# La línea nace donde se apunta (como en escenario_puzles_tierra): a una casilla de la roca, entre ella y la jugadora.
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.place_sigil("linea_z")
	lanzador.cooldown_left[0] = 0.0
	# En PruebaBosque, desde esta casilla la roca gris grande queda ~4 casillas al oeste: la línea nace a 3 casillas al oeste, junto a ella.
	var o: Vector2i = desde + Vector2i(-3, 0)
	print("jugadora en ", celda_jugador(), " · línea en ", o)
	_ok("línea de tierra", lanzar_a_celda("tierra", ["linea_z"], o, desde))
	await avanzar_s(1.0)
	var efectos: Node = maqueta.get("_efectos")
	if efectos != null:
		for h in efectos.get_children():
			print("efecto: ", h.name, " ", (h as Node3D).global_position if h is Node3D else "")
	await _foto("1_linea_1s")
	await avanzar_s(1.0)
	await _foto("2_linea_2s")
	await avanzar_s(1.5)
	await _foto("2_linea_35s")
	await avanzar_s(6.0)
	colocar_jugador(desde)
	_ok("bola de tierra", lanzar("tierra", ["flecha"], Vector3(0, 0, -1)))      # la bola de tierra es tierra + flecha
	await avanzar_s(0.35)
	await _foto("3_bola_035s")
	await avanzar_s(0.6)
	await _foto("4_bola_095s")


func _foto(nombre: String) -> void:
	await avanzar(2)
	var im: Image = root.get_viewport().get_texture().get_image()
	im.save_png(ProjectSettings.globalize_path(DIR + nombre + ".png"))
	print("captura ", nombre)
