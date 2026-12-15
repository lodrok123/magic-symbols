extends Node
## 15/12/2026 · Sala de prueba del torno con contrapeso (concepto `torno_contrapeso`, tanda `fisica_totk`): el molino y la cesta tiran de la misma reja. R reinicia.

var puzles: Puzle3D
var cesta: PesoColgante3D
var molino: Molino3D
var estado := Label.new()


func _ready() -> void:
	call_deferred("_montar")


func _montar() -> void:
	puzles = Puzle3D.new()
	add_child(puzles)
	puzles.iniciar(get_parent(), "TornoContrapeso")
	cesta = puzles.pieza("cesta").nodo
	molino = puzles.pieza("molino").nodo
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
	if not is_instance_valid(cesta):
		return
	var rocas: float = cesta.carga - (cesta.ayuda_peso if cesta.ayudando else 0.0)
	var pista := "La reja pide 2 · roca chica = 1, roca grande = 2, molino girando = 1"
	if cesta.tirando and not cesta.ayudando:
		pista = "Las rocas bastan solas: la reja se queda abierta"
	elif cesta.tirando:
		pista = "Roca + molino: la reja sube · cuando el molino pare, bajará"
	elif cesta.ayudando:
		pista = "El molino solo no puede: falta peso en la cesta"
	elif rocas > 0.0:
		pista = "Falta fuerza: agua al molino para que ayude"
	estado.text = "TORNO CON CONTRAPESO   /   cesta %d + molino %d de 2   /   %s\nR reinicia" % [int(rocas), int(cesta.ayuda_peso) if cesta.ayudando else 0, pista]