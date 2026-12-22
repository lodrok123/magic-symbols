extends Node3D
## Puertas de Gondemunde. Todo el relieve se construye en el plano local XY.
## X se mide desde la junta hacia la bisagra. Los dos lados comparten talla.
const EJE:=2.01
const Y:=2.43
const VIDRIO:=Color(.022,.031,.047)
const NEGRO:=Color(.009,.013,.017)
const BRONCE:=Color(.214,.121,.046)
const VIEJO:=Color(.118,.077,.041)
const FILO:=Color(.425,.247,.089)
const ACERO:=Color(.081,.091,.102)
const LUMBRE:=Color(1.,.38,.05)
const CODIGO:="""
shader_type spatial;
render_mode cull_disabled;
uniform float pulso=0.;
uniform float avance=0.;
uniform float apagado=0.;
varying vec3 local;
void vertex(){local=VERTEX;}
""" + preload("res://presentacion/ruinas_rebote.gd").PATINA + """
void fragment(){
	vec3 p=local;
	float nube=mancha_roca(p*4.3);
	float veta=mancha_roca(p*vec3(19.,12.,31.)+nube*2.);
	float grano=mancha_roca(p*112.);
	float moteado=.49*nube+.33*veta+.18*grano;
	ALBEDO=COLOR.rgb*(.54+.92*moteado);
	METALLIC=.46;
	ROUGHNESS=.38+.33*veta;
	if(UV.x<.5){
		float lava=mancha_roca(vec3(p.x*3.,p.y*.87,p.z*4.)+p.y*.88+nube*.39);
		float grieta=1.-smoothstep(.002,.021,abs(lava-.46));
		ALBEDO*=.49+lava*.73+veta*.32;
		ALBEDO+=vec3(.075,.083,.109)*grieta*(.18+.82*grano);
		ROUGHNESS=.18+.235*veta;
		METALLIC=.26;
		ALBEDO+=vec3(.046,.065,.09)*pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	}else if(UV.x<1.5){
		float oxido=smoothstep(.55,.74,moteado+.11*(1.-grano));
		ALBEDO=mix(ALBEDO,vec3(.038,.088,.073),oxido*.69);
	}else{
		float encendido=smoothstep(UV.y,UV.y+.16,avance);
		ALBEDO=COLOR.rgb*.49;
		EMISSION=COLOR.rgb*(.36+encendido*(1.45+pulso*2.7))*(1.-apagado*.99);
	}
}
"""
var material:=ShaderMaterial.new()
var st:=SurfaceTool.new()
var pinon:Node3D
var pestillo:Node3D
var mitad:Node3D
var pasador:Node3D
var signo:int
var luz:OmniLight3D
var esquirlas:Array[MeshInstance3D]=[]
var fractura:MeshInstance3D

func _init():
	material.shader=Shader.new()
	material.shader.code=CODIGO
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func _cerrar(padre:Node3D,id:String)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.name=id
	m.mesh=st.commit()
	m.material_override=material
	padre.add_child(m)
	st.clear()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return m

func _cara(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,tipo:=1.,fase:=0.):
	var n:=(b-a).cross(c-a).normalized()
	st.set_color(col)
	n.x*=signo
	st.set_normal(n)
	st.set_uv(Vector2(tipo,fase))
	var puntos:=[a,c,b,a,d,c] if signo>0 else [a,b,c,a,c,d]
	for v in puntos:
		st.add_vertex(Vector3(signo*v.x,v.y,v.z))

