extends "res://herramientas/escenario_base.gd"
## 28/11/2026 · RONDA 6. Vista de ARRIBA de cada mapa entero de los dos bosques en proto (BosqueProto01, BosqueProto02), como las `*_arriba.png` de `captura_bosque_generado.gd` (de donde sale la cámara).
## NECESITA VENTANA (no --headless). Por defecto guarda en la carpeta de capturas temporales de la sesión (fuera del repo):
##   godot --path . --script res://herramientas/captura_proto_bosques.gd -- [carpeta] [BosqueProto01|BosqueProto02]

const S: float = 2.3
var _dir: String = "C:/Users/pablo/AppData/Local/Temp/claude/1a9309d146e88cf9/704388a3-b15f-4c4f-8355-cdc11c35c74d/scratchpad/proto_bosques"


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] != "":
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	kit_de_pruebas = false
	Flags.nuevo()
	Estado.nuevo()
	var solo: String = String(args[1]) if args.size() > 1 else ""
	for nombre in ["BosqueProto01", "BosqueProto02"]:
		if solo != "" and nombre != solo:
			continue
		await cargar("res://escenas/Prueba%s.tscn" % nombre, false)
		if maqueta == null:
			print("no carga ", nombre)
			continue
		for cl in root.find_children("*", "CanvasLayer", true, false):
			(cl as CanvasLayer).visible = false
		var t: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % nombre)
		var filas: int = 0
		var ancho: int = 0
		for l in t.split("\n"):
			if not String(l).begins_with(";") and String(l).length() > 20:
				filas += 1
				ancho = maxi(ancho, String(l).length())
		await _general(Rect2i(0, 0, ancho, filas), 2000, "%s/%s_arriba.png" % [_dir, nombre])
		maqueta.get_parent().remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
		await avanzar(5)


func _general(r: Rect2i, ancho_px: int, ruta: String) -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 400.0
	maqueta.add_child(cam)
	var alto_px: int = clampi(int(round(float(ancho_px) * float(r.size.y) / float(r.size.x))), 500, 1800)
	root.get_window().size = Vector2i(ancho_px, alto_px)
	cam.size = float(r.size.y) * S * maxf(1.0, (float(ancho_px) / float(alto_px)) / (float(r.size.x) / float(r.size.y)))
	var centro := Vector3(float(r.size.x) * 0.5 * S, 0.0, float(r.size.y) * 0.5 * S)
	cam.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3(0, 0, -1)), centro + Vector3(0, 120, 0))
	cam.current = true
	await avanzar(40)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ruta)
	print("captura: ", ruta, " ", img.get_size(), "  mapa ", r.size)
	cam.queue_free()
