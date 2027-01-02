extends Node3D
const Casillas = preload("casillas.gd")
var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()
var up := Vector3.UP
var tint := 1.0

const FUERA_DE_FOCO := 0.04

## 31/12/2026: si el bosque lleva la hierba EN FOCOS (los mapas con `; focos_hierba`: `presentacion/acabado_bosque/bosque01_hierba.gd`), matas y flores salen en los focos y apenas fuera. No gasta `rng`: lo demás queda donde estaba.
func brota(scene, p:Vector3)->bool:
	if not scene.has_method("foco_en") or scene.focos().is_empty():return true
	return fposmod(sin(p.x*12.9898+p.z*78.233)*43758.5453,1.0)<maxf(scene.foco_en(Vector2(p.x,p.z)/2.3),FUERA_DE_FOCO)

## Con la hierba en focos, cada corro se llena por dentro (fuera casi no queda nada, y sin esto algunos se veían pobres). Deja `rng` como estaba: lo demás no se mueve.
const CORRO_DESDE := 0.45
const CORRO_MATAS := 2
func _corro(scene, p:Vector3, cielo:float)->void:
	if not scene.has_method("foco_en") or scene.focos().is_empty():return
	var f:float=scene.foco_en(Vector2(p.x,p.z)/2.3)
	if f<CORRO_DESDE:return
	var estado:=rng.state
	rng.seed=hash(Vector2i(roundi(p.x*100.),roundi(p.z*100.)))
	if rng.randf()<f*.8:
		var color:=Color("568040").lerp(Color("c3cd58"),rnd(.1,.83)*cielo)
		for j in CORRO_MATAS:tuft(p+delta(rnd(.02,.30)),rnd(.17,.36)*lerpf(.7,1.,f),color)
	rng.state=estado

func rnd(a:float,b:float)->float:
	return rng.randf_range(a,b)

func delta(r:float)->Vector3:
	return Vector3.RIGHT.rotated(up,rnd(0,TAU))*r

var hay_hojas:=false

func v(p:Vector3,c:Color,k:float):
	hay_hojas=true
	st.set_color(Color(c.r*k*tint,c.g*k*tint,c.b*k*tint,1.0))
	st.add_vertex(p)

func leaf(p:Vector3,d:Vector3,w:float,c:Color,arch:float):
	var a:=up.cross(d).normalized()*w
	var m:=p+d*.48+up*arch
	var ridge:=m+up*w*.38
	for side in [-1.,1.]:
		var edge:Vector3=m+a*side
		var light:=1.0 if side>0 else .7
		v(p,c,.36);v(edge,c,light);v(ridge,c,1.04)
		v(ridge,c,1.04);v(edge,c,light);v(p+d,c,1.29)

func pebble(p:Vector3,r:float,h:float,col:Color):
	var t:=rnd(0,TAU)
	var ring:Array[Vector3]=[]
	for j in 6:
		var a:=t+j*TAU/6.
		ring.append(Vector3(cos(a),0,sin(a)*.78)*r*rnd(.78,1.1))
	for j in 6:
		var a:=ring[j]
		var b:=ring[(j+1)%6]
		var l:=p+a*.7+up*h*.74
		var m:=p+b*.7+up*h*.74
		var f:=.68+.21*cos(t+j*TAU/6.)
		v(p+a-up*.014,col,.33);v(l,col,f);v(m,col,f)
		v(p+a-up*.014,col,.33);v(m,col,f);v(p+b-up*.014,col,.34)
		v(l,col,1.01);v(m,col,1.03);v(p+up*h,col,1.2)

func tuft(p:Vector3,s:float,green:Color):
	var t:=rnd(0,TAU)
	for j in 8:
		var axis:=Vector3.RIGHT.rotated(up,t+j*2.4)
		leaf(p+axis*s*.12-up*.009,(axis*rnd(.36,.95)+up*rnd(.49,1.25))*s,s*rnd(.057,.135),green,s*.16)

