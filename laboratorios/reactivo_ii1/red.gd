extends Node3D
## Enlaces físicos locales. Solo el impacto original procede del lanzador.
const F=preload("res://nucleo/fire_rune.tres")
const A=preload("res://nucleo/water_rune.tres")
const Q=preload("res://laboratorios/reactivo_ii1/quemadura.gd")
var sala
var piezas:Array
var enlaces:=[]
var marcas:=[]
var exposicion:={}
var transferido:={}
var viento:=0.
var perdio:=false
var barra:MeshInstance3D
var viga:Node3D
var nivel:=0.
var estado:=""
var via:=""
var cargas:=[0,0]
var fuentes:=[0,0]
var rotas:=0
var foco:=0.
var seno:=0.
var directos:=0
var pulsos:={}
var geometria:=""

func montar(owner_sala):
	sala=owner_sala
	piezas=sala.piezas
	if sala.numero==1:
		viga=Node3D.new()
		add_child(viga)
		viga.position=piezas[1].origen+Vector3(0,2.38,-.55)
		barra=Q.vara(viga,Vector3(-3.2,.15,.28),Vector3(3.2,.15,.28),.082,"976242")
		for j in 3:
			var x:float=piezas[j].origen.x-viga.position.x
			sala.piezas[0].bloque(viga,Vector3(x,0,0),Vector3(2.2,.22,.52),"775036")
			var c=Q.vara(self,piezas[j].origen+Vector3.UP*1.14,viga.position+Vector3(x,0,0),.044,"e3b277")
			marcas.append(c)
		for x in [-3.34,3.34]:
			Q.vara(self,viga.position+Vector3(x,-2.36,0),viga.position+Vector3(x,.3,0),.105,"553a24")
	elif sala.numero in [2,12,13]:
		if sala.numero in [12,13]:
			viga=Node3D.new()
			add_child(viga)
			viga.position=piezas[piezas.size()>>1].origen+Vector3(0,0,-1.2)
			for j in range(-4,5):
				piezas[0].bloque(viga,Vector3(j*.75,0,0),Vector3(.71,.2,1.15),"965e39" if j%2==0 else "ac7347")
			for x in [-3.1,3.1]:
				Q.vara(self,viga.position+Vector3(x,.08,0),viga.position+Vector3(x,2.7,0),.09,"514436")
			if sala.numero==12:
				for x in [-2.7,2.7]:
					marcas.append(Q.vara(viga,Vector3(x,.13,0),Vector3(0,-.82,1.2),.043,"d1a96a"))
			if sala.numero==13:
				for i in [0,4]:
					var pos:Vector3=piezas[i].origen
					Q.vara(self,pos+Vector3.UP*.7,viga.position+Vector3(signi(i-2)*3.1,.7,0),.09,"b47b40")
					for j in 2:marcas.append(piezas[i].bloque(self,pos+Vector3((j-.5)*.51,1.54,.56),Vector3(.44,.16,.35),"544939"))
		for i in piezas.size():
			for j in range(i+1,piezas.size()):
				if sala.numero==13 and (i==0 or j==4):continue
				if piezas[i].celda.distance_to(piezas[j].celda)>1.05:continue
				var a:Vector3=piezas[i].origen+Vector3.UP*.54
				var b:Vector3=piezas[j].origen+Vector3.UP*.54
				var mecha=Q.vara(self,a,b,.065,"b8874e")
				var brasa=piezas[0].bloque(self,a,Vector3(.17,.17,.17),"ff641d")
				brasa.material_override.emission_enabled=true
				brasa.material_override.emission=Color("ff7326")
				brasa.hide()
				enlaces.append([i,j,mecha,brasa])
	elif sala.numero==3:
		var a:Vector3=piezas[3].origen+Vector3.UP*.76
		var b:Vector3=piezas[2].origen+Vector3.UP*.56
		marcas.append(Q.vara(self,a,b,.11,"9c6138"))
		for i in 4:
			var f:float=.15+i*.21
			Q.vara(self,a.lerp(b,f),a.lerp(b,f+.04),.145,"d2a658")

