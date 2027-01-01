extends Node3D
const Roble:=preload("res://escenas/roble_sumicio.gd")
## Dos escenas de oficio. Sólo mallas, clips de reposo y las placas sanas.
## No instancia el enemigo, su lógica, sus áreas, sus efectos ni sus grupos.
const JABALI:=preload("res://arte/modelos/jabali.glb")
const BARDA:=preload("res://arte/modelos/barda_madera.glb")
const TALLER:=preload("res://arte/cumbre_sumicio/guarniciones.glb")
const ARTESANO:=preload("res://arte/piezas/sumicio/sumiciu.tscn")
var animal:Node3D
var artesano:Node3D
var placa:Node3D
var clips:AnimationPlayer
var ajuste:Manos
var lado:float
var tiempo:=0.0
var periodo:float
var matrices:={}
var utiles:={}
var anterior:=-1
var reflejos:Respuesta
var correas:Array[Node3D]=[]
var visita:Node
var en_pausa:=false

func montar(oficios:Node3D,rojo:bool)->void:
	lado=1. if rojo else -1.
	visita=oficios.get_parent().get_node("Visita")
	periodo=12.8 if rojo else 11.2
	tiempo=3.12 if rojo else 0.
	name="HebillasDelObrador" if rojo else "TablasDelMercado"
	oficios.add_child(self)
	position=oficios.sitio(33.55,35.63) if rojo else oficios.sitio(20.81,42.66)
	rotation.y=deg_to_rad(-50 if rojo else 51)
	_biblioteca(BARDA)
	_biblioteca(TALLER)
	animal=JABALI.instantiate()
	animal.name="JabaliDeTaller"
	add_child(animal)
	var caja:=AABB()
	for mi:MeshInstance3D in animal.find_children("*","MeshInstance3D",true,false):
		caja=caja.merge((animal.global_transform.affine_inverse()*mi.global_transform)*mi.get_aabb())
	var k:float=(1.48 if rojo else 1.67)/caja.size.z
	animal.scale=Vector3.ONE*k
	animal.position=Vector3(-caja.get_center().x,-caja.position.y,-caja.get_center().z)*k
	clips=animal.find_child("AnimationPlayer",true,false) as AnimationPlayer
	# Localizar las animaciones para no cambiar las del corral ni las de combate.
	var biblioteca:=AnimationLibrary.new()
	for id in ["Idle","Idle_2_HeadLow","Eating"]:
		var anim:=clips.get_animation(id).duplicate() as Animation
		anim.loop_mode=Animation.LOOP_LINEAR
		biblioteca.add_animation(id,anim)
	clips.add_animation_library("Manso",biblioteca)
	clips.speed_scale=.83 if rojo else .76
	clips.play("Manso/Idle")
	clips.advance(0)
	var sk:=animal.find_child("Skeleton3D",true,false) as Skeleton3D
	_enganche(sk,"Head","testera")
	_enganche(sk,"Torso","lomera")
	for s in [-1.,1.]:
		var pieza:=_enganche(sk,"Torso","flanquera",s)
		pieza.position.x=.103
		_malla(pieza,"CierreVino" if rojo else "CierreMar")
		if s==lado:placa=pieza
	reflejos=Respuesta.new()
	reflejos.animal=animal
	reflejos.lado=lado
	sk.add_child(reflejos)
	reflejos.preparar()
	for signo in [1.,-1.]:
		correas.append(_correa(signo*lado))
	artesano=ARTESANO.instantiate()
	artesano.name="Hebillero" if rojo else "Guarnicionero"
	artesano.oficio=11 if rojo else 10
	artesano.estatura=1.105 if rojo else 1.08
	add_child(artesano)
	artesano.position=Vector3(lado*(1.285*k+.303),0.,-.104)
	artesano.rotation.y=-lado*1.375
	_pies(artesano)
	artesano._animador.speed_scale=.72 if rojo else .48
	var cuerpo:Skeleton3D=artesano.find_children("*","Skeleton3D",true,false)[0]
	ajuste=Manos.new()
	ajuste.lado=lado
	ajuste.placa=placa
	ajuste.artesano=artesano
	cuerpo.add_child(ajuste)
	ajuste.preparar()
	oficios._apoyo(self,0.,0.,1.36,2.25)
	oficios._apoyo(artesano,0.,0.,.77,.68)
	oficios._macizo(self,Vector3(0,.35,.01),Vector3(.58,.68,1.22))
	oficios._macizo(artesano,Vector3(0,.35,0),Vector3(.32,.68,.31))
	var manzanas:=_malla(self,"Manzanas")
	manzanas.position=Vector3(.008,0.,k*2.673)
	manzanas.scale=Vector3.ONE*.866
	_pies(manzanas)
	oficios._apoyo(manzanas,0.,0.,.53,.39)
	var banco:=_malla(self,"Caballete")
	banco.position=Vector3(lado*.44,0.,-1.249)
	banco.rotation.y=.48*lado
	_pies(banco)
	oficios._apoyo(banco,0.,0.,1.49,.97)
	oficios._macizo(banco,Vector3(0,.243,0),Vector3(.91,.48,.48))
	_avanzar()

