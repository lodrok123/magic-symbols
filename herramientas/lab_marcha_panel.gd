extends CanvasLayer
## 15/12/2026 · PANEL DEL LAB DE MARCHA: se cuelga encima de una escena del juego (lo hace herramientas/lab_marcha.gd) y deja encender y apagar, jugando,
## cada bloque de los clips de marcha para comparar con lo de antes. Alt+1…Alt+6. No guarda nada: los interruptores vuelven a encendido al cerrar.

var _txt: Label = null
var _jugador: Node = null


func _ready() -> void:
	layer = 100
	var caja := PanelContainer.new()
	caja.position = Vector2(12, 90)
	add_child(caja)
	_txt = Label.new()
	_txt.add_theme_font_size_override("font_size", 15)
	caja.add_child(_txt)


func _process(_delta: float) -> void:
	if not is_instance_valid(_jugador):
		_jugador = _buscar(get_tree().root)
	var clip: String = ""
	var estado: String = ""
	if is_instance_valid(_jugador) and _jugador.get("pj") != null:
		clip = String(_jugador.pj.animacion_actual)
		estado = "%.2f u/s" % (_jugador.vel_suelo as Vector3).length()
	_txt.text = "CLIPS DE MARCHA  (Alt + número: encender / apagar)\n" \
		+ "Alt+1  Todos los clips ............ %s\n" % _si(Pj3D.clips_marcha) \
		+ "Alt+2  Frenadas ................... %s\n" % _si(Jugador3D.MARCHA_FRENADAS) \
		+ "Alt+3  Medias vueltas ............. %s\n" % _si(Jugador3D.MARCHA_VUELTAS) \
		+ "Alt+4  Arranques .................. %s\n" % _si(Jugador3D.MARCHA_ARRANQUES) \
		+ "Alt+5  Paso lateral al apuntar .... %s\n" % _si(Pj3D.paso_lateral_clip) \
		+ "Alt+6  Cadencia por velocidad ..... %s\n" % _si(Jugador3D.CADENCIA_POR_VELOCIDAD) \
		+ "Alt+7  Vuelta en curva (no: clip) .. %s\n" % _si(Jugador3D.MARCHA_VUELTA_CURVA) \
		+ "Alt+8  Giro en parado / arranque .. %s\n" % _si(Jugador3D.MARCHA_GIRO_PARADO) \
		+ "Alt+9  Inclinación en curvas ...... %s\n" % _si(Pj3D.inclinacion_curvas) \
		+ "Ahora suena: %s   (%s)" % [clip, estado]


func _si(v: bool) -> String:
	return "SÍ" if v else "no"


func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or not k.alt_pressed:
		return
	match k.keycode:
		KEY_1:
			Pj3D.clips_marcha = not Pj3D.clips_marcha
			if is_instance_valid(_jugador) and _jugador.get("pj") != null:
				_jugador.pj._marcha.clear()            # que vuelva a preguntar si hay clip
		KEY_2:
			Jugador3D.MARCHA_FRENADAS = not Jugador3D.MARCHA_FRENADAS
		KEY_3:
			Jugador3D.MARCHA_VUELTAS = not Jugador3D.MARCHA_VUELTAS
		KEY_4:
			Jugador3D.MARCHA_ARRANQUES = not Jugador3D.MARCHA_ARRANQUES
		KEY_5:
			Pj3D.paso_lateral_clip = not Pj3D.paso_lateral_clip
		KEY_6:
			Jugador3D.CADENCIA_POR_VELOCIDAD = not Jugador3D.CADENCIA_POR_VELOCIDAD
		KEY_7:
			Jugador3D.MARCHA_VUELTA_CURVA = not Jugador3D.MARCHA_VUELTA_CURVA
		KEY_8:
			Jugador3D.MARCHA_GIRO_PARADO = not Jugador3D.MARCHA_GIRO_PARADO
		KEY_9:
			Pj3D.inclinacion_curvas = not Pj3D.inclinacion_curvas
		_:
			return
	get_viewport().set_input_as_handled()


func _buscar(n: Node) -> Node:
	if n is Jugador3D:
		return n
	for h in n.get_children():
		var r: Node = _buscar(h)
		if r != null:
			return r
	return null
