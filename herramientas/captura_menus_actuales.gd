extends SceneTree
## CAPTURAS DE LOS MENÚS TAL COMO ESTÁN (2/12/2026, revisión de interfaz e inventario). No cambia nada del juego: monta cada menú sobre un fondo
## liso, lo abre, espera a que acabe su animación y guarda un PNG en `docs/capturas/menus_actuales_2026-12-02/`.
## Ejecutar CON ventana (sin --headless), para que se dibuje:
##   E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols --script res://herramientas/captura_menus_actuales.gd

const CARPETA: String = "res://docs/capturas/menus_actuales_2026-12-02/"


func _initialize() -> void:
	call_deferred("_correr")


func _correr() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA))
	root.size = Vector2i(1152, 648)
	Estado.nuevo()
	Flags.nuevo()
	var e: Estado = Estado.i()
	e.oro = 85
	for par in [["baya", 5], ["pocion", 2], ["seta", 3], ["antidoto", 1], ["tonico_tinta", 2], ["flor", 2], ["piedra", 4]]:
		e.agregar(String(par[0]), int(par[1]))

	var fondo := ColorRect.new()
	fondo.color = Color("6f9a4a")
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(fondo)

	# --- Menú con pestañas: una captura por pestaña ---
	var menu := MenuPestanas.new()
	root.add_child(menu)
	await _esperar(0.2)
	for i in range(MenuPestanas.PESTANAS.size()):
		if not menu.abierta:
			menu.abrir(i)
		else:
			menu.cambiar_pestana(i)
		await _esperar(0.6)
		_guardar("pestana_%d_%s" % [i, String(MenuPestanas.PESTANAS[i]["id"])])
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
	sint.call("abrir", "caldero")
	await _esperar(0.6)
	_guardar("sintesis")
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
