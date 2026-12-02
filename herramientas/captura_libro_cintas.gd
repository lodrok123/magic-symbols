extends "res://herramientas/escenario_base.gd"
## LAS CINTAS DEL LIBRO EN UN NIVEL (2/12, revisión de interfaz, tanda 3). CON ventana:
##   godot --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/captura_libro_cintas.gd -- <carpeta>
## En un nivel con kit de demo (libro de hechizos NUEVO, verde): T abre los glifos con las cintas arriba; la cinta Misiones cierra el libro (sin lanzar) y abre esa
## página; T desde ahí vuelve a los glifos; J con el libro de hechizos abierto pasa a Misiones; M a Mapa; I a la bolsa. Guarda una foto de cada paso.

const ESCENA: String = "res://escenas/PruebaPtNuevos1.tscn"

var _dir: String = ""


func foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("CAPTURA ", nombre)


func _pulsa(k: Key) -> void:
	_tecla(k, true)
	await avanzar(2)
	_tecla(k, false)
	await avanzar(10)


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://docs/capturas/menus_tanda_libro_2026-12-02")
	DirAccess.make_dir_recursive_absolute(_dir)
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1280, 720)
	kit_de_pruebas = false
	await cargar(ESCENA, false)
	await avanzar(20)
	var lr: LibroRojo = lanzador.libro_rojo
	var menu: MenuPestanas = lanzador.menu
	_ok("0 el nivel tiene libro nuevo y menú", lr != null and menu != null)
	if lr == null or menu == null:
		return
	await _pulsa(KEY_T)
	_ok("1 T abre el libro de hechizos con sus cintas", lr.abierto and lr._con_cintas())
	await foto("10_glifos_con_cintas")
	var b: Rect2 = lr.libro_rect()
	var rs: Array = MenuPestanas.rects_cintas(b.get_center().x, b.position.y + 6.0 * lr._k_cintas(), "glifos", lr._k_cintas())
	var p: Vector2 = Vector2.ZERO
	for d in rs:
		if String(d["id"]) == "misiones":
			p = (d["rect"] as Rect2).get_center()
	_ok("2 la cinta Misiones está donde se dibuja", MenuPestanas.cinta_en(p, b.get_center().x, b.position.y + 6.0 * lr._k_cintas(), "glifos", lr._k_cintas()) == "misiones")
	lr._clic(p)
	await avanzar(12)
	_ok("2 pulsarla cierra el libro de hechizos y abre Misiones", not lr.abierto and menu.abierta and menu.pestana_id() == "misiones")
	await foto("11_misiones_desde_la_cinta")
	await _pulsa(KEY_T)
	_ok("3 T desde las páginas vuelve a los glifos", lr.abierto and not menu.abierta)
	await _pulsa(KEY_J)
	_ok("4 J con el libro de hechizos abierto pasa a Misiones", not lr.abierto and menu.abierta and menu.pestana_id() == "misiones")
	await _pulsa(KEY_M)
	_ok("5 M pasa al Mapa", menu.abierta and menu.pestana_id() == "mapa")
	await _pulsa(KEY_I)
	_ok("6 I pasa a la bolsa", menu.abierta and menu.pestana_id() == "inventario")
	await avanzar(10)
	await foto("12_bolsa_en_el_libro")
	await _pulsa(KEY_ESCAPE)
	await avanzar(10)
	_ok("7 Esc cierra y el juego sigue", not menu.abierta and not paused)