# Perfil biselado. El fondo se solapa con la placa que soporta el relieve.
func _trazo(a:Vector2,b:Vector2,z:float,w:float,c:Color,tipo:=1.,fase:=0.):
	var n:=(b-a).normalized().orthogonal()*w*.5
	var borde:=Vector3(n.x,n.y,0)
	var u:=Vector3(a.x,a.y,z)
	var v:=Vector3(b.x,b.y,z)
	var alto:=Vector3.BACK*minf(.042,w*.31)
	_cara(u+borde,v+borde,v+borde*.65+alto,u+borde*.65+alto,c*.74,tipo,fase)
	_cara(u+borde*.65+alto,v+borde*.65+alto,v-borde*.65+alto,u-borde*.65+alto,c,tipo,fase)
	_cara(u-borde*.65+alto,v-borde*.65+alto,v-borde,u-borde,c*.57,tipo,fase)
	_cara(u-borde,u+borde,u+borde*.65+alto,u-borde*.65+alto,c,tipo,fase)
	_cara(v+borde,v-borde,v-borde*.65+alto,v+borde*.65+alto,c,tipo,fase)

func _arco(p:Vector2,r:float,a:float,b:float,z:float,w:float,c:Color,tipo:=1.,fase:=0.):
	var pasos:=maxi(8,ceili(absf(b-a)*maxf(10.,r*27.)))
	for i in pasos:
		var t:=lerpf(a,b,float(i)/pasos)
		var t2:=lerpf(a,b,(i+1.)/pasos)
		_trazo(p+r*Vector2.from_angle(t),p+r*Vector2.from_angle(t2),z,w,c,tipo,fase)

func _disco(p:Vector2,r:float,z:float,c:Color,semi:=false,tipo:=1.):
	var n:=32 if semi else 48
	for i in n:
		var a:float=-PI*.5+i*(PI if semi else TAU)/n
		var b:float=-PI*.5+(i+1)*(PI if semi else TAU)/n
		var o:=Vector3(p.x,p.y,z)
		var v:=o+r*Vector3(cos(a),sin(a),0)
		var w:=o+r*Vector3(cos(b),sin(b),0)
		_cara(o,v,w,o,c,tipo)
		_cara(v,v-Vector3.BACK*.045,w-Vector3.BACK*.045,w,c*.53,tipo)

func _clavo(p:Vector2,z:float,r:=.037):
	_disco(p,r,z,NEGRO)
	_disco(p,r*.72,z+.014,FILO)

func _voluta(p:Vector2,radio:float,inicio:float,sentido:float):
	var a:=p+Vector2.from_angle(inicio)*radio
	for i in 52:
		var f:float=(i+1.)/52.
		var b:=p+Vector2.from_angle(inicio+sentido*f*TAU*1.41)*radio*(1.-.94*f)
		_trazo(a,b,.161,.089-.052*f,VIEJO)
		_trazo(a,b,.182,.027-.014*f,BRONCE)
		a=b