func _pies(o:Node3D)->void:
	var p:=o.global_position
	p.y=Terreno3D.y_pies(Terreno3D.celda_de(p))+Terreno3D.realce_en(p)
	o.global_position=p

func _biblioteca(fuente:PackedScene)->void:
	var raiz:=fuente.instantiate() as Node3D
	for mi:MeshInstance3D in raiz.find_children("*","MeshInstance3D",true,false):
		var t:=mi.transform
		var padre:=mi.get_parent()
		while padre!=raiz:
			t=padre.transform*t
			padre=padre.get_parent()
		var id:=String(mi.name)
		if fuente==BARDA:
			for parte in ["testera","flanquera","lomera"]:
				if id.begins_with(parte):id=parte
		matrices[id]=t
		utiles[id]=mi.mesh
	raiz.free()

func _malla(padre:Node3D,id:String)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=utiles[id]
	m.name=id
	m.transform=matrices[id]
	if id in ["CierreVino","CierreMar","Manzanas","Caballete"]:
		var material:=m.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		material.vertex_color_use_as_albedo=true
		material.vertex_color_is_srgb=false
		if id=="Caballete":Roble.pulir(material)
		m.material_override=Ocluso3D.convertir(material)
	elif id in ["lomera","flanquera","testera"]:
		Roble.barda(m)
	padre.add_child(m)
	return m

func _enganche(sk:Skeleton3D,hueso:String,id:String,s:=1.)->Node3D:
	var ancla:=BoneAttachment3D.new()
	ancla.bone_name=hueso
	sk.add_child(ancla)
	var soporte:=Node3D.new()
	ancla.add_child(soporte)
	var reposo:Transform3D=animal.global_transform.affine_inverse()*sk.global_transform*sk.get_bone_global_rest(sk.find_bone(hueso))
	soporte.transform=reposo.affine_inverse()*Transform3D(Basis.from_scale(Vector3(s,1.,1.)),Vector3.ZERO)
	var pieza:=Node3D.new()
	pieza.name="Ajuste"
	soporte.add_child(pieza)
	_malla(pieza,id)
	return pieza

# Extremos libres de cuero. Origen en cada hebilla del bordado de Blender.
# Los dos remaches y el canto viajan con la lengüeta que agarra el artesano.
func _correa(s:float)->Node3D:
	var ancla:=Node3D.new()
	ancla.name="TientoDelantero" if s>0 else "TientoTrasero"
	placa.add_child(ancla)
	ancla.position=Vector3(1.295,1.94,-.30+.404*s)
	var piel:=StandardMaterial3D.new()
	piel.albedo_color=Color("a25b2c")
	piel.roughness=.86
	var oro:=StandardMaterial3D.new()
	oro.albedo_color=Color("f7bf5e")
	oro.metallic=.29
	var cinta:=SurfaceTool.new()
	cinta.begin(Mesh.PRIMITIVE_TRIANGLES)
	var contorno:=[Vector2(0.,-.052),Vector2(.415,-.052),Vector2(.493,0.),Vector2(.415,.052),Vector2(0.,.052)]
	for cara in [-1.,1.]:
		for i in range(1,4):
			for j in ([0,i,i+1] if cara>0 else [0,i+1,i]):
				var v:Vector2=contorno[j]
				cinta.add_vertex(Vector3(.015*cara,-v.x,v.y))
	for i in 5:
		for j in [0,1,2,2,1,3]:
			var v:Vector2=contorno[(i+j%2)%5]
			cinta.add_vertex(Vector3(.015 if j<2 else -.015,-v.x,v.y))
	cinta.generate_normals()
	var tira:=MeshInstance3D.new()
	tira.mesh=cinta.commit()
	piel.cull_mode=BaseMaterial3D.CULL_DISABLED
	tira.material_override=piel
	ancla.add_child(tira)
	for y in [.224,.388]:
		var boton:=MeshInstance3D.new()
		var remache:=SphereMesh.new()
		remache.radius=.024
		remache.height=.048
		remache.radial_segments=8
		remache.rings=4
		boton.mesh=remache
		boton.material_override=oro
		boton.position=Vector3(.017,-y,0.)
		ancla.add_child(boton)
	return ancla