func aplicar(p,fuente,dir:Vector3,causa:String):
	if p.estado.integridad<=0:return
	var previo:=Lanzador3D.ultimo_impacto
	Lanzador3D.ultimo_impacto=Vector3.INF
	p.on_spell_hit(fuente,dir)
	Lanzador3D.ultimo_impacto=previo
	PlayLog.event("ii_transferencia",{"sala":sala.numero,"destino":p.name,"causa":causa,"resultado":p.estado.ultimo})

func contacto(p,r,d:Vector3,h):
	if not h:return
	directos+=1
	var pulso:bool=h.resuena>0 or h.glifos.get("raido",0)>0
	geometria="Pulso" if pulso else ("Muro" if h.es_muro else ("Haz" if h.haz else "Flecha"))
	PlayLog.event("ii_geometria",{"sala":sala.numero,"pieza":p.name,"forma":geometria,"elemento":h.elemento,"glifos":h.glifos})
	if sala.numero==3 and p==piezas[2] and h.elemento=="viento":
		viento=3.0 if pulso or h.haz else 1.05
		via="Turbina de viento"
		sala.ultimo="Viento   ·   Palas impulsadas"
	if sala.numero==3 and p==piezas[0] and pulso:
		p.estado.activa=true
		p.estado.velocidad=maxf(5.2,p.estado.velocidad)
	if sala.numero==12 and p==piezas[1] and h.elemento=="tierra":transferido["golpe"]=true
	if sala.numero==11:return
	if pulso:
		# Una sola onda por impacto, sin recursión entre receptores.
		var id:int=h.get_instance_id()
		if pulsos.get(id,-5.)+.25>sala.tiempo:return
		pulsos[id]=sala.tiempo
		onda(p.global_position)
	for q in piezas:
		if p==q or q.estado.integridad<=0:continue
		var v:Vector3=q.global_position-p.global_position
		var plano:=Vector3(d.x,0,d.z).normalized()
		var avance:=v.dot(plano)
		var lado:float=(v-plano*avance).length()
		var causa:=""
		if pulso and v.length()<2.58:causa="Pulso"
		elif h.haz and avance>.2 and avance<=4.85 and lado<.62 and p.estado.tipo in ["cuerda","tela","vegetal","gas"]:causa="Haz"
		elif h.es_muro and absf(avance)<.68 and lado<=2.46:causa="Muro"
		if causa=="":continue
		if h.elemento not in ["fuego","agua"]:continue
		# El agua salpica y el calor pasa a través de fibras. No perfora piedra.
		if causa=="Haz" and avance>3.0:
			var cortado:=false
			for ob in piezas:
				if ob==p or ob==q:continue
				var dif:Vector3=ob.global_position-p.global_position
				if dif.dot(plano)>0 and dif.dot(plano)<avance and dif.cross(plano).length()<.7 and ob.estado.tipo not in ["cuerda","tela","vegetal","gas"] and ob.estado.integridad>0:cortado=true
			if cortado:continue
		if h.elemento=="fuego" and q.estado.base.ardiendo:continue
		aplicar(q,F if h.elemento=="fuego" else A,v.normalized(),causa)
		via=causa

func onda(p:Vector3):
	var n=MeshInstance3D.new()
	var anillo=TorusMesh.new()
	anillo.inner_radius=.92
	anillo.outer_radius=1.
	n.mesh=anillo
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color=Color("ffe8a6")
	n.material_override=m
	n.position=p+Vector3.UP*.35
	n.scale=Vector3.ONE*.2
	add_child(n)
	var tw=n.create_tween()
	tw.tween_property(n,"scale",Vector3(2.56,.35,2.56),.32)
	tw.parallel().tween_property(m,"albedo_color:a",0.,.34)
	tw.tween_callback(n.queue_free)

func pared(c:Vector2i,id:int):
	for p in piezas:
		if p.celda.y!=c.y or absi(p.celda.x-c.x)>1 or p.estado.base.ardiendo or p.estado.integridad<=0:continue
		var key="pared%d_%s"%[id,p.name]
		if transferido.has(key):continue
		exposicion[key]=exposicion.get(key,0.)+.08
		if exposicion[key]<.24:continue
		transferido[key]=true
		aplicar(p,F,Vector3.FORWARD,"Muro")
		via="Muro"
		geometria="Muro"

