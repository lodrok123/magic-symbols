extends Node3D
const Q=preload("res://laboratorios/reactivo_iv/quemadura.gd")
var s
var m
var ps:Dictionary
var compuerta:=Node3D.new()
var pist:MeshInstance3D
var nivel:MeshInstance3D
var llave:=Node3D.new()
var aguja:=Node3D.new()
var luz:=OmniLight3D.new()
var tubos:=[]
var flujos:=[]
var indicadores:=[]
var piloto:OmniLight3D
var llamas:=[]
var aceite:MeshInstance3D
var brasa:MeshInstance3D
var p0:Vector3
var p1:Vector3
var calor:=0.
var altura:=0.
var cubeta:Vector3
var borrar:={}
func caja(p:Vector3,t:Vector3,c:String,padre:Node=null):
	return ps.values()[0].bloque(self if padre==null else padre,p,t,c)
func luz_mat(n,color:String,f:=1.):
	n.material_override.emission_enabled=true
	n.material_override.emission=Color(color)
	n.material_override.emission_energy_multiplier=f
func pos(x:int,z:int)->Vector3:
	var c:=Vector2i(x,z)
	return Terreno3D.centro_de(c,Terreno3D.y_pies(c))
func tubo(a:Vector3,b:Vector3,color:String="ae6840"):
	var pieza=Q.vara(self,a,b,.115,color)
	tubos.append(pieza)
	for f in [.08,.85]:Q.vara(self,a.lerp(b,f),a.lerp(b,f+.07),.16,"d5a257")
func corriente(a:Vector3,b:Vector3,tipo:String):
	for i in 8:
		var g=caja(a,Vector3(.14,.11,.14),"63cfde")
		luz_mat(g,"8aeaf4" if tipo!="aceite" else "ffc54e")
		g.hide()
		flujos.append([g,a,b,tipo,i/8.])
func deposito(p:Vector3):
	cubeta=p
	caja(p,Vector3(1.75,.22,1.51),"565958")
	for lado in [-1,1]:
		caja(p+Vector3(.81*lado,.38,0),Vector3(.14,.88,1.55),"767772")
		for z in [-.69,.69]:caja(p+Vector3(.67*lado,.43,z),Vector3(.25,1.15,.22),"ba9059")
	for z in [-.68,.68]:caja(p+Vector3(0,.61,z),Vector3(1.68,.13,.14),"bf8c52")
	nivel=caja(p,Vector3(1.42,.12,1.25),"46b6d2")
	luz_mat(nivel,"307ca3",.65)
func foco(p:Vector3,color:String,radio:float,potencia:float):
	var l:=OmniLight3D.new()
	add_child(l)
	l.position=p
	l.light_color=Color(color)
	l.omni_range=radio
	l.omni_attenuation=1.15
	l.light_energy=potencia
	return l
func decorar(id:String,p:Vector3,tam:float,angulo:=0.):
	var obj=load("res://arte/piezas/"+id+".tscn").instantiate()
	add_child(obj)
	var limites:=AABB()
	for n in obj.find_children("*","MeshInstance3D",true,false):
		var a:AABB=(obj.global_transform.affine_inverse()*n.global_transform)*n.get_aabb()
		limites=a if not limites.has_volume() else limites.merge(a)
	if not limites.has_volume():return
	obj.rotation.y=angulo
	obj.scale=Vector3.ONE*tam/limites.size[limites.size.max_axis_index()]
	obj.position=p-obj.basis*Vector3(limites.get_center().x,limites.position.y,limites.get_center().z)
	for n in obj.find_children("*","CollisionObject3D",true,false):
		n.collision_layer=0
		n.collision_mask=0
func vaso(b:Vector3,radio:float)->CylinderMesh:
	var disco:=CylinderMesh.new()
	disco.height=.08
	disco.radial_segments=24
	disco.bottom_radius=radio
	disco.top_radius=radio
	return disco
func cerco(b:Vector3,r:float,h:float,ancho:float,c:String):
	var n:=MeshInstance3D.new()
	var aro:=TorusMesh.new()
	aro.inner_radius=r-ancho
	aro.outer_radius=r+ancho
	aro.rings=24
	aro.ring_segments=8
	n.mesh=aro
	add_child(n)
	n.position=b+Vector3.UP*h
	n.material_override=StandardMaterial3D.new()
	n.material_override.albedo_color=Color(c)
	return n
