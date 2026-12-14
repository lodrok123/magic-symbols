extends SceneTree
## 14/12/2026 · Foto de varias piezas (.tscn) en fila sobre un suelo verde, con un poste de 1 u de referencia, desde una vista parecida a la del juego.
##   godot --path . --script res://herramientas/foto_piezas_fila.gd -- <salida.jpg> <ruta.tscn> [<ruta.tscn>…]

func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	await process_frame
	root.size = Vector2i(1600, 700)
	var mundo := Node3D.new()
	root.add_child(mundo)
	var suelo := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(60, 30)
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.45, 0.7, 0.2)
	pl.material = ms
	suelo.mesh = pl
	mundo.add_child(suelo)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, 30, 0)
	mundo.add_child(sol)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.6, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.6
	amb.environment = env
	mundo.add_child(amb)
	var n: int = args.size() - 1
	var paso: float = 2.6
	for i in n:
		var x: float = (float(i) - float(n - 1) * 0.5) * paso
		var esc: PackedScene = load(args[i + 1]) as PackedScene
		if esc != null:
			var p: Node3D = esc.instantiate() as Node3D
			mundo.add_child(p)
			p.position = Vector3(x, 0, 0)
			var caja: AABB = Pieza3D._caja(p, Transform3D.IDENTITY)
			print("PIEZA %d %s caja=%s" % [i, args[i + 1].get_file(), str(caja.size)])
		else:
			print("PIEZA %d %s NO CARGA" % [i, args[i + 1]])
		var poste := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.05
		c.bottom_radius = 0.05
		c.height = 1.0
		poste.mesh = c
		poste.position = Vector3(x - 1.1, 0.5, 0)
		mundo.add_child(poste)
	var cam := Camera3D.new()
	cam.fov = 30.0
	mundo.add_child(cam)
	var ancho: float = maxf(4.0, float(n) * paso + 1.0)
	var dist: float = ancho * 0.5 / (tan(deg_to_rad(15.0)) * 16.0 / 7.0)
	cam.position = Vector3(0, 0.3, 0) + Vector3(0, sin(deg_to_rad(55.0)), cos(deg_to_rad(55.0))) * dist
	cam.look_at(Vector3(0, 0.3, 0))
	cam.current = true
	for k in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_jpg(ProjectSettings.globalize_path(args[0]), 0.85)
	quit()
