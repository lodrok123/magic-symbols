extends Node3D
## Coronación visual de la acometida de Tierra. El daño se resuelve en Limo3D.
const Polvo = preload("res://presentacion/vfx/toy/humo_toy.gd")
const FORMAS := ["roca_est_1","roca_est_2","roca_est_0","piedra_est_3"]
const N := 12
var radio := 1.0
var _t := 0.0
var _azar := RandomNumberGenerator.new()
var _piedras := TierraToy.Piedras.new()
var _polvo := Polvo.new()
var _grieta: ShaderMaterial
var _lotes: Array[MultiMesh] = []
var _bloques: Array[Dictionary] = []

func _ready() -> void:
	_azar.randomize()
	var fase := _azar.randf()*TAU
	var suelo := TierraToy.crear_quad_suelo("Suelo fracturado",2.57*radio,2.57*radio,ImpactoTierraToy.SH_ANILLO,
		{"apertura":0.0,"vida":1.0,"semilla":_azar.randf(),"lados":N,"ancho_borde":0.078,
		"marca_tex":load(ImpactoTierraToy.TEX_MARCA),"marca_peso":0.72,"marca_giro":fase},Vector3.UP*0.022,-2)
	add_child(suelo)
	_grieta = suelo.material_override
	add_child(_piedras)
	_piedras.montar(N*3,false)
	_piedras.suelo_y = 0.0
	add_child(_polvo)
	_polvo.montar(N*3,TierraToy.polvo_params(0.33*radio,1.08*radio,0.71,Vector3.UP*0.32,false))
	for k in FORMAS.size():
		var grupo := TierraToy.crear_mm("Bloques"+str(k),N if k==3 else 4,TierraToy.malla_roca(FORMAS[k]),0.0,0.74)
		add_child(grupo)
		_lotes.append(grupo.multimesh)
	var cam := get_viewport().get_camera_3d()
	var vista := cam.global_basis.z if cam!=null else Vector3.ZERO
	for i in N:
		var a := fase+TAU*i/N+_azar.randf_range(-0.075,0.075)
		var eje := Vector3(cos(a),0,sin(a))
		# La parte próxima de la corona deja visible la cara.
		var frente := smoothstep(0.12,0.85,eje.dot(vista))
		var h := _azar.randf_range(0.57,1.05) if i%2==0 else _azar.randf_range(0.31,0.61)
		_bloque(i%3,i/3,a,_azar.randf_range(0.76,0.88),h*(1.0-0.60*frente),_azar.randf_range(0.41,0.60))
		_bloque(3,i,a+PI/N,_azar.randf_range(0.93,1.02),_azar.randf_range(0.13,0.29),_azar.randf_range(0.19,0.38))

func _bloque(k:int, i:int, a:float, r:float, alto:float, ancho:float) -> void:
	var eje := Vector3(cos(a),0,sin(a))
	var rot := Basis(Vector3.UP.cross(eje),_azar.randf_range(0.13,0.46))*Basis(Vector3.UP,-a+_azar.randf_range(-0.51,0.51))
	var mm := _lotes[k]
	var tr := TierraToy.asentar(mm.mesh,rot,ancho*radio*_azar.randf_range(0.68,0.96),alto*radio,ancho*radio,eje*r*radio)
	var caja: AABB = tr*mm.mesh.get_aabb()
	tr.origin.y -= caja.position.y+0.12*caja.size.y
	mm.set_instance_custom_data(i,Color(_azar.randf(),0,0))
	_bloques.append({"mm":mm,"i":i,"tr":tr,"eje":eje,"alto":caja.size.y,"pie":k==3,
		"inicio":_azar.randf_range(0.015,0.112)+(0.058 if k==3 else 0.0),"baja":_azar.randf_range(0.47,0.66)})

func lanzar() -> void:
	_t = 0.0

func _estallar(eje:Vector3) -> void:
	var tangente := Vector3.UP.cross(eje)
	for j in 2:
		_polvo.emitir(eje*radio*1.03+Vector3.UP*0.10,(eje*_azar.randf_range(1.04,1.88)+tangente*_azar.randf_range(-0.42,0.42))*radio+Vector3.UP*0.24,_azar.randf_range(0.78,1.12),_azar.randf_range(0.84,1.16))
	for j in 3:
		var vel := (eje*_azar.randf_range(0.52,1.58)+tangente*_azar.randf_range(-0.54,0.54)+Vector3.UP*_azar.randf_range(1.84,4.12))*sqrt(radio)
		_piedras.emitir(eje*0.78*radio+Vector3.UP*0.16,vel,_azar.randf_range(0.80,1.06),_azar.randf_range(0.033,0.078)*radio)

func _process(delta:float) -> void:
	var antes := _t
	_t += delta
	_grieta.set_shader_parameter("apertura",smoothstep(0.0,0.17,_t))
	_grieta.set_shader_parameter("vida",1.0-smoothstep(0.66,1.12,_t))
	for d in _bloques:
		var eje: Vector3 = d.eje
		var t: float = _t-d.inicio
		if not d.pie:
			if t>=0.0 and antes<d.inicio:
				_estallar(eje)
			if _t>=d.baja and antes<d.baja:
				_polvo.emitir(eje*radio*1.04+Vector3.UP*0.05,0.67*eje,0.68,0.72)
		var sale := smoothstep(0.0,0.154,t)+0.085*sin(PI*smoothstep(0.09,0.24,t))
		var sube := sale*(1.0-smoothstep(d.baja,d.baja+0.225,_t))
		var tr: Transform3D = d.tr
		if sube<=0.0:
			tr = Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO)
		else:
			tr.origin -= (Vector3.UP*float(d.alto)+eje*radio*0.13)*(1.0-sube)
		d.mm.set_instance_transform(d.i,tr)
	if _t>=1.23:
		queue_free()

