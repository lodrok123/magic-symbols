extends Node
## PROBAR UN SITIO DE LA RUTA (31/12/2026): abre un nivel con Mid ya en una casilla y tres hechizos de fuego en el libro. Partida vacía; no se guarda nada.
##   godot --path . res://escenas/ProbarSitio.tscn -- escena=res://escenas/PruebaBosqueProto02.tscn celda=84,41
## Lo usan `tools\probar_jabali_sumicio.cmd` y `tools\probar_peso_ventana_ruta.cmd`. F6 la devuelve a la casilla.

var _lanzador: Lanzador3D = null
var _jugador: Node3D = null
var _celda: Vector2i = Vector2i.ZERO


func _ready() -> void:
	var escena: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.trim_prefix("escena=")
		elif a.begins_with("celda="):
			var xy: PackedStringArray = a.trim_prefix("celda=").split(",")
			_celda = Vector2i(int(xy[0]), int(xy[1]))
	if not ResourceLoader.exists(escena):
		push_error("probar_sitio: falta escena=res://… (llegó «%s»)" % escena)
		return
	Flags.nuevo()
	Estado.nuevo()
	Repertoire.recordados = []
	add_child((load(escena) as PackedScene).instantiate())
	while _jugador == null or not bool(_jugador.call("puede_lanzar")):
		await get_tree().process_frame
		_lanzador = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
		_jugador = _lanzador.jugador if _lanzador != null else null
	Repertoire.unlock_sigil("rebote")
	Repertoire.unlock_sigil("muro")
	for i in 3:
		_lanzador.select_page(i)
		_lanzador.clear_sequence()
		_lanzador.place_element("fuego")
		for g: String in [["flecha", "rebote"], ["linea_x"], ["linea_z"]][i]:
			_lanzador.place_sigil(g)
	_lanzador.select_page(0)
	CicloDia3D.HORA = 12.0                 # de día, para ver el sitio (en la ruta puede tocar de noche)
	_colocar()
	var cerca: Array[String] = []
	for grupo in ["combate3d", "reactivo3d"]:
		for n in get_tree().get_nodes_in_group(grupo):
			var c: Vector2i = Terreno3D.celda_de((n as Node3D).global_position) if n is Node3D else Vector2i(-99, -99)
			if Vector2(c - _celda).length() < 10.0:
				cerca.append("%s %s" % [n.name, c])
	print("PROBAR_SITIO listo en %s · cerca: %s" % [_celda, cerca])


func _colocar() -> void:
	var p: Vector3 = Terreno3D.centro_de(_celda, Terreno3D.y_pies(_celda))
	var pj: Node3D = _jugador.get("pj") as Node3D
	if pj != null:
		pj.position = p
	_jugador.position = p


func _unhandled_key_input(ev: InputEvent) -> void:
	if _jugador != null and ev.is_pressed() and not ev.is_echo() and (ev as InputEventKey).keycode == KEY_F6:
		_colocar()
