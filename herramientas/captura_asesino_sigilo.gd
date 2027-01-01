extends SceneTree
## CAPTURA del sigilo del goblin asesino (AsesinoSigilo): tres asesinos en fila, oculto (ALFA_OCULTO), preparando el golpe (ALFA_ATACANDO) y revelado,
## sobre un suelo con hierba de fondo para ver cuánto se transparenta. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_asesino_sigilo.gd
## Sale docs/capturas/goblin_asesino_meshy/sigilo.png

const VENTANA: Vector2i = Vector2i(1500, 700)


func _initialize() -> void:
	preload("res://herramientas/modelo_asesino_prueba.gd").poner()
	Estado.nuevo()
	root.size = VENTANA
	DisplayServer.window_set_size(VENTANA)
	var filas: PackedStringArray = []
	for y in range(10):
		filas.append("..........")
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.cargar_datos(filas, {})
	Mundo3D.apagar_luces()
	var mundo := Mundo3D.new()
	root.add_child(mundo)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.81, 0.91, 0.94)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.82, 0.9)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	mundo.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.shadow_enabled = true
	mundo.add_child(sol)
	var suelo := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(40, 40)
	suelo.mesh = pl
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.42, 0.55, 0.33)
	suelo.material_override = sm
	mundo.add_child(suelo)
	# Detrás, unos postes oscuros para ver a través del cuerpo.
	for i in range(9):
		var poste := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 1.4, 0.12)
		poste.mesh = bm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.35, 0.22, 0.12)
		poste.material_override = pm
		poste.position = Vector3(-2.0 + i * 0.5, 0.7, -0.6)
		mundo.add_child(poste)
	var jug := Jugador3D.new()
	jug.pj = Pj3D.new()
	mundo.add_child(jug.pj)
	jug.position = Vector3(0, 0, 8)
	var estados: Array = [["oculto", AsesinoSigilo.ALFA_OCULTO], ["atacando", AsesinoSigilo.ALFA_ATACANDO], ["revelado", 1.0]]
	var gs: Array = []
	for i in estados.size():
		var p := Pj3D.new()
		mundo.add_child(p)
		p.cargar("goblin_asesino")
		p.set_alto(0.85)
		var pos := Vector3(-1.4 + i * 1.4, 0.0, 0.0)
		p.position = pos
		var g: Combate3D = Combate3D.equipar(p, mundo, jug, null)
		g.set_physics_process(false)
		g.position = pos
		gs.append([g, float(estados[i][1])])
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.6
	cam.position = Vector3(0, 2.6, 3.2)
	cam.rotation_degrees = Vector3(-35.0, 0.0, 0.0)      # picado como el del juego: de fondo, la hierba
	mundo.add_child(cam)
	cam.current = true
	await process_frame
	for _k in range(20):
		for e in gs:
			var g: Combate3D = e[0]
			if g._sigilo == null:
				print("ERROR sin sigilo")
				quit(1)
				return
			g._sigilo.alfa = float(e[1])
			g._sigilo._poner_alfa(float(e[1]))
		await process_frame
	var ruta: String = "res://docs/capturas/goblin_asesino_meshy/sigilo.png"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/capturas/goblin_asesino_meshy"))
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ruta)
	print("captura ", ruta)
	quit(0)