func ambiente():
	var tinta:String=["","66d8ee","ffc066","ff9550","7ce8c0","89baff"][s.numero]
	foco(pos(6,6)+Vector3.UP*5.,"d9edff",12.,7.)
	foco(pos(6,3)+Vector3.UP*2.7,tinta,7.,4.)
	for lado in [-1,1]:
		var x:int=6+lado*4
		var b:=pos(x,3)
		foco(pos(x,5)+Vector3.UP*3.1,"ffcc8a",7.5,4.6)
		decorar("columna_agrietada",b,3.8,lado*.36)
		decorar("muro_ruina",b+Vector3(-lado*2.,0,-1.25),3.7)
		decorar("helechos_cueva",b+Vector3(.32,0,.68),1.44)
		decorar("musgo_suelo",b,2.4)
		var lado_p:=b+Vector3(0,1.8,.82)
		caja(lado_p,Vector3(.61,.7,.43),"5a5039")
		var gema=caja(lado_p+Vector3.BACK*.23,Vector3(.31,.38,.16),tinta)
		gema.rotation.z=PI*.25
		luz_mat(gema,tinta,2.1)
		foco(lado_p+Vector3.BACK*.48,tinta,4.,1.9)
		var altar:=pos(6+lado*2,2)
		decorar(["","estatua_piedra","tinaja_ruina","pilar","raices_musgo","pilar_cascada"][s.numero],altar,3.2)
		if s.numero==4 or s.numero==5:
			decorar("helecho_ancho",altar+Vector3.BACK*.8,1.95)
			decorar("musgo_colgante",altar+Vector3.UP*1.35,1.7)
		if s.numero==3:
			for k in 7:Q.vara(self,b+Vector3(lado*(k-3)*.35,0,0),b+Vector3(lado*(k-3)*.35,2.35,0),.044,"574539")
		if s.numero==2:
			for k in 3:decorar("banco_castano",b+Vector3(-lado*1.74,0,k*.56),1.65)
		if s.numero in [1,4,5]:
			var v:=pos(x,4)+Vector3(-lado*.6,.08,0)
			var agua=caja(v,Vector3(1.,.07,6.6),"245f70")
			luz_mat(agua,"15667c",.36)
			for k in range(-4,5):
				for borde in [-1,1]:
					caja(v+Vector3(.57*borde,.065,.75*k),Vector3(.22,.24,.715),"787774")
				var ola=caja(v+Vector3(.12*sin(k),.055,.74*k),Vector3(.15+.3*absf(sin(k)),.02,.04),"85b7b9")
				luz_mat(ola,tinta,.52)
		for j in 3:decorar("piedra_est_musgo_"+str(j),b+Vector3(lado*(.6+j*.3),0,j*.57),.65+j*.25)
	for k in range(-6,7):
		var ang:=PI*.5+k*.22
		var p:=pos(6,2)+Vector3(cos(ang)*1.62,2.4+sin(ang)*1.42,.12)
		var canto=caja(p,Vector3(.48,.35,.92),"847d70" if k%2==0 else "726e65")
		canto.rotation.z=ang

