extends SceneTree
## 21/12/2026 · Fotos de Gondemunde con sus obras (bloque 2 de la ruta), con la cámara del juego siguiendo a la jugadora. Pone las flags a mano (esto es solo para MIRAR:
## la prueba que juega de verdad es prueba_ruinas01_recorrido.gd). Necesita ventana (sin --headless).
##   godot --path . --script res://herramientas/captura_ruinas01_obras.gd -- <carpeta de salida>

const Torre = preload("res://escenas/gondemunde_torre.gd")
var carpeta: String = ""
var obras: Node
var pz: Node


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var args := OS.get_cmdline_user_args()
	carpeta = args[0] if args.size() > 0 else "user://capturas_ruinas01_obras"
	DirAccess.make_dir_recursive_absolute(carpeta)
	var solo_torre: bool = args.size() > 1 and args[1] == "torre"      # 22/12: `-- <carpeta> torre` rehace solo las fotos de la torre (50, 51 y 55)
	for viejo in DirAccess.get_files_at(carpeta):
		if viejo.ends_with(".png") and (not solo_torre or viejo.begins_with("5")):
			DirAccess.remove_absolute(carpeta.path_join(viejo))      # las fotos de antes ya no valen: se rehacen todas
	Flags.nuevo()
	var escena: Node = (load("res://escenas/PruebaRuinas01.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	current_scene = escena
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and not Niveles._lista(self, escena):
		await process_frame
	for _i in 60:
		await process_frame
	obras = escena.get_node("ObrasGondemunde")
	pz = escena.get_node("Puzles")
	_ocultar_ui(root)
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()
	if not solo_torre:
		# 1 · la celda
		await _foto("01_corredor_antes", Vector2i(9, 9))
		await _foto("02_celda_cerrada", Vector2i(9, 8))
		Flags.i().poner("ruinas01.celda5.abierta")
		await _foto("03_celda_abierta_desde_el_corredor", Vector2i(9, 8))
		await _foto("04_celda_dentro", Vector2i(11, 8))
		await _foto("05_celda_cofre", Vector2i(12, 8))
		# 2 · el molino
		await _foto("10_molino_antes", Vector2i(9, 20))
		Flags.i().poner("ruinas01.molino.zarzas")
		Flags.i().poner("ruinas01.obras.molino")
		await _foto("11_molino_despues", Vector2i(9, 20))
		await _foto("12_pila_despues", Vector2i(9, 23))
		# 3 · el pozo
		await _foto("20_pozo_antes", Vector2i(9, 4))
		Flags.i().poner("ruinas01.obras.pozo")
		await _foto("21_pozo_despues", Vector2i(9, 4), 240)
		# 4 · las antorchas
		await _foto("30_antorchas_antes", Vector2i(9, 10))
		Flags.i().poner("ruinas01.obras.antorchas")
		await _foto("31_antorchas_despues", Vector2i(9, 10), 150)
		# 5 · la puerta de la torre: 0, 1, 2 y 3 cerrojos
		Flags.i().quitar("ruinas01.obras.molino")
		Flags.i().quitar("ruinas01.obras.pozo")
		Flags.i().quitar("ruinas01.obras.antorchas")
		var pp: Vector3 = Torre.puerta_pos()
		var c_puerta: Vector2i = Terreno3D.celda_de(estudio().to_global(pp + Vector3(0, 0, 1.0)))
		print("celda de la puerta ", c_puerta)
		await _foto("40_puerta_0_obras", c_puerta, 60)
		Flags.i().poner("ruinas01.obras.molino")
		await _foto("41_puerta_1_obra", c_puerta, 60)
		Flags.i().poner("ruinas01.obras.pozo")
		await _foto("42_puerta_2_obras", c_puerta, 60)
		Flags.i().poner("ruinas01.obras.antorchas")
		await _foto("43_puerta_3_obras_abierta", Vector2i(c_puerta.x, c_puerta.y + 1), 150)      # una casilla más atrás: a menos de 1,9 u de la hoja la puerta te mete en la torre
	# 6 · la torre por dentro
	for sala in ["baja", "p1", "p2", "cima"]:
		var o: Vector2i = Torre.SALAS[sala]
		await _foto("50_torre_%s_llegada" % sala, Vector2i(o.x + Torre.COL_C, o.y + 5), 80)
		if sala != "cima":
			Flags.i().poner("ruinas01.torre.reja_" + sala)
			await _foto("51_torre_%s_reja_abierta" % sala, Vector2i(o.x + Torre.COL_C, o.y + 3), 100)
	Flags.i().poner("ruinas01.cima.cofre")
	await _foto("55_cima_cofre_abierto", Vector2i(Torre.SALAS["cima"].x + Torre.COL_C, Torre.SALAS["cima"].y + 4), 100)
	if not solo_torre:
		# 7 · el umbral
		for id in ["rj_u1", "rj_u2", "rj_u3"]:
			var rn: Node3D = pz.nodo(id) as Node3D
			print("reja %s: pos %s visible %s abierta %s hijos %d" % [id, str(rn.global_position), str(rn.is_visible_in_tree()), str(rn.get("abierta")), rn.get_child_count()])
		await _foto("60_umbral_cerrado", Vector2i(9, 2), 60)
		Flags.i().poner("ruinas01.umbral.abierto")
		await _foto("61_umbral_abierto", Vector2i(9, 2), 120)
	quit()


func estudio() -> Node3D:
	return current_scene.get_node("Gondemunde") as Node3D


func _foto(nombre: String, c: Vector2i, espera: int = 90) -> void:
	var j: Node3D = Niveles._jugador(self) as Node3D
	var pos: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	j.position = pos
	var pj: Node3D = j.get("pj") as Node3D
	if pj != null:
		pj.position = pos
	for _i in espera:
		await process_frame
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var dcam: float = cam.global_position.distance_to(j.global_position) if cam != null else -1.0
	print("camara a %.2f u de la jugadora (%s)" % [dcam, nombre])
	var ruta: String = carpeta.path_join(nombre + ".png")
	root.get_viewport().get_texture().get_image().save_png(ruta)
	print("foto ", ruta)


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer and h.name != "ObrasVelo":
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
