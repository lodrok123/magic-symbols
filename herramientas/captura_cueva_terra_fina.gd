extends "res://herramientas/escenario_base.gd"
## CAPTURAS ANTES / DESPUÉS de la escena completa de la Cueva de Terra Fina (9/12/2026): el nivel real tal cual (escenas/PruebaCueva_Terrafina.tscn)
## frente a la escena nueva (escenas/CuevaTerraFina.tscn), en las mismas salas y con la cámara del juego. Sin rótulos y sin titileo de luces.
## Mide también el coste (tiempo de render de GPU del viewport) en cada sala. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_cueva_terra_fina.gd -- <carpeta> [solo=despues]
## Salen <carpeta>/<sala>_antes.png y <sala>_despues.png. La lámina la monta tools/laminas_cueva_terra_fina.py.

const ESCENAS: Array = [["antes", "res://escenas/PruebaCueva_Terrafina.tscn"], ["despues", "res://escenas/CuevaTerraFina.tscn"]]
const SITIOS: Array = [["entrada", Vector2i(9, 49)], ["galeria_gatopedros", Vector2i(26, 38)], ["rele_braseros", Vector2i(34, 30)],
	["pista_dos_piedras", Vector2i(40, 14)], ["cristal_dormido", Vector2i(55, 18)], ["cofre_linea", Vector2i(64, 15)], ["salida", Vector2i(76, 5)]]
const TAM_VENTANA: Vector2i = Vector2i(1280, 720)


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var dir: String = a[0] if a.size() > 0 else ProjectSettings.globalize_path("res://docs/capturas/cueva_terra_fina")
	var solo: String = ""
	for arg in a:
		if String(arg).begins_with("solo="):
			solo = String(arg).substr(5)
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_window().size = TAM_VENTANA
	LuzTitila3D.activo = false
	for e in ESCENAS:
		if solo != "" and String(e[0]) != solo:
			continue
		Flags.nuevo()
		Estado.nuevo()
		await cargar(String(e[1]), false)
		if maqueta == null:
			continue
		for n in get_nodes_in_group("combate3d"):
			(n as Combate3D).quieto = true
		# la escena nueva termina de vestirse después del velo (laboratorio de suelo y piloto)
		var reglas: Node = maqueta.get_node_or_null("Reglas")
		if reglas != null:
			var t0: int = Time.get_ticks_msec()
			while (reglas.get("lab") == null or not bool(reglas.get("lab").get("listo"))) and Time.get_ticks_msec() - t0 < 90000:
				await process_frame
			_ok("1 el laboratorio de suelo está listo", reglas.get("lab") != null and bool(reglas.get("lab").get("listo")))
		await avanzar(90)
		_ocultar_ui(root)
		# La escena nueva arranca con la cámara A de los pilotos; se fotografía también con la cámara del juego (Ins: A → B → la del juego).
		var pasadas: Array = [String(e[0])]
		if maqueta.has_method("_siguiente_modo"):
			pasadas.append(String(e[0]) + "_camjuego")
		for k in range(pasadas.size()):
			if k == 1:
				maqueta.call("_siguiente_modo")
				maqueta.call("_siguiente_modo")
				await avanzar(20)
			for s in SITIOS:
				colocar_jugador(s[1])
				await avanzar(70)
				RenderingServer.viewport_set_measure_render_time(root.get_viewport().get_viewport_rid(), true)
				await avanzar(30)
				var ms: float = RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport().get_viewport_rid())
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [String(s[0]), String(pasadas[k])]))
				print("COSTE %s %s %.1f ms GPU" % [String(pasadas[k]), String(s[0]), ms])
		maqueta.queue_free()
		maqueta = null
		await avanzar(10)
	print("Capturas en ", dir)
	quit(_fallos)


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
