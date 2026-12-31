extends Node3D
const Habitante=preload("res://escenas/habitantes_terrafina/habitante.gd")
const Ficha=preload("res://escenas/habitantes_terrafina/ficha.gd")
signal conversacion(id:StringName, accion:StringName)
## Una ficha por modelo para los Vecino_* ya exportados.
@export var adoptar: Array[Resource]
@export var jugador: Node3D
var actual: Habitante
var caja: Label
var registrados: Dictionary={}

func _ready():
	montar.call_deferred()

func montar():
	if not is_inside_tree():return
	if not jugador:jugador=Niveles._jugador(get_tree()) as Node3D
	for v in get_parent().find_children("Vecino_*","Node3D",true,false):
		if not v.is_visible_in_tree() or registrados.has(v):continue
		for f in adoptar:
			if not f is Ficha or not f.modelo or f.modelo.resource_path!=v.scene_file_path:continue
			var h:=Habitante.new()
			h.prestado=true
			h.modelo=v
			h.ficha=f
			h.name="Enlace_"+str(v.name)
			h.identidad=v.name
			add_child(h)
			h.global_position=v.global_position
			h.preparar()
			registrados[v]=h
			break
	if caja:return
	add_to_group(PistaProximidad.GRUPO)
	PistaProximidad.asegurar(get_tree())
	var capa:=CanvasLayer.new()
	capa.layer=9
	add_child(capa)
	caja=Label.new()
	capa.add_child(caja)
	caja.hide()
	caja.set_anchors_preset(Control.PRESET_CENTER_TOP)
	caja.offset_left=-248
	caja.offset_right=248
	caja.offset_top=20
	caja.offset_bottom=124
	caja.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caja.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caja.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caja.add_theme_font_size_override("font_size",18)
	caja.add_theme_color_override("font_color",Color("fff0cb"))
	var fondo:=StyleBoxFlat.new()
	fondo.bg_color=Color("102524ef")
	fondo.set_corner_radius_all(10)
	fondo.set_content_margin_all(13)
	fondo.border_color=Color("b89658")
	fondo.border_width_top=2
	caja.add_theme_stylebox_override("normal",fondo)

func cerca()->Habitante:
	if not is_instance_valid(jugador):return null
	var mejor:Habitante
	var distancia:=INF
	for h in get_children():
		if not h is Habitante or not h.ficha or not is_instance_valid(h.modelo) or not h.modelo.is_visible_in_tree():continue
		var d:float=h.global_position.distance_to(jugador.global_position)
		if d<=h.radio_real and d<distancia:
			mejor=h
			distancia=d
	return mejor

func accion_pista()->String:
	if is_instance_valid(actual):return "Terminar"
	var h:=cerca()
	return "Hablar con "+h.ficha.nombre if h else ""

func _process(_dt):
	if not is_instance_valid(jugador):
		jugador=Niveles._jugador(get_tree()) as Node3D
	if caja and caja.visible and (not is_instance_valid(actual) or not is_instance_valid(actual.modelo) or not actual.modelo.is_visible_in_tree() or not jugador or actual.global_position.distance_to(jugador.global_position)>actual.radio_real+0.4):
		terminar(false)

func _unhandled_input(event):
	if event.is_echo() or not event.is_action_pressed("interactuar") or not caja:return
	if interactuar():get_viewport().set_input_as_handled()

func interactuar()->bool:
	if is_instance_valid(actual):
		terminar(true)
		return true
	actual=cerca()
	if not actual:return false
	var texto:=actual.abrir(jugador.global_position)
	caja.text=actual.ficha.nombre+"  ·  "+actual.ficha.oficio+"\n"+texto
	caja.show()
	return true

func terminar(confirmado:bool):
	var h:=actual
	actual=null
	caja.hide()
	if not is_instance_valid(h):return
	h.cerrar()
	if confirmado:
		var id:StringName=h.identidad if h.identidad!=&"" else h.name
		var evento:StringName=h.ficha.accion
		h.conversacion.emit(id,evento)
		conversacion.emit(id,evento)

func _exit_tree():
	if is_instance_valid(actual):actual.cerrar()


