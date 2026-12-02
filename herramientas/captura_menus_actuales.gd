extends SceneTree
## CAPTURAS DE LOS MENÚS TAL COMO ESTÁN (2/12/2026, revisión de interfaz e inventario). No cambia nada del juego: monta cada menú sobre un fondo
## liso, lo abre, espera a que acabe su animación y guarda un PNG en `docs/capturas/menus_actuales_2026-12-02/`.
## Ejecutar CON ventana (sin --headless), para que se dibuje:
##   E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols --script res://herramientas/captura_menus_actuales.gd

## Carpeta de salida: la de por defecto, o la que se pase tras `--` (p. ej. `-- res://docs/capturas/menus_tanda_a_2026-12-02/`).
var CARPETA: String = "res://docs/capturas/menus_actuales_2026-12-02/"


func _initialize() -> void:
	call_deferred("_correr")


func _correr() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		CARPETA = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA))
	root.size = Vector2i(1152, 648)
	Estado.nuevo()
	Flags.nuevo()
	var e: Estado = Estado.i()
	e.oro = 85
	for par in [["baya", 5], ["pocion", 2], ["seta", 3], ["antidoto", 1], ["tonico_tinta", 2], ["flor", 2], ["piedra", 4], ["llave_goblin", 1]]:
		e.agregar(String(par[0]), int(par[1]))

	var fondo := ColorRect.new()
	fondo.color = Color("6f9a4a")
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(fondo)

	# --- Menú con pestañas: una captura por pestaña ---
	var menu := MenuPestanas.new()
	root.add_child(menu)
	await _esperar(0.2)
	e.agregar("helecho", 2)                       # llega con el menú montado: sale con el punto de «nuevo»
	e.almacen = {"baya": 6, "seta": 2}            # algo en el cofre: lo enseñan el detalle y la síntesis
	Estadisticas.total["enemigos"] = {"Goblin guerrero": 6, "Limo": 3, "Goblin arquero": 2, "Canouro": 1}     # para que el Bestiario (tanda 3) no salga vacío
	for i in range(MenuPestanas.PESTANAS.size()):
		if not menu.abierta:
			menu.abrir(i)
		else:
			menu.cambiar_pestana(i)
		await _esperar(0.6)
		_guardar("pestana_%d_%s" % [i, String(MenuPestanas.PESTANAS[i]["id"])])
	if menu.has_method("cambiar_filtro"):
		menu.cambiar_pestana(0)
		menu.cambiar_filtro(1)                       # «Materiales» (2/12, tanda 2: es el segundo filtro del zurrón)
		await _esperar(0.4)
		_guardar("pestana_0_inventario_materiales")
		menu.cambiar_filtro(0)
	if menu.has_method("zona"):                      # 2/12, tanda 2 (la bolsa): un material del zurrón y la llave del cordel elegidos
		for objetivo in [["baya", "zurron"], ["llave_goblin", "cordel"]]:
			for i in range(menu.pilas().size()):
				if String(menu.pilas()[i][0]) == String(objetivo[0]) and menu.zona(i) == String(objetivo[1]):
					menu._elegir(i, false)
			await _esperar(0.4)
			_guardar("pestana_0_inventario_%s" % String(objetivo[0]))
	menu.cerrar()
	await _esperar(0.4)

	# --- Pausa ---
	var pausa := MenuPausa.new()
	MenuPausa.RUTA_AJUSTES = "user://ajustes_captura.cfg"
	root.add_child(pausa)
	await _esperar(0.2)
	pausa.abrir()
	await _esperar(0.5)
	_guardar("pausa")
	pausa.cerrar()
	await _esperar(0.4)

	# --- Tienda ---
	var tienda := TiendaUI.new()
	root.add_child(tienda)
	await _esperar(0.2)
	Tiendas.abrir("alquimista")
	await _esperar(0.6)
	_guardar("tienda")
	tienda.cerrar()
	await _esperar(0.4)

	# --- Cofre mágico (almacén) ---
	var almacen := AlmacenUI.new()
	root.add_child(almacen)
	await _esperar(0.2)
	almacen.abrir()
	await _esperar(0.6)
	_guardar("almacen")
	almacen.cerrar()
	await _esperar(0.4)

	# --- Síntesis ---
	var sint: CanvasLayer = (load("res://presentacion/ui/sintesis_ui.gd") as GDScript).new()
	root.add_child(sint)
	await _esperar(0.2)
	sint.call("abrir", "hoguera")
	await _esperar(0.6)
	_guardar("sintesis")
	if sint.has_method("_auto_rellenar"):
		sint.call("_auto_rellenar")
		await _esperar(0.3)
		_guardar("sintesis_rellena")
	sint.call("cerrar")
	await _esperar(0.3)
	print("CAPTURAS HECHAS en ", ProjectSettings.globalize_path(CARPETA))
	quit(0)


func _guardar(nombre: String) -> void:
	root.get_texture().get_image().save_png(CARPETA + nombre + ".png")
	print("captura: ", nombre)


func _esperar(s: float) -> void:
	await create_timer(s, true, false, true).timeout
	await RenderingServer.frame_post_draw
