extends Node
## SECUENCIA DE PRUEBA DEL COFRE LEGENDARIO (6/12, 6.º encargo). La sala REAL (C6 de PruebaCueva), con la jugadora a unos pasos del cofre, HUD real y control normal:
## se camina hasta el cofre y se abre con E, como en el juego. Lanzador: `tools\probar_cofre_legendario.cmd` (escena `res://escenas/ProbarCofreLegendario.tscn`).
##   F6  rearmar y repetir: cofre cerrado con su columna, jugadora recolocada y glifo SIN entregar (sin reiniciar)
##   F7  PAUSA_AL_FINAL on/off   (fase 2: escritura trazo a trazo y una sola pausa al final / pausa tras el travelling e inscripción de golpe, como antes)
##   F8  ANTICIPACION_B2 on/off  (temblor + empujón + estallido / apertura de antes)
##   F9 alterna entre reliquia con transcripción y la ceremonia original para la siguiente apertura.
##   Esc salta la ceremonia (solo desde la 2.ª vez, como en el juego)
## No ensucia nada: la ceremonia va con `modo_prueba = false` (es la REAL: flags, glifo, botín), pero Flags/Estado nacen vacíos al arrancar y NADIE los guarda (solo
## los puntos de guardado llaman a `Partida.guardar`, que esta escena no tiene). Al cerrar la ventana no queda nada; F6 deshace flags y glifo de este cofre.
## Lo que NO se ve igual que en una partida: el resto del nivel (enemigos quietos para no molestar) y que el botín del cofre se vuelve a dar en cada repetición.

const RUTA: String = "res://escenas/PruebaCueva.tscn"
const PASOS_ANTE_COFRE: int = 2                  ## casillas hacia la cámara desde el cofre donde nace la jugadora (la ceremonia la coloca ella al frente)

var _maqueta: Node = null
var _lanzador: Lanzador3D = null
var _jugador: Node3D = null
var _z: Puzle3D = null
var _tesoro: Puzle3D.CofrePuzle = null
var _rotulo: Label = null
var reliquia_activa := true
const Reliquia = preload("res://laboratorios/reliquia_pulso.gd")

func _al_entrar(n: Node) -> void:
	if n is SecuenciaCofreLegendario3D and reliquia_activa:
		_montar_reliquia.call_deferred(n)

func _montar_reliquia(n: SecuenciaCofreLegendario3D) -> void:
	if not is_instance_valid(n) or not n.activa:
		return
	Reliquia.montar(n)
	_rotulo.hide()
	_lanzador.capa_ui.hide()
	_jugador.hud_eow.hide()
	n.terminada.connect(_volver_al_juego, CONNECT_ONE_SHOT)

func _volver_al_juego() -> void:
	_rotulo.show()
	_lanzador.capa_ui.show()
	_jugador.hud_eow.show()

func _restaurar_salida() -> void:
	var pared := _z.nodo("salida") as ParedHuecaPulso3D
	if pared == null or not pared.abierta:
		return
	Flags.i().quitar(pared.flag)
	pared.abierta = false
	pared._t_abrir = -1.0
	pared.position.y = pared._y0
	pared.visible = true
	if is_instance_valid(pared._modelo):
		pared._modelo.position.x = 0.0
	pared._bloquear(true)
	pared.set_process(true)



func _ready() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var paquete: PackedScene = load(RUTA) as PackedScene
	_maqueta = paquete.instantiate()
	if "usar_escena" in _maqueta:
		_maqueta.set("usar_escena", true)
	add_child(_maqueta)
	var n: int = 0
	while n < 900 and (get_tree().get_first_node_in_group("spellcaster") == null or Terreno3D.agua_sim == null):
		await get_tree().process_frame
		n += 1
	_lanzador = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	_jugador = _lanzador.jugador if _lanzador != null else null
	var pared: int = Time.get_ticks_msec()
	while _jugador != null and not _jugador.puede_lanzar() and Time.get_ticks_msec() - pared < 30000:
		await get_tree().process_frame
	for _i in 30:
		await get_tree().process_frame
	_z = _maqueta.get_node_or_null("Puzles") as Puzle3D
	_tesoro = _z.nodo("tesoro") as Puzle3D.CofrePuzle if _z != null else null
	if _tesoro == null or _jugador == null:
		push_error("probar_cofre_legendario: no se encuentra el cofre `tesoro` o la jugadora")
		return
	for e in get_tree().get_nodes_in_group("combate3d"):
		(e as Combate3D).quieto = true
	_tesoro.child_entered_tree.connect(_al_entrar)
	_rotulo_crear()
	_poner_paginas()
	var receptor: ReceptorPulso3D = _z.nodo("ante_cofre") as ReceptorPulso3D
	if receptor != null:
		receptor.activar()                         # desellado: sin la columna de luz del cofre sellado
	_colocar_jugadora()
	_actualizar_rotulo()


