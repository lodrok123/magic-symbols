extends "res://herramientas/escenario_base.gd"
## Fotos de la ARENA DEL ELEMENTAL JEFE (escenas/PruebaPtJefeElemental.tscn, 1/12) CON LA CÁMARA DEL JUEGO: la jugadora en el inicio y el jefe enfrente, quieto.
## Sirve para comparar inclinaciones de cámara (Pablo: «inclinar la cámara para que se vea más el jefe»).
## NECESITA VENTANA:
##   godot --path . --resolution 1280x720 --script res://herramientas/captura_jefe_elemental.gd -- [carpeta] [inclinación] [zoom]
##   (por defecto res://docs/capturas/jefe_elemental y la inclinación y el zoom de la escena)

var _dir: String = "res://docs/capturas/jefe_elemental"


func _foto(archivo: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(archivo + ".png"))
	print("foto ", archivo, "  ", img.get_size())


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] != "":
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir) if _dir.begins_with("res://") else _dir)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtJefeElemental.tscn", true)
	if maqueta == null:
		return
	if args.size() > 1 and float(args[1]) > 0.0:
		maqueta.set("inclinacion_camara", float(args[1]))
	if args.size() > 2 and float(args[2]) > 0.0:
		maqueta.set("zoom_camara", float(args[2]))
		maqueta.set("camara_encuadra_sala", false)          # con un zoom pedido, que no lo agrande para meter la sala entera
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var jefe: Combate3D = z.nodo("jefe") as Combate3D
	(jugador as Jugador3D).vida = 1.0e9
	if jefe != null:
		jefe.quieto = true
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var incl: float = float(maqueta.get("_incl"))
	print("inclinación ", incl, "  zoom ", maqueta.get("_tam_camara"))
	# 1 · la jugadora en el inicio, el jefe al otro lado de la arena
	colocar_jugador(Vector2i(11, 18))
	await avanzar_s(1.5)
	var zm: String = "_z%d" % int(float(maqueta.get("zoom_camara"))) if args.size() > 2 else ""
	await _foto("incl_%d%s_01_arena" % [int(incl), zm])
	# 2 · cara a cara, a tres casillas
	colocar_jugador(Vector2i(11, 11))
	await avanzar_s(1.0)
	await _foto("incl_%d%s_02_cerca" % [int(incl), zm])
	# 3 · lo más lejos posible, en el borde opuesto de la arena circular (la cámara abre el zoom para que el jefe siga en pantalla)
	colocar_jugador(Vector2i(7, 11))                   # 7/12: arena de 10 casillas (antes (6,11))
	await avanzar_s(1.5)
	await _foto("incl_%d%s_03_lejos" % [int(incl), zm])
	print("Fotos guardadas en ", ProjectSettings.globalize_path(_dir) if _dir.begins_with("res://") else _dir)
	# Al cerrar, Godot imprime avisos de «leaked at exit» (RID, ObjectDB…): son de recursos estáticos del juego, inofensivos; las fotos ya están guardadas.
