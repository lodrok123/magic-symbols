extends "res://herramientas/escenario_base.gd"
## CAPTURAS DE LOS DOS BOSQUES (1/1/2027): hierba por secciones, camino de tierra del Bosque 02. Fotos desde la cámara del juego y una cenital de cada uno.
## NECESITA VENTANA:
##   Godot --path . --script res://herramientas/captura_bosques_secciones.gd -- antes|despues [b1] [b2]
## Salida: output/bosques_secciones/<antes|despues>/

const BOSQUES: Dictionary = {
	"b1": {"escena": "res://escenas/Bosque01C.tscn", "puntos": [Vector2i(30, 85), Vector2i(20, 71), Vector2i(10, 62), Vector2i(27, 46), Vector2i(16, 14)]},
	"b2": {"escena": "res://escenas/PruebaBosqueProto02.tscn", "puntos": [Vector2i(7, 28), Vector2i(26, 31), Vector2i(41, 43), Vector2i(46, 49), Vector2i(63, 51), Vector2i(72, 58), Vector2i(83, 53), Vector2i(78, 25), Vector2i(77, 12)]},
}


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var fase: String = "despues2" if args.has("despues2") else ("despues" if args.has("despues") else "antes")
	var dir: String = ProjectSettings.globalize_path("res://output/bosques_secciones/%s/" % fase)
	DirAccess.make_dir_recursive_absolute(dir)
	Engine.set_meta("lab_sin_raton", true)
	root.get_window().size = Vector2i(1600, 900)
	for b in BOSQUES:
		if (args.has("b1") or args.has("b2")) and not args.has(b):
			continue
		await _bosque(b, dir)


func _bosque(b: String, dir: String) -> void:
	Flags.nuevo()
	Estado.nuevo()
	var d: Dictionary = BOSQUES[b]
	var t0: int = Time.get_ticks_msec()
	await cargar(String(d["escena"]), true, 1500)
	if maqueta == null:
		return
	print("%s cargado en %d ms" % [b, Time.get_ticks_msec() - t0])
	for n in get_nodes_in_group("combate3d"):
		(n as Node).process_mode = Node.PROCESS_MODE_DISABLED
	maqueta.set("_hud_oculto", true)
	await avanzar_s(2.0)
	var i: int = 0
	var puntos: Array = [] if OS.get_cmdline_user_args().has("solo_cenital") else d["puntos"]
	for p: Vector2i in puntos:
		jugador.set("vida", 100000.0)
		colocar_jugador(p)
		maqueta.set("_giro_cam", 0.0)
		maqueta.set("_camara_salto", true)
		await avanzar_s(2.0)
		await _foto(dir + "%s_%02d_%d_%d" % [b, i, p.x, p.y])
		i += 1
	await _cenital(b, dir)
	var vieja: Node = maqueta
	maqueta = null
	vieja.free()
	await avanzar(10)


## Foto desde arriba del mapa entero (cámara ortogonal propia), con toda la hierba sembrada.
func _cenital(b: String, dir: String) -> void:
	var filas: PackedStringArray = maqueta.get("_mapa")
	var ancho: int = 0
	for f in filas:
		ancho = maxi(ancho, f.length())
	var alto: int = filas.size()
	var s: float = Terreno3D.casilla
	var h: Object = maqueta.get("_hierba")
	if h != null:
		h.call("actualizar", Vector3(ancho * s * 0.5, 0.0, alto * s * 0.5), true)
	var px: float = floorf(minf(1500.0 / ancho, 1500.0 / alto))
	root.get_window().size = Vector2i(int(ancho * px), int(alto * px))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = alto * s
	cam.far = 600.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(ancho * s * 0.5, 200.0, alto * s * 0.5), Vector3(ancho * s * 0.5, 0.0, alto * s * 0.5), Vector3(0, 0, -1))
	var we: Array = maqueta.find_children("*", "WorldEnvironment", true, false)
	for w in we:
		var e: Environment = (w as WorldEnvironment).environment
		if e != null:
			e.fog_enabled = false
			e.volumetric_fog_enabled = false
	# sin copas, HUD ni lluvia: se mira el suelo
	var tapan: Array = []
	for n in root.find_children("*", "VisualInstance3D", true, false):
		var v := n as VisualInstance3D
		if v is Light3D or not v.visible:
			continue
		var caja: AABB = v.global_transform * v.get_aabb()
		if caja.end.y > 3.2 or v is GPUParticles3D or v is CPUParticles3D:
			v.visible = false
			tapan.append(v)
	for n in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-70, 25, 0)
	sol.light_energy = 1.1
	root.add_child(sol)
	await avanzar(3)
	cam.make_current()
	await avanzar(3)
	await _foto(dir + "%s_cenital" % b)
	cam.queue_free()
	sol.queue_free()
	root.get_window().size = Vector2i(1600, 900)


func _foto(ruta: String) -> void:
	await avanzar(2)
	root.get_viewport().get_texture().get_image().save_png(ruta + ".png")
	print("captura ", ruta.get_file())
