extends Node3D
const Fuego=preload("res://presentacion/combustion_objeto_3d.gd")
var frente=Fuego.new()
var inicio:=100.0
var restos:=Node3D.new()
var sonido:=AudioStreamPlayer3D.new()
var humo:=CPUParticles3D.new()
var carbon:=false
var fogon:=false
var tipo:String
var pieza
var centro:=Vector3.ZERO
var fibras:=false
var marca:=0
var cordon:=false

static func vara(padre:Node,a:Vector3,b:Vector3,r:float,color:String)->MeshInstance3D:
	var n=MeshInstance3D.new()
	var cilindro=CylinderMesh.new()
	cilindro.radial_segments=7
	cilindro.rings=0
	cilindro.height=maxf(.001,a.distance_to(b))
	cilindro.top_radius=r
	cilindro.bottom_radius=r
	n.mesh=cilindro
	n.position=(a+b)*.5
	n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	n.material_override=mat
	padre.add_child(n)
	return n

static func tejer(p):
	var tela:bool=p.estado.tipo=="tela"
	for signo in [-1,1]:
		var x:float=.79*signo
		vara(p,Vector3(x,0,0),Vector3(x,1.96,0),.074,"69422a")
		for y in [.38,1.77]:
			vara(p,Vector3(x,y-.05,0),Vector3(x,y+.05,0),.092,"c2935b")
	if tela:
		for y in [.41,1.78]:vara(p,Vector3(-.84,y,0),Vector3(.84,y,0),.054,"855337")
		for i in 15:
			var x:float=-.665+i*.095
			vara(p.dibujo,Vector3(x,.26+.085*sin(i*7.0),.015),Vector3(x,1.8,.015),.024,"ffc883" if i%4==0 else "ba5335")
		for i in 12:
			var y:float=.52+.099*i
			vara(p.dibujo,Vector3(-.68,y,.04),Vector3(.68,y,.04),.024,"f5c27d" if i%3==0 else "a83524")
	else:
		for j in 3:
			for i in 18:
				var a:=Vector3.ZERO
				for k in 2:
					var f:float=(i+k)/18.0
					var t:float=f*TAU*3+j*TAU/3
					var b:=Vector3(1.58*f-.79,1.28-.22*sin(f*PI)+.066*cos(t),.066*sin(t))
					if k==1:vara(p.dibujo,a,b,.056,["ddb174","916035","f3cd87"][j])
					a=b

func montar(p):
	pieza=p
	tipo=p.estado.tipo
	fibras=tipo in ["cuerda","tela"]
	cordon=tipo=="cuerda"
	add_child(restos)
	add_child(frente)
	frente.copiar_materiales=true
	frente.escala_llamas=3.105 if fibras else 1.1025
	frente.cantidad_focos=10 if fibras else 9
	if DisplayServer.get_name()!="headless":frente.montar(p.dibujo,fibras)
	else:frente._caja=AABB(Vector3(-.72,0,-.72),Vector3(1.44,1.66,1.44))
	if tipo=="tela" and p.rol!="libro" and not frente.puntos.is_empty():
		frente.puntos.clear()
		for i in 9:
			for j in 8:
				frente.puntos.append(Vector3(-.64+.16*i,.46+.18*j,.135))
	add_child(sonido)
	sonido.stream=preload("res://audio/oga_fuego_crepita_loop.wav")
	sonido.volume_db=-12
	sonido.unit_size=12
	sonido.finished.connect(func():
		if frente.ardiendo:sonido.play())
	add_child(humo)
	humo.emitting=false
	humo.one_shot=true
	humo.explosiveness=.78
	humo.lifetime=.95
	humo.amount=18
	humo.mesh=SphereMesh.new()
	humo.mesh.radius=.087
	humo.mesh.height=.21
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	humo.mesh.material=mat
	humo.color=Color(.73,.92,1,.62)
	humo.gravity=Vector3.UP*.88
	humo.direction=Vector3.UP
	humo.spread=35
	humo.initial_velocity_min=.5
	humo.initial_velocity_max=1.35
	humo.scale_amount_min=.5
	humo.scale_amount_max=1.55

