extends Node3D
## Decoración no sólida. Se monta después de medir los muebles originales.
## Los objetos utilizables, sus anclas y los colliders viven en las escenas editables.
const Taller=preload("res://escenas/taller_interiores.gd")
const LINO=preload("res://arte/modelos/ropa_int_teja_lino_marfil_tejido.png")
const ROCA=preload("res://arte/suelo_meshy/empedrado_sumicio_granito.png")
const VETA=preload("res://arte/texturas_madera/corteza_metasequoia_128.jpg")
const OCRE="b88548"
const NOGAL="78422b"
const HIERRO="453831"
const CREMA="f7d89a"

var rng:=RandomNumberGenerator.new()
var materiales:Dictionary={}
var sala:Node3D
var tono:String
var indice:int

static func vestir(raiz:Node3D,id:int) -> void:
	if raiz.has_node("Ambientacion"):
		return
	var arte:=new()
	arte.name="Ambientacion"
	raiz.add_child(arte)
	arte.sala=raiz
	arte.indice=id
	arte.rng.seed=515+id
	arte.tono=["a54027","ad7840","81365d","347065","31504a","883531","305d51","265145","28585a","7d2c38"][id]
	if id<5:
		arte._casa()
	else:
		arte._torre(id-5)
	preload("res://escenas/atrezo_interiores_sumicio.gd").montar(arte,id)
	Taller.montar(arte,id)

static func ambiente(cam:Camera3D) -> void:
	var en:=Environment.new()
	en.background_mode=Environment.BG_COLOR
	en.background_color=Color("11181c")
	en.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color=Color("a7b3c5")
	en.ambient_light_energy=.62
	en.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	en.tonemap_exposure=1.18
	en.glow_enabled=true
	en.glow_intensity=.45
	en.ssao_enabled=true
	en.ssao_radius=.62
	en.ssao_intensity=2.2
	cam.environment=en

func _mat(c:String,t:Texture2D=null,brillo:=false) -> StandardMaterial3D:
	var clave:=[c,t,brillo]
	if not materiales.has(clave):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(c)
		m.roughness=.91
		if t:
			m.albedo_texture=t
			m.uv1_triplanar=true
			m.uv1_world_triplanar=true
			m.uv1_scale=Vector3.ONE*(.19 if t==ROCA else .68)
		if brillo:
			m.emission_enabled=true
			m.emission=Color(c)
			m.emission_energy_multiplier=3.
		materiales[clave]=m
	return materiales[clave]

func _pieza(geo:Mesh,p:Vector3,mat:Material) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=geo
	m.material_override=mat
	m.position=p
	add_child(m)
	return m

func _caja(p:Vector3,tam:Vector3,c:String,tex:Texture2D=null,giro:=0.) -> MeshInstance3D:
	var b:=BoxMesh.new()
	b.size=tam
	var m:=_pieza(b,p,_mat(c,tex))
	m.rotation.y=giro
	return m

func _bola(p:Vector3,tam:Vector3,c:String,brillo:=false) -> MeshInstance3D:
	var b:=SphereMesh.new()
	b.radial_segments=10
	b.rings=5
	var mi:=_pieza(b,p,_mat(c,null,brillo))
	mi.scale=tam
	return mi

func _palo(a:Vector3,b:Vector3,r:float,c:String,tex:Texture2D=null) -> MeshInstance3D:
	var palo:=CylinderMesh.new()
	palo.radial_segments=9
	palo.bottom_radius=r
	palo.top_radius=r*.94
	palo.height=a.distance_to(b)
	var mi:=_pieza(palo,(a+b)*.5,_mat(c,tex))
	mi.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return mi

func _luz(p:Vector3,c:String,e:float,radio:float) -> void:
	var luz:=OmniLight3D.new()
	luz.light_color=Color(c)
	luz.light_energy=e
	luz.omni_range=radio
	luz.omni_attenuation=1.15
	luz.position=p
	add_child(luz)

func _vela(p:Vector3,h:=.25,energia:=1.25) -> void:
	_palo(p,p+Vector3.UP*.055,.12,HIERRO)
	_palo(p+Vector3.UP*.045,p+Vector3.UP*h,.058,CREMA)
	_bola(p+Vector3.UP*(h+.062),Vector3(.073,.135,.073),"ffcb63",true)
	_luz(p+Vector3.UP*(h+.19),"ffbb76",energia,1.8)

