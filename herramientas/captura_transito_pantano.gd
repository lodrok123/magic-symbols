extends SceneTree
## 21/12/2026 · Fotos del tránsito al pantano (escenas/PruebaTransitoPantano.tscn) con la cámara del juego siguiendo a la jugadora: principio, transición, mitad, canal y borde.
## Hace falta ventana (no vale --headless).
##   godot --path . --script res://herramientas/captura_transito_pantano.gd -- <carpeta de salida>

const PUNTOS: Array = [
	["1_principio", Vector2i(9, 37)],
	["2_losas", Vector2i(8, 33)],
	["3_barro", Vector2i(8, 27)],
	["4_cienaga", Vector2i(9, 21)],
	["5_canal", Vector2i(8, 17)],
	["6_bruma", Vector2i(9, 10)],
	["7_borde", Vector2i(9, 8)],               # una casilla antes de CELDAS_FINAL: en ella sale el rótulo del final
]
const FOTOGRAMAS_ASENTAR: int = 150           ## la niebla y la luz de zona siguen a la jugadora poco a poco


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var args := OS.get_cmdline_user_args()
	var carpeta: String = args[0] if args.size() > 0 else "user://capturas_transito"
	DirAccess.make_dir_recursive_absolute(carpeta)
	var escena: Node = (load("res://escenas/PruebaTransitoPantano.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	current_scene = escena
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and not Niveles._lista(self, escena):
		await process_frame
	for _i in 60:
		await process_frame
	_ocultar_ui(root)
	var j: Node3D = Niveles._jugador(self) as Node3D
	for p in PUNTOS:
		var c: Vector2i = p[1]
		var pos: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		j.position = pos
		var pj: Node3D = j.get("pj") as Node3D
		if pj != null:
			pj.position = pos
		for _i in FOTOGRAMAS_ASENTAR:
			await process_frame
		var ruta: String = carpeta.path_join(String(p[0]) + ".png")
		root.get_viewport().get_texture().get_image().save_png(ruta)
		print("foto ", ruta)
	quit()


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
