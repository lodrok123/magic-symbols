extends "res://herramientas/escenario_base.gd"
## 2/12/2026 (Pablo, MS-206 «B: columna»): fotos del PUZLE DE LA COLUMNA en la arena real del jefe elemental (escenas/PruebaPtJefeElemental.tscn, con la cámara del juego):
##   la arena con las tres columnas, el jefe pegando a la columna, la columna cayéndole encima y él aturdido. Las guarda como columna_NN_*.png.
## NECESITA VENTANA:
##   godot --path . --resolution 1280x720 --script res://herramientas/captura_columna_jefe.gd -- [carpeta]
##   (por defecto res://docs/capturas/jefe_elemental)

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
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var jefe: Combate3D = z.nodo("jefe") as Combate3D
	var je: ElementalJefe = jefe._jefe_elem
	(jugador as Jugador3D).vida = 1.0e9
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	# la presentación hasta abrir el combate
	colocar_jugador(Vector2i(11, 18))
	await avanzar_s(0.5)
	colocar_jugador(Vector2i(12, 8))
	var tope: float = reloj.t + 20.0
	while je.secuencia.fase != SecuenciaJefe.Fase.LISTA and reloj.t < tope:
		await process_frame
	print("combate abierto: ", je.secuencia.fase == SecuenciaJefe.Fase.LISTA)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	# 1 · la arena con las tres columnas (él lejos, ella en el inicio)
	jefe.quieto = true
	jefe.position = Terreno3D.centro_de(Vector2i(13, 6), Terreno3D.y_pies(Vector2i(13, 6)))
	colocar_jugador(Vector2i(11, 16))
	await avanzar_s(1.2)
	await _foto("columna_01_arena")
	# 2 · ella detrás de la columna del oeste, él al este de la columna: pega
	jefe.quieto = false
	jefe._cancelar_ataque()
	jefe._descanso = 0.0
	jefe._en_rango = false
	jefe.position =Terreno3D.centro_de(Vector2i(12, 10), Terreno3D.y_pies(Vector2i(12, 10)))
	colocar_jugador(Vector2i(7, 10))
	jefe.mirada = Vector3(-1, 0, 0)
	var col: ColumnaJefe3D = z.nodo("columna_oeste") as ColumnaJefe3D
	print("columna en pie: ", col != null and not col.roto_ya)
	var t_ataque: float = -1.0
	var tope2: float = reloj.t + 25.0
	var hecho_golpe: bool = false
	while reloj.t < tope2 and je.columnas_golpeadas == 0:
		await process_frame
		if not hecho_golpe and jefe._golpe_pendiente:
			if t_ataque < 0.0:
				t_ataque = reloj.t
			elif reloj.t - t_ataque > 0.22:
				hecho_golpe = true
				await _foto("columna_02_golpe_en_camino")
	print("columnas golpeadas: ", je.columnas_golpeadas, "  distancia jefe-ella ", snappedf(jefe.position.distance_to(jugador.position), 0.1), "  jefe-columna ", snappedf(jefe.position.distance_to(col.global_position), 0.1), "  jefe ", jefe.position, " col ", col.global_position, " dir ", col.dir_caida)
	# 3 · la columna cayendo
	await avanzar_s(0.42)
	await _foto("columna_03_cayendo")
	# 4 · aterriza encima de él
	var tope3: float = reloj.t + 3.0
	while not col.aplasto and reloj.t < tope3:
		await process_frame
	await avanzar_s(0.12)
	await _foto("columna_04_aplastado")
	print("aplastado: ", col.aplasto, "  vida ", snappedf(jefe.health, 0.1), "/", jefe.vida_max, "  aturdido ", snappedf(jefe.stun_timer, 0.01))
	# 5 · aturdido (la columna ya se deshace)
	await avanzar_s(0.5)
	await _foto("columna_05_aturdido")
	print("Fotos guardadas en ", ProjectSettings.globalize_path(_dir) if _dir.begins_with("res://") else _dir)
