extends Node3D
const FICHAS=[preload("res://escenas/habitantes_terrafina/bases/C2.tres"),preload("res://escenas/habitantes_terrafina/bases/C4.tres")]
const HAB=preload("res://escenas/habitantes_terrafina/Habitante.tscn")
var modelos=[]
var indice=0
var texto=Label.new()
var clips=["Idle","Walking","Running","saludo","ofrecer","StandTalkingAngry","Readandwrite","cargar_idle","cargar_andar","levantar","dejar_objeto","StandAndDrink","agacharse","empujar","OpenDoor","Idle002"]
func _ready():
	var cam=Camera3D.new()
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=1.48
	cam.position=Vector3(0,0.5,4)
	var e=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("f7ead6")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color.WHITE
	e.ambient_light_energy=0.85
	cam.environment=e
	var luz=DirectionalLight3D.new()
	add_child(luz)
	luz.rotation_degrees=Vector3(-35,-30,0)
	for i in 2:
		var npc=HAB.instantiate()
		npc.ficha=FICHAS[i]
		npc.position.x=-0.7 if i==0 else 0.7
		add_child(npc)
		modelos.append(npc.modelo)
	add_child(texto)
	texto.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	texto.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	texto.add_theme_color_override("font_color",Color("273b35"))
	reproducir()

func reproducir():
	for modelo in modelos:
		var ap=modelo.get_node("Gestos")
		ap.stop()
		ap.play(clips[indice])
	texto.text="C2                                      C4\n← →   %s     ·     Espacio reinicia     ·     A / D giran" % clips[indice]

func _process(dt):
	for modelo in modelos:
		modelo.rotate_y(dt*float(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A))))

func _unhandled_key_input(ev):
	if not ev.pressed or ev.echo:return
	match ev.keycode:
		KEY_RIGHT:indice=wrapi(indice+1,0,clips.size())
		KEY_LEFT:indice=wrapi(indice-1,0,clips.size())
		KEY_SPACE:pass
		_:return
	reproducir()
