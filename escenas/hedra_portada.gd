extends Node3D
## Portal de los escribas. El eje Z local apunta al camino.
const N:=224
const R:=1.01
const PASO:=2.*R/N
const PIEDRA:=Color(.50,.423,.271)
const MUSGO:=Color(.11,.143,.044)
var surcos:=PackedFloat32Array()
var m:Node3D
var azar:=RandomNumberGenerator.new()

func montar(sala:Node3D,marco:Transform3D):
	m=sala
	name="PuertaDeObsidianaHedra"
	transform=marco
	m.add_child(self)
	azar.seed=2784
	var anterior:Transform3D=m.get("tr")
	m.set("tr",marco)
	_hojas()
	_grabar()
	_lapida(marco.translated_local(Vector3(0,1.80,0)))
	_raices()
	_animar_raices(m._fin("RaicesDelUmbral"),marco)
	m._luz(marco*Vector3(-.84,2.96,1.17),"ffe0a2",1.39,3.55)
	m.set("tr",anterior)

# La distancia a cada trazo da la profundidad real del corte en V.
func _corte(a:Vector2,b:Vector2,r:float):
	var ab:=b-a
	var lo:=(a.min(b)+Vector2.ONE*(R-r))/PASO
	var hi:=(a.max(b)+Vector2.ONE*(R+r))/PASO
	for y in range(maxi(0,floori(lo.y)),mini(N,ceili(hi.y))+1):
		for x in range(maxi(0,floori(lo.x)),mini(N,ceili(hi.x))+1):
			var ap:=Vector2(x,y)*PASO-Vector2.ONE*R-a
			var d:=(ap-ab*clampf(ap.dot(ab)/ab.length_squared(),0.,1.)).length()
			var k:=y*(N+1)+x
			surcos[k]=maxf(surcos[k],1.-d/r)

func _trazo(p:Array,r:float):
	for i in range(1,p.size()): _corte(p[i-1],p[i],r)

func _grabar():
	surcos.resize((N+1)*(N+1))
	# Glifos del santuario, dibujados en una retícula de tres por cinco.
	var runas:=["602 23 37","17 34 45 12","062 28","17 35 04 42","042 47","06 04 42 28","17 04 45 58","13751","06 03 35 52 48","17 32 38","04 42 47 35","06 02 34 48","17 34 42 35","032 38","042 46 48","17 04 42 46 48"]
	for i in runas.size():
		var a:=TAU*i/runas.size()
		for linea in runas[i].split(" "):
			var puntos:=[]
			for c in linea:
				var k:=int(c)
				puntos.append(Vector2((k%3-1)*.059,.764+(1-k/3)*.089).rotated(a))
			_trazo(puntos,.019)
	# Dos mundos unidos por un tronco y una semilla.
	_trazo([Vector2(0,-.27),Vector2(0,.29)],.042)
	_trazo([Vector2(0,.274),Vector2(-.084,.378),Vector2(0,.49),Vector2(.084,.378),Vector2(0,.274)],.023)
	for lado in [-1.,1.]:
		_trazo([Vector2(0,.12),Vector2(.183*lado,.235),Vector2(.211*lado,.402)],.03)
		_trazo([Vector2(.183*lado,.235),Vector2(.335*lado,.21),Vector2(.428*lado,.282)],.025)
		_trazo([Vector2(0,-.047),Vector2(.239*lado,.073),Vector2(.401*lado,.039),Vector2(.488*lado,.117)],.033)
		_trazo([Vector2(0,-.186),Vector2(.17*lado,-.255),Vector2(.316*lado,-.182),Vector2(.452*lado,-.22)],.032)
		_trazo([Vector2(.17*lado,-.255),Vector2(.25*lado,-.421)],.024)
		_trazo([Vector2(0,-.26),Vector2(.072*lado,-.368),Vector2(0,-.498)],.024)