func _lampara(p:Vector3) -> void:
	Taller.pieza(self,"Farol",p-Vector3.UP*.291,Vector3(0,.697,0))
	_luz(p+Vector3(0,-.17,.23),"ffc282",1.71,3.35)

func _alfombra(p:Vector3,an:float,fo:float,c:String) -> void:
	_caja(p,Vector3(an,.017,fo),c,LINO)
	for lado in [-1,1]:
		for margen in [.065,.13]:
			_caja(p+Vector3(0,.012,(fo*.5-margen)*lado),Vector3(an-.06,.005,.028),CREMA,LINO)
		_caja(p+Vector3((an*.5-.07)*lado,.012,0),Vector3(.036,.005,fo-.07),OCRE,LINO)
		for j in range(13):
			_caja(p+Vector3((j-6)*an/14.,0,fo*.5*lado),Vector3(.027,.011,.13),CREMA,LINO)
	var r:=minf(an,fo)*.147
	for j in [-1,0,1]:
		var centro:=p+Vector3(an*.254*j,.012,0)
		var lado:float=r*(1. if j==0 else .58)
		for giro in [0.,PI*.25]:
			_caja(centro+Vector3.UP*giro*.002,Vector3(lado,.007,lado),OCRE,LINO,giro)
		_caja(centro+Vector3.UP*.006,Vector3(lado*.65,.006,lado*.65),c,LINO,.785)
		_caja(centro+Vector3.UP*.011,Vector3(lado*.34,.006,lado*.34),CREMA,LINO,.785)

func _altura(path:String) -> Vector3:
	var mi:=sala.get_node(path) as MeshInstance3D
	var caja:AABB=(sala.global_transform.affine_inverse()*mi.global_transform)*mi.get_aabb()
	return Vector3(caja.get_center().x,caja.end.y,caja.get_center().z)

func _barro(p:Vector3,h:float,c:String) -> void:
	var modelo:="Elixir" if c in ["4a856c","49736b","638064"] and h<.47 else "Jarra"
	Taller.pieza(self,modelo,p,Vector3(0,h,0),sin(p.x+p.z)*.58)

func _ramo(p:Vector3,h:float,col:String) -> void:
	_palo(p,p-Vector3.UP*h,.014,"a29751")
	for j in 8:
		var a:=j*2.39
		var m:=_bola(p+Vector3(cos(a)*.075,-h*(.41+.06*j),sin(a)*.075),Vector3(.092,.25,.087),col if j%3 else "788646")
		m.rotation.z=cos(a)*.52

func _libros(p:Vector3,n:int,alto:float) -> void:
	var colores:=["784230","4a5943","924435","86602e","325058","683441"]
	for j in n:
		var h:=alto*rng.randf_range(.62,1.)
		var pie:=p+Vector3(.129*j,0,rng.randf_range(-.025,.025))
		_caja(pie+Vector3.UP*h*.5,Vector3(.115,h,.21),colores[rng.randi_range(0,5)])
		_caja(pie+Vector3(0,h*.72,.11),Vector3(.105,.025,.014),OCRE)

func _balda(p:Vector3,an:float,libros:bool) -> void:
	_caja(p,Vector3(an,.085,.38),"bb895d",VETA)
	if libros:
		_libros(p+Vector3(-an*.5+.1,.05,0),int((an-.1)/.129),.42)
	else:
		for i in int(an/.35):
			_barro(p+Vector3(-an*.5+.19+i*.35,.05,0),rng.randf_range(.23,.45),["a15438","ac8753","49736b","724536"][i%4])

func _enredadera(p:Vector3,longitud:float) -> void:
	for i in 3:
		var q:=p+Vector3(i*.15,0,0)
		var n:=int(longitud/.127)-i*2
		for j in n:
			var v:=q+Vector3(.066*sin(j*1.35),-.12,.015)
			_palo(q,v,.014,"455132")
			var hoja:=_bola(v+Vector3(.056*(-1 if j%2 else 1),0,0),Vector3(.119,.21,.062),["558443","788c42","a3a344"][j%3])
			hoja.rotation.z=.83 if j%2 else -.83
			q=v

