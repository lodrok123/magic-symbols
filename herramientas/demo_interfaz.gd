extends "res://herramientas/escenario_base.gd"
## PRUEBA_INTERFAZ.cmd abre la bolsa con una partida de prueba aislada.
## Con -- --verificar comprueba los datos y termina sin interacción.

const ENSAYO := "user://demo_interfaz/"
const MUESTRAS := [
	"pocion", "antidoto", "tonico_tinta", "balsamo_protector",
	"lavanda", "helecho", "pocion_grande", "baya", "seta", "flor", "piedra", "panal",
	"atuendo_aventurera", "atuendo_sumicio", "atuendo_teja", "atuendo_lobo",
	"huevo", "seta_helada", "raiz", "nenufar", "llave_goblin", "perla",
	"fragmento_savia", "fragmento_tintero"
]


func _initialize() -> void:
	await process_frame
	Partida.AUTOGUARDADO = false
	Partida.carpeta = ENSAYO
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ENSAYO))
	Partida.ruta_flags_v1 = ENSAYO + "flags.json"
	Partida.ruta_misiones_v1 = ENSAYO + "misiones.json"
	MenuPausa.RUTA_AJUSTES = ENSAYO + "ajustes.cfg"
	Flags.nuevo().ruta_guardado = Partida.ruta_flags_v1
	var misiones := Misiones.nuevo()
	misiones.ruta_guardado = Partida.ruta_misiones_v1
	Estado.nuevo()
	var e := Estado.i()
	e.capacidad = 24
	e.mejoras["frascos_tinta"] = 3
	e.oro = 85
	for id in MUESTRAS:
		e.agregar(id, 1 if Atuendos.es_atuendo(id) or Objetos.va_al_cordel(id) else 2)
	for id in Estado.GEMAS:
		e.agregar(id, 1)
	for id in Guardia.ESENCIAS:
		e.agregar(id, 3)
	await cargar(RUTA_BOSQUE, false)
	if lanzador == null or jugador == null:
		quit(1)
		return
	current_scene = maqueta
	colocar_jugador(Vector2i(7, 24))
	lanzador.select_page(1)
	lanzador.clear_sequence()
	lanzador.place_element("agua")
	lanzador.place_sigil("barrera")
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("raido")
	await avanzar(20)
	var hud: HudEoW = jugador.get("hud_eow")
	hud.consumibles.equipar("pocion")
	jugador.set("vida", 72.0)
	var tinta: Tinta = jugador.get("tinta")
	tinta.actual = 64.0
	tinta.frascos = 5
	hud.actualizar()
	lanzador.menu.abrir()
	await create_timer(0.6).timeout
	if "--verificar" in OS.get_cmdline_user_args():
		_ok("Bolsa llena", lanzador.menu.abierta and e.huecos_usados() == 24, str(e.huecos_usados()))
		_ok("Reserva ampliada", hud._frascos.llenos == 5 and hud._frascos.total == 6)
		lanzador.menu.cambiar_pestana(MenuPestanas.INDICE_VESTUARIO)
		lanzador.menu._pag_vest.tecla(KEY_V)
		await create_timer(0.5).timeout
		_ok("Vestuario abierto", lanzador.menu._pag_vest.desplegado)
		lanzador.menu.cerrar()
		await avanzar(5)
		_ok("Vuelta al bosque", not paused)
		print("FALLOS: ", _fallos)
		quit(1 if _fallos else 0)
