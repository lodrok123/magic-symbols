extends Node3D
# El tramo se orienta a partir de los tres centros que reserva el nivel a cada borde.
var rng:=RandomNumberGenerator.new()

var up:=Vector3.UP
var blue:Image
var width:float
var st:SurfaceTool
const SH="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D stroke9:repeat_enable,filter_linear_mipmap;
const int phase9=3;
varying vec3 world9;
void vertex(){world9=VERTEX;}
void fragment(){
	vec3 paint9=COLOR.rgb;
	vec2 p9=world9.xz+world9.y*vec2(.31,-.77);
	vec4 d9=texture(stroke9,p9*vec2(.29,.57));
	vec4 g9=texture(stroke9,p9*vec2(.88,1.33)+.09*d9.r);
	float shape9=smoothstep(.22,.71,.47*d9.r+.37*g9.r+.22*g9.g);
	float h9=smoothstep(1.05,1.91,world9.y);
	paint9*=.78+.22*h9;
	if(phase9>=3){
		float light9=smoothstep(.29,.69,.66*d9.r+.34*g9.r);
		paint9*=mix(vec3(.79,.88,1.05),vec3(1.15,1.09,.86),light9);
		paint9*=.86+.25*shape9;
		paint9+=vec3(.11,.092,.019)*smoothstep(.65,.89,g9.r+.16*d9.g)*h9;
	}
	ALBEDO=OUTPUT_IS_SRGB?paint9:pow(max(vec3(.001),paint9),vec3(2.2));
}"""

func r(a:float,b:float)->float:return rng.randf_range(a,b)

func v(p:Vector3,c:Color,k:float):
	st.set_color(Color(c.r*k,c.g*k,c.b*k,1.))
	st.add_vertex(p)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,hue:Color,u:float,w:float):
	v(a,hue,u);v(b,hue,u*.96);v(c,hue,w)
	v(a,hue,u);v(c,hue,w);v(d,hue,w*.94)

func leaf(p:Vector3,reach:Vector3,width:float,hue:Color):
	var side:=up.cross(reach).normalized()*width
	var mid:=p+reach*r(.41,.6)+up*width*.6
	var ridge:=mid+up*width*.38
	var tip:=p+reach
	for s in [-1.,1.]:
		var edge:Vector3=mid+side*s
		var k:=.78 if s<0. else .93
		v(p,hue,.54);v(edge,hue,k);v(ridge,hue,1.04)
		v(tip,hue,1.11);v(edge,hue,k);v(ridge,hue,1.04)

func shoot(p:Vector3,dir:Vector3,scale9:float,hue:Color,fine:bool):
	var tip:=p+dir
	var wood:=Color("856139").lerp(hue,.38)
	for axis:Vector3 in [Vector3.RIGHT,Vector3.BACK]:
		var side:=axis*.014
		quad(p-side,p+side,tip+side*.31,tip-side*.31,wood,.47,.94)
	var a:=r(0.,TAU)
	var count:=7 if fine else 9
	for i in count:
		var t:=float(i+1)/count
		var f:=Vector3.RIGHT.rotated(up,a+i*2.39)
		var length9:=scale9*r(.71,1.15)*(1.12-.32*t)
		var reach:Vector3=(f+up*(t*.73+r(-.33,.16))+dir*.54)*length9
		leaf(p+dir*t,reach,length9*r(.24,.41),hue.lerp(Color("cad961"),.14*t*t))

func height9(p:Vector3)->float:
	return .56+.075*sin(p.x*3.1+p.z*2.3)+.055*cos(p.z*5.-p.x*4.4)+.04*sin(p.z*9.5+p.x*9.1)

func strip(center:Vector3,axis:Vector3,normal:Vector3,left:bool,right:bool):
	center.y=1.035
	rng.seed=absi(hash(Vector3i((center*100.).round())))+9184
	var uv:=Vector2i(Vector2(center.x,center.z)*blue.get_width()/width).clamp(Vector2i.ZERO,blue.get_size()-Vector2i.ONE)
	var warmth:=clampf(.48+.25*sin(center.x*.396+center.z*.31)+.17*cos(center.z*.68-center.x*.31)-.28*blue.get_pixelv(uv).b,.02,.94)
	var color:=Color("296560").lerp(Color("879b37"),warmth)
	var prev:Array[Vector3]=[]
	var weights:=[.34,.66,.9,.99,.87,.61,.32]
	for k in 13:
		var x:Vector3=center+axis*(-1.25+k*2.5/12.)
		var taper:=1.
		if left:taper=minf(taper,.12+.88*smoothstep(-.4,2.7,float(k)))
		if right:taper=minf(taper,.12+.88*smoothstep(-.4,2.7,float(12-k)))
		var h:=height9(x)+r(-.052,.052)
		h*=.34+.66*taper
		var shift:=normal*(.065*sin(x.x*3.8+x.z*3.1)+r(-.028,.028))
		var row:Array[Vector3]=[]
		for q:Vector2 in [Vector2(-.29,-.10),Vector2(-.39,.46),Vector2(-.24,.86),Vector2(.01,1.),Vector2(.23,.89),Vector2(.38,.47),Vector2(.28,-.10)]:
			row.append(x+shift+normal*(q.x+r(-.05,.05))*taper+up*(q.y*h+r(-.037,.037)))
		if k>0:
			for n in 6:quad(prev[n],row[n],row[n+1],prev[n+1],color,weights[n],weights[n+1])
		if k==0 or k==12:
			for n in 6:
				v(x,color,.41);v(row[n],color,weights[n]);v(row[n+1],color,weights[n+1])
		prev=row
	for sign9 in [-1,1]:
		if (sign9<0 and not left) or (sign9>0 and not right):continue
		for i in 12:
			var sprig:=center+axis*float(sign9)*r(.78,1.08)+normal*r(-.18,.18)+up*r(.04,.23)
			shoot(sprig,axis*float(sign9)*r(.07,.22)+up*r(.14,.37)+normal*r(-.2,.2),r(.13,.22),color,true)
	for j in 34:
		var foot:=center+axis*r(-1.16,1.16)
		var side:=r(-1.,1.)
		var pos:=foot+normal*(.29*side)+up*(height9(foot)*(.67-.37*absf(side)))
		var dir:=normal*(.125*side)+up*r(.14,.29)+axis*r(-.16,.16)
		var tone:=color.lerp(Color("95b84b"),r(.04,.31)*(1.-.56*absf(side)))
		shoot(pos,dir,r(.17,.29),tone,false)
	for j in 16:
		var foot:=center+axis*r(-1.16,1.16)
		var side:=r(-1.,1.)
		var pos:=foot+normal*(.24*side)+up*(height9(foot)*.68)
		var dir:=normal*(.18*side)+up*r(.26,.51)+axis*r(-.24,.24)
		var tone:=color.lerp(Color("adcb56"),r(.13,.5))
		shoot(pos,dir,r(.115,.19),tone,true)
	for j in 16:
		var foot:=center+axis*r(-1.12,1.12)
		var side:=1. if j%2==0 else -1.
		var pos:=foot+normal*side*.28+up*r(.05,.21)
		shoot(pos,normal*side*.15+up*r(.12,.27),r(.11,.18),color.lerp(Color("b4bd46"),r(.09,.27)),true)
	for j in 3:
		var p:=center+axis*r(-1.,1.)+up*height9(center)
		var c:=Color("e1b54c") if warmth>.48 and j==0 else Color("bacc63").lerp(color,.45)
		shoot(p,up*r(.19,.36)+normal*r(-.25,.25),.113,c,true)

# Los extremos se determinan globalmente para evitar juntas entre sectores.
static func indexar(tramos:Array, paso:int)->Dictionary:
	var conectados:={}
	var grupos:={}
	if tramos.size()%3!=0:return grupos
	for i in range(1,tramos.size(),3):
		var p:Vector3=tramos[i].origin
		conectados[Vector2i((Vector2(p.x,p.z)*10.).round())]=true
	for i in range(0,tramos.size(),3):
		var medio:Transform3D=tramos[i+1]
		var eje:Vector3=(tramos[i+2].origin-tramos[i].origin).normalized()
		var a:=medio.origin-eje*2.3
		var b:=medio.origin+eje*2.3
		var izq:=not conectados.has(Vector2i((Vector2(a.x,a.z)*10.).round()))
		var der:=not conectados.has(Vector2i((Vector2(b.x,b.z)*10.).round()))
		var sector:=Vector2i((Vector2(medio.origin.x,medio.origin.z)/paso).floor())
		if not grupos.has(sector):grupos[sector]=[]
		grupos[sector].append([medio.origin,eje,medio.basis.z.normalized(),izq,der])
	return grupos

var _malla_datos: Array = []

func generar(tramos:Array, material:ShaderMaterial, proximidad:Image, ancho:float):
	calcular(tramos,proximidad,ancho)
	montar(material)

## 2/1/2027: puede correr en un hilo; no toca nodos ni el RenderingServer.
func calcular(tramos:Array, proximidad:Image, ancho:float):
	blue=proximidad
	width=ancho
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for datos in tramos:
		strip.callv(datos)
	_malla_datos=st.commit_to_arrays()
	st=null

func montar(material:ShaderMaterial):
	var mesh:=ArrayMesh.new()
	if _malla_datos[Mesh.ARRAY_VERTEX]!=null and not _malla_datos[Mesh.ARRAY_VERTEX].is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_malla_datos)
		mesh.surface_set_material(0,material)
	var m:=MeshInstance3D.new()
	m.mesh=mesh
	add_child(m)
	_malla_datos=[]
