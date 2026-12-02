extends Node
## Repertorio y selector del prototipo de 30 salas. Los mecanismos siguen
## siendo los del mapa: no se comprueba qué receta escribió la jugadora.
@export var destinos: Array = []
var listo: bool = false
var panel: PanelContainer
var lanz: Lanzador3D

const ALAS: Array = [
	["01–09 · Ruinas originales", "RuinasGlifos"],
	["10–16 · Caminos y mecanismos", "RuinasAlternativasA"],
	["17–23 · Formas y puntería", "RuinasAlternativasB"],
	["24–30 · Materia y reacciones", "RuinasAlternativasC"],
]

func _process(_delta: float) -> void:
	if listo: return
	var pz: Puzle3D = get_parent().get_node_or_null("Puzles") as Puzle3D
	lanz = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if pz == null or not pz.listo or lanz == null: return
	for glifo in ["rebote", "buscar"]: Repertoire.unlock_sigil(glifo)
	_crear_menu()
	listo = true
	set_process(false)

func _crear_menu() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 60
	add_child(capa)
	var boton := Button.new()
	boton.text = "Salas y alas · 30 salas"
	capa.add_child(boton)
	boton.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	boton.offset_left = -310
	boton.offset_right = -18
	boton.offset_top = 18
	boton.offset_bottom = 54
	panel = PanelContainer.new()
	capa.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -350
	panel.offset_right = -18
	panel.offset_top = 60
	var lista := VBoxContainer.new()
	panel.add_child(lista)
	for destino in destinos:
		var ir := Button.new()
		ir.text = "%02d · %s" % [int(destino["numero"]), String(destino["titulo"])]
		ir.tooltip_text = ir.text
		ir.clip_text = true
		ir.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		ir.custom_minimum_size.y = 34
		var celda: Vector2i = destino["celda"]
		ir.pressed.connect(func() -> void: ir_a(celda))
		lista.add_child(ir)
	lista.add_child(HSeparator.new())
	anadir_reinicio(lista, get_tree(), String(get_parent().get("nivel")))
	anadir_alas(lista, get_tree(), String(get_parent().get("nivel")))
	panel.hide()
	boton.pressed.connect(func() -> void: panel.visible = not panel.visible)

func ir_a(celda: Vector2i) -> void:
	var punto: Vector3 = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))
	lanz.jugador.position = punto
	if lanz.jugador.pj != null: lanz.jugador.pj.position = punto
	panel.hide()

static func anadir_alas(lista: VBoxContainer, arbol: SceneTree, actual: String) -> void:
	for ala in ALAS:
		if String(ala[1]) == actual: continue
		var boton := Button.new()
		boton.text = "Ir a " + String(ala[0])
		boton.custom_minimum_size.y = 34
		var ruta: String = "res://escenas/Prueba%s.tscn" % String(ala[1])
		boton.pressed.connect(func() -> void: arbol.change_scene_to_file(ruta))
		lista.add_child(boton)

static func limpiar_flags_ala(nivel: String) -> void:
	for flag in Flags.i().nombres(nivel.to_lower() + "."): Flags.i().quitar(flag)
	Partida.mundo.erase(nivel)

static func anadir_reinicio(lista: VBoxContainer, arbol: SceneTree, nivel: String) -> void:
	var boton := Button.new()
	boton.text = "Reiniciar esta ala"
	boton.custom_minimum_size.y = 34
	boton.pressed.connect(func() -> void:
		if arbol.current_scene != null: arbol.current_scene.process_mode = Node.PROCESS_MODE_DISABLED
		limpiar_flags_ala(nivel)
		arbol.reload_current_scene())
	lista.add_child(boton)
