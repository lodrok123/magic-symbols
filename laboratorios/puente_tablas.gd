extends Node
## 15/12/2026 · Sala de prueba del puente de tablas que el agua levanta (concepto `cadena_puente`, tanda `fisica_totk`). R reinicia.

var puzles: Puzle3D
var puente: PuenteTablas3D
var estado := Label.new()


func _ready() -> void:
	call_deferred("_montar")


func _montar() -> void:
	puzles = Puzle3D.new()
	add_child(puzles)
	puzles.iniciar(get_parent(), "PuenteTablas")
	puente = puzles.pieza("puente").nodo
	var capa := CanvasLayer.new()
	add_child(capa)
	capa.add_child(estado)
	estado.set_anchors_preset(Control.PRESET_CENTER_TOP)
	estado.grow_horizontal = Control.GROW_DIRECTION_BOTH
	estado.position.y = 18
	estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	estado.add_theme_constant_override("outline_size", 6)


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_R:
		get_tree().reload_current_scene()


func _process(_delta: float) -> void:
	if not is_instance_valid(puente):
		return
	var pista := "Las tablas cuelgan en el foso seco · agua a la tinaja para llenarlo"
	if puente.a_ras:
		pista = "Foso lleno: el puente está a ras y se cruza · el cofre está al otro lado"
	elif puente._y_flota > 0.1:
		pista = "A medio llenar: las tablas flotan, pero quedan %.1f u por debajo del borde" % (puente._alto - puente._y_flota)
	estado.text = "PUENTE DE TABLAS   /   " + pista + "\nR reinicia"