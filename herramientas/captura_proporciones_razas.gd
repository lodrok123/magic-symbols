extends SceneTree
## FOTOS del laboratorio de proporciones por raza (laboratorios/LabProporcionesRazas.tscn; 2/12): la misma jugadora con varias proporciones y un goblin, con la
## cámara del juego (y un recorte ampliado ×3, para ver qué se lee a esa distancia) y de cerca, de frente y de tres cuartos, en varios clips. NECESITA VENTANA:
##   tools/Godot_v4.7.2-stable_win64.exe --path . --resolution 1280x720 --script res://herramientas/captura_proporciones_razas.gd [-- <carpeta>]
## Salida en res://docs/capturas/proporciones_razas/.

const LAB: String = "res://laboratorios/LabProporcionesRazas.tscn"
const AMPLIA: int = 3
const RECORTE: Vector2i = Vector2i(640, 240)      ## px de la foto del juego alrededor de la fila (×AMPLIA = 1920 × 720)
## [rol, fracción del clip]
const TOMAS: Array = [["idle", 0.2], ["run", 0.3], ["cast", 0.5], ["roll", 0.45]]

var _dir: String = "res://docs/capturas/proporciones_razas"


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "":
		_dir = a[0]
	var carpeta: String = ProjectSettings.globalize_path(_dir)
	DirAccess.make_dir_recursive_absolute(carpeta)
	var gi: FileAccess = FileAccess.open(carpeta.path_join(".gdignore"), FileAccess.WRITE)
	if gi != null:
		gi.close()
	Estado.nuevo()
	root.size = Vector2i(1280, 720)
	var lab: Node3D = (load(LAB) as PackedScene).instantiate() as Node3D
	root.add_child(lab)
	for i in 20:
		await process_frame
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


func _foto() -> Image:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()
