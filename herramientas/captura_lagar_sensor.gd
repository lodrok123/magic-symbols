extends SceneTree
## 22/12/2026 · Fotos del lagar de GondCasas (sensor de nivel + reja) antes y después de alcanzar el nivel, para MIRAR la columna con flotador y su cerrojo.
## Se llena de verdad: se rompen las tres tinajas y el sensor marca con el agua que hay en la pila. La última foto es al VOLVER al nivel (la reja recuerda que se abrió). Necesita ventana.
##   turno.py lagar 900 --ventana -- --fixed-fps 30 --script res://herramientas/captura_lagar_sensor.gd -- <carpeta de salida>

const CASILLA_JUGADORA: Vector2i = Vector2i(22, 21)      ## delante de la reja (23,19) y de su columna
const FOTOGRAMAS_ESPERA: int = 200                       ## el rótulo «El lagar» ya se ha ido
const FOTOGRAMAS_CORRIENDO: int = 90                     ## 3 s a 30 fps: el agua va por el surco
const FOTOGRAMAS_LLENADO: int = 240                      ## 8 s: la columna ya está llena
const DETALLE: Rect2i = Rect2i(560, 20, 320, 260)         ## la reja, su columna y su cerrojo
var carpeta: String = ""


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var args := OS.get_cmdline_user_args()
	carpeta = args[0] if args.size() > 0 else "user://capturas_lagar_sensor"
	DirAccess.make_dir_recursive_absolute(carpeta)
	Flags.nuevo()
	var escena: Node = await _montar()
	await _foto("01_lagar_antes", FOTOGRAMAS_ESPERA)
	var pz: Node = _buscar(root, func(n: Node) -> bool: return n is Puzle3D)
	for id in ["cat4_t1", "cat4_t2", "cat4_t3"]:
		pz.call("nodo", id).call("romper")
	await _foto("02_lagar_llenando", FOTOGRAMAS_CORRIENDO)
	await _foto("03_lagar_despues", FOTOGRAMAS_LLENADO)
	print("sensor alcanzado: %s · reja abierta: %s" % [pz.call("nodo", "cat4_ma").get("alcanzado"), pz.call("nodo", "cat4_rj").get("abierta")])
	escena.queue_free()
	await process_frame
	await process_frame
	await _montar()
	await _foto("04_lagar_al_volver", FOTOGRAMAS_ESPERA)
	quit()


func _montar() -> Node:
	var escena: Node = (load("res://escenas/PruebaGondCasas.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	current_scene = escena
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and not Niveles._lista(self, escena):
		await process_frame
	for _i in 60:
		await process_frame
	_ocultar_ui(root)
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()
	return escena


func _foto(nombre: String, espera: int) -> void:
	var j: Node3D = Niveles._jugador(self) as Node3D
	var pos: Vector3 = Terreno3D.centro_de(CASILLA_JUGADORA, Terreno3D.y_pies(CASILLA_JUGADORA))
	j.position = pos
	var pj: Node3D = j.get("pj") as Node3D
	if pj != null:
		pj.position = pos
	for _i in espera:
		await process_frame
	var ruta: String = carpeta.path_join(nombre + ".png")
	root.get_viewport().get_texture().get_image().save_png(ruta)
	print("foto ", ruta)
	root.get_viewport().get_texture().get_image().get_region(DETALLE).save_png(carpeta.path_join(nombre + "_detalle.png"))


func _buscar(n: Node, f: Callable) -> Node:
	if f.call(n):
		return n
	for h in n.get_children():
		var r: Node = _buscar(h, f)
		if r != null:
			return r
	return null


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
