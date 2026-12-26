extends "res://presentacion/vfx/toy/impacto_capas_toy.gd"

## Sólo el aterrizaje de Fuego. El tamaño de la onda corresponde al aviso de Limo3D.
## Las posiciones se expresan como fracción del radio, con el eje Y hacia arriba.
const CORONA := {"pieza":"sprite","nombre":"Corona","tex":"bola","modo":"mezcla","n":14,
	"vida":[0.62,0.84],"tam":[0.12,0.33],"emision":0.052,"aparece":0.036,"se_va":0.31,
	"tramo":Vector2(0.0,0.53),"calor":[0.09,-0.18],"recorte":Vector2(0.21,0.59),
	"luminancia":Vector2(0.20,0.84),"giro":1.4,"prioridad":3}
const COLUMNA := {"pieza":"sprite","nombre":"Columna","tex":"bola","modo":"mezcla","n":7,
	"vida":[0.53,0.73],"tam":[0.12,0.39],"emision":0.046,"aparece":0.024,"se_va":0.28,
	"tramo":Vector2(0.0,0.50),"calor":[0.08,-0.14],"recorte":Vector2(0.24,0.62),
	"luminancia":Vector2(0.25,0.85),"giro":-1.6,"prioridad":1}
const HOLLIN := {"pieza":"sprite","nombre":"Humo","tex":"bola","modo":"mezcla","n":13,
	"t0":0.265,"vida":[0.46,0.71],"tam":[0.26,0.39],"emision":0.11,"aparece":0.15,
	"se_va":0.35,"tramo":Vector2(0.0,0.94),"recorte":Vector2(0.25,0.64),"fuerza":0.89,
	"giro":1.8,"prioridad":0}
var _humo: GradientTexture1D
var _llama: GradientTexture1D

func _ready() -> void:
	_humo = _gradiente([Color("211d21"),Color("342427"),Color("51302a"),Color("753824"),Color("b5451c")])
	_llama = FuegoToy._rampa_de_bola()
	receta = {"id":"lesma_fuego","capas":[HOLLIN,COLUMNA,CORONA,
		{"pieza":"aro","nombre":"Onda","plano":true,"vida":0.36,"tam":[0.12,0.82],
		"grosor":[0.30,0.025],"tono":0.26,"tono_filo":0.62,"se_va":0.15,"prioridad":0},
		{"pieza":"chispas","nombre":"Ascuas","n":23,"t0":0.04,"emision":0.09,"vida":[0.36,0.76],
		"cono":[-0.1,1.0],"vel":[1.25,2.38],"roce":2.4,"g":0.55,"largo":[0.12,0.24],
		"ancho":[0.014,0.027],"h0":0.24,"r0":[0.0,0.13],"brasas":0.32,"brillo":1.6}]}
	super()
	var suelo := AvisoAreaFuego.decal(radio)
	add_child(suelo)
	_suelo = suelo.material_override

var _suelo: ShaderMaterial

func avanzar_a(t: float) -> void:
	super(t)
	if _suelo != null:
		_suelo.set_shader_parameter("onda",ExplosionFuegoToy.onda_en(t))
		_suelo.set_shader_parameter("onda_vida",smoothstep(0.0,0.025,t)*(1.0-smoothstep(0.22,0.54,t)))
		_suelo.set_shader_parameter("calor",smoothstep(0.0,0.04,t)*(1.0-smoothstep(0.09,0.83,t)))

func _montar_sprite(d: Dictionary, i: int = 0) -> MeshInstance3D:
	var s := super(d,i)
	var humo: bool = d.nombre=="Humo"
	var centro: bool = d.nombre=="Columna" or (humo and i>=9)
	var n := (4 if centro else 9) if humo else int(d.n)
	var a := _giro_esfera+TAU*i/n+_rng.randf_range(-0.09,0.09)
	s.set_meta("eje",Vector3(cos(a),0,sin(a)))
	s.set_meta("central",centro)
	s.set_meta("semilla",_rng.randf())
	SpriteToy.mat(s).set_shader_parameter("rampa",_humo if humo else _llama)
	if not humo:
		var mat := SpriteToy.mat(s)
		mat.set_shader_parameter("tramo",Vector2(0.0,0.98))
		mat.set_shader_parameter("luminancia",Vector2(0.14,0.77))
		mat.set_shader_parameter("centro",0.24)
	return s

func _animar_sprite(s: MeshInstance3D, d: Dictionary, t: float) -> void:
	super(s,d,t)
	var local := t-float(s.get_meta("t0"))
	s.visible = local>=0.0 and local<float(s.get_meta("vida"))
	if not s.visible: return
	var humo: bool = d.nombre=="Humo"
	var eje: Vector3 = s.get_meta("eje")
	var sem := float(s.get_meta("semilla"))
	var u := clampf(local/float(s.get_meta("vida")),0.0,1.0)
	if not humo:
		var mat := SpriteToy.mat(s)
		mat.set_shader_parameter("brillo",lerpf(2.45,0.91,smoothstep(0.12,0.81,u)))
		mat.set_shader_parameter("calor",0.16-0.44*smoothstep(0.16,0.95,u))
	var onda := ExplosionFuegoToy.onda_en(t)
	var abre := 1.0-pow(1.0-u,3.0)
	var sube := 0.095+0.21*sem
	var r := onda*(0.83+0.12*sem)+0.16*u
	var h := 0.10+sube*abre
	if bool(s.get_meta("central")):
		r = (0.14+0.20*sem)*smoothstep(0.0,0.44,t)
		h = 0.12+(1.14+0.56*sem)*(1.0-exp(-5.4*t))
		if humo: h += 0.29*u
	else:
		if humo: h += 0.23+0.25*u
	s.position = radio*(eje*r+Vector3.UP*h)
	s.scale *= (1.0-0.52*smoothstep(0.38,1.0,u))*(0.91+0.24*sem)