func _hoja():
	# Cuatro grandes paños facetados de obsidiana fundida bajo el arco apuntado.
	for j in 40:
		var x:=.012+j*.05
		var x2:=x+.05
		var y:=3.63+sqrt(maxf(0.,3.22**2-(1.22+x)**2))
		var y2:=3.63+sqrt(maxf(0.,3.22**2-(1.22+x2)**2))
		var z:=.135-.008*absf(sin(x*PI*2.))
		var z2:=.135-.008*absf(sin(x2*PI*2.))
		var a:=Vector3(x,.025,z)
		var b:=Vector3(x2,.025,z2)
		var c:=Vector3(x2,y2,z2)
		var d:=Vector3(x,y,z)
		_cara(a,b,c,d,VIDRIO,0)
		_cara(Vector3(x,.025,-.13),Vector3(x,y,-.13),Vector3(x2,y2,-.13),Vector3(x2,.025,-.13),VIDRIO,0)
		_cara(d,c,Vector3(x2,y2,-.13),Vector3(x,y,-.13),NEGRO)
		if j==0:_cara(a,d,Vector3(x,y,-.13),Vector3(x,.025,-.13),VIEJO)
		if j<39:
			for k in [0,1]:
				_trazo(Vector2(x,y-.105-k*.152),Vector2(x2,y2-.105-k*.152),.143,.069 if k==0 else .03,BRONCE if k==0 else FILO)
	for x in [.067,.164,1.81,1.948]:
		var y:=3.63+sqrt(3.22**2-(1.22+x)**2)-.19
		_trazo(Vector2(x,.08),Vector2(x,y),.14,.095 if x<.1 or x>1.91 else .037,BRONCE)
	_trazo(Vector2(.022,.061),Vector2(.022,6.42),.158,.015,LUMBRE,2.,.64)
	for y in [.17,1.04,3.83]:
		_trazo(Vector2(.09,y),Vector2(1.973,y),.16,.135,ACERO)
		for s in [-1,1]:
			_trazo(Vector2(.09,y+s*.067),Vector2(1.973,y+s*.067),.181,.026,BRONCE)
		for i in 5: _clavo(Vector2(.288+.365*i,y),.213)
	for y in [.64,2.43,3.75]:
		_trazo(Vector2(1.923,y-.181),Vector2(1.923,y+.181),.19,.238,VIEJO)
		for j in [-1,0,1]:
			_trazo(Vector2(1.785,y+j*.13),Vector2(2.045,y+j*.13),.241,.074,FILO if j==0 else BRONCE)
	_voluta(Vector2(.736,4.646),.546,PI,-1.)
	_voluta(Vector2(.753,.579),.336,PI,1.)
	for s in [-1,1]:
		var p:=Vector2(.372,Y+s*.63)
		var q:=Vector2(1.805,Y+s*1.33)
		_trazo(p,q,.17,.223,NEGRO)
		_trazo(p,q,.21,.151,VIEJO)
		_trazo(p,q,.25,.034,BRONCE)
		_trazo(p,p.lerp(q,.73),.266,.014,LUMBRE,2.,.48)
		_voluta(Vector2(1.477,Y+s*.664),.244,-s*PI*.5,s)
		_clavo(q,.279,.082)
	for i in 8:
		_clavo(Vector2(1.802,.32+i*.465),.188,.029)
	_trazo(Vector2(.068,Y),Vector2(1.92,Y),.204,.44,ACERO)
	for s in [-1,1]:
		_trazo(Vector2(.08,Y+s*.222),Vector2(1.92,Y+s*.222),.213,.049,FILO)
		_trazo(Vector2(.84,Y+s*.166),Vector2(1.88,Y+s*.166),.232,.026,LUMBRE,2.,.34)
		_trazo(Vector2(.15,Y+s*.73),Vector2(.15,Y+s*(1.98 if s<0 else 3.19)),.199,.045,BRONCE)
		_trazo(Vector2(.35,Y+s*1.),Vector2(.35,Y+s*1.38),.207,.083,VIEJO)
		var y:float=Y+s*1.237
		_trazo(Vector2(.053,y),Vector2(1.24,y),.212,.26,NEGRO)
		for x in [.246,.666,1.18]:
			_trazo(Vector2(x,y-.162),Vector2(x,y+.162),.381,.138,VIEJO)
			for k in [-1,1]:
				_clavo(Vector2(x,y+k*.117),.42,.032)
		_trazo(Vector2(.097,y+.119),Vector2(1.19,y+.119),.248,.035,BRONCE)
		_trazo(Vector2(.097,y-.119),Vector2(1.19,y-.119),.248,.035,BRONCE)
	_disco(Vector2(1.52,Y),.334,.252,NEGRO)
	_arco(Vector2(1.52,Y),.334,0,TAU,.253,.039,BRONCE)


# Cada signo combina trazos sobre una retícula de tres por tres.
const SIGNOS:=[
	["1742","43"],["0628","46"],["147","35","18"],["348","145"],["063","48","27"],
	["246","48","14"],["173","42"],["045","47","24"],["048","246","14"],["0642","47"]
]

