extends "res://herramientas/escenario_base.gd"
## CAPTURA del libro con las notas, el catálogo y el cuaderno AGRUPADOS por categoría (22/12/2026, Forma · Lugar · Viaje · Tiempo · Eco). NECESITA VENTANA:
##   python turno.py libro_cat 600 -- --ventana --fixed-fps 30 --resolution 1600x900 --script res://herramientas/captura_libro_categorias.gd -- <carpeta>
## Con «juego» detrás de la carpeta: el libro VERDE de un nivel de la ruta (la cueva), con su HUD y el pie «T cierra y lanza» -> <carpeta>/libro_juego.png.
## Deja <carpeta>/libro_notas.png (con diez glifos conocidos, las notas a la izquierda agrupadas) y libro_cuaderno.png (el cuaderno abierto). No se mide nada: se mira a ojo.

const DIEZ_GLIFOS: Array = ["flecha", "haz", "muro", "rebote", "buscar", "raido", "suelo", "retardo", "permanencia", "repeticion"]
var _dir: String = ""


func _foto(nombre: String) -> void:
	await process_frame
	await process_frame
	RenderingServer.force_draw()                    # con el árbol en pausa (el libro abierto) `frame_post_draw` no llegaba: se dibuja a mano
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("CAPTURA ", nombre)


func _en_juego() -> void:
	await cargar("res://escenas/PruebaCueva_Terrafina.tscn", false)
	var lr: LibroRojo = lanzador.libro_rojo if lanzador != null else null
	_ok("el nivel monta el libro verde", lr != null)
	if lr == null:
		return
	_ok("la ruta no pone tope de glifos conocidos", Repertoire.max_glifos == 0, str(Repertoire.max_glifos))
	Repertoire.set_active(PackedStringArray(["fuego"]), PackedStringArray(DIEZ_GLIFOS))
	await avanzar(60)
	lr.abrir()
	_ok("el libro se abre en el nivel", lr.abierto)
	lanzador.place_element("fuego")
	lr.elegir_destino("hueco:0")
	await avanzar(4)
	await _foto("libro_juego")


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_dir = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://docs/capturas/libro_categorias")
	DirAccess.make_dir_recursive_absolute(_dir)
	Flags.nuevo()
	Estado.nuevo()
	if args.has("juego"):
		await _en_juego()
		return
	await cargar("res://laboratorios/LabLibroRojo.tscn", false)
	if lanzador == null:
		_ok("el lanzador existe", false)
		return
	for _i in range(60):
		if paused:
			break
		await process_frame
	var lr: LibroRojo = get_first_node_in_group("spellcaster").get_tree().root.find_child("LibroRojo", true, false) as LibroRojo
	_ok("el lab monta el libro rojo", lr != null and lr.abierto)
	if lr == null:
		return
	Repertoire.fijar_capacidad(0, 0)                  # los diez glifos conocidos: sin tope (22/12/2026)
	Repertoire.set_active(PackedStringArray(["fuego", "agua", "tierra"]), PackedStringArray(DIEZ_GLIFOS))
	lanzador.clear_sequence()
	lr.elegir_destino("hueco:0")
	_ok("hay diez glifos conocidos", Repertoire.active_sigils().size() == 10, str(Repertoire.active_sigils().size()))
	lr.queue_redraw()
	await avanzar(4)
	await _foto("libro_notas")
	lr._pulsar("catalogo")
	await avanzar(4)
	await _foto("libro_cuaderno")
	lr._pulsar("cerrar_cuaderno")
	await avanzar(2)
	lr.catalogo_abierto = false
	lr.queue_redraw()
