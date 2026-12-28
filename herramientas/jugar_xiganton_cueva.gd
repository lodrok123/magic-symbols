extends SceneTree
## 19/12/2026: abre la Cueva_Terrafina de la ruta (TerrafinaC) con la jugadora en la boca de la arena del Xigantón, para jugar el combate sin
## recorrer la cueva entera. Ventana normal:
##   godot --path . --script res://herramientas/jugar_xiganton_cueva.gd
## `-- arena`: empieza dentro con fuego, flecha, haz y muro.
## `-- captura <carpeta>`: hace dos fotos (antes de entrar y dentro de la arena) y se cierra.
const ESCENA: String = "res://escenas/TerrafinaC.tscn"
const BOCA := Vector2i(68, 8)
const DENTRO := Vector2i(73, 9)


func _initialize() -> void:
	change_scene_to_file(ESCENA)
	for i in 90:
		await process_frame
	var l: Node = get_first_node_in_group("spellcaster")
	var jug: Node3D = l.get("jugador") as Node3D if l != null else null
	if jug == null:
		push_error("sin jugadora")
		return
	if OS.get_cmdline_user_args().has("arena"):
		Repertoire.set_active(PackedStringArray(["fuego"]), PackedStringArray(["flecha", "haz", "muro"]))
		_poner(jug, DENTRO)
		return
	Repertoire.set_active(PackedStringArray(["fuego"]), PackedStringArray(["flecha", "haz", "muro"]))      # 28/12: con lo que se llega; la boca la tapan dos raíces: un muro de dos rayas las quema
	_poner(jug, BOCA)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var i_c: int = args.find("captura")
	if i_c < 0:
		return
	var dir: String = args[i_c + 1] if args.size() > i_c + 1 else "user://"
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 60:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(dir.path_join("xiganton_1_boca.png"))
	_poner(jug, DENTRO)                           # al pisar la arena salta la presentación: sentado, se levanta, guardia y rótulo (~7 s)
	for k in [[30, "xiganton_2_sentado.png"], [150, "xiganton_3_levanta.png"], [90, "xiganton_4_rotulo.png"], [150, "xiganton_5_combate.png"]]:
		for i in int(k[0]):
			await process_frame
		root.get_viewport().get_texture().get_image().save_png(dir.path_join(String(k[1])))
	quit()


func _poner(jug: Node3D, c: Vector2i) -> void:
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var pj: Node3D = jug.get("pj") as Node3D
	if pj != null:
		pj.position = p
	jug.position = p