func _runa(centro:Vector2,angulo:float,id:int):
	var n:=Vector2.from_angle(angulo)
	var t:=Vector2(-n.y,n.x)
	for linea in SIGNOS[id]:
		var previo:=Vector2.ZERO
		for i in linea.length():
			var valor:=int(linea[i])
			var p:=centro+t*(valor%3-1)*.063+n*(1-floori(valor/3.))*.089
			if i>0:
				_trazo(previo,p,.366,.042,NEGRO)
				_trazo(previo,p,.381,.021,LUMBRE,2.,.08+.69*(angulo/PI+.5))
			previo=p

func _disco_sello():
	var centro:=Vector2(.016,Y)
	_disco(centro,1.036,.299,VIEJO,true)
	_disco(centro,.965,.322,NEGRO,true)
	_disco(centro,.888,.34,ACERO,true)
	for j in 18:
		var a:float=-PI*.5+(j+.5)*PI/18.
		var n:=Vector2.from_angle(a)
		_trazo(centro+n*.93,centro+n*1.07,.32,.11,BRONCE)
		if j%3==0: _clavo(centro+n*.996,.365,.039)
	for r in [.944,.883,.628,.579]:
		_arco(centro,r,-PI*.5,PI*.5,.356,.049 if r>.9 else .029,FILO)
	_arco(centro,.603,-PI*.5,PI*.5,.36,.013,LUMBRE,2.,.12)
	for i in 10:
		var a:float=-PI*.5+(i+.5)*PI/10.
		_runa(centro+Vector2.from_angle(a)*.753,a,i)
		if i>0:
			var n:=Vector2.from_angle(a-PI/20)
			_trazo(centro+n*.717,centro+n*.797,.357,.026,BRONCE)
	_disco(centro,.552,.371,VIDRIO,true,0.)
	for s in [-1,1]:
		var a:=centro+Vector2(0,s*.532)
		var b:=centro+Vector2(.481,0)
		_trazo(a,b,.392,.11,BRONCE)
		_trazo(a,b,.429,.026,LUMBRE,2.,.038)
		_trazo(centro+Vector2(0,s*.395),centro+Vector2(.352,0),.392,.021,FILO)
		_clavo(centro+Vector2(.216,s*.27),.429,.043)
	# Hueco para el pugio y su cerco de metal.
	_disco(centro,.206,.413,BRONCE,true)
	_disco(centro,.121,.443,NEGRO,true)
	_trazo(centro+Vector2(.036,-.236),centro+Vector2(.036,.024),.451,.071,NEGRO)
	_trazo(centro+Vector2(.006,-.171),centro+Vector2(.006,.061),.476,.016,LUMBRE,2.,0.)

func _pinon():
	for i in 14:
		var n:=Vector2.from_angle(i*TAU/14.)
		_trazo(n*.18,n*.307,.008,.075,BRONCE)
	_disco(Vector2.ZERO,.261,.046,BRONCE)
	_disco(Vector2.ZERO,.208,.055,NEGRO)
	for i in 6:
		var n:=Vector2.from_angle(i*TAU/6.)
		_trazo(n*.049,n*.228,.057,.058,FILO)
	_disco(Vector2.ZERO,.099,.085,VIEJO)
	_disco(Vector2.ZERO,.052,.098,LUMBRE,false,2.)

func montar(padre:Node3D,lado:int):
	padre.add_child(self)
	position.x=-lado*EJE
	signo=lado
	_hoja()
	_cerrar(self,"Obsidiana")
	_disco_sello()
	mitad=_cerrar(self,"Sello")
	_pinon()
	var eje:=_cerrar(self,"Rueda")
	eje.position=Vector3(lado*1.52,Y,.323)
	pinon=eje
	_trazo(Vector2(.77,Y),Vector2(1.49,Y),.275,.204,BRONCE)
	_trazo(Vector2(.82,Y),Vector2(1.43,Y),.338,.042,FILO)
	for i in 5:
		var x:=.87+i*.09
		_trazo(Vector2(x,Y-.125),Vector2(x,Y+.125),.345,.035,VIEJO)
	pestillo=_cerrar(self,"Cerrojo")
	# El superior sale del oeste, el inferior del este. Cada uno cruza la junta.
	var y:=Y-lado*1.237
	_trazo(Vector2(-.419,y),Vector2(.53,y),.295,.148,ACERO)
	_trazo(Vector2(-.407,y),Vector2(.51,y),.343,.037,FILO)
	_trazo(Vector2(-.336,y-.082),Vector2(-.336,y+.082),.355,.075,BRONCE)
	_trazo(Vector2(.471,y-.092),Vector2(.471,y+.092),.355,.096,FILO)
	pasador=_cerrar(self,"Pasador")
	if lado<0:
		luz=OmniLight3D.new()
		luz.position=Vector3(.05,Y,.93)
		luz.light_color=Color("ffb050")
		luz.omni_range=3.2
		add_child(luz)

	_preparar_ruptura()

