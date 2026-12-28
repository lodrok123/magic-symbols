extends "res://herramientas/captura_goblin_tapadero.gd"
## 28/12/2026 · El goblin hondero (`goblin_hondero`) dentro de un nivel real, con su luz y la cámara del juego. Aprovecha los encuadres de captura_goblin_tapadero. Deja en
## output/guerrero_tapadera/godot/ (la carpeta es de aquel guion), con el prefijo goblin_hondero_:
##   disparo.png    las seis viñetas del disparo, como la lámina y desde arriba       prestados.png  golpe, quemarse y muerte (la honda tiene que colgar)
##   juego.png      cuatro instantes con la cámara del juego, a su tamaño y ×3     gif/NN.png     el disparo a 20 imágenes por segundo: de cerca y desde la inclinación del juego
## Con -Extra gif hace solo las imágenes del vídeo; sin él, solo las hojas.
## CON VENTANA:  powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_goblin_hondero -Ventana

const INSTANTES: Array = [0.0, 0.52, 0.92, 1.32, 2.05, 2.43, 2.81, 3.1]     # las seis viñetas de disparo_storyboard, entre la guardia y la vuelta


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtTapadera.tscn", true)
	if maqueta == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA + "gif"))
	_prefijo = "goblin_hondero_"
	_cam_juego = root.get_camera_3d()
	_vp = SubViewport.new()
	_vp.size = CELDA
	_vp.world_3d = root.world_3d
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_cam)
	_cam.current = true
	await avanzar_s(1.0)
	# El sitio del primer goblin de la sala; los de la sala se apartan y se paran.
	var pos := Vector3.ZERO
	for n in get_nodes_in_group("combate3d"):
		var c: Combate3D = n as Combate3D
		if pos == Vector3.ZERO or c.position.z > pos.z:
			pos = c.position
	var casilla: Vector2i = Terreno3D.celda_de(pos)
	for n in get_nodes_in_group("combate3d"):
		var c: Combate3D = n as Combate3D
		c.pj.visible = false
		c.pj.position = Vector3(0.0, -50.0, 0.0)
		c.position = c.pj.position
		c.process_mode = Node.PROCESS_MODE_DISABLED
		c.pj.process_mode = Node.PROCESS_MODE_DISABLED
	colocar_jugador(casilla + Vector2i(0, 2))
	pos = Terreno3D.centro_de(casilla, Terreno3D.y_pies(casilla))
	var pj: Pj3D = (maqueta as Node3D).call("_personaje", ["goblin_hondero"], pos)
	pj.set_rol_visual("enemigo")
	pj.mirar(Vector3(0.0, 0.0, 1.0), 1.0)
	await avanzar_s(1.5)
	print("personaje ", pj.id, " escala ", pj._modelo.global_transform.basis.get_scale())
	# `_foto` pide un Combate3D: uno suelto que solo presta el personaje.
	var g := Combate3D.new()
	g.pj = pj
	var ap: AnimationPlayer = pj._ap
	pj.arbol().active = false
	ap.active = true
	var tiro: String = pj.clip_de("attack")
	print("ataque: ", tiro, " ", ap.get_animation(tiro).length, " s · suelta en ", pj.momento_golpe("attack"))

	var solo_gif: bool = "gif" in OS.get_cmdline_user_args()
	for v in [] if solo_gif else [[-65.0, 0.03], [-35.0, 0.6]]:
		for t in INSTANTES:
			await _poner(ap, tiro, t)
			_fotos.append(await _foto(g, float(v[0]), float(v[1]), 1.45, 0.5))
	if not solo_gif:
		_hoja("disparo", 8)

		for s in [["hit", 0.1], ["hit", 0.5], ["mano_quemada", 0.3], ["mano_quemada", 0.7], ["death", 0.3], ["death", 0.6], ["death", 0.99], ["run", 0.3]]:
			var clip: String = pj.clip_de(s[0])
			await _poner(ap, clip, ap.get_animation(clip).length * float(s[1]))
			_fotos.append(await _foto(g, 25.0, 0.4, 1.45, 0.45))
		_hoja("prestados", 8)

		var juego: Array = []
		for t in [0.92, 1.32, 2.05, 2.43]:
			await _poner(ap, tiro, t)
			juego.append(await _foto_juego(pos))
		_hoja_juego(juego)
		_cam_juego.current = false
		_cam.current = true
		g.free()
		return
	_cam_juego.current = false
	_cam.current = true

	var n_f: int = int(ap.get_animation(tiro).length * 20.0)
	for i in n_f:
		ap.play(tiro)
		ap.seek(i / 20.0, true)
		ap.pause()
		for _k in 2:
			await process_frame
		var par := Image.create(CELDA.x * 2, CELDA.y, false, Image.FORMAT_RGBA8)
		par.blit_rect(await _foto(g, -60.0, 0.2, 1.45, 0.52), Rect2i(Vector2i.ZERO, CELDA), Vector2i.ZERO)
		par.blit_rect(await _foto(g, 20.0, 1.0, 1.6, 0.45), Rect2i(Vector2i.ZERO, CELDA), Vector2i(CELDA.x, 0))
		par.save_png(ProjectSettings.globalize_path(SALIDA + "gif/%02d.png" % i))
	print("gif ", n_f)
	g.free()
