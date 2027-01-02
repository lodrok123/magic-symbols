extends Node3D
const Casillas = preload("casillas.gd")
var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()
var up := Vector3.UP
var tint := 1.0
var moss
const FUERA_DE_FOCO := 0.04

## 31/12/2026: si el bosque lleva la hierba EN FOCOS (los mapas con `; focos_hierba`: `presentacion/acabado_bosque/bosque01_hierba.gd`), matas y flores salen en los focos y apenas fuera. No gasta `rng`: lo demás queda donde estaba.
func brota(scene, p:Vector3)->bool:
	if not scene.has_method("foco_en") or scene.focos().is_empty():return true
	return fposmod(sin(p.x*12.9898+p.z*78.233)*43758.5453,1.0)<maxf(scene.foco_en(Vector2(p.x,p.z)/2.3),FUERA_DE_FOCO)

func rnd(a:float,b:float)->float:
	return rng.randf_range(a,b)

func delta(r:float)->Vector3:
	return Vector3.RIGHT.rotated(up,rnd(0,TAU))*r

func v(p:Vector3,c:Color,k:float):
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

var _malla_datos: Array = []
var sellos: Array = []      ## [punto, radio] para `musgo.stamp`: la máscara es compartida y se escribe en el hilo principal

func plant(scene,data:Dictionary,ao:Image,first:Vector2i,paso:int):
	calcular(Casillas.new(scene,first,paso),data,ao,first,paso)
	for s in sellos:moss.stamp(s[0],s[1],true)
	montar()

## 2/1/2027: puede correr en un hilo; no toca nodos ni el RenderingServer. `scene` es una `casillas.gd`.
func calcular(scene,data:Dictionary,ao:Image,first:Vector2i,paso:int):
	rng.seed=45102
	var mask:Image=data.mapa
	var lab:Image=data.lab_mapa
	var base:Image=data.lab_base
	var width:float=scene._lado*2.3
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var counts:=[0,0,0,0,0]
	var noise:=FastNoiseLite.new()
	noise.frequency=.62
	noise.seed=65
	for iz in range(first.y,first.y+paso):
		for ix in range(first.x,first.x+paso):
			rng.seed=45102+ix*7103+iz*91733
			for repeat in 5:
				var p:=Vector3(ix+rng.randf(),0,iz+rng.randf())
				if minf(p.x,p.z)<.3 or maxf(p.x,p.z)>width-.3:continue
				var cell:=Vector2i(floori(p.x/2.3),floori(p.z/2.3))
				p.y=scene.y_pies(cell)
				if scene._letra(cell) in ["~","b","#"] or not scene.siembra(cell):continue
				var uv:=Vector2(p.x,p.z)/width
				var w:=mask.get_pixelv(Vector2i(uv*Vector2(mask.get_size())))
				var cover:=lab.get_pixelv(Vector2i(uv*Vector2(lab.get_size())))
				var foot:=base.get_pixelv(Vector2i(uv*Vector2(base.get_size())))
				var light:=ao.get_pixelv(Vector2i(uv*Vector2(ao.get_size()))).r
				var field:=noise.get_noise_2d(p.x,p.z)
				var road:=maxf(w.b,cover.g)
				var edge:=4.*road*(1.-road)
				var center:=smoothstep(.48,.95,road)
				var moist:=maxf(foot.g,1.-light)
				tint=(.64+.42*light)*rnd(.84,1.05)
				var green:=Color("487936").lerp(Color("becd4d"),clampf(.42+field*.77+light*.19,0.,1.))
				var scale5:=rnd(.72,1.26)
				var kind:=rng.randf()
				if kind<.50 and rng.randf()<(1.-center)*(.48+edge*.65+field*.68)*(1.-w.g*.85) and brota(scene,p):
					counts[0]+=1
					var flowers:=field>.06 and rng.randf()<.31
					var petal:=Color("fff2ba") if rng.randf()<.74 else Color("edaf40")
					for j in rng.randi_range(2,5):
						var q:=p+delta(rnd(.012,.22))
						tuft(q,rnd(.084,.19)*scale5,green)
						if flowers and j<3:
							flower(q,rnd(.16,.27)*scale5,petal)
							counts[1]+=1
				elif kind<.67 and kind>=.50 and rng.randf()<(.16+.51*edge+.23*w.g+.13*moist):
					counts[2]+=1
					var rock:=Color("897259").lerp(Color("ada588"),rng.randf())
					for j in rng.randi_range(2,4):
						var q:=p+delta(rnd(.02,.17))
						var r:=rnd(.036,.103)*scale5*(1.-center*.4)
						sellos.append([q,r*2.35])
						pebble(q-up*r*.12,r,r*.63,rock.lerp(Color("666442"),.27))
						if moist>.28 or field>.19:
							pebble(q+up*r*.30+Vector3.RIGHT*r*.20,r*.67,r*.30,Color("72883e"))
							counts[4]+=1
				elif kind>=.67 and rng.randf()<.11+edge*.36+.49*cover.a+.33*moist:
					counts[3]+=1
					for j in rng.randi_range(3,8):
						var q:=p+delta(rnd(.02,.32))+up*rnd(.004,.012)
						leaf(q,delta(rnd(.075,.155))+up*rnd(.005,.028),rnd(.021,.044),Color("ad5825").lerp(Color("eeb838"),rng.randf()),.012)
				elif moist>.32 and rng.randf()<.55:
					for j in 5:
						pebble(p+delta(rnd(.04,.21)),rnd(.045,.126),rnd(.021,.048),Color("637e39"))
						counts[4]+=1
	if counts.max()!=0:_malla_datos=st.commit_to_arrays()

func montar():
	if _malla_datos.is_empty():return
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_malla_datos)
	mesh.surface_set_material(0,m)
	var mi:=MeshInstance3D.new()
	mi.mesh=mesh
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	_malla_datos=[]
