extends Node
## 15/12/2026 · Reglas genéricas de una sala del laboratorio de físicas: monta las piezas y puzles del mapa y enseña la pista del caso. R reinicia.
## 21/12/2026 · Un caso con `comparar: "choques"` alterna con la Y las reglas nuevas y las de antes (`nucleo/choques_3d.gd`). Al salir quedan encendidas.

const Choques = preload("res://nucleo/choques_3d.gd")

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
	_texto = texto + "\nR reinicia"
	estado.text = _texto
	_compara = String(caso.get("comparar", "")) == "choques"
	if _compara:
		_pintar_choques()


var _texto: String = ""
var _compara: bool = false       ## este caso alterna los choques con la Y


func _pintar_choques() -> void:
	estado.text = _texto + " · Y: choques " + ("NUEVOS" if Choques.GENTE else "COMO ANTES")


func _exit_tree() -> void:
	if _compara and not _reinicia:
		Choques.todos(true)


var _reinicia: bool = false


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_Y and _compara:
		Choques.todos(not Choques.GENTE)
		_pintar_choques()
		get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_R:
		_reinicia = true               # al reiniciar se queda la opción elegida con la Y
		get_tree().reload_current_scene()