extends Node
## 01/01/2027 (MS-1145) · PROBAR LA LECCIÓN DE AGUA de Marimanta: Monte Sumicio con `LeccionAgua.activa`, Mid delante de la torre y tres páginas en el libro
## (1 fuego + Flecha, 2 agua + Haz, 3 agua + Flecha). Partida vacía en carpeta propia; no se guarda nada.
##   godot --path . res://escenas/PruebaLeccionAgua.tscn -- parada=torre|corral|camino|hoja
## Lo usa `tools\probar_leccion_agua.cmd`. F6 reinicia la parada · F7 pasa a la siguiente.

const LeccionAgua = preload("res://nucleo/leccion_agua.gd")
const ESCENA := "res://escenas/PruebaMonteSumicio.tscn"
const CARPETA := "user://partidas_probar_leccion_agua/"
const ORDEN := ["torre", "corral", "camino", "hoja"]
const SITIOS := {"torre": Vector3(24.15, 0.0, 17.2), "corral": Vector3(42.1, 0.0, 43.2), "camino": Vector3(31.6, 0.0, 54.0)}
const GLIFOS := ["flecha", "haz", "muro", "rebote", "raido", "buscar", "suelo", "retardo"]    ## los de la ruta al llegar a Sumicio
const PAGINAS := [["fuego", "flecha"], ["agua", "linea_x"], ["agua", "flecha"]]

static var parada := ""

var lista := false
var nivel: Node


func _ready() -> void:
	if parada == "":
		parada = "torre"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("parada=") and a.trim_prefix("parada=") in ORDEN:
				parada = a.trim_prefix("parada=")
	Partida.carpeta = CARPETA
	Partida.AUTOGUARDADO = false
	LeccionAgua.activa = true
	preparar_partida(parada)
	nivel = (load(ESCENA) as PackedScene).instantiate()
	add_child(nivel)
	await _colocar()
	lista = true
	print("PROBAR_LECCION_AGUA listo · parada %s" % parada)


func _exit_tree() -> void:
	LeccionAgua.activa = false


## Partida vacía con la admisión hecha, el uniforme, el sello del agua y los pasos anteriores a `donde` resueltos.
static func preparar_partida(donde: String) -> void:
	Flags.nuevo()
	Estado.nuevo()
	Misiones.nuevo()
	Estadisticas.reiniciar()
	Repertoire.recordados = []
	for f in [HiloDemo.F_GUARDIA_SUMICIO, "montesumicio.torre.admitida", "montesumicio.torre.uniforme_recogido", EncargoMarimanta.COFRE_AGUA, CeremoniaCofre3D.FLAG_VISTA]:
		Flags.i().poner(f)
	Estado.i().agregar("atuendo_sumicio")
	EncargoMarimanta.dar_sello_agua()
	var n := ORDEN.find(donde)
	for i in mini(n, LeccionAgua.PASOS.size()):
		Flags.i().poner(LeccionAgua.PASOS[i])
	if donde == "hoja":
		Flags.i().poner(EncargoMarimanta.RECIBIDO)
		for f in EncargoMarimanta.PASOS:
			Flags.i().poner(String(f))
		EncargoMarimanta.sincronizar()


func _colocar() -> void:
	var visita := nivel.get_node("Visita")
	var lanzador: Lanzador3D = null
	while visita.get("_mid") == null or not visita.is_physics_processing() or lanzador == null or not bool(lanzador.jugador.puede_lanzar()):
		await get_tree().process_frame
		lanzador = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	var mid: Jugador3D = visita.get("_mid")
	Atuendos.poner(mid.pj, "atuendo_sumicio")
	poner_paginas(lanzador)
	CicloDia3D.HORA = 12.0
	if parada == "hoja":
		var maqueta := nivel.get_node("Maqueta")
		visita.call("_entrar", maqueta.torre, true)
		visita.get("_sala_torre").ir_a_planta(4)
		_poner(mid, (maqueta.marimanta as Node3D).global_position + Vector3(0.0, 0.0, 1.3))
		return
	var p: Vector3 = SITIOS[parada]
	p.y = Terreno3D.y_pies(Terreno3D.celda_de(p)) + Terreno3D.realce_en(p)
	_poner(mid, p)
	if parada == "torre":
		return
	# Marimanta ya esperando en su parada, no en la puerta de la torre.
	var leccion: Node = nivel.get_node("LeccionAguaExterior")
	for i in 600:
		if leccion.marimanta != null:
			break
		await get_tree().process_frame
	leccion.colocar_en_parada()


static func poner_paginas(lanzador: Lanzador3D) -> void:
	for g in GLIFOS:
		Repertoire.unlock_sigil(g)
	for i in PAGINAS.size():
		lanzador.select_page(i)
		lanzador.clear_sequence()
		lanzador.place_element(PAGINAS[i][0])
		lanzador.place_sigil(PAGINAS[i][1])
	lanzador.select_page(0)


static func _poner(mid: Jugador3D, p: Vector3) -> void:
	var pj: Node3D = mid.get("pj") as Node3D
	if pj != null:
		pj.position = p
	mid.position = p


func _unhandled_key_input(ev: InputEvent) -> void:
	if not lista or not ev.is_pressed() or ev.is_echo():
		return
	var tecla := (ev as InputEventKey).keycode
	if tecla != KEY_F6 and tecla != KEY_F7:
		return
	if tecla == KEY_F7:
		parada = ORDEN[(ORDEN.find(parada) + 1) % ORDEN.size()]
	lista = false
	get_viewport().set_input_as_handled()
	get_tree().reload_current_scene.call_deferred()
