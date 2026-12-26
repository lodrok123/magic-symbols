extends Control

const TAPA := preload("res://art/ui/morral_tapa.png")
const DURACION := 0.46
const CENTRO := Vector2(837, 463)
# Perfil de la costura, desde el borde izquierdo hasta el centro de la hebilla.
const PERFIL := [
	Vector2(0, 269), Vector2(21, 323), Vector2(55, 367), Vector2(113, 401),
	Vector2(185, 432), Vector2(320, 477), Vector2(455, 518), Vector2(617, 562),
	Vector2(759, 598), Vector2(836, 608)
]
var progreso := 1.0
var superior := PackedVector2Array()
var inferior := PackedVector2Array()
var disco := PackedVector2Array()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	var borde := PackedVector2Array(PERFIL)
	for i in range(PERFIL.size()-2, -1, -1):
		borde.append(Vector2(TAPA.get_width()-PERFIL[i].x, PERFIL[i].y))
	superior.append(Vector2.ZERO)
	superior.append_array(borde)
	superior.append(Vector2(TAPA.get_width(), 0))
	inferior.append(Vector2(0, TAPA.get_height()))
	inferior.append_array(borde)
	inferior.append(TAPA.get_size())
	for j in 64:
		disco.append(CENTRO + Vector2.from_angle(TAU*j/64.0)*137)

func avanzar(t: float) -> void:
	progreso = t
	visible = t < 1.0
	if visible:
		queue_redraw()

func pieza(puntos: PackedVector2Array, tono: Color) -> void:
	var uv := PackedVector2Array()
	for p in puntos:
		uv.append(p / TAPA.get_size())
	draw_colored_polygon(puntos, tono, uv, TAPA)

func _draw() -> void:
	var vista := get_viewport_rect().size
	var escala := minf(vista.x/1152.0, vista.y/648.0)
	var lienzo := Vector2(1152,648)*escala
	var origen := (vista-lienzo)*0.5
	var base := lienzo / TAPA.get_size()
	var giro := smoothstep(0.0,0.31,progreso)
	var abre := smoothstep(0.20,1.0,progreso)
	var baja := smoothstep(0.24,0.96,progreso)
	var luz := sin(giro*PI)
	draw_rect(Rect2(origen,lienzo),Color(0.025,0.042,0.022,0.64*(1.0-abre)))
	draw_set_transform(origen + Vector2(0,lienzo.y*baja*0.77),0,base)
	pieza(inferior,Color.WHITE)
	# La tapa gira sobre el canto superior y proyecta sombra sobre la bolsa.
	var factor := Vector2(1.0, maxf(0.01,cos(abre*PI*0.5)))
	var pos := origen - Vector2(0,lienzo.y*abre*0.09)
	draw_set_transform(pos+Vector2(0,escala*12*(1.0-abre)),0,base*factor)
	pieza(superior,Color(0,0,0,0.42))
	draw_set_transform(pos,0,base*factor)
	pieza(superior,Color.WHITE.darkened(abre*0.29))
	var mat := Transform2D(0.0,base*factor,0.0,pos)
	mat = mat.translated_local(CENTRO).rotated_local(giro*PI*0.5).translated_local(-CENTRO)
	draw_set_transform_matrix(mat)
	pieza(disco,Color.WHITE*(1.0+luz*0.42))
	if luz > 0.01:
		draw_arc(CENTRO,134,-1.7+giro*PI,0.2+giro*PI,32,Color(1,0.93,0.62,luz),5,true)
	draw_set_transform_matrix(Transform2D.IDENTITY)