func _lapida(marco:Transform3D):
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in N+1:
		for x in N+1:
			var p:=Vector2(x,y)*PASO-Vector2.ONE*R
			var k:=y*(N+1)+x
			var r:=p.length()+.002*sin(41.*p.x)*cos(31.*p.y)
			var anillo:=minf(absf(r-.568),minf(absf(r-.632),absf(r-.906)))
			var v:=maxf(surcos[k],maxf(0.,1.-anillo/.022))
			var canto:=smoothstep(.936,1.004,r)
			var grano:=azar.randf_range(-.0014,.0014)
			var h:=.177-.056*v-.126*canto+grano+.004*sin(p.x*24.+p.y*11.)
			st.set_color(Color(.053,.076,.093).lerp(Color(.008,.01,.012),smoothstep(.0,.63,v)))
			st.set_uv(Vector2(0.,v))
			st.set_uv2(p)
			st.add_vertex(marco*Vector3(p.x,p.y,h))
			if x>0 and y>0:
				for i in [k-N-2,k-1,k,k-N-2,k,k-N-1]: st.add_index(i)
	st.generate_normals()
	var mesh:=st.commit()
	runa.shader=Shader.new()
	runa.shader.code=Forja.CODIGO.replace("void fragment()",REACCION+"\nvoid fragment()").replace("METALLIC=.26;",TALLA)
	mesh.surface_set_material(0,runa)
	var piedra:=MeshInstance3D.new()
	piedra.name="SelloDeLosDosMundos"
	piedra.mesh=mesh
	m.add_child(piedra)

func _raices():
	for lado in [-1.,1.]:
		var d:float=.21*lado
		_rama([Vector3(lado*1.89,-.27,1.82),Vector3(lado*1.26,.27,1.01),Vector3(lado*1.13,.91+d,.64),Vector3(lado*1.32+d*.45,1.66+d,.78),Vector3(lado*1.18-d*.53,2.43+d,.67),Vector3(lado*.93,3.23+d,.62),Vector3(lado*.43+d*.57,3.74,.47),Vector3(-lado*.21,4.36+d,.32)],.201+d*.14,1.68)
		_rama([Vector3(lado*1.18,.71,.67),Vector3(lado*.89,1.04+d,.29),Vector3(lado*.71,1.11+d,.23),Vector3(lado*.44,.88,.183),Vector3(-lado*.15,.74+d,.14)],.104,.4)
		_rama([Vector3(lado*1.32,2.24,.72),Vector3(lado*1.07,2.51+d,.34),Vector3(lado*.51,2.76,.24),Vector3(lado*.22,3.16+d,.14),Vector3(-lado*.28,3.27,.05)],.103,.58)
		for i in 4:
			_rama([Vector3(lado*1.43,1.54+i*.32,.75),Vector3(lado*(1.55+.12*i),1.01+.41*i,.89),Vector3(lado*1.81,.42+.45*i,.99),Vector3(lado*2.53,.1+.36*i,.31)],.092,.7)
			_rama([Vector3(lado*1.23,.57,.79),Vector3(lado*(.76+.15*i),.18,1.13),Vector3(lado*(.72+.13*i),.04,1.42+.18*i),Vector3(lado*(.53+.32*i),-.47,2.11+.17*i)],.085,.64)
		for i in 8:
			var u:float=i*.35+.46
			var x:float=lado*(1.28+.12*sin(u*4.))
			var c:float=azar.randf_range(-.27,.28)
			_rama([Vector3(x,u,.54),Vector3(x-.17*lado,u+.12,.81),Vector3(x-.36*lado,u+.34+c,.47),Vector3(x-.39*lado,u+.58+c,.22),Vector3(x-.57*lado,u+.72+c,.05)],.045,.64)
		for j in 5:
			m._pieza("shd_fern_01",m.get("tr")*Vector3(lado*(1.05+.19*j),.04,1.01+.19*j),.62+.23*cos(j),.82*j,false,false)