func _preparar_ruptura():
	# Las chispas arrancan del borde de la runa. La obsidiana y las piezas
	# del mecanismo quedan intactas para poder cerrar de nuevo el paso.
	var resplandor:=StandardMaterial3D.new()
	resplandor.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	resplandor.cull_mode=BaseMaterial3D.CULL_DISABLED
	resplandor.albedo_color=Color(5.7,2.4,.46)
	var punta:=PrismMesh.new()
	punta.size=Vector3(.034,.12,.021)
	punta.material=resplandor
	for i in 38:
		var pieza:=MeshInstance3D.new()
		pieza.mesh=punta
		pieza.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pieza.visible=false
		add_child(pieza)
		esquirlas.append(pieza)
	for s in [-1,1]:
		var a:=Vector2(.012,0.)
		for i in 9:
			var b:=Vector2(.039+.086*absf(sin(i*3.47+signo)),s*(i+1)*.119)
			_trazo(a,b,.505,.031,Color.WHITE)
			if i in [1,4,6]:
				_trazo(b,b+Vector2(.176,s*.084),.505,.017,Color.WHITE)
			a=b
	fractura=_cerrar(self,"Fisura")
	fractura.material_override=resplandor
	fractura.position.y=Y
	fractura.visible=false
	fractura.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _romper(t:float):
	fractura.visible=t>.321 and t<.479
	if fractura.visible:
		fractura.scale=Vector3(1.-.98*smoothstep(.417,.478,t),smoothstep(.318,.415,t),1.)
		fractura.position.x=mitad.position.x
	for i in esquirlas.size():
		var p:=esquirlas[i]
		var edad:=(t-.387-.062*fposmod(i*.618,1.))*(2.15+.73*fposmod(i*.477,1.))
		p.visible=edad>0. and edad<1.
		if not p.visible: continue
		var angulo:=i*2.39996+.17*signo
		var r:=.57 if i%3==0 else .058
		var dx:=absf(cos(angulo))
		var v:=.71+fposmod(i*.742,1.)*1.83
		var recorrido:=r+edad*v
		p.position=Vector3(signo*dx*recorrido,Y+sin(angulo)*recorrido-edad*edad*1.32,.56+edad*(.31+.077*(i%9)))
		p.rotation=Vector3(edad*9.,angulo+edad*6.,signo*(angulo+edad*5.))
		p.scale=Vector3.ONE*(1.-edad)*(.45+.24*(i%5))

func mover(t:float):
	var a:=smoothstep(.0,.31,t)
	var b:=smoothstep(.135,.408,t)
	var c:=smoothstep(.404,.508,t)
	var pulso:=sin(PI*smoothstep(.04,.64,t))
	material.set_shader_parameter("avance",a)
	material.set_shader_parameter("apagado",smoothstep(.429,.69,t))
	material.set_shader_parameter("pulso",pulso)
	if luz!=null: luz.light_energy=.24+pulso*1.58+5.4*exp(-pow(absf(t-.415)*29.,2.))
	pinon.rotation.z=-signo*b*PI*.72
	pestillo.position.x=signo*.39*b
	pasador.position.x=signo*.61*b
	mitad.position.x=signo*.156*c
	_romper(t)
