extends Node
## 15/12/2026 · Sala de prueba de la escora (concepto `carga_escora`, tanda `fisica_totk`): la balsa lleva una roca y la tierra la hace rodar a la orilla. R reinicia.

var puzles: Puzle3D
var balsa: Balsa3D
var placa: Node
var estado := Label.new()


func _ready() -> void:
	call_deferred("_montar")


func _montar() -> void:
	puzles = Puzle3D.new()
	add_child(puzles)
	puzles.iniciar(get_parent(), "BalsaEscora")
	balsa = puzles.pieza("balsa").nodo
	placa = puzles.pieza("placa").nodo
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
	if not is_instance_valid(balsa):
		return
	var pista := "Agua a la tinaja: la balsa lleva la roca hasta el final del canal"
	if not balsa.lleva_roca:
		pista = "La roca pisa la placa: el cofre está abierto" if bool(placa.get("activo")) else "La roca rodó a la orilla"
	elif balsa.escorando:
		pista = "La balsa escora…"
	elif balsa.escoras_fallidas > 0 and balsa.atracada:
		pista = "Por ese lado no hay suelo: la roca vuelve al centro · tira la tierra desde el otro lado"
	elif balsa.atracada:
		pista = "Tierra a la balsa: la roca rueda hacia donde viaja el hechizo · la placa está tras el muro"
	elif balsa.flota:
		pista = "Navega con la roca encima"
	estado.text = "LA BALSA ESCORA   /   " + pista + "\nR reinicia"