extends Node3D
## Señal sobre el suelo y partículas locales del choque. El daño lo gestiona el encuentro.
var guia := MeshInstance3D.new()
var suelo := ShaderMaterial.new()
var ascuas: Array[MeshInstance3D] = []
var llamas: Array[MeshInstance3D] = []
var rescoldo := OmniLight3D.new()
var tiempo := -1.0
var punto := Vector3.ZERO
var rumbo := Vector3.ZERO

func _ready() -> void:
	var plano := QuadMesh.new()
	var fuego := ShaderMaterial.new()
	fuego.shader = preload("res://presentacion/canouro_ardiendo.gdshader")
	fuego.render_priority = 3
	plano.material = fuego
	for i in 12:
		var lengua := MeshInstance3D.new()
		lengua.mesh = plano
		lengua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lengua)
		lengua.hide()
		llamas.append(lengua)
	rescoldo.light_color = Color("ff641c")
	rescoldo.light_energy = 0.
	rescoldo.omni_range = 3.2
	add_child(rescoldo)
	suelo.shader = preload("res://presentacion/canouro_rumbo.gdshader")
	suelo.render_priority = 6
	guia.mesh = PlaneMesh.new()
	guia.material_override = suelo
	guia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(guia)
	guia.hide()
	var brasa := StandardMaterial3D.new()
	brasa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brasa.albedo_color = Color(1.0,0.46,0.055)
	brasa.emission_enabled = true
	brasa.emission = Color(1.,0.30,0.015)
	brasa.emission_energy_multiplier = 3.2
	var trazo := BoxMesh.new()
	trazo.material = brasa
	for i in 56:
		var n := MeshInstance3D.new()
		n.mesh = trazo
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		n.hide()
		ascuas.append(n)

func marcar(a: Vector3,b: Vector3,radio: float,fijo: bool,fr: float,urgente: float) -> void:
	var v := (b-a)*Vector3(1,0,1)
	var largo := v.length()
	guia.visible = largo>0.15
	if not guia.visible:
		return
	guia.global_transform = Transform3D(Basis.looking_at(v,Vector3.UP).scaled_local(Vector3(radio,1.,largo*0.5)),a+v*0.5+Vector3.UP*0.105)
	suelo.set_shader_parameter("largo",largo)
	suelo.set_shader_parameter("fija",fijo)
	suelo.set_shader_parameter("progreso",fr)
	suelo.set_shader_parameter("final_carga",urgente)

func estallar(p: Vector3,dir: Vector3) -> void:
	punto = p+Vector3.UP*0.85
	rumbo = dir
	tiempo = 0.0

func _process(dt: float) -> void:
	if tiempo<0.0:
		return
	tiempo += dt
	var lado := rumbo.cross(Vector3.UP)
	for i in ascuas.size():
		var n := ascuas[i]
		var t := tiempo-0.024*(i%4)
		var vel := lado*(1.9+3.4*absf(sin(i*3.71)))*(-1 if i%2 else 1)+Vector3.UP*(1.2+5.0*absf(cos(i*1.37)))+rumbo*(1.1+2.7*sin(i*1.72))
		var p := punto+vel*t-Vector3.UP*9.8*t*t
		n.visible = t>=0.0 and p.y>punto.y-0.81 and t<0.78
		if n.visible:
			var dir := vel-Vector3.UP*19.6*t
			var w := 0.033*(1.-t)
			n.global_transform = Transform3D(Basis.looking_at(dir,Vector3.UP).scaled_local(Vector3(w,w,dir.length()*w*1.5)),p)
	if tiempo>0.9:
		tiempo = -1.0

func arder(centro: Vector3,dir: Vector3,lomo: PackedVector3Array,intensidad: float) -> void:
	rescoldo.global_position = centro+Vector3.UP*0.68
	rescoldo.light_energy = intensidad*2.5
	for i in llamas.size():
		var n := llamas[i]
		n.visible = intensidad>0.025
		if not n.visible:
			continue
		var lado := dir.cross(Vector3.UP)
		var k := float(i%6)/5.
		var tramo := k*3.86
		var base := centro+dir*(k-0.5)+Vector3.UP*0.35
		if lomo.size()==5:
			base = lomo[int(tramo)].lerp(lomo[int(tramo)+1],fmod(tramo,1.0))
		var ancho := (0.18 if i<6 else -0.15)+0.085*sin(i*7.4)
		n.global_position = base+lado*ancho-Vector3.UP*(0.14+0.07*cos(i*4.3))
		n.scale = Vector3(0.55,0.65+0.44*absf(sin(i*3.9)),1.)*intensidad

