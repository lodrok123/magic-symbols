extends RefCounted
## Superficies agrupadas por recinto. UV sigue la fibra del tablón o el eje
## de la rama. UV2 distingue el material y cuánto se ha expuesto cada arista.
const Talla=preload("res://escenas/gondemunde_canteria.gd")
const ROBLE=0
const FORJA=1
const BRONCE=2
const CORTEZA=3
const ASCUA=4
const METAL:=Color(.076,.084,.093)
const COBRE:=Color(.38,.181,.052)
const SOMBRA:=Color(.021,.017,.013)
const CODIGO:="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 mundo;
varying vec3 fibra;
uniform bool rotor=false;
uniform sampler2D madera : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D corteza : source_color,repeat_enable,filter_linear_mipmap;
void vertex(){fibra=VERTEX;mundo=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
"""+preload("res://presentacion/ruinas_rebote.gd").PATINA+"""
void fragment(){
	vec3 p=rotor?fibra:mundo;
	vec3 n=normalize(NORMAL);
	float clase=UV2.x;
	float canto=UV2.y;
	float parche=mancha_roca(p*3.1);
	float sal=mancha_roca(p*32.+parche);
	float polvo=mancha_roca(p*109.);
	float humedad=1.-smoothstep(.06,.68,mundo.y+.13*(parche-.5));
	float alto=0.;
	ALBEDO=COLOR.rgb;
	if(clase<.5 || (clase>2.5 && clase<3.5)){
		vec2 q=UV;
		q.x+=.016*sin(q.y*5.+q.x*6.)+.012*parche;
		// Nudos desplazados por tabla y fibra curvada en torno al duramen.
		vec2 celda=floor(q*vec2(2.4,.79));
		vec2 centro=vec2(.31,.28)+vec2(.38,.44)*mancha_roca(vec3(celda,3.8));
		vec2 local=(fract(q*vec2(2.4,.79))-centro)*vec2(1.,1.62);
		float radio=length(local);
		float nudo=(1.-smoothstep(.026,.19,radio))*step(.42,mancha_roca(vec3(celda,9.3)));
		q.x+=local.x*nudo*.37;
		float beta=mancha_roca(vec3(q*vec2(23.,2.2),.4));
		float hilo=mancha_roca(vec3(q*vec2(89.,5.)+beta,.81));
		float poro=smoothstep(.57,.84,hilo*.59+beta*.41);
		float textura=texture(madera,vec2(q.x*.62,q.y*.59)).r;
		float veta=texture(corteza,q*vec2(1.48,.76)).r;
		float superficie=clase>2.5?veta*3.:textura*.73+veta*.88;
		float gris=smoothstep(.41,.89,.54*parche+.35*beta+.27*canto);
		ALBEDO=mix(COLOR.rgb,vec3(.23,.18,.118),gris*.52);
		ALBEDO*=clamp(.38+superficie*.52+.53*beta+.24*hilo-.64*poro+.24*canto,.29,1.52);
		ALBEDO=mix(ALBEDO,vec3(.037,.049,.016),humedad*(.33+.36*parche));
		float anillos=.5+.5*cos(radio*196.+parche*4.);
		float fisura=smoothstep(.71,.81,mancha_roca(vec3(q*vec2(148.,3.7),.76)+beta*.46));
		float desgaste=smoothstep(.4,.83,.44*parche+.37*sal+.28*canto);
		ALBEDO=mix(ALBEDO,vec3(.243,.208,.153),desgaste*.33);
		ALBEDO*=1.-nudo*(.21+.42*anillos)-.39*fisura;
		ALBEDO*=.91+.18*mancha_roca(vec3(q*.86,4.2));
		ROUGHNESS=.79+.11*sal-.23*humedad;
		alto=.0019*hilo+.0035*beta+.002*superficie-.0017*poro-.0024*fisura-.0016*anillos*nudo;
		if(clase>2.5){
			float grieta=smoothstep(.51,.8,beta*.5+hilo*.36+sal*.14);
			float verdin=smoothstep(.49,.73,parche*.55+sal*.31+humedad*.19);
			ALBEDO=mix(ALBEDO*vec3(.68,.62,.51),vec3(.056,.076,.019),verdin*.55);
			ALBEDO*=.73+.37*sal-.34*grieta;
			alto=alto*.19+.0012*beta-.001*grieta;
		}else if(rotor){
			float mojado=1.-smoothstep(.15,.55,mundo.y+parche*.12);
			ALBEDO*=mix(vec3(1.),vec3(.43,.56,.52),mojado);
			ROUGHNESS-=.23*mojado;
		}
	}else if(clase<2.5){
		float costra=smoothstep(.495,.82,.51*parche+.28*sal+.21*polvo+.16*humedad-.25*canto);
		vec3 patina=clase<1.5?vec3(.173,.061,.019):vec3(.034,.12,.099);
		vec3 pulido=clase<1.5?vec3(.224,.219,.182):vec3(.48,.266,.089);
		ALBEDO=mix(COLOR.rgb,pulido,canto*.59);
		ALBEDO=mix(ALBEDO,patina,costra*.81)*(.68+.49*sal+.22*polvo);
		METALLIC=clamp(.52+.3*canto-.43*costra,0.,.91);
		ROUGHNESS=.44+.28*costra+.104*sal-.14*canto;
		alto=(.0007*polvo+.0016*sal)*(.54+costra);
	}else{
		ALBEDO=vec3(.62,.17,.025);
		EMISSION=vec3(3.9,1.13,.14)*(.86+.14*sin(4.4*TIME+p.z)+.23*sal);
	}
	// Pendiente en espacio de vista para que el grano siga el corte local.
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 r=cross(dy,n),s=cross(n,dx);
	float det=dot(dx,r);
	vec3 grad=sign(det)*(dFdx(alto)*r+dFdy(alto)*s);
	NORMAL=normalize(n-grad/max(abs(det),.0000001));
}
"""
var piezas:=Talla.new()
var uv:=PackedVector2Array()
var datos:=PackedVector2Array()
var mat:=ShaderMaterial.new()
var detalle:=RandomNumberGenerator.new()

func _init():
	detalle.seed=6722
	mat.shader=Shader.new()
	mat.shader.code=CODIGO
	mat.set_shader_parameter("madera",preload("res://arte/provencal/detalle/T_WoodTrunk_B.png"))
	mat.set_shader_parameter("corteza",preload("res://arte/texturas_madera/corteza_metasequoia_128.jpg"))

func pieza(marco:Transform3D,tam:Vector3,c:Color,tipo:int,azar:RandomNumberGenerator):
	var inicio:=piezas.puntos.size()
	piezas.labrar(marco,tam,c,azar)
	var largo:=tam.max_axis_index()
	var offset:=Vector2(detalle.randf()*9.,detalle.randf()*5.)
	var inversa:=marco.affine_inverse()
	for i in range(inicio,piezas.puntos.size()):
		var p:=inversa*piezas.puntos[i]
		var n:Vector3=piezas.direccion[i-inicio].abs()
		uv.append(Vector2(p[(largo+1)%3]+p[(largo+2)%3],p[largo])+offset)
		datos.append(Vector2(tipo,clampf((1.-n[n.max_axis_index()])*3.,0.,1.)))

func barra(marco:Transform3D,p:Vector3,tam:Vector3,c:Color,tipo:int,angulo:=0.):
	pieza(marco*Transform3D(Basis(Vector3.BACK,angulo),p),tam,c,tipo,detalle)

func tubo(a:Vector3,b:Vector3,radio:float,fin:float,color:Color,tipo:int,tapas:=true):
	var eje:=(b-a).normalized()
	var x:=eje.cross(Vector3.UP if absf(eje.y)<.96 else Vector3.RIGHT).normalized()
	var y:=eje.cross(x)
	var id:=piezas.puntos.size()
	const N=16
	for j in 2:
		var centro:=a if j==0 else b
		var r:=radio if j==0 else fin
		for i in N+1:
			var ang:=TAU*i/N
			var normal:=cos(ang)*x+sin(ang)*y
			piezas.puntos.append(centro+normal*r)
			piezas.normales.append(normal)
			piezas.colores.append(color)
			uv.append(Vector2(ang*r,centro.dot(eje)))
			datos.append(Vector2(tipo,.29))
	for i in N:
		var k:=id+i
		piezas.indices.append_array(PackedInt32Array([k,k+N+1,k+1,k+1,k+N+1,k+N+2]))
	if not tapas:return
	for j in 2:
		var base:=piezas.puntos.size()
		for i in N:
			piezas.puntos.append(piezas.puntos[id+(N+1)*j+i])
			piezas.normales.append(eje if j else -eje)
			piezas.colores.append(color)
			uv.append(Vector2.ZERO)
			datos.append(Vector2(tipo,.52))
		for i in range(1,N-1):
			if j: piezas.indices.append_array(PackedInt32Array([base,base+i+1,base+i]))
			else: piezas.indices.append_array(PackedInt32Array([base,base+i,base+i+1]))

func perno(marco:Transform3D,p:Vector3,r:=.033):
	tubo(marco*p,marco*(p+Vector3.BACK*r*.58),r,r*.83,METAL,FORJA)
	tubo(marco*(p+Vector3.BACK*r*.54),marco*(p+Vector3.BACK*r*.98),r*.78,r*.53,COBRE,BRONCE)

func volcar(malla:ArrayMesh):
	if piezas.puntos.is_empty():return
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=piezas.puntos
	arrays[Mesh.ARRAY_NORMAL]=piezas.normales
	arrays[Mesh.ARRAY_COLOR]=piezas.colores
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=datos
	arrays[Mesh.ARRAY_INDEX]=piezas.indices
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	malla.surface_set_material(malla.get_surface_count()-1,mat)
	piezas.puntos=PackedVector3Array()
	piezas.normales=PackedVector3Array()
	piezas.colores=PackedColorArray()
	piezas.indices=PackedInt32Array()
	uv=PackedVector2Array()
	datos=PackedVector2Array()

func mirilla(t:Transform3D):
	var o:=Vector3(.08,1.57,.356)
	barra(t,o,Vector3(.53,.322,.061),Color(.006,.007,.006),FORJA)
	for s in [-1,1]:
		barra(t,o+Vector3(0,s*.175,.03),Vector3(.62,.052,.095),METAL,FORJA)
		barra(t,o+Vector3(s*.278,0,.03),Vector3(.054,.35,.095),METAL,FORJA)
		for j in [-1,1]:
			perno(t,o+Vector3(s*.265,j*.175,.076),.021)
	for i in 4:
		var x:float=.121*i-.102
		tubo(t*Vector3(x,1.404,.405),t*Vector3(x,1.736,.405),.017,.017,Color(.16,.15,.123),FORJA)

func cerrojo(t:Transform3D):
	barra(t,Vector3(.458,1.05,.474),Vector3(.67,.044,.061),Color(.162,.143,.115),FORJA)
	for x in [.246,.375,.697]:
		barra(t,Vector3(x,1.05,.506),Vector3(.049,.127,.043),METAL,FORJA)
	for lado in [-1,1]:
		perno(t,Vector3(.47+lado*.13,.912,.459),.023)
	anilla(t,Vector3(.477,.914,.536))

func anilla(t:Transform3D,p:Vector3):
	tubo(t*(p+Vector3(0,.071,-.081)),t*(p+Vector3(0,.071,.016)),.031,.026,COBRE,BRONCE)
	for i in 20:
		var a:=TAU*i/20.
		var b:=TAU*(i+1)/20.
		tubo(t*(p+.073*Vector3(cos(a),sin(a),0)),t*(p+.073*Vector3(cos(b),sin(b),0)),.011,.011,COBRE,BRONCE,false)

func marca(t:Transform3D,centro:Vector3,lado:float):
	# Remaches de cierre y el mismo rombo calado en las dos entradas selladas.
	for i in 4:
		var ang:=i*PI*.5
		var d:=Vector3(cos(ang),sin(ang),0)
		perno(t,centro+d*lado*.544,lado*.041)
		barra(t,centro+d*lado*.217,Vector3(lado*.282,lado*.037,.023),COBRE,BRONCE,ang+PI*.25)
		barra(t,centro+d*lado*.418,Vector3(lado*.043,lado*.043,.024),METAL,FORJA,ang+.785)
	barra(t,centro,Vector3(lado*.171,lado*.171,.048),COBRE,BRONCE,PI*.25)
	perno(t,centro+Vector3.BACK*.024,lado*.051)

func farol(p:Vector3):
	var t:=Transform3D(Basis.IDENTITY,p)
	for s in [-1,1]:
		tubo(p+Vector3.UP*(s*.128),p+Vector3.UP*(s*.168),.134,.099,METAL,FORJA)
		tubo(p+Vector3.UP*(s*.107),p+Vector3.UP*(s*.13),.105,.121,COBRE,BRONCE)
		for j in [-1,1]:
			barra(t,Vector3(.088*s,0,.088*j),Vector3(.023,.247,.023),METAL,FORJA)
	tubo(p-Vector3.UP*.115,p+Vector3.UP*.115,.083,.073,COBRE,ASCUA)
	tubo(p+Vector3.UP*.168,p+Vector3.UP*.23,.088,.021,COBRE,BRONCE)

func molino():
	var eje:=Vector3.ZERO
	tubo(eje-Vector3.RIGHT*.55,eje+Vector3.RIGHT*.55,.116,.116,METAL,FORJA)
	for s in [-1,1]:
		var d:Vector3=Vector3.RIGHT*s
		_llanta(eje,s,.809,.031,.286)
		_llanta(eje,s,.954,.034,.286)
		tubo(eje+d*.165,eje+d*.317,.226,.221,Color(.129,.058,.021),ROBLE)
		tubo(eje+d*.309,eje+d*.353,.243,.212,METAL,FORJA)
		tubo(eje+d*.347,eje+d*.387,.155,.132,COBRE,BRONCE)
		tubo(eje+d*.53,eje+d*.584,.138,.115,METAL,FORJA)
		tubo(eje+d*.584,eje+d*.594,.093,.092,COBRE,BRONCE)
		tubo(eje+d*.594,eje+d*.615,.045,.038,METAL,FORJA)
		for i in 22:
			var a:=TAU*i/22.
			var radial:=Vector3(0,cos(a),sin(a))
			var p:=eje+radial*.9+d*.29
			tubo(p-d*.03,p+d*.019,.032,.024,COBRE if i%2==0 else METAL,BRONCE if i%2==0 else FORJA)
			if i%2==0:
				tubo(eje+d*.35+radial*.178,eje+d*.38+radial*.178,.027,.02,COBRE,BRONCE)
				var marco:=Transform3D(Basis(Vector3.RIGHT,a),eje+d*.258)
				barra(marco,Vector3(0,.898,0),Vector3(.033,.144,.123),METAL,FORJA)
				barra(marco,Vector3(-.055*s,.54,0),Vector3(.096,.717,.096),Color(.162,.077,.032),ROBLE)
				barra(marco,Vector3(-.055*s,.744,0),Vector3(.112,.044,.112),METAL,FORJA)


# Flejes de hierro con los cantos redondeados, concéntricos con las palas.
func _llanta(eje:Vector3,lado:int,r:float,grosor:float,fondo:float):
	const N:=88
	const PERFIL:=8
	var inicio:=piezas.puntos.size()
	for i in N+1:
		var a:=TAU*i/N
		var radial:=Vector3(0,cos(a),sin(a))
		for k in PERFIL:
			var b:=TAU*k/PERFIL
			var normal:=radial*cos(b)+Vector3.RIGHT*sin(b)
			piezas.puntos.append(eje+Vector3.RIGHT*(lado*fondo+.016*sin(b))+radial*(r+grosor*.61*cos(b)))
			piezas.normales.append(normal)
			piezas.colores.append(METAL)
			uv.append(Vector2(r*a,b*grosor))
			datos.append(Vector2(FORJA,.23+.24*absf(sin(b))))
			if i==N:continue
			var j:=inicio+i*PERFIL+k
			var l:=inicio+i*PERFIL+(k+1)%PERFIL
			piezas.indices.append_array(PackedInt32Array([j,l,j+PERFIL,l,l+PERFIL,j+PERFIL]))

# Cada raíz comparte los anillos entre secciones. La veta sigue la curva.
func _fibra(curva:Curve3D,radio:float,semilla:float,tono:Color):
	var largo:=curva.get_baked_length()
	var pasos:=maxi(9,ceili(largo/.046))
	var eje:=Vector3.RIGHT
	var inicio:=piezas.puntos.size()
	const N:=16
	for j in pasos+1:
		var t:=float(j)/pasos
		var v:=largo*t
		var centro:=curva.sample_baked(v,true)
		var guia:=(curva.sample_baked(minf(largo,v+.012))-curva.sample_baked(maxf(0.,v-.012))).normalized()
		if absf(eje.dot(guia))>.99: eje=Vector3.BACK
		eje=(eje-guia*eje.dot(guia)).normalized()
		var lateral:=guia.cross(eje)
		var r:=radio*smoothstep(-.046,.135,t)*pow(1.-t*.99,.88)*(1.+.098*sin(semilla+13.*t))
		for k in N+1:
			var a:=TAU*k/N
			var n:=eje*cos(a)+lateral*sin(a)
			var lobulo:=.13*sin(5.*a+semilla+3.*t)+.063*cos(7.*a-4.*t)
			piezas.puntos.append(centro+n*r*(1.+lobulo))
			piezas.normales.append(n)
			piezas.colores.append(tono*(.94+lobulo))
			uv.append(Vector2(a*radio+semilla,v))
			datos.append(Vector2(CORTEZA,.12))
			if j==pasos or k==N:continue
			var i:=inicio+j*(N+1)+k
			piezas.indices.append_array(PackedInt32Array([i,i+N+1,i+1,i+1,i+N+1,i+N+2]))

func _curva(puntos:Array)->Curve3D:
	var c:=Curve3D.new()
	for i in puntos.size():
		var d:Vector3=(puntos[mini(i+1,puntos.size()-1)]-puntos[maxi(i-1,0)])*.16
		c.add_point(puntos[i],-d,d)
	return c

func raices(pie:Vector3,escala:float,tono:Color):
	for i in 7:
		var a:=i*2.4+pie.x
		var d:=Vector3(sin(a),0,cos(a))
		var l:=d.cross(Vector3.UP)
		var largo:=escala*(.93+.37*sin(i*3.51))
		var puntos:=[pie+Vector3.UP*(.33+.14*cos(i))*escala]
		for j in range(1,8):
			var t:=j/7.
			var altura:=.21*exp(-9.*t)+.018*sin(i+12.*t)-.093*pow(t,5.)
			puntos.append(pie+d*(largo*t)+l*sin(i+6.*t)*t*.19+Vector3.UP*altura)
		var c:=_curva(puntos)
		_fibra(c,(.074+.014*cos(i))*escala,a,tono)
		for s in [-1,1]:
			var p:=c.sample_baked(c.get_baked_length()*(.61+.13*s))
			var ramal:Vector3=(d*.63+l*s*.78)*escala
			_fibra(_curva([p,p+ramal*.16+Vector3.UP*.016,p+ramal*.27+d*.07,p+ramal*.43-Vector3.UP*.085]),.029*escala,a+s,tono)

# Dos horquillas descargan el eje en la fábrica de la acequia.
func bancada(eje:Vector3):
	for lado in [-1,1]:
		var t:=Transform3D(Basis.IDENTITY,eje+Vector3.RIGHT*lado*.423)
		barra(t,Vector3(0,-.179,0),Vector3(.158,.157,.61),Color(.132,.066,.029),ROBLE)
		for s in [-1,1]:
			var v:=Vector3(0,-.608,.255*s)
			var b:=Basis(Vector3.RIGHT,-s*.337)
			pieza(t*Transform3D(b,v),Vector3(.146,.878,.144),Color(.149,.079,.031),ROBLE,detalle)
			pieza(t*Transform3D(b,v+b*Vector3(0,-.279,0)),Vector3(.16,.074,.164),METAL,FORJA,detalle)
			barra(t,Vector3(0,-.166,s*.188),Vector3(.179,.182,.065),METAL,FORJA)
			var p:=t*Vector3(0,-.169,s*.188)
			tubo(p,p+Vector3.RIGHT*lado*.105,.028,.023,COBRE,BRONCE)
		tubo(t.origin-Vector3.RIGHT*.055,t.origin+Vector3.RIGHT*.055,.157,.157,METAL,FORJA)

