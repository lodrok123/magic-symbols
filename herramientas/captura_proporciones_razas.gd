extends SceneTree
## FOTOS del laboratorio de proporciones por raza (laboratorios/LabProporcionesRazas.tscn; 2/12): la misma jugadora con varias proporciones y un goblin, con la
## cámara del juego (y un recorte ampliado ×3, para ver qué se lee a esa distancia) y de cerca, de frente y de tres cuartos, en varios clips. NECESITA VENTANA:
##   tools/Godot_v4.7.2-stable_win64.exe --path . --resolution 1280x720 --script res://herramientas/captura_proporciones_razas.gd [-- <carpeta>]
## Salida en res://docs/capturas/proporciones_razas/.

const LabProp = preload("res://laboratorios/lab_proporciones_razas.gd")
const LAB: String ="res://laboratorios/LabProporcionesRazas.tscn"
const AMPLIA: int = 3
const RECORTE: Vector2i = Vector2i(640, 240)      ## px de la foto del juego alrededor de la fila (×AMPLIA = 1920 × 720)
## [rol, fracción del clip]
const TOMAS: Array = [["idle", 0.2], ["run", 0.3], ["cast", 0.5], ["roll", 0.45]]

var _dir: String = "res://docs/capturas/proporciones_razas"


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	var referencia: bool = a.has("referencia")
	if a.size() > 0 and a[0] != "" and not referencia and not a.has("detalle"):
		_dir = a[0]
	var carpeta: String = ProjectSettings.globalize_path(_dir)
	DirAccess.make_dir_recursive_absolute(carpeta)
	var gi: FileAccess = FileAccess.open(carpeta.path_join(".gdignore"), FileAccess.WRITE)
	if gi != null:
		gi.close()
	Estado.nuevo()
	if referencia:
		await _referencia(carpeta)
		quit(0)
		return
	root.size = Vector2i(1280, 720)
	var lab: Node3D = (load(LAB) as PackedScene).instantiate() as Node3D
	root.add_child(lab)
	for i in 20:
		await process_frame
	if a.has("detalle"):
		# Solo el modelo nuevo vestido, grande: una hoja por clip con frente, tres cuartos, lado y espalda (herramientas: tecla 3 del lab).
		lab.call("solo", lab.get("FIGURAS_DETALLE"))
		lab.call("poner_vista", "detalle")
		for toma in [["idle", 0.2], ["walk", 0.3], ["run", 0.3], ["run", 0.8], ["cast", 0.5]]:
			var hoja := Image.create_empty(640 * 4, 720, false, Image.FORMAT_RGB8)
			var giros: Array = [0.0, 40.0, 90.0, 180.0]
			for k in giros.size():
				lab.call("poner_giro", float(giros[k]))
				lab.call("poner_fraccion", String(toma[0]), float(toma[1]))
				var foto: Image = await _foto()
				foto.convert(Image.FORMAT_RGB8)
				hoja.blit_rect(foto, Rect2i(320, 0, 640, 720), Vector2i(640 * k, 0))
			hoja.save_png(carpeta.path_join("detalle_%s_%d.png" % [toma[0], int(float(toma[1]) * 100.0)]))
			print("detalle ", toma[0])
		quit(0)
		return
	for toma in TOMAS:
		var rol: String = String(toma[0])
		var frac: float = float(toma[1])
		lab.call("poner_giro", 0.0)
		lab.call("poner_vista", "juego")
		lab.call("poner_fraccion", rol, frac)
		var img: Image = await _foto()
		img.save_png(carpeta.path_join("juego_%s.png" % rol))
		var c: Image = img.get_region(Rect2i((img.get_size() - RECORTE) / 2 - Vector2i(0, 20), RECORTE))
		c.resize(c.get_width() * AMPLIA, c.get_height() * AMPLIA, Image.INTERPOLATE_NEAREST)
		c.save_png(carpeta.path_join("juego_%s_x%d.png" % [rol, AMPLIA]))
		lab.call("poner_vista", "cerca")
		for giro in [[0.0, "frente"], [40.0, "tres_cuartos"]]:
			lab.call("poner_giro", float(giro[0]))
			lab.call("poner_fraccion", rol, frac)
			(await _foto()).save_png(carpeta.path_join("cerca_%s_%s.png" % [rol, giro[1]]))
		print("toma ", rol)
	quit(0)


## IMAGEN DE REFERENCIA para generar el modelo nuevo (arte/meshy/PROMPTS_JUGADORA_INTERMEDIA.md): el cuerpo base SIN ropa por piezas, con la proporción
## INTERMEDIA del laboratorio, en su pose de reposo (A), de frente y de lado, sobre fondo liso. Uso: ... --script res://herramientas/captura_proporciones_razas.gd -- referencia
func _referencia(carpeta: String) -> void:
	var v: Dictionary = {}
	for x in LabProp.VARIANTES:
		if String((x as Dictionary)["nombre"]) == "INTERMEDIA":
			v = x
	root.size = Vector2i(1024, 1024)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.9, 0.9, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35.0, 20.0, 0.0)
	sol.light_energy = 0.8
	root.add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.15
	root.add_child(cam)
	cam.current = true
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0, -1), Vector3.UP), Vector3(0, 0.5, 20.0))
	var pj := Pj3D.new()
	root.add_child(pj)
	pj.cargar("jugadora_base")
	for r in pj.ropa_puesta():
		pj.quitar_ropa(r)
	pj.set_alto(1.0)
	pj.set_proporcion(float(v["cabeza"]), float(v["piernas"]), float(v["torso"]))
	pj.apagar_sombra()
	var sk: Skeleton3D = pj.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bl = LabProp.BrazosLargos.new()
	bl.k = float(v["brazos"])
	sk.add_child(bl)
	bl.preparar()
	if pj._arbol != null:
		pj._arbol.active = false
	pj._ap.stop()
	pj._ap.active = false
	sk.reset_bone_poses()
	pj.set_process(false)
	for vista in [[0.0, "frente"], [90.0, "lado"]]:
		pj.rotation_degrees.y = float(vista[0])
		(await _foto()).save_png(carpeta.path_join("referencia_intermedia_%s.png" % vista[1]))
	print("referencia hecha")


func _foto() -> Image:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()