func campo():
	for z in sala.lz._zonas_v2:
		if not is_instance_valid(z) or z.elemento!="fuego":continue
		if z.muro==null and z.get_meta("gesto","") not in ["muro","muro_avanza"]:continue
		for c in z.celdas:
			if sala.numero==1:pared(c,z.get_instance_id())
			elif sala.numero==2:
				for p in piezas:
					if p.celda==c and not p.estado.base.ardiendo:pared(c,z.get_instance_id())
	for muro in sala.lz._solideces_v2:
		if is_instance_valid(muro) and muro.elemento=="fuego":
			for c in muro.celdas:pared(c,muro.get_instance_id())
	for b in sala.lz.barreras_vivas:
		var v=b.vivo.get_ref()
		if not is_instance_valid(v) or not v.activo or v.h.elemento!="fuego":continue
		var c:Vector2i=Terreno3D.celda_de(v.p)
		pared(c,v.get_instance_id())
	for g in sala.lz.suelos_vivos():
		if not g.activo or g.elemento not in ["agua","fuego"]:continue
		for p in piezas:
			if p.celda!=g.celda:continue
			var key=str(g.get_instance_id())+str(p.name)
			if transferido.has(key):continue
			transferido[key]=true
			aplicar(p,F if g.elemento=="fuego" else A,Vector3.UP,"Suelo")
			via="Suelo"

func propagar(dt:float):
	for link in enlaces:
		var a=piezas[link[0]]
		var b=piezas[link[1]]
		var brasa=link[3]
		brasa.hide()
		if a.estado.base.ardiendo==b.estado.base.ardiendo:continue
		if b.estado.base.ardiendo:
			var tmp=a
			a=b
			b=tmp
		if b.estado.integridad<=0:continue
		var clave=str(a.name)+str(b.name)
		if transferido.has(clave):continue
		var velocidad:float=1.7 if a.estado.tipo=="gas" else .85
		var f:float=exposicion.get(clave,0.)+dt*velocidad
		exposicion[clave]=f
		brasa.visible=true
		brasa.position=a.origen.lerp(b.origen,minf(f,1.))+Vector3.UP*.54
		if f>=1:
			transferido[clave]=true
			link[2].material_override.albedo_color=Color("47372e")
			aplicar(b,F,(b.origen-a.origen).normalized(),"Mecha")
			if b.estado.base.ardiendo:via="Propagación"