func contacto(punto:Vector3):
	var v:Vector3=to_local(punto)
	if fibras:
		v.z=.06
		v.x=clampf(v.x,-.67,.67)
		v.y=1.28-.22*cos(v.x*1.99) if cordon else clampf(v.y,.43,1.76)
	else:
		v=v.clamp(frente._caja.position,frente._caja.end)
	centro=v
	return to_global(v)

func reaccion(r:String,punto:Vector3):
	var global:Vector3=contacto(punto)
	if r in ["seca","apaga","vapor"]:
		humo.position=centro
		humo.restart()
		humo.emitting=true
	if r=="apaga":
		frente.apagar()
		sonido.stop()
	if pieza.estado.base.ardiendo and not frente.ardiendo:
		fogon=true
		inicio=pieza.estado.integridad
		if not frente.puntos.is_empty():frente.prender(global)
		else:frente.ardiendo=true
		sonido.play()
	if pieza.estado.integridad<=0:derrumbar()

func avanzar():
	if carbon:return
	if pieza.estado.integridad<=0:
		derrumbar()
		return
	if frente.ardiendo:
		var ratio:float=1.0-pieza.estado.integridad/maxf(1,inicio)
		frente.actualizar(ratio)
		if ratio>.65 and marca==0:
			marca=1
			var t=pieza.dibujo.create_tween()
			t.tween_property(pieza.dibujo,"rotation:x",.16,.5)
			t.parallel().tween_property(pieza.dibujo,"scale:y",pieza.dibujo.scale.y*.78,.65)

func derrumbar():
	if carbon:return
	carbon=true
	sonido.stop()
	if frente.ardiendo:frente.consumir()
	var t=pieza.dibujo.create_tween()
	t.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(pieza.dibujo,"scale:y",.025,.48)
	t.parallel().tween_property(pieza.dibujo,"rotation:x",.42,.45)
	t.tween_callback(pieza.dibujo.hide)
	var color:="302521" if fogon else "916039"
	for j in 13:
		var ang:=j*2.4+.22*sin(j*9.)
		var v:=Vector3(cos(ang),0,sin(ang))
		var pos:=v*(.18+.055*j)+Vector3.UP*(.2+.034*(j%3))
		var resto:MeshInstance3D
		if tipo=="vegetal":
			resto=vara(restos,Vector3.ZERO,Vector3.UP*(.33+.14*(j%4)),.048,color)
		else:
			var tam:=Vector3(.14,.08,.54+.14*(j%4))
			if fibras:tam=Vector3(.06,.046,.33)
			resto=pieza.bloque(restos,Vector3.ZERO,tam,color if j%3!=0 else "554139")
		resto.position=Vector3.UP*(.43+.09*(j%6))+v*.37
		var tw=resto.create_tween()
		tw.tween_interval(j*.018)
		tw.tween_property(resto,"position",pos,.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(resto,"rotation",Vector3(1.12 if tipo=="vegetal" else .08,ang,.1*(j%4)),.34)
		if fogon:
			var brasa=pieza.bloque(restos,pos+Vector3.UP*.086,Vector3(.04+.014*(j%3),.032,.078+.019*(j%3)),"ff7931")
			var m=brasa.material_override
			m.emission_enabled=true
			m.emission=Color("ff5216")
			brasa.rotation.y=ang
			m.emission_energy_multiplier=1.8
			var b=brasa.create_tween()
			b.tween_property(m,"emission_energy_multiplier",0.,3.0+.2*j)
			b.parallel().tween_property(m,"albedo_color",Color("3b3330"),3.0+.2*j)
	if tipo=="vegetal":
		for i in 5:vara(restos,Vector3.ZERO,Vector3(.28*cos(i*2.4),.48+.11*i,.27*sin(i*2.4)),.06,"372a20")
	if cordon:
		for s in [-1,1]:vara(restos,Vector3(.79*s,1.28,0),Vector3(.68*s,.74,.1),.067,"453427")

