extends Node
## 15/12/2026 · Reglas genéricas de una sala del laboratorio de físicas: monta las piezas y puzles del mapa y enseña la pista del caso. R reinicia.

var puzles: Puzle3D
var estado := Label.new()


func _ready() -> void:
	call_deferred("_montar")


func _montar() -> void:
	var sala: Node = get_parent()
	puzles = Puzle3D.new()
	add_child(puzles)
	puzles.iniciar(sala, String(sala.get("nivel")))
	var capa := CanvasLayer.new()
	add_child(capa)
	capa.add_child(estado)
	estado.set_anchors_preset(Control.PRESET_TOP_WIDE)
	estado.offset_left = 330        # a la derecha de las barras de vida y tinta
	estado.offset_right = -24
	estado.offset_top = 14
	estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	estado.add_theme_constant_override("outline_size", 6)
	var caso: Dictionary = LabFisicas.caso_actual
	var texto: String = String(caso.get("titulo", sala.get("nivel"))).to_upper()
	if caso.has("pista"):
		texto += "   /   " + String(caso["pista"])
	if not puzles.avisos.is_empty():
		texto += "\nAVISOS DEL MAPA: " + " · ".join(puzles.avisos)
	estado.text = texto + "\nR reinicia"


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_R:
		get_tree().reload_current_scene()