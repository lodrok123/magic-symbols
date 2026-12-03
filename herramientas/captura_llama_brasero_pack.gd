extends SceneTree

## DIAGNÓSTICO (3/12/2026) de la llama de los braseros del pack: qué capa del pilar de FuegoToy asoma fuera del cesto. Monta el brasero de pie
## solo, sobre suelo neutro, con la cámara del juego de cerca, y saca una foto con el fuego entero y otra quitando cada capa.
## NECESITA VENTANA:   godot --path . --script res://herramientas/captura_llama_brasero_pack.gd
## Fotos en docs/capturas/packs_2026-12-02/llama/.

const DIR: String = "res://docs/capturas/packs_2026-12-02/llama"


func _initialize() -> void:
	_hacer()


func _hacer() -> void:
	await process_frame
	root.size = Vector2i(900, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var mundo := Node3D.new()
	root.add_child(mundo)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color(0.25, 0.26, 0.25)
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.8, 0.8, 0.85)
	amb.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = amb
	mundo.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -30, 0)
	mundo.add_child(sol)
	var m: Array = BraseroPack.MODELOS["pie"]
	var pieza: Node3D = (load(BraseroPack.RUTA % String(m[0])) as PackedScene).instantiate() as Node3D
	pieza.scale = Vector3.ONE * float(m[1])
	mundo.add_child(pieza)
	var d: Array = m[2]
	var cam := Camera3D.new()
	mundo.add_child(cam)
	var mira := Vector3(0, float(d[0]) + 0.15, 0)
	var dir := Vector3(0, -sin(deg_to_rad(60.0)), -cos(deg_to_rad(60.0)))     # la inclinación de la cámara del juego en las ruinas
	cam.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), mira - dir * 3.2)
	cam.fov = 35.0
	cam.current = true
	var variantes: Array = [["0_entero", []]]
	var llama: Node3D = VfxReaccion3D.llama_vertical(mundo, Vector3.UP * float(d[0]), float(d[2]), 1.15 * float(d[1]))
	for i in range(150):
		await process_frame
	var nombres: Array = []
	for n in llama.find_children("*", "", true, false):
		if n is Node3D and n.get_parent().get_parent() == llama or n.get_parent() == llama:
			nombres.append(String(n.name))
	print("capas: ", nombres)
	for n in nombres:
		variantes.append(["sin_" + String(n), [n]])
	for v in variantes:
		for n in llama.find_children("*", "", true, false):
			if n is Node3D:
				(n as Node3D).visible = not (v[1] as Array).has(String(n.name))
		for i in range(20):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [DIR, v[0]])
		print("captura: ", v[0])
	# y la llama propia de los braseros del pack (BraseroPack.estrechar_llama)
	for n in llama.find_children("*", "", true, false):
		if n is Node3D:
			(n as Node3D).visible = true
	print("capas quitadas: ", BraseroPack.estrechar_llama(llama))
	for i in range(20):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/1_llama_propia.png" % DIR)
	quit(0)
