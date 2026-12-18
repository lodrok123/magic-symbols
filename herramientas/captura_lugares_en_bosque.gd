extends "res://herramientas/captura_salas_montados.gd"
## 12/12/2026 · FOTOS DE LOS LUGARES ÚNICOS YA DENTRO DE SU BOSQUE (BosqueProto01, BosqueProto02, BosqueCabana; los pone herramientas/integrar_lugares_bosques.gd).
## Carga el bosque entero y, por cada zona `nombre=pz_lugar_…` de su mapa, guarda en docs/conceptos/lugares_bosque/juego/en_bosque/:
##   <Nivel>_<lugar>.jpg        el claro entero, desde la dirección de la cámara del juego pero más lejos;
##   <Nivel>_<lugar>_cerca.jpg  lo que ve la jugadora con la cámara normal, de pie en el lugar.
## NECESITA VENTANA. Un bosque por proceso.
##   godot --path . --script res://herramientas/captura_lugares_en_bosque.gd -- BosqueCabana

const DIR_FOTOS: String = "res://docs/conceptos/lugares_bosque/juego/en_bosque"


func _escenario() -> void:
	kit_de_pruebas = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_ok("se indica el nivel", args.size() >= 1)
	if args.size() < 1:
		return
	var nivel: String = args[0]
	var zonas: Array = []                               # [lugar, Rect2i]
	var re: RegEx = RegEx.create_from_string("^; zona (\\d+),(\\d+)\\.\\.(\\d+),(\\d+) .*nombre=pz_(lugar_\\w+)")
	for linea in FileAccess.get_file_as_string(RUTA_MAPA % nivel).split("\n"):
		var m: RegExMatch = re.search(String(linea).strip_edges())
		if m != null:
			var a := Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int())
			var b := Vector2i(m.get_string(3).to_int(), m.get_string(4).to_int())
			zonas.append([m.get_string(5), Rect2i(a, b - a + Vector2i.ONE)])
	_ok("%s tiene lugares" % nivel, not zonas.is_empty(), str(zonas.size()))
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/Prueba%s.tscn" % nivel, true)
	if maqueta == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_FOTOS))
	await avanzar_s(4.0)
	for z in zonas:
		var r: Rect2i = z[1]
		colocar_jugador(_casilla_libre(r))
		await avanzar_s(2.0)
		_ocultar_paneles()
		await _foto_amplia(r, "%s/%s_%s.jpg" % [DIR_FOTOS, nivel, String(z[0])])
		await _foto_normal("%s/%s_%s_cerca.jpg" % [DIR_FOTOS, nivel, String(z[0])])
		print("foto %s %s %s" % [nivel, String(z[0]), str(r)])
