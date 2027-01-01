extends "res://herramientas/escenario_base.gd"
## Los limos de la Cueva de Terra Fina, vistos desde arriba junto a los gatos (galería y claro del tesoro). Necesita ventana:
##   powershell -File tools\gd_claude.ps1 captura_limos_cueva -Ventana
## Salida en output/limos_cueva/. Escribe además en qué casilla está cada enemigo.

const DIR := "res://output/limos_cueva/"


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1440, 810)
	Partida.carpeta = "user://captura_limos_cueva/"
	Partida.AUTOGUARDADO = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/TerrafinaC.tscn", false)
	var lab: Node = maqueta.get_node("Pasadizo")
	var muros: Node = maqueta.get_node("MurosPiezas")
	for i in 4000:
		if lab.lab_listo and muros.listo:
			break
		await process_frame
	for n in get_nodes_in_group("combate3d"):
		n.quieto = true
	await avanzar(30)
	var S: float = Terreno3D.casilla
	for n in get_nodes_in_group("combate3d"):
		var p: Vector3 = (n as Node3D).global_position
		var nombre: String = n.get_script().resource_path.get_file()
		if nombre.begins_with("limo") or nombre.begins_with("gatopedro"):
			print("ENEMIGO %s en casilla (%d,%d) elemento=%s" % [nombre, floori(p.x / S), floori(p.z / S), str(n.get("elemento"))])
	_ocultar_ui(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 40.0
	cam.far = 600.0
	for v in [["galeria", Vector2(26.0, 38.5), 38.0], ["tesoro", Vector2(65.0, 16.0), 26.0]]:
		var c: Vector2 = v[1] * S
		cam.global_position = Vector3(c.x, Terreno3D.alto_suelo + v[2], c.y + v[2] * 0.55)
		cam.look_at(Vector3(c.x, Terreno3D.alto_suelo, c.y))
		cam.current = true
		colocar_jugador(Vector2i(20, 40) if v[0] == "galeria" else Vector2i(62, 16))
		await avanzar(20)
		cam.current = true
		_ocultar_ui(root)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(DIR + String(v[0]) + ".jpg", 0.92)
		_ok("foto " + String(v[0]), true)


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
