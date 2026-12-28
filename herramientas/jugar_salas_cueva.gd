extends SceneTree
## 28/12/2026: abre la Cueva de Terra Fina de la ruta (TerrafinaC) a la entrada de una de sus dos salas dedicadas, para jugarla sin recorrer la cueva. Ventana normal:
##   godot --path . --script res://herramientas/jugar_salas_cueva.gd            la del haz: solo fuego y flecha
##   godot --path . --script res://herramientas/jugar_salas_cueva.gd -- muro    la del muro: con el haz ya ganado
## `-- captura <carpeta>`: hace una foto de cada sala con la cámara del juego y se cierra.
const ESCENA: String = "res://escenas/TerrafinaC.tscn"
const ENTRADA: Dictionary = {"haz": Vector2i(30, 34), "muro": Vector2i(61, 14)}
const FOTOS: Array = [["1_haz_entrada", Vector2i(30, 32)], ["2_haz_salida", Vector2i(37, 30)], ["2b_haz_tintero", Vector2i(35, 32)], ["3_muro_entrada", Vector2i(61, 12)], ["4_muro_cofre", Vector2i(65, 10)], ["5_muro_marca", Vector2i(66, 8)], ["6_muro_marca_encima", Vector2i(68, 8)]]


func _initialize() -> void:
	change_scene_to_file(ESCENA)
	var lab: Node = null
	for _i in 3600:
		await process_frame
		lab = current_scene.get_node_or_null("Pasadizo") if current_scene != null else null
		if lab != null and bool(lab.get("lab_listo")):
			break
	var l: Node = get_first_node_in_group("spellcaster")
	var jug: Node3D = l.get("jugador") as Node3D if l != null else null
	if jug == null:
		push_error("sin jugadora")
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var i_c: int = args.find("captura")
	if i_c >= 0:
		var dir: String = args[i_c + 1] if args.size() > i_c + 1 else "user://"
		DirAccess.make_dir_recursive_absolute(dir)
		for f in FOTOS:
			_poner(jug, f[1])
			for _i in 150:
				await process_frame
			root.get_viewport().get_texture().get_image().save_jpg(dir.path_join(String(f[0]) + ".jpg"), 0.9)
		quit()
		return
	var sala: String = "muro" if args.has("muro") else "haz"
	if sala == "muro":
		Repertoire.set_active(PackedStringArray(["fuego"]), PackedStringArray(["flecha", "haz"]))
	_poner(jug, ENTRADA[sala])


func _poner(jug: Node3D, c: Vector2i) -> void:
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var pj: Node3D = jug.get("pj") as Node3D
	if pj != null:
		pj.position = p
	jug.position = p
	if current_scene != null:
		current_scene.set("_camara_salto", true)