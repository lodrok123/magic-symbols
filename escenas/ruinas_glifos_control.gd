extends Node3D
## Exclusivo de PruebaRuinasGlifos: repertorio completo de prueba (Buscar y Rebote) y
## selector de salas. 2/12/2026: las trampas mecánicas ya son piezas `mecanismo` del
## puzle y la sala del guardián se resuelve con un `vigia`; aquí no queda lógica de sala.

var listo: bool = false
var pz: Puzle3D
var lanz: Lanzador3D
var panel_salas: PanelContainer
## [rótulo, sufijo del id de una pieza de la sala, desplazamiento hasta la entrada]
const DESTINOS: Array = [
	["01 Totem prestado", "_roca", Vector2i(0, 2)],
	["02 Pila tras el mazo", "_pila", Vector2i(-4, 4)],
	["03 Fuego que elige", "_cercano", Vector2i(1, 2)],
	["04 Pasillo prestado", "_trampa", Vector2i(0, -6)],
	["05 Galeria de prensas", "_p1", Vector2i(0, 2)],
	["06 Puerta que escucha", "_receptor", Vector2i(-2, 4)],
	["07 Guardian y prensas", "_pr1", Vector2i(2, 4)],
	["08 Cisterna", "_surtidor", Vector2i(5, 0)],
	["09 Roca rodante", "_rodante", Vector2i(4, 4)],
]

func _process(_delta: float) -> void:
	if listo: return
	pz = get_parent().get_node_or_null("Puzles") as Puzle3D
	lanz = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if pz == null or not pz.listo or lanz == null: return
	# demo no entrega Buscar/Rebote de inicio. Aqui se prueba el techo de seis
	# glifos, con el libro verde y sin sellos o glifos ajenos a la demo.
	for g in ["rebote", "buscar"]: Repertoire.unlock_sigil(g)
	_crear_menu()
	listo = true
	set_process(false)

## Facilita revisar las salas sin recorrer todo el mapa en cada iteracion.
## Es una herramienta visible de este nivel de prueba, no una habilidad nueva.
func _crear_menu() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 60
	add_child(capa)
	var boton := Button.new()
	boton.text = "Salas de prueba"
	boton.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	boton.offset_left = -258
	boton.offset_right = -18
	boton.offset_top = 18
	boton.offset_bottom = 54
	capa.add_child(boton)
	panel_salas = PanelContainer.new()
	panel_salas.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel_salas.offset_left = -298
	panel_salas.offset_right = -18
	panel_salas.offset_top = 60
	capa.add_child(panel_salas)
	var lista := VBoxContainer.new()
	panel_salas.add_child(lista)
	for destino in DESTINOS:
		for pieza in pz.piezas():
			if not String(pieza.id).contains("_"): continue
			if String(pieza.id).substr(String(pieza.id).find("_")) != String(destino[1]): continue
			var entrada: Vector2i = pieza.celda + destino[2]
			var ir := Button.new()
			ir.text = destino[0]
			ir.custom_minimum_size.y = 34
			ir.pressed.connect(func() -> void: ir_a_sala(entrada))
			lista.add_child(ir)
	lista.add_child(HSeparator.new())
	preload("res://escenas/ruinas_alternativas_control.gd").anadir_reinicio(lista, get_tree(), "RuinasGlifos")
	preload("res://escenas/ruinas_alternativas_control.gd").anadir_alas(lista, get_tree(), "RuinasGlifos")
	panel_salas.hide()
	boton.pressed.connect(func() -> void: panel_salas.visible = not panel_salas.visible)

func ir_a_sala(c: Vector2i) -> void:
	var punto: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	lanz.jugador.position = punto
	if lanz.jugador.pj != null: lanz.jugador.pj.position = punto
	panel_salas.hide()
