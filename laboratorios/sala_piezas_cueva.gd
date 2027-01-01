extends Node
## COMPARADOR DE LOS MUROS DE LA CUEVA (31/12/2026): la escena de la ruta en una partida aparte. X alterna entre los muros de antes y los de
## piezas; N va a la sala siguiente y V a la anterior (la B es la del vestuario del juego). El montaje es el de presentacion/muros_piezas_cueva.gd.
##
## Partida aparte (user://sala_piezas_cueva/) y sin autoguardado: no toca las partidas de la demo.

const TECLA: Key = KEY_X
const TECLA_SIGUIENTE: Key = KEY_N
const TECLA_ANTERIOR: Key = KEY_V
const DIR_PARTIDA: String = "user://sala_piezas_cueva/"
const INICIO := Vector2i(22, 40)
## [nombre, casilla donde aparece la jugadora], en el orden en que se recorre la cueva.
const SALAS: Array = [
	["La entrada", Vector2i(9, 49)], ["Primer paso", Vector2i(15, 46)], ["La vagoneta y la pista", Vector2i(10, 42)],
	["Paso de la vagoneta", Vector2i(7, 34)], ["La vagoneta contra el muro", Vector2i(5, 29)], ["Paso a la galería", Vector2i(16, 41)],
	["La galería de los gatopedros", Vector2i(22, 40)], ["Paso al haz", Vector2i(20, 31)], ["El muro que suena hueco", Vector2i(21, 25)],
	["La sala del haz", Vector2i(33, 31)], ["Tres braseros", Vector2i(30, 23)], ["Paso de los braseros", Vector2i(33, 27)],
	["Giro de la galería", Vector2i(42, 30)], ["Dos braseros", Vector2i(46, 26)], ["Las dos piedras", Vector2i(42, 22)],
	["Paso de la cuarta puerta", Vector2i(51, 25)], ["El cristal dormido", Vector2i(55, 19)], ["El claro del tesoro", Vector2i(63, 16)],
	["La sala del muro", Vector2i(64, 9)], ["Paso a la arena", Vector2i(70, 8)], ["La guarida del Xigantón", Vector2i(73, 11)],
]

var listo: bool = false
var muros: Node = null
var sala: int = 6
var rotulo: Label = null


func _enter_tree() -> void:
	# Antes del _ready de la cueva (los hijos entran en el árbol antes de que el padre esté listo).
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_PARTIDA + "partidas/"))
	Partida.carpeta = DIR_PARTIDA + "partidas/"
	Partida.ruta_flags_v1 = DIR_PARTIDA + "flags.json"
	Partida.ruta_misiones_v1 = DIR_PARTIDA + "misiones.json"
	Partida.AUTOGUARDADO = false
	Partida.continuar = false
	Partida.ranura_a_cargar = -1
	Flags.nuevo().ruta_guardado = DIR_PARTIDA + "flags.json"
	Misiones.nuevo().ruta_guardado = DIR_PARTIDA + "misiones.json"
	Estado.nuevo()


func _ready() -> void:
	muros = get_parent().get_node("MurosPiezas")
	var t0: int = Time.get_ticks_msec()
	while not muros.listo:
		if Time.get_ticks_msec() - t0 > 240000:
			push_warning("SalaPiezasCueva: los muros no están listos")
			return
		await get_tree().process_frame
	_montar_rotulo()
	_colocar_jugadora(INICIO)
	_escribir()
	listo = true


func poner(v: bool) -> void:
	muros.poner(v)
	_escribir()


func ir(i: int) -> void:
	sala = posmod(i, SALAS.size())
	_colocar_jugadora(SALAS[sala][1])
	_escribir()


func _unhandled_input(ev: InputEvent) -> void:
	if not listo or not ev is InputEventKey or not ev.pressed or ev.echo:
		return
	if ev.keycode == TECLA:
		poner(not muros.nuevos)
	elif ev.keycode == TECLA_SIGUIENTE:
		ir(sala + 1)
	elif ev.keycode == TECLA_ANTERIOR:
		ir(sala - 1)
	else:
		return
	get_viewport().set_input_as_handled()


func _colocar_jugadora(c: Vector2i) -> void:
	var lugar: Node = get_parent()
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	if lanz != null and lanz.jugador != null:
		lanz.jugador.position = p
	lugar._jugador.position = p
	lugar._camara_salto = true


func _escribir() -> void:
	rotulo.text = "%s · %s · X compara · N / V salas" % [SALAS[sala][0], "MUROS NUEVOS" if muros.nuevos else "MUROS DE ANTES"]


func _montar_rotulo() -> void:
	var capa := CanvasLayer.new()
	capa.name = "Rotulo"
	capa.layer = 96
	add_child(capa)
	rotulo = Label.new()
	capa.add_child(rotulo)
	rotulo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	rotulo.offset_left = -270
	rotulo.offset_right = 270
	rotulo.offset_top = -34
	rotulo.offset_bottom = -8
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", 15)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.07, 0.06, 0.05, 0.82)
	rotulo.add_theme_stylebox_override("normal", fondo)