func paso(dt:float)->bool:
	seno+=dt
	if seno>.08:
		seno=0
		campo()
	match sala.numero:
		1:
			if geometria=="Muro":barra.material_override.albedo_color=Color("f79941")
			rotas=0
			for i in 3:
				marcas[i].visible=piezas[i].estado.integridad>0
				if not marcas[i].visible:rotas+=1
			nivel=move_toward(nivel,rotas/3.,dt*.88)
			viga.position.y=piezas[1].origen.y+2.38-nivel*2.15
			estado="Amarres libres  %d / 3    ·    %s"%[rotas,geometria]
			return nivel>=.99
		2:
			propagar(dt)
			var arbol=piezas[2].estado
			if arbol.integridad<=0:perdio=true
			var libres:bool=piezas[0].estado.integridad<=0 and piezas[4].estado.integridad<=0
			var peligro:=false
			for p in piezas:
				if p.estado.base.ardiendo:peligro=true
			estado="Izquierda %s    ·    Derecha %s    ·    Mata %s"%["✓" if piezas[0].estado.integridad<=0 else "atada","✓" if piezas[4].estado.integridad<=0 else "atada","perdido · Inicio" if perdio else ("arde" if arbol.base.ardiendo else ("húmedo" if arbol.base.humedad>0 else "viva"))]
			return libres and not peligro and not perdio
		3:
			sala.transmision.mover(dt)
			var a=piezas[0].estado
			var b=piezas[1].estado
			var agua=piezas[2].estado
			var caldera=piezas[3].estado
			marcas[0].material_override.albedo_color=Color("9c6138").lerp(Color("ff962b"),clampf((caldera.base.temperatura-20.)/108.,0,1))
			if agua.presion>0 and via=="":via="Ebullición directa"
			if caldera.base.temperatura>85 and agua.fluido.agua>=1:
				aplicar(piezas[2],F,Vector3.FORWARD,"Conducción")
				caldera.base.temperatura-=78
				via="Conducción térmica"
			var avance:float=a.recorrido
			sala.peso.position.y=sala.rueda.position.y+.8-avance*.52
			viento=maxf(0,viento-dt)
			var libre:bool=avance>=3.55 and b.integridad<=0
			var fuerza:float=agua.presion*6.+(1.7 if viento>0 else 0.)
			if libre:
				sala.eje+=dt*fuerza
				sala.rueda.rotation.z=sala.eje
			estado="Tope %s    ·    Freno %s    ·    Vapor %d %%    ·    Giro %d %%"%["✓" if avance>=3.55 else "—","✓" if b.integridad<=0 else "—",agua.presion*100,mini(100,int(100*sala.eje/PI))]
			return sala.eje>=PI
		12,13:
			propagar(dt)
			var telar:bool=sala.numero==12
			var arde:=false
			for p in piezas:
				if p.estado.base.ardiendo:arde=true
			var listo:=false
			var altura:float=piezas[0].origen.y
			if telar:
				perdio=piezas[0].estado.integridad<=0 or piezas[2].estado.integridad<=0
				listo=piezas[1].estado.integridad<=0
				for tirante in marcas:tirante.visible=not listo
				var fuego:bool=piezas[1].estado.quemado>0
				via=("Mixta · golpe y llama" if transferido.has("golpe") else "Soga quemada") if fuego else "Rotura mecánica"
				estado="Paños  %d %%  ·  %d %%     |     Soga %s"%[ceil(piezas[0].estado.integridad),ceil(piezas[2].estado.integridad),"libre" if listo else "atada"]
			else:
				perdio=piezas[2].estado.integridad<=0
				for j in 2:
					var metal=piezas[j*4].estado
					var barril=piezas[1+j*2].estado
					if barril.quemado>=1.55 and cargas[j]<2:
						cargas[j]=2
						fuentes[j]|=1
					if metal.base.temperatura>=85 and cargas[j]<2:
						metal.base.temperatura-=78
						cargas[j]+=1
						fuentes[j]|=2
					for b in 2:marcas[j*2+b].material_override.albedo_color=Color("ffb23d" if cargas[j]>b else "544939")
				listo=cargas[0]+cargas[1]==4
				via=["","Aceite","Metal","Mixta · aceite y metal"][fuentes[0]|fuentes[1]]
				estado="Calderas   %d/2  ·  %d/2     |     Madera  %d %%     |     Humedad  %d %%"%[cargas[0],cargas[1],ceil(piezas[2].estado.integridad),piezas[2].estado.base.humedad*100]
			if perdio:estado="Paño perdido · Inicio para repetir" if telar else "Puente quemado · Inicio para repetir"
			elif arde:estado+="  ·  Fuego activo"
			nivel=move_toward(nivel,1. if listo and not arde and not perdio else 0.,dt)
			viga.position.y=altura+(.22+2.03*(1.-nivel) if telar else .2+1.85*nivel)
			return nivel>=1.
		11:
			estado="La humedad retrasa el fuego. El agua también apaga una llama activa."
			return sala.datos.has("apaga")
	return false


func calentar_riel(c:Vector2i):
	if transferido.has("riel"):return
	transferido.riel=true
	geometria="Muro"
	via="Muro"
	barra.material_override.albedo_color=Color("ff993c")
	var t=create_tween()
	t.tween_interval(.38)
	t.tween_callback(func():
		for p in piezas:
			if absi(p.celda.x-c.x)==1 and not p.estado.base.ardiendo:aplicar(p,F,Vector3.FORWARD,"Riel caliente"))