func _brasas(p:Vector3,radio:float) -> void:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex(){
	float punta=smoothstep(.15,.83,1.-UV.y);
	float t=TIME*4.+MODEL_MATRIX[3].x*13.;
	VERTEX.x+=punta*.12*sin(t+UV.y*4.);
	VERTEX.y*=1.+.21*sin(t*1.73);
}
void fragment(){
	ALBEDO=mix(vec3(1.,.11,.009),vec3(1.,.84,.22),smoothstep(.2,.82,UV.y))*2.4;
}
"""
	for i in 5:
		var b:=CylinderMesh.new()
		b.top_radius=.005
		b.bottom_radius=.11*radio
		b.height=(.36+.19*sin(i*2.7))*radio
		b.radial_segments=7
		var m:=_pieza(b,p+Vector3(.126*cos(i*2.3)*radio,b.height*.5,.1*sin(i*2.3)*radio),mat)
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _estante_lateral(lado:int,botica:bool) -> void:
	# Los estantes quedan adosados al borde interior del muro curvo.
	for j in 3:
		var a:=lado*(1.55+j*.25)
		if not botica and j==1:
			Taller.pieza(self,"Librero",Vector3(sin(a)*4.65,.012,-cos(a)*4.65),Vector3(1.195,1.66,.47),-a)
			continue
		var d:=Vector3(sin(a),0,-cos(a))
		var der:=Vector3(cos(a),0,sin(a))
		_caja(d*4.86+Vector3.UP*.85,Vector3(1.19,1.58,.12),"805134",VETA,-a)
		for y in [.29,.84,1.38]:
			_caja(d*4.68+Vector3.UP*y,Vector3(1.15,.084,.41),"a7754a",VETA,-a)
			for k in [-1,0,1]:
				var p:Vector3=d*4.64+der*.34*k+Vector3.UP*(y+.047)
				if botica:
					_barro(p,.29+rng.randf_range(0,.15),["4a856c","864135","e5b263","a55c37"][rng.randi_range(0,3)])
				else:
					_caja(p+Vector3.UP*.14,Vector3(.29,.27,.25),"804731",VETA,-a)
					_caja(p+Vector3.UP*.25,Vector3(.32,.038,.27),OCRE,null,-a)
	_lampara(Vector3(lado*4.17,1.39,1.49))

func _sombra(p:Vector3,an:float,fo:float) -> void:
	var plano:=PlaneMesh.new()
	plano.size=Vector2(an,fo)
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
	vec2 q=(UV-.5)*2.;
	ALBEDO=vec3(.014,.007,.004);
	ALPHA=.62*(1.-smoothstep(.12,1.,dot(q,q)));
}
"""
	var m:=_pieza(plano,p,mat)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _casa() -> void:
	sala.get_node("Rotulos").hide()
	for n in sala.find_children("*","Label3D",true,false):
		if n.name=="Nombre":
			n.pixel_size=.005
			n.outline_size=7
	ambiente(sala.camara)
	if indice<3:
		_brasas(Vector3(-1.68,.56,-2.75),1.04)
		_sombra(Vector3(-1.68,.345,-2.75),2.02,1.85)
		_sombra(Vector3(2.62,.028,1.07),2.,1.16)
		_sombra(Vector3(-2.56,.027,2.),3.,3.4)
	else:
		_estante_lateral(-1,indice==3)
		_estante_lateral(1,indice==3)
		_sombra(Vector3(-2.33,.028,-.22),3.51,1.64)
	# Dejar el pasillo hacia el Ástrago libre de carteles y muebles.
	for i in 6:
		_caja(Vector3((i%2-.5)*.51,.028,3.98-(i/2)*.34),Vector3(.5,.034,.33),"b5a48b",ROCA,.035*sin(i))
	# El anillo de granito sigue el muro. Los cabios y la paja quedan en el lado norte del corte.
	for i in range(-10,11):
		var a:=i*.142
		var d:=Vector3(sin(a),0,-cos(a))
		var altura:=clampf(2.6-absf(a)*.89,.8,2.4)
		var piedra:=_caja(d*5.03+Vector3.UP*(altura*.5),Vector3(.744,altura,.31),"afa998",ROCA,-a)
		piedra.rotation.y=-a
		if i%3==0:
			_palo(d*4.77,d*4.77+Vector3.UP*(altura+.18),.109,"bc9268",VETA)
			_palo(d*4.77+Vector3.UP*(altura-.05),d*4.22+Vector3.UP*(altura+.48),.094,"b58655",VETA)
		var otro:=Vector3(sin(a+.145),0,-cos(a+.145))
		_palo(d*4.84+Vector3.UP*altura,otro*4.84+Vector3.UP*(clampf(2.6-absf(a+.145)*.89,.8,2.4)),.115,"c19160",VETA)
		for j in 6:
			var dir:=d.lerp(otro,j/6.)
			_palo(dir*5.19+Vector3.UP*(altura+rng.randf_range(-.11,.04)),dir*4.47+Vector3.UP*(altura+.43),.103,["a2733b","926238","81582c"][j%3])
	for lado in [-1,1]:
		_palo(Vector3(lado*.95,0,4.79),Vector3(lado*.95,.83,4.79),.14,"b27e4e",VETA)
		_lampara(Vector3(lado*.95,.94,4.78))
	for i in 4:
		_caja(Vector3(0,.026,4.91-i*.35),Vector3(1.48,.04,.32),"cebe9d",ROCA,rng.randf_range(-.047,.047))
	_luz(Vector3(0,2.46,3.8),"b0d8ff",2.4,5.)
	_luz(Vector3(.28,3.62,-.75),"ffe1ac",2.62,7.9)
	_lampara(Vector3(-3.97,1.43,-2.14))
	if indice<3:
		_luz(Vector3(-1.68,.78 if indice==0 else 1.14,-2.75),"ff8b31",3.9,3.65)
		_luz(Vector3(2.36,1.18,2.35),"ffc577",1.33,2.22)
		# La tapa conserva su pivote y su movimiento original.
		_alfombra(_altura("Cofre/Cuerpo")*Vector3(1,0,1)+Vector3.UP*.032,1.45,1.46,tono)
		for j in 5:
			_ramo(Vector3(-2.78+j*.26,1.95,-3.62-j*.146),.47+.1*(j%3),"b57437" if indice!=2 else "aa678e")
	match indice:
		0:
			_brasas(Vector3(2.22,.47,-2.94),.65)
			_luz(Vector3(2.11,1.02,-2.65),"ff8539",1.17,2.7)
			_bola(Vector3(2.27,.56,-2.99),Vector3(.46,.19,.15),"ff8733",true)
			_alfombra(Vector3(.03,.349,-1.81),1.51,.81,tono)
			_balda(Vector3(.22,1.43,-4.55),1.87,false)
			for i in 9:
				_palo(Vector3(3.47,.38+.13*(i/3),-1.6+i%3*.15),Vector3(3.96,.38+.13*(i/3),-1.6+i%3*.15),.081,"bd8954",VETA)
		1:
			# Heno acumulado en el pesebre y bajo la cerca, sin cruzar la vía de salida.
			for i in 148:
				var p:=Vector3(rng.randf_range(-3.92,-1.48),.036,rng.randf_range(.62,2.88))
				if p.length()<4.25:
					_caja(p,Vector3(.027,.016,rng.randf_range(.17,.52)),["cb9a49","e3b45e","9f7144"][i%3],null,rng.randf_range(-PI,PI))
			_alfombra(Vector3(.33,.349,-1.69),1.81,.92,tono)
			_luz(Vector3(-2.57,2.08,1.85),"ffc97c",2.05,3.65)
			_luz(Vector3(2.,2.,-3.1),"a0ccff",1.65,3.9)
		2:
			_alfombra(Vector3(.1,.349,-1.87),1.98,1.27,tono)
			var colores:=["a53c39","c27648","44716e","893b63","e8ca85","576080"]
			_palo(Vector3(.36,1.98,-4.36),Vector3(2.59,1.98,-3.64),.064,NOGAL)
			for i in 6:
				var p:=Vector3(.53+i*.377,1.98,-4.3+i*.122)
				_bola(p-Vector3.UP*.48,Vector3(.28,1.+.23*sin(i*1.6),.26),colores[i])
				_caja(p-Vector3.UP*.33,Vector3(.29,.048,.28),CREMA,LINO)
			_luz(Vector3(2.38,2.28,-2.4),"ffd3b3",2.9,3.8)
		3:
			# La tarima antigua de la tienda flotaba por encima de los pies y del umbral.
			for loseta in sala.get_node("Suelo").get_children():
				if loseta.position.z>-.95 and loseta.position.y>.3:
					loseta.hide()
				elif loseta.position.y<0:
					loseta.material_override=sala.get_node("Suelo/Loseta8").material_override
			_alfombra(Vector3(0,.053,1.36),1.67,2.7,tono)
			_sombra(Vector3(2.31,.346,-2.77),2.24,1.56)
			_vela(_altura("Sintesis/MesaSintesis")+Vector3(-.4,0,-.21),.2)
			for j in 9:
				_ramo(Vector3(.35+j*.277,2.04,-4.45+j*.114),rng.randf_range(.57,1.03),["8d9f41","a381b7","ce9b3b"][j%3])
			var mostrador_real:=sala.get_node("Mostrador/Mostrador") as MeshInstance3D
			mostrador_real.position.z=sala.get_node("Mostrador/SolidoCaja").position.z
			var tablero:=_altura("Mostrador/Mostrador")
			_vela(tablero+Vector3(.70,0,.06),.25,.34)
			_luz(Vector3(2.3,1.72,-2.51),"78f1cc",2.55,3.12)
			_luz(Vector3(-2.15,2.,-2.6),"ffd784",2.3,3.58)
			_lampara(Vector3(3.66,1.63,-2.47))
			_enredadera(Vector3(3.33,2.02,-3.12),1.42)
		4:
			_brasas(Vector3(2.14,.55,-1.45),.92)
			_alfombra(Vector3(-.35,.034,1.16),2.43,2.05,tono)
			_alfombra(Vector3(-1.91,.355,-1.91),2.58,1.46,tono)
			_luz(Vector3(-2.28,1.84,-1.9),"ffb359",2.47,3.7)
			_luz(Vector3(2.65,1.55,-1.52),"f49440",2.17,3.)
			_luz(Vector3(1.6,2.1,2.23),"79c4aa",1.45,3.35)
			_lampara(Vector3(.06,1.69,-3.38))
			_vela(Vector3(-2.995,1.158,-1.48),.17,.54)

