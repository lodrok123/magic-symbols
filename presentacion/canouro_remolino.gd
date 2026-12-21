extends Node3D
## Partículas de humo ordenadas en tres espirales durante la espera y una onda al aterrizar.
const Humo = preload("res://presentacion/canouro_humo.gdshader")
var vapor := ShaderMaterial.new()
var nubes: Array[MeshInstance3D] = []
var golpe := -1.0
var ancla := Vector3.ZERO

func _ready() -> void:
	vapor.shader = Humo
	vapor.set_shader_parameter("ribete",0.58)
	vapor.render_priority = 2
	var plano := QuadMesh.new()
	plano.material = vapor
	for i in 60:
		var n := MeshInstance3D.new()
		n.mesh = plano
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		nubes.append(n)
	hide()

func estallar(p: Vector3) -> void:
	golpe = 0.0
	ancla = p

func mover(dt: float, centro: Vector3, carga: float) -> void:
	if golpe>=0.0:
		golpe += dt
		if golpe>1.18:
			golpe = -1.0
	visible = golpe>=0.0 or carga>=0.0
	if not visible:
		return
	var onda := golpe>=0.0
	var k := golpe/1.18 if onda else carga
	global_position = ancla if onda else centro
	vapor.set_shader_parameter("densidad",1.3*(1.0-smoothstep(0.35,1.0,k)) if onda else smoothstep(0.0,0.12,k)*(0.46+0.38*k))
	for i in nubes.size():
		var u := float(i%20)/19.
		var a := TAU*float(i/20)/3.+u*2.7+k*(4.+k*3.)
		var r := 0.79+u*(2.2-k*1.65)
		var y := 0.16+(1.-u)*(0.55+0.40*k)
		var tam := (1.-u*0.83)*(1.12+0.64*k)
		if onda:
			a = TAU*i/60.+k*0.22
			r = 0.32+(2.6+0.55*sin(i*7.1))*(1.-pow(1.-k,4.))
			y = 0.12+k*(0.6+0.32*sin(i*5.2))
			tam = 0.68+0.9*k+0.26*sin(i*2.4)
		nubes[i].position = Vector3(cos(a)*r,y,sin(a)*r)
		nubes[i].scale = Vector3.ONE*tam

