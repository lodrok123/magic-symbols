extends "res://herramientas/escenario_base.gd"
## CAPTURAS de la cueva generada (11/12/2026): la hecha a mano (escenas/CuevaTerraFina.tscn) frente a CuevaTerrafinaGen01 y CuevaTerrafinaGen02 (aspecto piloto del generador),
## en tres salas de cada una (entrada, relé de braseros, cristal dormido) y con la cámara del juego. Mide el coste de GPU del viewport en cada sala. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_cueva_gen.gd -- <carpeta> [solo=Gen01]
## Salen <carpeta>/<escena>_<sala>.png. La lámina la monta tools/lamina_cueva_gen.py.

const ESCENAS: Array = [["mano", "res://escenas/CuevaTerraFina.tscn"], ["gen01", "res://escenas/PruebaCuevaTerrafinaGen01.tscn"], ["gen02", "res://escenas/PruebaCuevaTerrafinaGen02.tscn"]]
## centro de cada sala (casilla); si no es suelo se busca la más cercana
const SALAS: Dictionary = {
	"mano": [["entrada", Vector2i(9, 49)], ["rele_braseros", Vector2i(34, 30)], ["cristal_dormido", Vector2i(55, 18)]],
	"gen01": [["entrada", Vector2i(9, 49)], ["rele_braseros", Vector2i(34, 30)], ["cristal_dormido", Vector2i(55, 18)]],
	"gen02": [["entrada", Vector2i(5, 54)], ["rele_braseros", Vector2i(21, 23)], ["cristal_dormido", Vector2i(42, 13)]],
}
const TAM_VENTANA: Vector2i = Vector2i(1280, 720)


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var dir: String = a[0] if a.size() > 0 else ProjectSettings.globalize_path("res://docs/capturas/cueva_gen")
	var solo: String = ""
	for arg in a:
		if String(arg).begins_with("solo="):
			solo = String(arg).substr(5).to_lower()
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
		var reglas: Node = maqueta.get_node_or_null("Reglas")
		if reglas != null:
			var t0: int = Time.get_ticks_msec()
			while (reglas.get("lab") == null or not bool(reglas.get("lab").get("listo"))) and Time.get_ticks_msec() - t0 < 120000:
				await process_frame
		await avanzar(90)
		_ocultar_ui(root)
		if maqueta.has_method("_siguiente_modo"):          # A → B → la del juego
			maqueta.call("_siguiente_modo")
			maqueta.call("_siguiente_modo")
			await avanzar(20)
		for s in SALAS[String(e[0])]:
			colocar_jugador(_suelo_cerca(s[1]))
			await avanzar(70)
			RenderingServer.viewport_set_measure_render_time(root.get_viewport().get_viewport_rid(), true)
			await avanzar(30)
			var ms: float = RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport().get_viewport_rid())
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [String(e[0]), String(s[0])]))
			print("COSTE %s %s %.1f ms GPU" % [String(e[0]), String(s[0]), ms])
		maqueta.queue_free()
		maqueta = null
		await avanzar(10)
	print("Capturas en ", dir)
	quit(_fallos)


func _suelo_cerca(c: Vector2i) -> Vector2i:
	for r in range(0, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var q: Vector2i = c + Vector2i(dx, dy)
				if not Terreno3D.celda_solida(q, 0):
					return q
	return c


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
