extends "res://herramientas/captura_salas_montados.gd"
## 12/12/2026 · LÁMINAS DEL JUEGO de los lugares únicos del bosque (nivel 2 del laboratorio de conceptos, tanda docs/conceptos/lugares_bosque).
## Carga el mapa suelto de UN lugar (escenas/Prueba<Mapa>.tscn) y guarda en docs/conceptos/lugares_bosque/juego/:
##   <n>.jpg        el lugar entero, desde la dirección de la cámara del juego pero más lejos;
##   <n>_cerca.jpg  lo que ve la jugadora con la cámara normal, de pie en el centro del lugar.
## NECESITA VENTANA. Un lugar por proceso: los recorre todos tools\capturar_lugares_bosque.cmd.
##   godot --path . --script res://herramientas/captura_lugares_bosque.gd -- LugarBocaTuneles 1

const DIR_LUGARES: String = "res://docs/conceptos/lugares_bosque/juego"


func _escenario() -> void:
	kit_de_pruebas = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_ok("se indican el mapa y el número de ficha", args.size() >= 2)
	if args.size() < 2:
		return
	var mapa: String = args[0]
	var ficha: String = args[1]
	var r: Rect2i = _rect_lugar(mapa)
	_ok("%s tiene zona de lugar" % mapa, r.size.x > 0, str(r))
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/Prueba%s.tscn" % mapa, true)
	if maqueta == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_LUGARES))
	await avanzar_s(4.0)
	_ocultar_paneles()
	await _foto_amplia(r, "%s/%s.jpg" % [DIR_LUGARES, ficha])
	# La foto «cerca» se hace desde el centro del lugar: en la entrada, la jugadora queda bajo las copas del borde sur y no se ve nada.
	var foco := r.position + Vector2i(3, 1) if mapa == "LugarBocaTuneles" else _casilla_libre(r)
	if mapa == "LugarLaxeLaberinto":
		foco = r.position + Vector2i(4, 4)      # 12/12: la casilla de tiro, delante del murete de la capilla (lo que hay que leer es la ventana y el brasero)
	colocar_jugador(foco)
	await avanzar_s(1.5)
	_ocultar_paneles()
	await _foto_normal("%s/%s_cerca.jpg" % [DIR_LUGARES, ficha])
	print("lugar %s %s" % [ficha, mapa])


func _rect_lugar(mapa: String) -> Rect2i:
	var re: RegEx = RegEx.create_from_string("^; zona (\\d+),(\\d+)\\.\\.(\\d+),(\\d+) .*nombre=lugar_")
	for linea in FileAccess.get_file_as_string(RUTA_MAPA % mapa).split("\n"):
		var m: RegExMatch = re.search(String(linea).strip_edges())
		if m != null:
			var a := Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int())
			var b := Vector2i(m.get_string(3).to_int(), m.get_string(4).to_int())
			return Rect2i(a, b - a + Vector2i.ONE)
	return Rect2i()
