extends Node3D
const Q=preload("res://laboratorios/taller_v/quemadura.gd")
var s
var ps:Dictionary
func caja(p:Vector3,t:Vector3,c:String,padre:Node=null):
	return ps.values()[0].bloque(self if padre==null else padre,p,t,c)
func luz_mat(n,color:String,f:=1.):
	n.material_override.emission_enabled=true
	n.material_override.emission=Color(color)
	n.material_override.emission_energy_multiplier=f
func pos(x:int,z:int)->Vector3:
	var c:=Vector2i(x,z)
	return Terreno3D.centro_de(c,Terreno3D.y_pies(c))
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
 
var brasas:={}
var destino:=Node3D.new()
var mandos:=[]
var oro
var capa
var luz
var gota
var testigo
func montar(sala):
	s=sala
	ps=s.piezas
	add_child(destino)
	destino.hide()
	for lado in [-1,1]:
		for eje in [0,1]:
			var borde=caja(Vector3(lado*.87,.054,0) if eje==0 else Vector3(0,.054,lado*.87),Vector3(.055,.025,1.8) if eje==0 else Vector3(1.8,.025,.055),"73f7d1",destino)
			luz_mat(borde,"65d9c3")
	foco(pos(6,6)+Vector3.UP*5.,"ffebd4",13.,7.)
	foco(pos(6,3)+Vector3.UP*2.7,["","64cdbc","ff9846","a5ddff","52e1cd","ff8040","bb92ff"][s.numero],9.,4.5)
	decorar("arco_moura_ladrillo",pos(6,2),4.)
	for x in [2,10]:
		foco(pos(x,5)+Vector3.UP*3.,"ffbd69",8.,4.5)
		decorar("columna_agrietada",pos(x,2),3.4)
		decorar("helechos_cueva",pos(x,7),1.7)
		var b:=pos(x+1 if x==2 else x-1,2)
		for y in [.5,1.25]:
			caja(b+Vector3.UP*y,Vector3(3.,.12,.8),"874427")
			for j in range(5):
				var u:=b+Vector3((j-2)*.56,y+.06,0)
				Q.vara(self,u,u+Vector3.UP*.37,.16,["24a099","e6a94f","752948"][j%3])
				Q.vara(self,u+Vector3.UP*.35,u+Vector3.UP*.55,.072,"cca762")
		for lado in [-1,1]:caja(b+Vector3(lado*1.43,.68,0),Vector3(.1,1.36,.72),"452421")
		decorar(["","barril","tinaja_ruina","banco_castano","jarron_alto","caja","estatua_piedra"][s.numero],pos(x,4),1.6)
	for p in ps.values():
		if p.rol in s.CARGA:
			for lado in [-1,1]:
				caja(Vector3(lado*.78,.057,0),Vector3(.1,.07,.63),"f2bf57",p)
	if ps.has("soga") and ps.has("reliquia"):
		testigo=Q.vara(self,ps.soga.position+Vector3.UP*.9,ps.reliquia.position+Vector3.UP*.75,.043,"d69c51")
	if ps.has("farol"):
		var f=ps.farol
		for lado in [-1,1]:caja(Vector3(lado*.58,.97,0),Vector3(.08,1.94,.09),"67412d",f)
		caja(Vector3(0,1.91,0),Vector3(1.46,.16,1.3),"385359",f)
		luz=foco(f.position+Vector3.UP*1.5,"ffad2e",5.,0.)
		testigo=caja(Vector3(0,1.41,0),Vector3(.56,.71,.56),"ffc035",f)
		luz_mat(testigo,"ffa42e",2.)
	if ps.has("molde"):
		for lado in [-1,1]:mandos.append(caja(Vector3(lado*.32,.8,0),Vector3(.24,.54,.91),"524746",ps.molde))
		oro=caja(Vector3(0,.82,0),Vector3(.41,.47,.71),"ffb13b",ps.molde)
	if ps.has("mezcla"):
		capa=caja(Vector3.ZERO,Vector3(.91,.065,.91),"ec8d15",ps.mezcla)
		var c=ps.serpentin
		var fin:=Vector3(.43,.23,0)
		for i in range(1,65):
			var a:=i*PI/8.
			var sig:=Vector3(.43*cos(a),.23+i*.023,.43*sin(a))
			Q.vara(c,fin,sig,.066,"d47e42")
			fin=sig
		Q.vara(self,c.position+fin,ps.mezcla.position+Vector3.UP*1.64,.072,"bf743e")
		Q.vara(ps.mezcla,Vector3.UP*.68,Vector3.UP*1.64,.072,"bf743e")
		gota=caja(Vector3.ZERO,Vector3(.15,.23,.15),"47dbff",c)
		luz_mat(gota,"3ccfff")
		caja(Vector3.UP*.12,Vector3(1.3,.24,1.3),"5c4140",c)
		caja(Vector3.UP*.25,Vector3(1.14,.08,1.14),"59dcff",c).name="Agua"
		caja(Vector3.UP*1.44,Vector3(.48,.1,.48),"ffad21",ps.jarra).name="Aceite"
func mover(dt):
	destino.visible=s.lleva!=null
	if s.lleva:
		var celda:=Terreno3D.celda_de(s.jugador.global_position)
		var valido:bool=s.se_puede_dejar(celda)
		destino.position=pos(celda.x,celda.y)
		for n in destino.get_children():n.material_override.emission=Color("65d9c3" if valido else "ff2233")
	if ps.has("reliquia"):testigo.visible=ps.soga.estado.integridad>0
	if ps.has("farol"):
		luz.light_energy=5. if s.farol else 0.
		testigo.visible=s.farol
	if oro:
		oro.position.y=move_toward(oro.position.y,1.54 if s.libre else .9,dt*2.)
		for n in mandos:n.position.x=move_toward(n.position.x,signf(n.position.x)*(.59 if s.libre or s.caliente(ps.molde) else .32),dt*.62)
	if capa:
		var j=s.destilador
		ps.serpentin.dibujo.hide()
		ps.serpentin.chorro.emitting=j.escape>0
		ps.mezcla.chorro.emitting=j.calor>0 and j.mezcla.cantidades.agua>0
		var liq=ps.mezcla.lamina
		liq.visible=j.mezcla.cantidades.agua>.01
		liq.position.y=.54+.095*j.mezcla.cantidades.agua
		capa.visible=j.recogido==0
		capa.position.y=liq.position.y+.11
		liq.scale.y=2.3
		ps.jarra.get_node("Aceite").visible=j.recogido>0
		gota.visible=j.goteo>0
		gota.position.y=1.58-fmod(s.tiempo*3.,1.22)
		ps.serpentin.get_node("Agua").visible=j.circuito.condensada>.01
		ps.serpentin.texto.modulate=Color("69eaff") if j.frio>0 else Color.WHITE
func rastro(k,p,q,t:float):
	if t<0:
		if brasas.has(k):brasas[k].hide()
		return
	if not brasas.has(k):
		brasas[k]=caja(Vector3.ZERO,Vector3(.18,.18,.18),"ffb941")
		luz_mat(brasas[k],"ff6213",3.)
	var b=brasas[k]
	b.show()
	b.position=p.position.lerp(q.position,t)+Vector3.UP*(.83+.47*sin(t*PI))
	b.rotation.y=s.tiempo*6.
