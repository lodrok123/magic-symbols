extends SceneTree
## 22/12/2026 · Fotos de las runas gastadas del mundo (RunasGastadas3D): pone una cámara delante de cada una (a la distancia de juego) y saca las `n` primeras de cada clase.
##   godot --path . --script res://herramientas/captura_runas_gastadas.gd -- <carpeta> <escena> [n]

func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var n: int = int(args[2]) if args.size() > 2 else 3
	var escena: Node = (load(args[1]) as PackedScene).instantiate()
	root.add_child(escena)
	current_scene = escena
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and not Niveles._lista(self, escena):
		await process_frame
	for _i in 60:
		await process_frame
	var r: Node = escena.find_child("RunasGastadas3D", true, false)
	print("runas: ", [] if r == null else (r.get("puestas") as Array).map(func(p: Array) -> String: return "%s/%s" % [p[0], p[2]]))
	if r == null:
		quit()
		return
	for h in root.find_children("*", "CanvasLayer", true, false):
		(h as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 55.0
	escena.add_child(cam)
	var j: Node3D = Niveles._jugador(self) as Node3D
	var hechas: Dictionary = {}
	for p in r.get("puestas"):
		hechas[p[2]] = int(hechas.get(p[2], 0)) + 1
		if int(hechas[p[2]]) > n:
			continue
		var d: Decal = p[1]
		var cara: Vector3 = d.global_basis.y.normalized()
		if p[2] == "suelo":
			cara = d.global_basis.z.normalized()        # en el suelo: desde el lado de quien llega
		var lejos: float = 5.5
		if j != null:
			j.position = Terreno3D.centro_de(Terreno3D.celda_de(d.global_position + cara * 2.0 + d.global_basis.x.normalized() * 1.2), j.position.y)
		for _i in 20:
			cam.global_position = d.global_position + cara * lejos + Vector3(0.0, lejos * (0.45 if p[2] == "muro" else 0.8), 0.0) + d.global_basis.x.normalized() * 0.8
			cam.look_at(d.global_position)
			cam.make_current()
			await process_frame
		for h in root.find_children("*", "CanvasLayer", true, false):
			(h as CanvasLayer).visible = false
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png(args[0].path_join("%s_%d_%s.png" % [p[2], hechas[p[2]], p[0]]))
	quit()