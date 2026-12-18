extends Node
## 15/12/2026 · Sala de prueba de la balsa cargada (concepto `carga_calado`, tanda `fisica_totk`). R reinicia.

var puzles: Puzle3D
var balsa: Balsa3D
var estado := Label.new()


func _ready() -> void:
	call_deferred("_montar")


func _montar() -> void:
	puzles = Puzle3D.new()
	add_child(puzles)
	puzles.iniciar(get_parent(), "BalsaViga")
	balsa = puzles.pieza("balsa").nodo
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
	var pista := "Agua a la tinaja para llenar el canal"
	if balsa.atracada:
		pista = "Balsa en el muelle · abre el cofre con E"
	elif balsa.frenada_por == "viga":
		pista = "La viga la frena: flota demasiado alta · tierra a la balsa para cargarla"
	elif balsa.frenada_por == "vado":
		pista = "Encalla en el vado: pesa demasiado · agua a la balsa para deshacer la tierra"
	elif balsa.varada:
		pista = "Balsa varada · falta agua en el siguiente tramo"
	elif balsa.flota:
		pista = "Navega %s · cala %.2f" % ["cargada" if balsa.cargada else "vacía", balsa.calado_efectivo()]
	estado.text = "BALSA BAJO LA VIGA   /   " + pista + "\nR reinicia"