func _rama(p:Array,radio:float,torsion:float):
	var curva:=Curve3D.new()
	for i in p.size():
		var t:Vector3=(p[mini(i+1,p.size()-1)]-p[maxi(i-1,0)])*.165
		curva.add_point(p[i],-t,t)
	var largo:=curva.get_baked_length()
	var pasos:=ceili(largo/.046)
	var anterior:=[]
	var eje:=Vector3.RIGHT
	var fase:=azar.randf_range(0.,TAU)
	for j in pasos+1:
		var f:=float(j)/pasos
		var centro:=curva.sample_baked(f*largo,true)
		var tangente:=(curva.sample_baked(minf(largo,f*largo+.03))-curva.sample_baked(maxf(0.,f*largo-.03))).normalized()
		eje=(eje-tangente*eje.dot(tangente)).normalized()
		var lateral:=tangente.cross(eje)
		var r:=radio*pow(1.-.98*f,.78)*(1.+.138*sin(f*24.+fase)+.057*cos(f*53.))
		centro+=(eje*sin(fase+f*21.)+lateral*cos(f*36.+fase))*radio*.24*sin(PI*f)
		if radio>.146 and j%4==0:
			var brote:=centro+Vector3.BACK*r
			for i in 4:
				var a:=azar.randf_range(0.,TAU)
				var hoja:=Vector3(cos(a),sin(a),.32)*azar.randf_range(.046,.103)
				m._folio(brote+hoja,hoja,Vector3(-hoja.y,hoja.x,0)*.71,Vector3.BACK*.031,MUSGO*azar.randf_range(.71,1.76))
		var rueda:=[]
		for k in 16:
			var a:=TAU*k/16.+torsion*f*3.1
			var normal:=eje*cos(a)+lateral*sin(a)
			rueda.append(centro+normal*r*(1.+.094*cos(k*2.41+fase)+.078*(k%2)))
		if j>0:
			for k in 16:
				var l:=(k+1)%16
				var madera:=Color(.097,.05,.021)*(.66+.26*sin(k*2.41+fase)+.19*(k%2))
				m._cara(anterior[k],anterior[l],rueda[l],rueda[k],madera.lerp(MUSGO,.13+.12*sin(f*16.+k)))
		anterior=rueda

const Forja=preload("res://escenas/gondemunde_sello.gd")
const REACCION:="""
uniform float vida=0.;
uniform float fase=0.;
"""
const TALLA:="""
	METALLIC=.29;
	float r=length(UV2);
	float orden=r<.54 ? .58+.25*UV2.y : .11+.34*(1.-UV2.x);
	float onda=smoothstep(orden-.10,orden+.28,vida);
	float trazo=smoothstep(.04,.77,UV.y);
	ALBEDO=mix(ALBEDO,vec3(.39,.209,.061),trazo*.83);
	EMISSION=vec3(1.,.452,.094)*trazo*onda*(.76+.11*sin(fase*2.7-r*6.));
"""
var runa:=ShaderMaterial.new()
var corteza:=ShaderMaterial.new()
var reflejo:=OmniLight3D.new()
var vida:=0.
var fase:=0.

func _hojas():
	# Paños independientes unidos por el broche. Sin bisagras activas.
	var metal:=Forja.new()
	metal.signo=1
	add_child(metal)
	for lado in [-1.,1.]:
		var x:float=lado*1.065
		metal._cara(Vector3(minf(.008*lado,x),0,0),Vector3(maxf(.008*lado,x),0,0),Vector3(maxf(.008*lado,x),3.98,0),Vector3(minf(.008*lado,x),3.98,0),Forja.VIDRIO,0.)
		metal._trazo(Vector2(x*.94,0),Vector2(x*.94,3.23),.052,.101,Forja.BRONCE)
		metal._trazo(Vector2(.034*lado,0),Vector2(.034*lado,3.84),.012,.039,Forja.FILO)
		for j in 2:
			var y:=.19+3.16*j
			metal._trazo(Vector2(.087*lado,y),Vector2(x,y),.019,.096,Forja.VIEJO)
			metal._voluta(Vector2(.53*lado,1.8+(-1. if j==0 else 1.)*1.34),.205,PI*.5 if j==0 else -PI*.5,lado)
			for k in 4: metal._clavo(Vector2(lado*(.19+.222*k),y),.057,.029)
	var centro:=Vector2(0,1.80)
	for r in [.60,.937,.982]:
		metal._arco(centro,r,0.,TAU,.183 if r<.9 else .17,.033 if r<.9 else .041,Forja.FILO)
	for j in 32:
		var u:=Vector2.from_angle(j*TAU/32.)
		metal._trazo(centro+u*.949,centro+u*1.012,.174,.059,Forja.BRONCE)
		if j%4==0: metal._clavo(centro+u*.959,.196,.03)
	metal._cerrar(metal,"ObsidianaYBronce")
	reflejo.position=Vector3(0,1.82,.77)
	reflejo.light_color=Color("ffb254")
	reflejo.omni_range=2.48
	reflejo.light_energy=0.
	add_child(reflejo)