func montar(sala):
	s=sala
	ps=s.piezas
	ambiente()
	m=s.maquina
	add_child(compuerta)
	compuerta.position=pos(6,2)
	for x in [-1,1]:
		var a:=pos(6,2)+Vector3(x*1.52,0,0)
		caja(a+Vector3.UP*1.7,Vector3(.55,3.55,.64),"5c6061")
		for y in [.3,2.95,3.49]:caja(a+Vector3.UP*y,Vector3(.77,.22,.85),"8d806e")
	for j in range(-4,5):Q.vara(compuerta,Vector3(j*.31,0,0),Vector3(j*.31,3.,0),.067,"43474b")
	for y in [.39,2.38]:caja(Vector3(0,y,0),Vector3(2.8,.22,.19),"aa784c",compuerta)
	caja(pos(6,2)+Vector3.UP*3.23,Vector3(3.63,.65,.78),"716658")
	for i in 4:indicadores.append(caja(pos(6,2)+Vector3((i-1.5)*.51,3.22,.42),Vector3(.33,.22,.08),"6f4831"))
	for p in ps.values():
		p.texto.position.y=2.13
		var b:Vector3=p.position
		caja(b+Vector3.UP*.04,Vector3(1.81,.12,1.67),"5e635f")
		if p.rol in ["izq","der","cuba"]:
			p.lamina.mesh=vaso(b,.66)
			p.lamina.material_override.albedo_color=Color("2e93ab")
			p.lamina.material_override.roughness=.15
			cerco(b,.7,.53,.065,"77583f")
			cerco(b,.7,.94,.06,"b28950")
			for k in 14:
				var a:=k*TAU/14.
				var u:=Vector3(sin(a),0,cos(a))*.705
				if u.z<.43:Q.vara(self,b+u+Vector3.UP*.43,b+u+Vector3.UP*.95,.115,"82715b")
			for lado in [-1,1]:
				var hilo=caja(Vector3(lado*.19,.052,.23*lado),Vector3(.32,.021,.039),"b2f6f7",p.lamina)
				luz_mat(hilo,"9cebee",.42)
			luz_mat(p.lamina,"2595b0",.64)
			for lado in [-1,1]:
				for j in 5:caja(b+Vector3(.79*lado,.26+j*.2,.42),Vector3(.12,.07,.29),"e6c580")
		if p.rol=="llave":
			p.dibujo.hide()
			add_child(llave)
			llave.position=b+Vector3.UP*.95
			Q.vara(self,b,llave.position,.23,"79634e")
			for j in 8:
				var a:=j*TAU/8.
				var u:=Vector3(cos(a),sin(a),0)*.62
				Q.vara(llave,u,u.rotated(Vector3.BACK,PI/4),.088,"ce854a")
				if j%2==0:Q.vara(llave,Vector3.ZERO,u,.055,"bb874e")
			caja(Vector3(0,.64,0),Vector3(.25,.2,.24),"ffdf87",llave)
		if p.rol=="frio":
			p.dibujo.hide()
			for j in 4:
				var y:=.35+j*.32
				for l in range(12):
					var a:=TAU*l/12
					var u:=Vector3(cos(a),0,sin(a))*.63
					Q.vara(self,b+u+Vector3.UP*y,b+u.rotated(Vector3.UP,-PI/6)+Vector3.UP*y,.082,"a47952")
			Q.vara(self,b,b+Vector3.UP*1.5,.32,"5891a4")
		if p.rol=="horno":
			add_child(luz)
			luz.position=b+Vector3.UP*1.6
			luz.light_color=Color("ff8638")
			luz.omni_range=4.5
			luz.light_energy=0.
	if s.numero==1:
		var a:Vector3=ps.izq.position+Vector3.UP*.44
		var b:Vector3=ps.der.position+Vector3.UP*.44
		tubo(a,b)
		corriente(a+Vector3.UP*.16,b+Vector3.UP*.16,"agua")
	elif s.numero==2:
		var a:Vector3=ps.cuba.position+Vector3.UP*.59
		var b:Vector3=ps.mecha.position+Vector3.UP*.59
		tubo(a,b)
		corriente(a+Vector3.UP*.17,b+Vector3.UP*.17,"aceite")
		aceite=caja(a,Vector3(1.04,.065,1.04),"d09825")
		aceite.mesh=vaso(a,.65)
		luz_mat(aceite,"d48a24",.6)
		piloto=foco(a+Vector3.UP*.46,"ff8628",3.,0.)
		for j in 7:
			var chispa:=Q.vara(self,a+Vector3.UP*.03,a+Vector3.UP*.39,.057,"ffbc37")
			chispa.position+=Vector3(.32*cos(j*2.4),0,.32*sin(j*2.4))
			luz_mat(chispa,"ff711d",1.3)
			llamas.append(chispa)
	else:
		var a:Vector3=ps.cuba.position+Vector3.UP*.5
		var b:Vector3=ps.horno.position+Vector3.UP*.65
		var c:Vector3=ps.llave.position+Vector3.UP*.42
		tubo(a,b)
		tubo(b,c)
		add_child(aguja)
		aguja.position=b+Vector3(.85,.77,0)
		Q.vara(self,aguja.position-Vector3.BACK*.14,aguja.position,.39,"f3ddab")
		Q.vara(aguja,Vector3.BACK*.05,Vector3(0,.3,.05),.042,"bd3527")
		var base:=pos(5 if s.numero==5 else 6,3)
		if s.numero!=4:
			tubo(c,base+Vector3.UP*.35)
			Q.vara(self,base,base+Vector3.UP*.93,.48,"586269")
			pist=Q.vara(self,base+Vector3.UP*.6,base+Vector3.UP*1.52,.29,"dd9b50")
			Q.vara(pist,Vector3.DOWN*1.52,Vector3.ZERO,.21,"b99262")
			caja(Vector3(0,.46,0),Vector3(1.25,.25,1.15),"92613d",pist)
		if s.numero>=4:
			var dest:=pos(8,3)
			deposito(dest)
			var fin:Vector3=ps.frio.position+Vector3.UP*.9
			tubo(c,fin)
			tubo(fin,dest+Vector3.UP*.89)
			corriente(fin+Vector3.UP*.2,dest+Vector3.UP*.98,"retorno")
	if ps.has("tela"):
		p0=ps.mecha.position if s.numero==2 else ps.horno.position
		p1=ps.tela.position
		p0+=Vector3(0,.48,-.77)
		p1+=Vector3(0,.48,-.77)
		tubo(p0,p1)
		brasa=caja(p0,Vector3(.34,.26,.26),"ff8228")
		luz_mat(brasa,"ff7212",2.)