func _process(dt:float)->void:
	var pausa:bool=not is_visible_in_tree() or visita.get("_interior")!=null
	if en_pausa!=pausa:
		en_pausa=pausa
		clips.active=not pausa
		artesano._animador.active=not pausa
	if pausa:return
	tiempo+=dt
	_avanzar()

# Curvas con anticipación, apoyo y salida. Unidades relativas al ciclo de cada puesto.
class Curva:
	static func pulso(t:float,a:float,b:float,c:float,d:float)->float:
		return smoothstep(a,b,t)-smoothstep(c,d,t)

func _avanzar()->void:
	var t:=fmod(tiempo,periodo)/periodo
	var rojo:=lado>0.
	# El aprendiz del obrador vuelve a tensar la primera hebilla.
	var alcance:=Curva.pulso(t,.022,.111,.817,.939)
	var soltar:=Curva.pulso(t,.115,.187,.19,.28)
	var elevar:=Curva.pulso(t,.186,.272,.288,.363)
	var asentar:=Curva.pulso(t,.342,.367,.37,.407)
	var primero:=Curva.pulso(t,.425,.485,.5,.544)
	var segundo:=Curva.pulso(t,.59,.65,.662,.71)
	var repaso:=Curva.pulso(t,.545,.562,.568,.592) if rojo else 0.
	var comprobar:=Curva.pulso(t,.741,.781,.794,.835)
	var tiron:=primero+segundo+repaso*.57
	var giro:=Basis(Vector3.BACK,.40*soltar+.175*elevar-.043*asentar+.15*comprobar)
	var pivote:=Vector3(1.115,2.284,-.30)
	var desplazamiento:=Vector3(.103+.208*soltar+.118*elevar+.045*tiron+.109*comprobar,
		-.187*soltar+(.315 if rojo else .436)*elevar-.043*asentar-.036*tiron,
		.077*elevar-.045*soltar)
	placa.transform=Transform3D(giro,pivote-giro*pivote+desplazamiento)
	ajuste.accion=alcance
	ajuste.bajar=.153*soltar-.187*elevar+.122*asentar+.11*comprobar-.115*tiron
	ajuste.fuerza=Vector2(primero+repaso*.57,segundo)
	ajuste.mirar=lado*Curva.pulso(t,.845,.904,.955,.999)
	ajuste.alzar=elevar
	ajuste.descolgar=soltar
	# Abrir, tensar y dejar caer el cuero. Al tirar de un extremo la otra mano permanece apoyada.
	for i in 2:
		var s:=1. if i==0 else -1.
		var inicio:=.425 if i==0 else .59
		var fin:=.544 if i==0 else .71
		var agarrar:=Curva.pulso(t,inicio-.058,inicio,fin-.014,fin+.037)
		if rojo and i==0:agarrar=Curva.pulso(t,.367,.425,.579,.615)
		var cola:=maxf(0.,t-(.59 if rojo and i==0 else fin))
		var rebote:=.32*exp(-cola*46.)*sin(cola*153.)
		var angulo:=.127+.29*agarrar+.894*ajuste.fuerza[i]+rebote
		var cuero:=correas[i]
		cuero.rotation=Vector3(-s*lado*.202*ajuste.fuerza[i],0,angulo)
		var fijo:=cuero.position+Vector3(.019,.046+.065*elevar,0.)
		var punta:=cuero.transform*Vector3(.021,-.305,0.)
		ajuste.objetivos[i]=fijo.lerp(punta,agarrar)
		ajuste.agarres[i]=Curva.pulso(t,.016+i*.039,.098+i*.031,.817+i*.035,.924+i*.05)
	# El primer agarre despierta su atención. Tras apoyar la placa vuelve al pienso.
	var comer:=.482 if rojo else .535
	var descanso:=.838 if rojo else .81
	var fase:=1 if t>comer and t<descanso else (2 if t>=descanso or t<.064 else 0)
	if fase!=anterior:
		clips.play(["Manso/Idle","Manso/Eating","Manso/Idle_2_HeadLow"][fase],.49 if fase==0 else .66)
		anterior=fase
	reflejos.responder(t,tiempo,rojo)

