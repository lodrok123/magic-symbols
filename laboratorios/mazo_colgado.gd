extends Node
## 15/12/2026 · Sala de prueba del mazo colgado (concepto `cadena_pendulo`, tanda `fisica_totk`). R reinicia.

var puzles: Puzle3D
var mazo: MazoColgado3D
var estado := Label.new()


func _ready() -> void:
	call_deferred("_montar")


func _montar() -> void:
	puzles = Puzle3D.new()
	add_child(puzles)
	puzles.iniciar(get_parent(), "MazoColgado")
	mazo = puzles.pieza("mazo").nodo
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
	if not is_instance_valid(mazo):
		return
	var pista := "Tierra con flecha al mazo, desde la izquierda: se balancea y rompe la tinaja del hueco"
	if mazo.caido:
		pista = "El mazo ha caído y pisa la placa · abre el cofre con E"
	elif mazo.golpes > 0:
		pista = "Tinaja rota · ahora fuego al mazo: el amarre arde y cae sobre la placa"
	estado.text = "MAZO COLGADO   /   " + pista + "\nR reinicia"