func nube(p):
	borrar[p]=s.tiempo+.85
func mover(dt:float):
	var progreso:=0.
	match s.numero:
		1:progreso=clampf(1.-(absf(m.tanque.agua-2.)+absf(m.b-2.))*.25,0.,1.)
		2:progreso=m.consumido
		3:progreso=1. if m.piston else m.presion
		4:progreso=m.tanque.condensada*.5
		5:progreso=(.5 if m.piston else 0.)+minf(.5,m.tanque.condensada*.25)
	for k in 4:luz_mat(indicadores[k],"55dfbc" if progreso>=(k+1)/4. else "674529",1.)
	compuerta.position.y=pos(6,2).y+3.1*s.meta
	if pist:
		altura=move_toward(altura,1. if m.piston else m.presion,dt*1.5)
		pist.position.y=pos(6,3).y+1.06+altura*1.1
	if nivel:
		nivel.visible=m.tanque.condensada>.001
		nivel.position.y=cubeta.y+.17+.62*minf(1.,m.tanque.condensada*.5)
	if ps.has("horno"):
		aguja.rotation.z=lerpf(1.18,-1.18,m.presion)
		luz.light_energy=m.energia*.82
		if m.tanque.vapor>.02:ps.horno.texto.text="Vapor %.1f"%m.tanque.vapor
		else:ps.horno.texto.text="Cobre caliente" if m.energia>0 else "Caldera"
		tubos[0].material_override.albedo_color=Color("a96d44").lerp(Color("ff5922"),m.energia/4.5)
	if aceite:
		aceite.visible=m.aceite==0 and m.consumido==0
		piloto.light_energy=2.+.35*sin(11*s.tiempo) if m.llama_cuba else 0.
		for j in llamas.size():
			llamas[j].visible=m.llama_cuba
			llamas[j].scale.y=.8+.42*sin(s.tiempo*9.+j*3.1)
			llamas[j].rotation.z=.22*sin(s.tiempo*5.+j)
	if brasa:
		brasa.visible=s.demora>0
		brasa.position=p0.lerp(p1,1.-s.demora/1.35)
	for o in flujos:
		var t:=fposmod(s.tiempo*.95+o[4],1.)
		o[0].visible=(o[3]=="aceite" and m.aceite>0) or (o[3]!="aceite" and absf(m.caudal)>.00001)
		o[0].position=o[1].lerp(o[2],t if m.caudal>=0 else 1.-t)
	for p in ps.values():
		var id:String=p.rol
		if id=="tela":continue
		if id=="llave":
			p.dibujo.hide()
			llave.rotation.z=move_toward(llave.rotation.z,1.55 if m.paso else 0.,dt*4.)
			p.texto.text="E · "+("Abierta" if m.paso else "Cerrada")
		if id=="frio":
			p.dibujo.hide()
			p.texto.text="Serpentín %.1f"%m.frio
		if p.lamina:
			var q:float=m.b if id=="der" else m.tanque.agua
			p.lamina.visible=q>.001
			p.lamina.position.y=.39+q*.11+.009*sin(s.tiempo*3.)
			p.lamina.rotation.z=.023*sin(s.tiempo*4.)
			p.lamina.scale.y=1.+q*1.35
		if id=="mecha":continue
		p.chorro.emitting=borrar.get(p,0.)>s.tiempo or (id=="horno" and m.cambio>0) or (id=="llave" and m.escape>0 and s.numero>2)
		p.chorro.color=Color("e1f3fc")