func flower(p:Vector3,s:float,col:Color):
	var q:=p+up*s+delta(s*.23)
	leaf(p,q-p,.009,Color("688a34"),.0)
	var angle:=rnd(0,TAU)
	for k in 5:
		var dir:=Vector3.RIGHT.rotated(up,k*TAU/5.+angle)
		leaf(q,dir*s*.215+up*s*.086,s*.093,col,.006)
	pebble(q+up*.005,s*.092,s*.078,Color("ffc745"))

func stem7(a:Vector3,b:Vector3,r:float,end:float,c:Color):
	var lateral:Vector3=up.cross(b-a).normalized()
	if lateral.is_zero_approx():lateral=Vector3.RIGHT
	var ortho:Vector3=(b-a).cross(lateral).normalized()
	for j in 5:
		var s:=TAU*j/5.
		var dir:=lateral*cos(s)+ortho*sin(s)
		var other:=lateral*cos(s+TAU/5.)+ortho*sin(s+TAU/5.)
		var k:=.65+.37*dir.y
		v(a+dir*r,c,k);v(a+other*r,c,k);v(b+dir*end,c,k+.08)
		v(b+dir*end,c,k+.08);v(a+other*r,c,k);v(b+other*end,c,k+.14)

func fern7(p:Vector3,s:float):
	for j in 5:
		var d:=delta(1.)
		var c:=Color("387653").lerp(Color("acbe43"),rnd(.12,.77))
		var prev:=p
		for i in range(1,7):
			var t:=i/6.
			var tip:=p+s*(d*t*.86+up*(1.55*t-t*t))
			stem7(prev,tip,.008,.006,c)
			for side in [-1,1]:
				leaf(tip,(d*.13+up.cross(d)*float(side)*(.26-.18*t))*s,.039*s,c,.021)
			prev=tip

var _viento: Array = []
var _polvo: Array = []

func grow(scene,fields:Dictionary,first:Vector2i,paso:int,anchors:Dictionary,windmat:ShaderMaterial,dustmat:ShaderMaterial):
	calcular(Casillas.new(scene,first,paso),fields,first,paso,anchors)
	montar_viento(windmat)
	montar_polvo(dustmat)

