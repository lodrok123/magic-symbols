extends "res://herramientas/escenario_base.gd"
## 8/12/2026 · CAPTURAS de PtRevisionLaminas2 (láminas de agua y tierra, tanda 1): una foto de cada sala tal como se encuentra, encuadrada
## con su zona (`; zona … rotulo=` del mapa, las mismas que usa Alt + número). NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_revision_laminas2.gd -- [res://docs/capturas/<carpeta>]

const NIVEL: String = "PtRevisionLaminas2"
const ESCENA: String = "res://escenas/PruebaPtRevisionLaminas2.tscn"
var DIR: String = "res://docs/capturas/laminas_agua_tierra_2026-12-08"


func _escenario() -> void:
	kit_de_pruebas = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		DIR = args[0]
	root.get_window().size = Vector2i(1600, 900)
	await cargar(ESCENA, true)
	if maqueta == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var re: RegEx = RegEx.create_from_string("^; zona (\\d+),(\\d+)\\.\\.(\\d+),(\\d+) .*nombre=(pt_\\w+) rotulo=(\\d+)\\._(\\S+)")
	var salas: Array = []
	for linea in FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % NIVEL).split("\n"):
		var m: RegExMatch = re.search(String(linea).strip_edges())
		if m == null:
			continue
		var a := Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int())
		var b := Vector2i(m.get_string(3).to_int(), m.get_string(4).to_int())
		salas.append({"n": m.get_string(6).to_int(), "titulo": m.get_string(7), "a": a, "b": b})
	salas.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["n"]) < int(y["n"]))
	_ok("hay 12 salas rotuladas", salas.size() == 12, str(salas.size()))
	for s in salas:
		var a: Vector2i = s["a"]
		var b: Vector2i = s["b"]
		var centro_c: Vector2 = (Vector2(a) + Vector2(b)) * 0.5
		var ancho: float = float(maxi(b.x - a.x + 1, int(ceil(float(b.y - a.y + 1) * 16.0 / 9.0)))) + 2.0
		colocar_jugador(Vector2i(int(centro_c.x), b.y))
		await avanzar_s(1.0)
		var centro: Vector3 = Terreno3D.centro_de(Vector2i(int(round(centro_c.x)), int(round(centro_c.y))))
		await _foto(centro, ancho * Terreno3D.casilla, "%02d_%s" % [int(s["n"]), String(s["titulo"])])


func _foto(centro: Vector3, ancho: float, nombre: String) -> void:
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var amplia := Camera3D.new()
	amplia.projection = cj.projection
	amplia.near = cj.near
	amplia.far = cj.far
	amplia.fov = cj.fov
	maqueta.add_child(amplia)
	amplia.global_transform = cj.global_transform
	var adelante: Vector3 = -cj.global_basis.z
	if cj.projection == Camera3D.PROJECTION_ORTHOGONAL:
		amplia.size = ancho * 9.0 / 16.0
		amplia.global_position = centro - adelante * 40.0
	else:
		var tv: float = tan(deg_to_rad(cj.fov) * 0.5)
		amplia.global_position = centro - adelante * (ancho * 0.5 / (tv * 16.0 / 9.0))
	amplia.current = true
	# Sin interfaz: el rótulo de la sala y el panel de Alt + número tapaban media foto.
	var ocultas: Array = []
	for capa in root.find_children("*", "CanvasLayer", true, false):
		if (capa as CanvasLayer).visible:
			(capa as CanvasLayer).visible = false
			ocultas.append(capa)
	await avanzar(4)
	var img: Image = root.get_viewport().get_texture().get_image()
	for capa in ocultas:
		(capa as CanvasLayer).visible = true
	amplia.queue_free()
	cj.current = true
	img.save_png(ProjectSettings.globalize_path("%s/%s.png" % [DIR, nombre]))
	print("foto: ", nombre)