func _animar_raices(raices:MeshInstance3D,marco:Transform3D):
	# Solo la madera y las hojas adheridas se mueven. La base queda anclada.
	corteza.shader=Shader.new()
	corteza.shader.code=m.materiales.canteria.shader.code.replace("void vertex()",REACCION+"\nuniform mat4 al_portal;\nvoid vertex()").replace("void vertex(){","void vertex(){"+LATIDO)
	corteza.set_shader_parameter("al_portal",marco.affine_inverse())
	raices.material_override=corteza
	raices.extra_cull_margin=.22

const LATIDO:="""
	vec3 q=(al_portal*vec4(VERTEX,1.)).xyz;
	float lado=sign(q.x);
	float ola=fase*2.64-q.y*2.7+lado*.91;
	float flex=vida*smoothstep(.08,.84,q.y)*(1.-smoothstep(3.43,4.24,q.y));
	float tension=sin(ola)*.044+sin(ola*.59+q.x*4.)*.027;
	vec3 giro=vec3(-lado*(.103+1.24*tension)*smoothstep(.04,.55,abs(q.x)),.042*cos(ola),.054+.042*sin(ola));
	VERTEX+=transpose(mat3(al_portal))*giro*flex;
"""

func _process(dt:float):
	var p:Vector3=transform.affine_inverse()*m.mid.position
	var objetivo:=smoothstep(.0,.44,p.z)*(1.-smoothstep(1.34,6.12,p.z))*(1.-smoothstep(1.64,2.52,absf(p.x)))
	if objetivo==0. and vida==0.: return
	vida=move_toward(vida,objetivo,dt*(.69 if objetivo>vida else .88))
	_escuchar()
	fase+=dt
	for mat in [runa,corteza]:
		mat.set_shader_parameter("vida",vida)
		mat.set_shader_parameter("fase",fase)
	reflejo.light_energy=vida*vida*(.47+.06*sin(fase*2.7))

# Los umbrales de vuelta son distintos para no repetir efectos al
# detenerse en el borde de la zona de reacción.
const DESTELLO:=preload("res://audio/oga_conjuro_arcano_2.ogg")
const MADERA:=preload("res://audio/rev_tronco_cruje.wav")
var despierta:=false
var tensa:=false

# El original de madera tiene un pico de solo -28 dBFS.
func _escuchar():
	if not despierta and vida>=.13:
		despierta=true
		_voz(DESTELLO,Vector3(0,1.8,.29),.91,-11.)
	elif despierta and vida<.025:
		despierta=false
	if not tensa and vida>=.48:
		tensa=true
		_voz(MADERA,Vector3(-1.07,1.31,.68),.74,9.)
	elif tensa and vida<.28:
		tensa=false
		_voz(MADERA,Vector3(1.13,1.63,.69),.89,6.)

func _voz(sonido:AudioStream,punto:Vector3,tono:float,db:float):
	if not CalidadPresentacion.permite("sonido"): return
	var voz:=AudioStreamPlayer3D.new()
	voz.stream=sonido
	voz.position=punto
	voz.unit_size=6.
	voz.max_distance=18.
	voz.volume_db=db
	voz.pitch_scale=tono
	add_child(voz)
	voz.bus=Sfx3D.bus_para(voz)
	voz.finished.connect(voz.queue_free)
	voz.play()