## 2/1/2027: puede correr en un hilo; no toca nodos ni el RenderingServer. `scene` es una `casillas.gd`.
func calcular(scene,fields:Dictionary,first:Vector2i,paso:int,anchors:Dictionary):
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	rng.seed=707
	for loc in anchors:
		var start:Vector3=loc
		var key:String=anchors[loc]
		start.y=1.035
		if key=="tronco_musgoso":
			for j in 8:
				var foot:=start+delta(rnd(.19,.42))
				tuft(foot,rnd(.06,.16),Color("819c38"))
				pebble(foot,.069,.037,Color("698032"))
				leaf(foot+up*.02,delta(.103),.048,Color("cb8739"),.011)
		elif "tronco" in key or "arbol" in key or "pino" in key:
			var rot:=rnd(0.,TAU)
			for j in 5:
				var dir:=Vector3.RIGHT.rotated(up,rot+1.257*j+rnd(-.3,.3))
				var span:=rnd(.72,1.08)
				var prev:=start+up*.15
				var phase:=rnd(0.,TAU)
				for i in range(1,13):
					var t:=i/12.
					var tip:=start+dir*(span*t)+up.cross(dir)*(.074*sin(t*7.+phase)*t)+up*(.15*exp(-5.*t)-.036*t+.011*sin(t*10.))
					stem7(prev,tip,.091-.0067*(i-1),.093-.0067*i,Color("997340").lerp(Color("87923a"),.43+.28*sin(t*7.+phase)))
					if i in [5,8]:tuft(tip+up*.018,.082,Color("8b9b3d"))
					prev=tip
		else:
			for i in 12:
				var root:=start+delta(rnd(.34,.91))
				tuft(root,.14,Color("91a838"))
				pebble(root,.083,.045,Color("647036"))
	for iz in range(first.y,first.y+paso):
		for ix in range(first.x,first.x+paso):
			rng.seed=89101+ix*1703+iz*70553
			for i in 3:
				var p:=Vector3(ix+rng.randf(),1.035,iz+rng.randf())
				if minf(p.x,p.z)<.1 or maxf(p.x,p.z)>scene._lado*2.3-.1:continue
				var cell:=Vector2i(floori(p.x/2.3),floori(p.z/2.3))
				if scene._letra(cell) in ["~","b","#"] or not scene.siembra(cell):continue
				p.y=scene.y_pies(cell)
				var uv:=Vector2i(Vector2(p.x,p.z)*8./2.3)
				var sf:Color=fields.suelo7.get_pixelv(uv)
				var prox:Color=fields.prox7.get_pixelv(uv)
				var sky:Color=fields.copa7.get_pixelv(uv)
				tint=.60+.41*sky.g
				if sf.b>.69:continue
				var a:=rng.randf()
				var planta:=brota(scene,p)
				if not planta and a<.71:continue
				var color:=Color("568040").lerp(Color("c3cd58"),rnd(.1,.83)*sky.g)
				if prox.b>.31 and a<.67:
					for j in 6:
						var x:=p+delta(rnd(.05,.20))
						tuft(x,rnd(.19,.42),Color("7eac58"))
						if j==0:
							var tip:=x+up*.54
							stem7(x,tip,.009,.006,color)
							stem7(tip,tip+up*.12,.028,.021,Color("97532d"))
				elif a<.19 and sf.a>.49:
					fern7(p,rnd(.29,.55))
				elif a<.35 and sky.g<.84:
					for j in 3:
						var x:=p+delta(.12)
						var h:=rnd(.065,.14)
						stem7(x,x+up*h,.023,.016,Color("e1ca95"))
						pebble(x+up*h,h*.63,h*.42,Color("b76539"))
				elif a<.48 and sky.g>.71 and sf.a>.54:
					var petal:=Color("ffde83") if rng.randf()<.64 else Color("fff7db")
					for j in 5:
						var x:=p+delta(rnd(.02,.24))
						tuft(x,.14,color)
						flower(x,rnd(.15,.31),petal)
				elif a<.71 and sf.a>.44:
					for j in 4:tuft(p+delta(rnd(.01,.27)),rnd(.14,.37),color)
				elif a>.84 and (sky.b>.19 or prox.r>.12):
					var tip:=p+delta(.37)+up*.021
					stem7(p,tip,.024,.009,Color("845932"))
					stem7(p.lerp(tip,.54),tip+delta(.12),.012,.003,Color("726042"))
					for j in 6:leaf(p+delta(.26)+up*.01,delta(.135),.043,Color("c48632"),.018)
				elif planta and prox.g>.1:tuft(p,.095,color)
				_corro(scene,p,sky.g)
	if hay_hojas:_viento=st.commit_to_arrays()
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var p:=Vector3(first.x+rnd(0.,paso),1.035+rnd(.2,2.1),first.y+rnd(0.,paso))
		var size:=rnd(.007,.019)
		if i%10==0:leaf(p,delta(.09),.032,Color("e6ad3f"),.02)
		elif i%13==0:
			for sign7 in [-1.,1.]:leaf(p,Vector3(.054*float(sign7),.033,.017),.019,Color("ffdf82"),.012)
		else:pebble(p,size,size,Color("ffe493"))
	_polvo=st.commit_to_arrays()

func montar_viento(windmat:ShaderMaterial):
	if _viento.is_empty():return
	add_child(_malla(_viento,windmat))
	_viento=[]

func montar_polvo(dustmat:ShaderMaterial):
	var dust:=_malla(_polvo,dustmat)
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	_polvo=[]

func _malla(datos:Array,material:Material)->MeshInstance3D:
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos)
	mesh.surface_set_material(0,material)
	var mi:=MeshInstance3D.new()
	mi.mesh=mesh
	return mi
