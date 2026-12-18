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
	var rocas: int = cesta.piedras
	var pista := "La reja pide 2 · cada tierra a la cesta = 1 piedra · molino girando = 1 · el agua vacía la cesta"
	if cesta.tirando and not cesta.ayudando:
		pista = "Dos piedras bastan solas: la reja se queda abierta · agua a la cesta para vaciarla"
	elif cesta.tirando:
		pista = "Piedra + molino: la cesta baja y la reja sube · cuando el molino pare, volverá a subir"
	elif cesta.ayudando:
		pista = "El molino solo no puede: falta peso en la cesta (tierra)"
	elif rocas > 0:
		pista = "Falta fuerza: agua al molino para que ayude"
	estado.text = "TORNO CON CONTRAPESO   /   cesta %d + molino %d de 2   /   %s\nR reinicia" % [rocas, int(cesta.ayuda_peso) if cesta.ayudando else 0, pista]
