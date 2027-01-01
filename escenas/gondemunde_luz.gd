extends Node3D
## Luz de Gondemunde. Las aperturas altas iluminan la galería y el sol
## atraviesa el follaje del claustro. Las transiciones dependen de la posición.
var cielo:Environment
var sol:DirectionalLight3D
var faroles:Array[OmniLight3D]=[]
var relleno:OmniLight3D
var tiempo:=0.

func _luz(p:Vector3,color:String,energia:float,radio:float)->OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=p
	l.light_color=Color(color)
	l.light_energy=energia
	l.omni_range=radio
	l.light_volumetric_fog_energy=.12
	l.light_specular=.46
	add_child(l)
	return l

func _bruma(p:Vector3,tam:Vector3,densidad:float):
	var zona:=FogVolume.new()
	var niebla:=FogMaterial.new()
	niebla.density=densidad
	niebla.albedo=Color("f7ead0")
	niebla.edge_fade=.24
	zona.material=niebla
	zona.size=tam
	zona.position=p
	add_child(zona)

func _filtro():
	# Máscara solar a la altura de las copas. El centro del camino de carros queda al sol.
	var copa:=MeshInstance3D.new()
	var plano:=PlaneMesh.new()
	plano.size=Vector2(15,17)
	copa.mesh=plano
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
	render_mode cull_disabled;
	"""+preload("res://presentacion/ruinas_rebote.gd").PATINA+"""
	void fragment(){
		vec2 p=(UV-.5)*vec2(15.,17.);
		float borde=abs(p.x+.33*p.y)+.23*abs(p.y);
		float ramas=mancha_roca(vec3(p*1.03,1.3))*.41+mancha_roca(vec3(p*3.1,3.8))*.35+mancha_roca(vec3(p*8.6,2.1))*.24;
		if(ramas < mix(.782,.452,smoothstep(.52,6.3,borde))) discard;
	}"""
	copa.material_override=mat
	copa.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var rayo:=-sol.basis.z
	copa.position=Vector3(.18,0,9.78)-rayo*absf(9.75/rayo.y)
	add_child(copa)

func preparar(env:Environment,dia:DirectionalLight3D):
	cielo=env
	sol=dia
	cielo.volumetric_fog_enabled=true
	cielo.volumetric_fog_density=0.
	cielo.volumetric_fog_length=30.
	cielo.volumetric_fog_detail_spread=1.48
	cielo.volumetric_fog_ambient_inject=.056
	cielo.volumetric_fog_anisotropy=.34
	cielo.volumetric_fog_temporal_reprojection_enabled=false
	cielo.volumetric_fog_sky_affect=0.
	cielo.ssao_intensity=3.65
	cielo.ssao_radius=.85
	sol.shadow_blur=1.3
	sol.light_volumetric_fog_energy=2.15
	_bruma(Vector3(0,3.1,-13),Vector3(5.85,7.3,17.4),.016)
	_bruma(Vector3(0,4.2,-28),Vector3(14.,10.,14.),.009)
	_filtro()
	_bruma(Vector3(0,3.05,9.24),Vector3(10.,7.3,16.),.0045)
	_polvo(Vector3(-2.,4.75,14.),Vector3(1.,.51,9.6),2.6,98)
	var reja:=_textura(true)
	var hojas:=_textura(false)
	for j in 5:
		var z:float=-6.93-j*3.13
		_luz(Vector3(-2.15,4.57,z),"ffecbb",.86,3.12)
		if j in [0,2,3]:
			var origen:=Vector3(-2.25,4.28,z)
			var centro:=Vector3(.28+.26*sin(j*4.),.024,z-1.42+.135*cos(j))
			_haz(origen,centro,reja,21.5+sin(j)*2.,10.4 if j!=3 else 6.4,7.1,2.76)
			_polvo(origen,centro,.71,47)
		if j in [1,3]:
			for lado in [-1,1]:
				var luz:=_luz(Vector3(lado*1.88,2.15,z+1.24),"ff9d49",2.26,3.85)
				faroles.append(luz)
	_haz(Vector3(-3.87,8.42,-24.71),Vector3(-.26,0.,-27.85),hojas,31.,8.35,15.4,1.28)
	_haz(Vector3(-2.97,7.23,-27.1),Vector3(.32,1.2,-34.53),hojas,25.,6.7,13.4,.45)
	_polvo(Vector3(-2.9,6.54,-25.21),Vector3(.18,.82,-28.11),3.05,184)
	# Luz rebotada de la calle y la salida, sin despejar el techo.
	_luz(Vector3(.15,2.14,-5.43),"ffdfa1",1.14,4.25)
	_luz(Vector3(0,2.16,-21.57),"ffdd98",2.42,5.1)
	_luz(Vector3(.2,.82,-28.1),"93c7bc",.38,1.86)
	_luz(Vector3(1.76,2.19,-29.44),"ffdc90",1.38,4.25)
	_luz(Vector3(-1.44,2.84,-32.37),"ffce80",1.7,4.1)
	relleno=_luz(Vector3.ZERO,"ffedc9",0.,2.52)
	relleno.light_volumetric_fog_energy=0.
	relleno.light_specular=0.

func seguir(p:Vector3,galeria:float):
	var patio:=smoothstep(19.8,24.3,-p.z)
	var entrada:=smoothstep(1.,6.,-p.z)
	var calle:=1.-smoothstep(15.,22.,p.z)
	cielo.ambient_light_color=Color("bccdd3").lerp(Color("a4bfd0"),calle).lerp(Color("88aacf"),entrada)
	cielo.ambient_light_energy=lerpf(.44-.09*calle,.168,galeria)-.11*patio
	cielo.fog_density=lerpf(.0054-.0014*calle,.0017,entrada)
	cielo.fog_light_color=Color("c4bd9f").lerp(Color("b4a083"),entrada)
	sol.light_color=Color("ffdaa0").lerp(Color("ffcf89"),entrada)
	sol.light_energy=1.87+.28*calle+.67*galeria+.17*patio
	relleno.position=p+Vector3(.16,1.54,.59)
	relleno.light_energy=.34*galeria+.12*patio

func _process(delta):
	tiempo+=delta
	for j in faroles.size():
		var f:=tiempo+j*1.71
		faroles[j].light_energy=1.82+.084*sin(4.4*f)+.043*sin(8.13*f)

# Proyecciones en el espacio de cada ventana y del hueco entre las copas.
func _textura(barrotes:bool)->Texture2D:
	var im:=Image.create(256,256,false,Image.FORMAT_RGBA8)
	var ruido:=FastNoiseLite.new()
	ruido.seed=711
	ruido.frequency=.036
	ruido.fractal_octaves=4
	for y in 256:
		for x in 256:
			var p:=Vector2(x-127.5,y-127.5)/128.
			var luz:float
			if barrotes:
				var marco:=(1.-smoothstep(.365,.425,absf(p.x)))*(1.-smoothstep(.655,.748,absf(p.y)))
				var hueco:=smoothstep(.009,.034,absf(fposmod(p.x+.096,.192)-.096))
				luz=marco*(.13+.87*hueco)*(.82+.21*ruido.get_noise_2d(x,y))
			else:
				var claro:=ruido.get_noise_2d(x,y)+.57-.54*p.length()
				luz=(.21+.79*smoothstep(-.19,.47,claro))*(1.-smoothstep(.69,.975,p.length()))
			im.set_pixel(x,y,Color(luz,luz,luz))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _haz(origen:Vector3,destino:Vector3,mapa:Texture2D,apertura:float,energia:float,radio:float,velo:float):
	var haz:=SpotLight3D.new()
	haz.position=origen
	haz.light_color=Color("ffdaa2")
	haz.light_energy=energia
	haz.light_volumetric_fog_energy=velo
	haz.light_specular=.8
	haz.spot_angle=apertura
	haz.spot_angle_attenuation=.42
	haz.spot_range=radio
	haz.spot_attenuation=.52
	haz.shadow_enabled=true
	haz.shadow_blur=1.7
	haz.light_projector=mapa
	add_child(haz)
	haz.look_at(destino,Vector3.UP)

func _polvo(a:Vector3,b:Vector3,radio:float,cantidad:int):
	var puntos:=MultiMeshInstance3D.new()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	var geo:=QuadMesh.new()
	geo.size=Vector2.ONE*.022
	mm.mesh=geo
	mm.instance_count=cantidad
	var azar:=RandomNumberGenerator.new()
	azar.seed=245+abs(roundi(a.z*43))
	for j in cantidad:
		var sitio:=a.lerp(b,azar.randf())+Vector3(azar.randf_range(-radio,radio),0.,azar.randf_range(-radio,radio))
		mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,sitio))
	puntos.multimesh=mm
	puntos.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var motas:=ShaderMaterial.new()
	motas.shader=Shader.new()
	motas.shader.code="""shader_type spatial;
	render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
	varying float brillo;
	void vertex(){
		float k=float(INSTANCE_ID)*1.47;
		vec4 p=MODEL_MATRIX[3];
		p.xyz+=vec3(cos(k+TIME*.48)*.17,sin(k+TIME*.63)*.2,sin(k+TIME*.22)*.16);
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],p);
		brillo=.34+.32*sin(k*7.+TIME*1.13);
	}
	void fragment(){
		ALBEDO=vec3(1.,.73,.34);
		ALPHA=brillo*(1.-smoothstep(.04,.5,length(UV-.5)));
	}"""
	puntos.material_override=motas
	add_child(puntos)