# Ventanas en el propio muro. El valle es una sucesión de siluetas a distinta profundidad.
const PAISAJE="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 cielo: source_color;
uniform vec3 horizonte: source_color;
uniform float semilla;
uniform bool noche;
uniform bool astro;
float perfil(float x){
	return sin(6.7*x)*.09+sin(x*15.3)*.043+sin(28.*x)*.021+sin(x*83.)*.01;
}
void fragment(){
	vec2 p=vec2(UV.x,1.-UV.y);
	if(p.y>.62 && length(vec2((p.x-.5)*.76,p.y-.62))>.38){discard;}
	vec3 c=mix(horizonte,cielo,smoothstep(.32,1.,p.y));
	vec2 sol=vec2((p.x-.6)*.76,p.y-.74);
	if(astro)c+=vec3(.75,.71,.46)*(1.-smoothstep(.059,.066,length(sol)));
	for(int j=0;j<4;j++){
		float i=float(j);
		float y=.6-.108*i+perfil(p.x*.62+semilla+i*7.9);
		vec3 roca=mix(horizonte,vec3(.014,.054,.083),.36+.2*i);
		c=mix(c,roca+(horizonte*.17*(1.-smoothstep(.0,.13,y-p.y))),1.-smoothstep(y,y+.009,p.y));
	}
	ALBEDO=c*(noche?1.08:.81);
}
"""
func _arco(x:float,n:int) -> void:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=PAISAJE
	mat.set_shader_parameter("cielo",Color(["82b7da","484068","75a4bd","1e2954","875274"][n]))
	mat.set_shader_parameter("horizonte",Color(["fff0c8","f1a05b","d3e8cd","597bb1","ffad63"][n]))
	mat.set_shader_parameter("semilla",x)
	mat.set_shader_parameter("noche",n==3)
	mat.set_shader_parameter("astro",x<0.)
	var q:=QuadMesh.new()
	q.size=Vector2(1.58,2.1)
	_pieza(q,Vector3(x,1.73,-5.56),mat)
	for lado in [-1,1]:
		for j in 4:
			_caja(Vector3(x+lado*.886, .76+.35*j,-5.55),Vector3(.23,.338,.28),"c9b799",ROCA)
	for j in 11:
		var a:=PI*(j+.5)/11.
		_caja(Vector3(x+.885*cos(a),1.982+.885*sin(a),-5.55),Vector3(.249,.229,.31),"cebda7",ROCA).rotation.z=a-PI*.5
	_caja(Vector3(x,.63,-5.47),Vector3(2.07,.145,.45),"bfaf95",ROCA)
	_caja(Vector3(x,1.44,-5.52),Vector3(.042,1.58,.04),HIERRO)
	_caja(Vector3(x,1.94,-5.52),Vector3(1.56,.04,.04),HIERRO)
	for lado in [-1,1]:
		_caja(Vector3(x+lado*.19,2.132,-5.493),Vector3(.038,.554,.044),"88552b").rotation.z=lado*.785
		_caja(Vector3(x+lado*.19,1.748,-5.493),Vector3(.038,.554,.044),"88552b").rotation.z=-lado*.785
	_caja(Vector3(x,1.94,-5.465),Vector3(.148,.148,.055),"c1823c").rotation.z=.785
	_caja(Vector3(x,1.94,-5.424),Vector3(.096,.096,.033),"236652").rotation.z=.785
	_luz(Vector3(x,2.37,-4.75),["fff0cd","ff9955","abedce","839fff","ff9466"][n],2.,4.2)

func _torre(n:int) -> void:
	# La huella y las dos direcciones de las escaleras siguen siendo las de cada planta.
	var haz:=sala.get_node("HuecoCentral").find_child("Haz",true,false) as MeshInstance3D
	if haz!=null:
		var columna:=haz.get_active_material(0).duplicate() as ShaderMaterial
		columna.set_shader_parameter("intensidad",.085 if n==4 else .145)
		haz.set_surface_override_material(0,columna)
	for l in sala.find_children("*","OmniLight3D",true,false):
		l.light_energy*=.55
	for nodo in ["VentanaBalcon","Vestido/estandarte_trisquel"]:
		if sala.has_node(nodo):
			sala.get_node(nodo).hide()
	for j in [-1,1]:
		_sombra(Vector3(4.6*j,.039,-4.41),2.5,2.15)
		_sombra(Vector3(2.4*j,.039,-3.3),2.5,2.)
	var color_piedra:String=["b9b499","978571","9eac9a","8893a7","ab8892"][n]
	for pared in sala.get_node("Muros").get_children():
		if pared is MeshInstance3D and not pared.name.begins_with("Pilar"):
			pared.material_override=_mat(color_piedra,ROCA)
	_caja(Vector3(0,2.55,-5.91),Vector3(11.9,1.16,.33),color_piedra,ROCA)
	_caja(Vector3(0,3.11,-5.7),Vector3(11.74,.19,.38),"aa7346",VETA)
	for x in [-5.64,-3.39,-.93,1.72,4.14,5.64]:
		_caja(Vector3(x,1.55,-5.62),Vector3(.185,3.15,.22),"96673e",VETA)
		_caja(Vector3(x,.31,-5.59),Vector3(.35,.62,.34),"85776b",ROCA)
		_caja(Vector3(x,2.94,-5.56),Vector3(.38,.17,.36),OCRE,VETA)
	for lado in [-1,1]:
		var x:float=lado*5.77
		_caja(Vector3(x,1.98,0),Vector3(.34,.135,11.74),"94643c",VETA)
		for z in [-4.6,-2.36,2.69,4.9]:
			_caja(Vector3(x,1.,z),Vector3(.22,2.,.19),"a47346",VETA)
		_lampara(Vector3(x*.945,1.35,3.06))
		_lampara(Vector3(x*.945,1.47,-2.31))
		_enredadera(Vector3(x*.92,2.9,-5.29),1.85)
	_arco(-2.07,n)
	if n in [0,2,4]:
		_arco(2.91,n)
	if n==0:
		_arco(.4,n)
	for nombre in ["Subida","Bajada"]:
		if not sala.has_node(nombre):
			continue
		var pie:Vector3=sala.to_local(sala.get_node(nombre+"/Inicio").global_position)
		var lado:float=signf(pie.x)
		_lampara(pie+Vector3(.84*lado,.85,0))
		_palo(pie+Vector3(.84*lado,0,0),pie+Vector3(.84*lado,.76,0),.062,NOGAL)
		_luz(pie+Vector3(0,1.16,.33),"ffda8b",.73,2.4)
	_luz(Vector3(0,3.85,1.3),["ffdfb0","e4b587","b5e0cb","8aacf8","e4b1b8"][n],3.05,9.)
	match n:
		0:
			_luz(Vector3(.6,2.6,-3.2),"ffda93",2.11,4.8)
			Taller.pieza(self,"Librero",Vector3(-4.51,.03,-5.43),Vector3(1.724,2.38,.473))
			_enredadera(Vector3(-1.5,3.04,-5.25),1.13)
			_enredadera(Vector3(3.43,3.04,-5.25),1.48)
			_alfombra(Vector3(0,.056,2.56),1.46,1.55,tono)
		1:
			for j in 5:
				var suf:="" if j==0 else str(j+1)
				var p:=_altura("Muebles/Puesto"+str(j+1)+"/Pupitre"+suf)
				p.y=.527
				_vela(p+Vector3(-.224,0,-.154),.156+j*.011,.6)
			Taller.pieza(self,"Librero",Vector3(2.88,.029,-5.43),Vector3(1.92,2.44,.5))
			for j in 6:
				_ramo(Vector3(-5.+.24*j,1.89,-5.45),.8+(j%3)*.17,"859252")
			_luz(Vector3(.335,1.813,-3.53),"ffdcad",.528,2.62)
		2:
			for x in [-4.36,.41,4.86]:
				Taller.pieza(self,"Librero",Vector3(x,.029,-5.43),Vector3(1.344 if x>4 else 1.916,2.854,.511))
			for x in [-3.26,-1.23,1.63,3.91]:
				_enredadera(Vector3(x,3.05,-5.2),rng.randf_range(1.11,2.28))
			var archivo:=sala.get_node("Estanteria/ArmarioMapas") as Node3D
			_luz(sala.to_local(archivo.global_position)+Vector3(-.55,1.5,.4),"e9ca79",1.7,2.78)
			_luz(Vector3(-1.1,2.23,-3.3),"ffe2a6",1.98,3.46)
		3:
			_luz(Vector3(-2.1,1.84,-4.2),"90aeff",1.94,3.35)
			_luz(Vector3(-2.,1.62,4.06),"ffc37a",2.2,2.8)
			_luz(Vector3(2.,2.,-3.48),"8faaff",1.15,4.1)
			_luz(Vector3(1.58,2.02,4.01),"91b9ff",1.67,4.52)
			for x in [-3.34,.27,4.1]:
				_lampara(Vector3(x,1.44,-5.33))
			_alfombra(Vector3(-2.25,.056,3.37),1.39,.8,"27605b")
			for j in 3:
				_caja(Vector3(.95+.22*j,1.62,-5.44),Vector3(.24,.91,.16),"4e6d5e",LINO).rotation.z=(j-1)*.14
			_balda(Vector3(.36,2.18,-5.46),1.64,true)
		4:
			_luz(Vector3(.18,2.,-3.29),"ffdaaa",.81,4.18)
			Taller.pieza(self,"Librero",Vector3(-4.42,.03,-5.41),Vector3(1.842,2.8,.51))
			for x in [-.94,1.64]:
				_lampara(Vector3(x,1.71,-5.31))
			for j in 5:
				_palo(Vector3(1.02+j*.112,1.,-5.41),Vector3(1.02+j*.112,2.83,-5.41),.085,"70283c",LINO)
			_enredadera(Vector3(3.82,3.,-5.34),1.21)
			_alfombra(Vector3(0,.06,2.89),2.5,2.28,tono)