# Correcciones aditivas sobre los clips tranquilos del jabalí.
# Los cuatro apoyos y el torso conservan la animación original.
class Respuesta extends SkeletonModifier3D:
	var animal:Node3D
	var lado:float
	var huesos:=PackedInt32Array()
	var mirar:=0.
	var cabeceo:=0.
	var orejas:=Vector2.ZERO
	var cola:=0.

	func preparar()->void:
		for nombre in ["Neck1","Neck2","Neck3","Head","Ear1.L","Ear1.R","Tail1","Tail3"]:
			huesos.append(get_skeleton().find_bone(nombre))

	func responder(t:float,reloj:float,rojo:bool)->void:
		var retraso:=.009 if rojo else .0
		var u:=t-retraso
		var apoyo:=Curva.pulso(u,.344,.377,.383,.438)
		var tacto:=Curva.pulso(u,.102,.127,.13,.172)
		var hebilla:=Curva.pulso(u,.473,.499,.503,.542)+Curva.pulso(u,.638,.666,.67,.716)
		var olfato:=Curva.pulso(u,.601,.659,.73,.789)
		mirar=lado*((.365 if rojo else .46)*Curva.pulso(u,.104,.219,.31,.465)+.193*Curva.pulso(u,.788,.86,.906,.986))
		cabeceo=-.18*tacto-.161*Curva.pulso(u,.149,.246,.296,.345)+.187*apoyo-.094*hebilla+.048*olfato*sin(reloj*11.7)
		var cerca:=.36*tacto+.47*apoyo+.328*hebilla
		var lejos:=.254*Curva.pulso(u,.142,.162,.169,.217)+.31*Curva.pulso(u,.377,.408,.411,.468)
		orejas=Vector2(cerca,lejos) if lado>0 else Vector2(lejos,cerca)
		cola=(.27+.11*sin(reloj*2.43))*sin(reloj*6.86)*(.21+.88*Curva.pulso(u,.26,.354,.482,.552)+Curva.pulso(u,.669,.717,.841,.946))

	func _rotar(sk:Skeleton3D,i:int,rot:Basis)->void:
		var id:=huesos[i]
		if id<0:return
		var pose:=sk.get_bone_global_pose(id)
		pose.basis=rot*pose.basis
		sk.set_bone_global_pose(id,pose)

	func _process_modification()->void:
		if huesos.size()!=8 or not animal.is_visible_in_tree():return
		var sk:=get_skeleton()
		var ejes:Basis=(sk.global_basis.inverse()*animal.global_basis).orthonormalized()
		for i in 4:
			var peso:float=[.23,.29,.26,.22][i]
			_rotar(sk,i,Basis(ejes.y,mirar*peso)*Basis(ejes.x,cabeceo*peso)*Basis(ejes.z,-mirar*.21*peso))
		for i in 2:
			_rotar(sk,4+i,Basis(ejes.x,-orejas[i])*Basis(ejes.z,orejas[i]*(1. if i==0 else -1.)))
		_rotar(sk,6,Basis(ejes.y,cola))
		_rotar(sk,7,Basis(ejes.y,cola*.73))