## Las tres páginas del libro con un elemento cada una (si no, el HUD las enseña vacías), como en las capturas.
func _poner_paginas() -> void:
	for i in 3:
		_lanzador.select_page(i)
		_lanzador.clear_sequence()
		_lanzador.place_element(["fuego", "agua", "rayo"][i])
	_lanzador.select_page(0)


func _colocar_jugadora() -> void:
	var c: Vector2i = _tesoro.celda + Vector2i(0, PASOS_ANTE_COFRE)
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var pj: Node3D = _jugador.get("pj") as Node3D
	if pj != null:
		pj.position = p
	_jugador.position = p


func _rearmar() -> void:
	var s: SecuenciaCofreLegendario3D = _tesoro.secuencia
	if is_instance_valid(s):
		if s.activa:
			s.cancelar()
		s.queue_free()
	_tesoro.secuencia = null
	for pista in get_tree().get_nodes_in_group(PistaGlifo.GRUPO):
		pista.queue_free()
	_restaurar_salida()
	if _tesoro.flag_abierto != "":
		Flags.i().quitar(_tesoro.flag_abierto)
	Flags.i().quitar(Puzle3D.FLAG_GLIFO_GANADO + _tesoro.glifo)
	Repertoire.lock_sigil(_tesoro.glifo)           # el glifo vuelve a ser nuevo (lámina, equipado y pista como la primera vez)
	_poner_paginas()
	_tesoro._gastado_ya = false
	_tesoro._abriendo = false
	_tesoro._poner_estado("cerrado")               # cofre cerrado y su columna de luz de nuevo
	_colocar_jugadora()
	_actualizar_rotulo()


func _rotulo_crear() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	_rotulo = Label.new()
	_rotulo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rotulo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rotulo.position.y = 8
	_rotulo.add_theme_font_size_override("font_size", 13)
	_rotulo.add_theme_color_override("font_color", Color(1, 0.95, 0.7))
	_rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_rotulo.add_theme_constant_override("outline_size", 4)
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_rotulo)


func _actualizar_rotulo() -> void:
	if _rotulo == null:
		return
	_rotulo.text = "E  Abrir   ·   F6  Reiniciar   ·   F7  Pausa %s   ·   F8  Anticipación %s   ·   F9  Reliquia %s" % [
		"sí" if CeremoniaCofre3D.PAUSA_AL_FINAL else "no", "sí" if CeremoniaCofre3D.ANTICIPACION_B2 else "no", "sí" if reliquia_activa and CeremoniaCofre3D.PAUSA_AL_FINAL else "no"]


func _unhandled_key_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.pressed or ev.echo or _tesoro == null:
		return
	match (ev as InputEventKey).keycode:
		KEY_F6:
			_rearmar()
		KEY_F9:
			reliquia_activa = not reliquia_activa
			if reliquia_activa:
				CeremoniaCofre3D.PAUSA_AL_FINAL = true
			_actualizar_rotulo()
		KEY_F7:
			CeremoniaCofre3D.PAUSA_AL_FINAL = not CeremoniaCofre3D.PAUSA_AL_FINAL
			_actualizar_rotulo()
		KEY_F8:
			CeremoniaCofre3D.ANTICIPACION_B2 = not CeremoniaCofre3D.ANTICIPACION_B2
			_actualizar_rotulo()
