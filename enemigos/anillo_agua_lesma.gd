extends Node3D
## Rotura radial en el aterrizaje. El daño se resuelve en Limo3D.
const Agua = preload("res://presentacion/vfx/toy/agua_mallas.gd")
const Gotas = preload("res://presentacion/vfx/toy/agua_gotas.gd")
const N := 46
const COPOS := 38
static var _rejilla: ArrayMesh
var radio := 1.0
var _t := 0.0
var _fase := 0.0
var _ola: ShaderMaterial
var _onda: ShaderMaterial
var _gotas: MultiMesh
var _espuma: MultiMesh
var _chorros: Array[Vector4] = []

func _ready() -> void:
	scale = Vector3.ONE*radio
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_fase = rng.randf()*TAU
	if _rejilla == null:
		_rejilla = Agua.plano_ola(120,26)
	var base := QuadMesh.new()
	base.orientation = PlaneMesh.FACE_Y
	base.size = Vector2.ONE*2.48
	_onda = Agua.material(Agua.SH_ONDA,{"anillos":3.0,"charco":0.65,"semilla":_fase,"grosor":0.075,"borde_ruido":0.052},-3)
	_malla("Resaca",base,_onda,0.026)
	_ola = Agua.material("res://enemigos/ola_lesma.gdshader",{"fase":_fase},2)
	_malla("Cresta",_rejilla,_ola,0.0)
	var gotas := Gotas.crear_mm("Salpicaduras",N)
	add_child(gotas)
	_gotas = gotas.multimesh
	var espuma := Agua.espuma_mm("Espuma",COPOS)
	add_child(espuma)
	_espuma = espuma.multimesh
	for i in N:
		var rot := TAU*i/N+_fase+rng.randf_range(-0.08,0.08)
		var retraso := rng.randf_range(0.08,0.235) if i<30 else rng.randf_range(0.39,0.53)
		_chorros.append(Vector4(rot,retraso,rng.randf_range(0.0,1.0),rng.randf_range(0.04,0.079)))
	_actualizar()

func _malla(nombre: String, forma: Mesh, mat: ShaderMaterial, alto: float) -> void:
	var m := MeshInstance3D.new()
	m.name = nombre
	m.mesh = forma
	m.material_override = mat
	m.position.y = alto
	m.custom_aabb = AABB(Vector3(-1.6,-0.2,-1.6),Vector3(3.2,2.1,3.2))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func lanzar() -> void:
	_t = 0.0

func _process(delta: float) -> void:
	_t += delta
	if _t >= 1.12:
		queue_free()
		return
	_actualizar()

func _radio(t: float) -> float:
	return 0.18+0.84*(1.0-pow(1.0-minf(t/0.63,1.0),2.6))

func _alto(t: float) -> float:
	return 0.64*smoothstep(0.0,0.205,t)*(1.0-smoothstep(0.26,0.67,t))

func _actualizar() -> void:
	var r := _radio(_t)
	var h := _alto(_t)
	var vida := smoothstep(0.0,0.065,_t)*(1.0-smoothstep(0.49,0.71,_t))
	_onda.set_shader_parameter("u",_t/1.12)
	_ola.set_shader_parameter("radio",r)
	_ola.set_shader_parameter("altura",h)
	_ola.set_shader_parameter("vida",vida)
	_ola.set_shader_parameter("edad",_t)
	for i in COPOS:
		var a := TAU*i/COPOS+_fase+0.32*_t
		var d := sin(7.0*a-5.0*_t+_fase)
		var eje := Vector3(cos(a),0,sin(a))
		var pos := eje*(r+0.08+0.042*d)+Vector3.UP*(0.045+h*(0.92+0.20*d+0.1*sin(a*13.0+8.0*_t)))
		var tam := 0.16+0.085*sin(i*2.4+_t*10.0)
		Agua.espuma_poner(_espuma,i,pos,tam,vida*0.88,0.92,a+_t)
	for i in N:
		var p := _chorros[i]
		var t := maxf(0.0,_t-p.y)
		var eje := Vector3(cos(p.x),0,sin(p.x))
		var v := 1.25+2.03*p.z if i<30 else 0.7+1.25*p.z
		var vel := 0.46+0.64*(1.0-p.z)
		var y := 0.03+_alto(p.y)*0.84+v*t-5.9*t*t
		var pos := eje*(_radio(p.y)+t*vel)+Vector3.UP*y
		var dir := eje*vel+Vector3.UP*(v-11.8*t)
		var alfa := smoothstep(0.0,0.048,t)*smoothstep(0.0,0.15,y)
		Gotas.poner(_gotas,i,pos,dir,p.w*(1.32+0.48*absf(dir.y)),p.w,0.52+0.45*p.z,alfa,false)

