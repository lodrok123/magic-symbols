extends Node
## Zona jugable con el montaje normal. Solo añade instrucciones y guardado
## independiente de muestra; las reacciones viven en las piezas del catálogo.
const CARPETA: String = "user://muestra_materiales/"
const Norn = preload("res://presentacion/elementos/norn/materiales.gd")
var texto: Label
var mensaje: String = ""
var espera: float = 0
var _restaurar_puertas: bool = false

func _ready() -> void:
	var capa := CanvasLayer.new()
	capa.layer=12
	add_child(capa)
	var panel := PanelContainer.new()
	panel.anchor_left=1.0
	panel.anchor_right=1.0
	panel.offset_left=-560
	panel.offset_right=-18
	panel.offset_top=18
	panel.custom_minimum_size=Vector2(540,125)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	capa.add_child(panel)
	texto=Label.new()
	texto.add_theme_font_size_override("font_size",17)
	panel.add_child(texto)
	set_process_unhandled_input(true)
	call_deferred("_limpiar_interfaz")

func _limpiar_interfaz() -> void:
	# Mantener la interfaz de juego; ocultar solo los paneles técnicos de la
	# maqueta. La paleta de selección se sigue pudiendo abrir con F1.
	for propiedad in ["_hud","_contacto_aviso"]:
		var control: Variant = get_parent().get(propiedad)
		if control is Control: control.visible=false
	for control in get_parent().find_children("*","Control",true,false):
		var script: Script = control.get_script()
		if script!=null and script.resource_path=="res://presentacion/ui/rune_palette.gd": control.visible=false

func _process(dt: float) -> void:
	espera-=dt
	if espera>0: return
	espera=0.2
	var mundo: Node = get_parent()
	var puzles: Node = mundo.get_node("Puzles")
	if not puzles.listo: return
	if _restaurar_puertas:
		_restaurar_puertas=false
		for par in [["paso_baba","muestra.materiales.baba"],["paso_vapor","muestra.materiales.vapor"],["paso_final","muestra.materiales.capas"]]:
			var puerta: Node = puzles.nodo(par[0])
			if Flags.i().tiene(par[1]): puerta.abrir()
			else: puerta.cerrar()
	var completados: int = 0
	for flag in ["baba","vapor","capas"]:
		if Flags.i().tiene("muestra.materiales."+flag): completados+=1
	texto.text="PATIO DE MATERIALES · %d / 3 retos\n1 Baba: Fuego → Tierra   2 Condensador: Fuego → Hielo\n3 Decantador: Viento   ·   Libro y movimiento normales\nF11 guarda muestra · F12 restaura · salida al bosque con E\n%s"%[completados,mensaje]
	texto.text+="\nF8 compara: "+("Norn adaptado a Godot" if Norn.activo() else "Base actual")

func _unhandled_input(evento: InputEvent) -> void:
	if not (evento is InputEventKey) or not evento.pressed or evento.echo: return
	if evento.keycode==KEY_F8:
		Norn.forzado=0 if Norn.activo() else 1
		for pieza in get_tree().get_nodes_in_group("comparacion_norn"):
			pieza._refrescar()
		espera=0
		get_viewport().set_input_as_handled()
	if evento.keycode==KEY_F11:
		guardar_muestra()
		get_viewport().set_input_as_handled()
	elif evento.keycode==KEY_F12:
		restaurar_muestra()
		get_viewport().set_input_as_handled()

func guardar_muestra() -> bool:
	var mundo: Node = get_parent()
	var lanzador: Node = get_tree().get_first_node_in_group("spellcaster")
	if lanzador==null: return false
	var anterior: String = Partida.carpeta
	var ranura: int = Partida.ranura_actual
	Partida.carpeta=CARPETA
	var resultado: bool = Partida.guardar(0,Partida.extra_de(mundo,lanzador.jugador,Terreno3D.celda_de(lanzador.jugador.position)))
	Partida.carpeta=anterior
	Partida.ranura_actual=ranura
	mensaje="Muestra guardada (archivo independiente)" if resultado else "No se pudo guardar"
	espera=0
	return resultado

func restaurar_muestra() -> bool:
	var lanzador: Node = get_tree().get_first_node_in_group("spellcaster")
	if lanzador==null: return false
	var anterior: String = Partida.carpeta
	var ranura: int = Partida.ranura_actual
	Partida.carpeta=CARPETA
	var resultado: bool = false
	if Partida.existe(0):
		Partida.preparar_carga(0)
		resultado=Partida.aplicar_continuar(get_parent(),lanzador.jugador)
	Partida.carpeta=anterior
	Partida.ranura_actual=ranura
	_restaurar_puertas=resultado
	mensaje="Muestra restaurada" if resultado else "Primero guarda con F11"
	espera=0
	return resultado