# Adaptar los clips de oficio al tamaño del animal sin alterar los esqueletos compartidos.
class Manos extends SkeletonModifier3D:
	var artesano:Node3D
	var placa:Node3D
	var lado:float
	var accion:=0.
	var bajar:=0.
	var fuerza:=Vector2.ZERO
	var brazos:Array[PackedInt32Array]=[]
	var agarres:=Vector2.ZERO
	var objetivos:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
	var mirar:=0.
	var alzar:=0.
	var descolgar:=0.
	var cintura:int
	var columna:int
	var cabeza:int
	var distancia:=Vector2.ZERO

	func preparar()->void:
		var sk:=get_skeleton()
		cintura=sk.find_bone("mixamorig_Spine")
		columna=sk.find_bone("mixamorig_Spine1")
		cabeza=sk.find_bone("mixamorig_Head")
		for pref in ["mixamorig_Left","mixamorig_Right"]:
			var ids:=PackedInt32Array()
			for parte in ["Arm","ForeArm","Hand","HandMiddle1"]:
				ids.append(sk.find_bone(pref+parte))
			if ids[3]<0:ids[3]=sk.find_bone(pref+"HandIndex1")
			brazos.append(ids)

	func _inclinar(sk:Skeleton3D,id:int,rot:Basis)->void:
		var pose:=sk.get_bone_global_pose(id)
		pose.basis=rot*pose.basis
		sk.set_bone_global_pose(id,pose)

	func _girar(sk:Skeleton3D,id:int,antes:Vector3,despues:Vector3,peso:float)->void:
		if antes.length_squared()<.000001 or despues.length_squared()<.000001:return
		var q:=Quaternion(antes.normalized(),despues.normalized())
		_inclinar(sk,id,Basis(Quaternion.IDENTITY.slerp(q,peso)))

	func _process_modification()->void:
		if brazos.size()!=2 or not is_instance_valid(placa) or not artesano.is_visible_in_tree():return
		var sk:=get_skeleton()
		var marco:=sk.global_transform.affine_inverse()*artesano.global_transform
		var giro:=marco.basis.orthonormalized()
		var esfuerzo:=fuerza.x-fuerza.y
		var plegar:=accion*(.173+bajar)
		_inclinar(sk,cintura,Basis(giro.x,plegar*.59)*Basis(giro.z,-esfuerzo*.122))
		_inclinar(sk,columna,Basis(giro.x,plegar*.41)*Basis(giro.y,esfuerzo*.196+.14*mirar))
		_inclinar(sk,cabeza,Basis(giro.x,accion*(.21-.164*alzar+.044*descolgar)-.11*absf(mirar))*Basis(giro.y,esfuerzo*.14+.38*mirar))
		for i in 2:
			var ids:=brazos[i]
			var s:=1. if i==0 else -1.
			var destino:=placa.to_global(objetivos[i])
			var a:=sk.get_bone_global_pose(ids[0]).origin
			var b:=sk.get_bone_global_pose(ids[1]).origin
			var c:=sk.get_bone_global_pose(ids[2]).origin
			var m:=a.distance_to(b)
			var n:=b.distance_to(c)
			var objetivo:=sk.to_local(destino)
			var palma:=giro*Vector3(-.011*s,-.029+.035*alzar,.069)*marco.basis.x.length()
			var d:=objetivo-palma-a
			var largo:=clampf(d.length(),absf(m-n)+.0001,m+n-.0001)
			var eje:=d.normalized()
			var polo:=(giro*Vector3(s*(.55+.83*fuerza[i]+.52*alzar),-1.,-.147)).slide(eje).normalized()
			var x:=(m*m-n*n+largo*largo)/(2*largo)
			var codo:=a+eje*x+polo*sqrt(maxf(0,m*m-x*x))
			_girar(sk,ids[0],b-a,codo-a,agarres[i])
			b=sk.get_bone_global_pose(ids[1]).origin
			c=sk.get_bone_global_pose(ids[2]).origin
			_girar(sk,ids[1],c-b,a+eje*largo-b,agarres[i])
			c=sk.get_bone_global_pose(ids[2]).origin
			if ids[3]>=0:
				_girar(sk,ids[2],sk.get_bone_global_pose(ids[3]).origin-c,objetivo-c,agarres[i])
			distancia[i]=sk.to_global(c).distance_to(destino)
