extends Node3D

const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
var lona := ImmediateMesh.new()
var tejido := StandardMaterial3D.new()
var ultima_curva := INF
var extendida := true

func _ready() -> void:
	var madera := Geo.material(Color("985431"))
	var cobre := Geo.material(Color("d28d52"),true)
	Geo.tubo(self,Vector3.ZERO,Vector3.UP*2.9,0.049,madera)
	for y in [0.65,2.45]:
		Geo.tubo(self,Vector3(0,y,-0.8),Vector3(0,y,0.8),0.037,cobre)
	tejido.vertex_color_use_as_albedo = true
	tejido.cull_mode = BaseMaterial3D.CULL_DISABLED
	tejido.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pieza := MeshInstance3D.new()
	pieza.mesh = lona
	add_child(pieza)
	ajustar(0,true)

func ajustar(presion: float, desplegada: bool) -> void:
	var curva := clampf(presion*0.033,-0.48,0.48) if desplegada else 0.0
	if extendida==desplegada and absf(ultima_curva-curva)<0.001:
		return
	ultima_curva = curva
	extendida = desplegada
	var alto := 1.8 if desplegada else 0.13
	lona.clear_surfaces()
	lona.surface_begin(Mesh.PRIMITIVE_TRIANGLES,tejido)
	for i in range(12):
		for j in range(8):
			for esquina in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var u: float = (i+esquina.x)/12.0
				var v: float = (j+esquina.y)/8.0
				var tinte := Color("ea7544") if j in [0,4,7] else Color("fff0c8")
				lona.surface_set_color(tinte.darkened(0.14*sin(PI*u)))
				lona.surface_add_vertex(Vector3(curva*sin(PI*u)*sin(PI*v),2.45-alto*u,(v-0.5)*1.5))
	lona.surface_end()
