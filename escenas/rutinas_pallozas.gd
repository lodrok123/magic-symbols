extends Node3D
## Las piezas articuladas comparten materiales con los originales. Las animaciones
## se expresan en las coordenadas de la habitación y nunca crean cuerpos físicos.
const Pose = preload("res://escenas/pose_aprendiz.gd")
const Faenas = preload("res://escenas/faenas_pallozas.gd")
## 26/12/2026 · Bucles que se entienden (escenas/faenas_pallozas.gd). false y todo vuelve a ser como antes.
static var BUCLES := true
const MOVILES = {
	"amasado":preload("res://arte/meshy/piezas/sumicio_oficios_amasado_movil.scn"),
	"henil":preload("res://arte/meshy/piezas/sumicio_oficios_henil_movil.scn"),
	"rueca":preload("res://arte/meshy/piezas/sumicio_oficios_rueca_movil.scn"),
	"lanas":preload("res://arte/meshy/piezas/sumicio_oficios_lanas_movil.scn"),
	"botica":preload("res://arte/meshy/piezas/sumicio_oficios_botica_movil.scn"),
	"mortero":preload("res://arte/meshy/piezas/sumicio_oficios_mortero_movil.scn"),
	"balanza":preload("res://arte/meshy/piezas/sumicio_oficios_balanza_movil.scn"),
}
var sala: Node3D
var enseres: Node3D
var mid: Node3D
var principal: Node3D
var vecinos: Array[Dictionary]=[]
var mecanismos: Dictionary={}
var colores: Dictionary={}
var pausa:=0.0
var indice:int
var faenas

static func montar(casa:Node3D,id:int,nombre:String,jugadora:Node3D) -> void:
	var r:=new()
	r.name="RutinasCasa"
	casa.add_child(r)
	r.sala=casa
	r.indice=id
	r.mid=jugadora
	r.principal=casa.get_node(nombre)
	r.enseres=casa.get_node("Ambientacion/Enseres")
	r._montar()
	if BUCLES:
		r.faenas=Faenas.new()
		r.faenas.preparar(r)

func _movil(id:String) -> void:
	var pieza:=enseres.get_node(id) as MeshInstance3D
	var modelo:Node3D=MOVILES[id].instantiate()
	# Retirar la malla estática del render sin cambiar su máscara con luces activas.
	pieza.hide()
	modelo.name=id+"_movil"
	modelo.transform=pieza.transform*modelo.transform
	enseres.add_child(modelo)
	mecanismos[id]=modelo

func _persona(id:String,oficio:String,p:Vector3,yaw:float,periodo:float,desfase:=0.) -> Dictionary:
	var a=principal if id=="" else sala.get_node("Habitantes/"+id)
	a.position=p
	a.rotation.y=deg_to_rad(yaw)
	# Evitar que atender_mostrador o rezar se superpongan al trabajo manual.
	if a.oficio in [4,5]: a.set_process(false)
	var pose:=Pose.new()
	var sk:=a.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	sk.add_child(pose)
	pose.preparar(a)
	var r:={"actor":a,"pose":pose,"oficio":oficio,"base":p,"yaw":a.rotation.y,
		"periodo":periodo,"tiempo":desfase,"vueltas":0,"moviendo":false,"objetos":[]}
	vecinos.append(r)
	return r

func _pieza(geo:Mesh,color:String,padre:Node3D=self) -> MeshInstance3D:
	if not colores.has(color):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.roughness=.86
		colores[color]=mat
	var m:=MeshInstance3D.new()
	m.mesh=geo
	m.material_override=colores[color]
	padre.add_child(m)
	return m

func _bola(p:Vector3,tam:Vector3,c:String,padre:Node3D=self) -> MeshInstance3D:
	var geo:=SphereMesh.new()
	geo.radial_segments=12
	geo.rings=7
	var m:=_pieza(geo,c,padre)
	m.position=p
	m.scale=tam
	return m

func _caja(p:Vector3,tam:Vector3,c:String,padre:Node3D=self) -> MeshInstance3D:
	var m:=_pieza(BoxMesh.new(),c,padre)
	m.position=p
	m.scale=tam
	return m

func _vara(r:Dictionary,color:String) -> MeshInstance3D:
	var geo:=CylinderMesh.new()
	geo.radial_segments=9
	geo.height=1.
	geo.top_radius=.5
	geo.bottom_radius=.5
	var m:=_pieza(geo,color)
	r.objetos.append(m)
	return m

func _entre(m:MeshInstance3D,a:Vector3,b:Vector3,d:float) -> void:
	var largo:=a.distance_to(b)
	m.position=(a+b)*.5
	if largo>.0001: m.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	m.scale=Vector3(d,maxf(largo,.001),d)

func _mano(r:Dictionary,p:Vector3,izq:=false) -> void:
	var a=r.actor
	var local:Vector3=a.to_local(to_global(p))/a.estatura
	if izq: r.pose.izquierda=local
	else: r.pose.derecha=local

func _girar(m:Node3D,pivote:Vector3,b:Basis) -> void:
	m.transform=Transform3D(b,pivote-b*pivote)

func _punto(m:Node3D,p:Vector3) -> Vector3:
	return to_local(m.to_global(p))

func _montar() -> void:
	var r:Dictionary
	match indice:
		0:
			_movil("amasado")
			sala.get_node("MasaDePan").hide()
			_persona("","amasar",Vector3(.357,.32,-2.633),180,8.4)
			r=_persona("MayorDeIria","remover",Vector3(-1.54,.32,-1.89),-170,7.6,1.)
			r.cucharon=_vara(r,"c19056")
			r.cuello=_vara(r,"95613a")
			r.mango=_vara(r,"b37840")
			var sk:Skeleton3D=r.pose.get_skeleton()
			sk.skeleton_updated.connect(_ajustar_mango.bind(sk,sk.find_bone("mixamorig_LeftHand"),r.mango,r.cucharon))
			r.cazo=_bola(Vector3.ZERO,Vector3(.13,.07,.15),"855131")
			_bola(Vector3(-1.68,1.055,-2.73),Vector3(.425,.026,.425),"ba7338")
			r=_persona("CasaDeIria","hornear",Vector3(2.31,.32,-2.26),180,9.3)
			r.palo=_vara(r,"b77a43")
			r.pala=_caja(Vector3.ZERO,Vector3(.36,.043,.39),"ab6535")
			r.pan=_bola(Vector3.ZERO,Vector3(.288,.16,.28),"ecad58")
			_cargar("PequeDeIria","pan",Vector3(1.72,.016,.78),Vector3(2.89,.016,.82))
		1:
			_movil("henil")
			_haz(_persona("","atar",Vector3(-2.78,.32,-2.52),25,6.6))
			_haz(_persona("MayorDeBrais","forraje",Vector3(-3.52,.016,.514),-23,7.8))
			r=_persona("CasaDeBrais","ordeno",Vector3(-1.702,.016,1.276),-151,8.8)
			r.cubo=enseres.get_node("ordeno")
			r.suelo=r.cubo.position
			r.asa=_vara(r,"8b613c")
			_cargar("PequeDeBrais","paja",Vector3(1.36,.016,.48),Vector3(1.43,.016,1.38))
		2:
			_movil("rueca")
			_movil("lanas")
			r=_persona("","devanar",Vector3(-2.41,.32,-2.36),28,7.4)
			r.hilo=_vara(r,"eec992")
			r.lana=_bola(Vector3.ZERO,Vector3.ONE*.225,"af5373")
			r.huso=_vara(r,"cc9056")
			r=_persona("MayorDeSabela","hilar",Vector3(1.465,.333,-2.697),-19,9.5)
			r.hilo=_vara(r,"fff0c4")
			r.angulo=0.
			r=_persona("CasaDeSabela","tejer",Vector3(2.914,.32,-2.13),90,5.75)
			r.lanzadera=_bola(Vector3.ZERO,Vector3(.074,.065,.253),"e8ba72")
			_cargar("PequeDeSabela","lana",Vector3(1.44,.016,.83),Vector3(2.18,.016,.74))
		3:
			_movil("mortero")
			_movil("botica")
			r=_persona("","botica",Vector3(-2.08,.655,-2.218),0,13.)
			_tarima(-2.1,.327)
			r.cajon=mecanismos.botica.get_node("Cajon")
			r.mano=mecanismos.mortero.get_node("Mano")
			r.ingrediente=_bola(Vector3.ZERO,Vector3(.105,.068,.134),"849c45")
		4:
			_movil("balanza")
			r=_persona("","pesar",Vector3(-2.29,.664,-2.235),0,10.4)
			_tarima(-2.29,.336)
			r.ficha=_bola(Vector3.ZERO,Vector3(.11,.032,.11),"c79643")
			_cargar("Preparador","fardo",Vector3(-1.02,.32,-2.57),Vector3(-1.17,.32,-3.43))
			r=_persona("ArmeroGremial","pulir",Vector3(1.672,.32,-2.635),-64,5.7)
			r.hoja=_vara(r,"b4bfbe")
			r.puno=_vara(r,"85512d")
			r.trapo=_bola(Vector3.ZERO,Vector3(.105,.091,.092),"a66945")
			r=_persona("Tasador","tasar",Vector3(3.21,.016,.47),-31,7.1)
			r.pieza=_bola(Vector3.ZERO,Vector3(.148,.107,.144),"d0a558")
			r.gema=_bola(Vector3.ZERO,Vector3(.084,.06,.085),"338c86")
			var aro:=TorusMesh.new()
			aro.inner_radius=.068
			aro.outer_radius=.087
			r.lupa=_pieza(aro,"c7924a")
			r.lupa.rotation.x=1.15
			r.mango=_vara(r,"775439")

# Taburete de trabajo tras el mostrador. No invade el lado de atención.
func _tarima(x:float,alto:float) -> void:
	for i in 3:
		_caja(Vector3(x+.26*(i-1),.333+alto*.5,-2.32),Vector3(.255,alto,.586),"8f562e")
	_caja(Vector3(x,.308+alto,-2.32),Vector3(.812,.045,.62),"b27545")

func _haz(r:Dictionary) -> void:
	var haz:=Node3D.new()
	add_child(haz)
	r.haz=haz
	for i in 12:
		var tallo:=_bola(Vector3(0,.067*cos(i*2.4),.065*sin(i*2.4)),Vector3(.49+.057*sin(i),.071,.068),["d5a047","edc36a","b8903d"][i%3],haz)
		tallo.rotation.y=.19*sin(i*1.3)
		tallo.rotation.z=.16*cos(i)
	_bola(Vector3.ZERO,Vector3(.083,.225,.222),"826036",haz)

func _cargar(nombre:String,tipo:String,p:Vector3,q:Vector3) -> void:
	var r:=_persona(nombre,"llevar",p,0,9.2)
	r.fin=q
	var carga:=Node3D.new()
	add_child(carga)
	r.carga=carga
	match tipo:
		"pan":
			_bola(Vector3.ZERO,Vector3(.308,.163,.19),"db8c3d",carga)
			for i in 3:
				_bola(Vector3(.068*(i-1),.072,0),Vector3(.029,.013,.092),"f9d487",carga)
		"paja":
			for i in 7:
				_bola(Vector3(0,.059*sin(i),.059*cos(i)),Vector3(.366,.045,.04),"deb558",carga).rotation.y=.24*cos(i)
		"lana":
			_bola(Vector3.ZERO,Vector3.ONE*.225,"a14d68",carga)
			_bola(Vector3.ZERO,Vector3(.106,.235,.234),"c97182",carga).rotation.z=.62
		"fardo":
			_caja(Vector3.ZERO,Vector3(.344,.23,.22),"966342",carga)
			_caja(Vector3.ZERO,Vector3(.068,.237,.233),"cda166",carga)

func conversar() -> void:
	pausa=12.
	for r in vecinos:
		if r.actor==principal:
			_andar(r,false)
			r.pose.influence=0.
			break

func _andar(r:Dictionary,marcha:bool) -> void:
	if marcha==r.moviendo: return
	r.moviendo=marcha
	var a=r.actor
	if marcha and a.oficio==2: a._animador.play("walk",.14)
	else: a.andar(marcha)

func avanzar(dt:float) -> void:
	pausa=maxf(0,pausa-dt)
	for r in vecinos:
		var a=r.actor
		var hacia:Vector3=mid.global_position-a.global_position
		hacia.y=0
		if a==principal and pausa>0:
			if hacia.length()<3.35:
				a.rotation.y=lerp_angle(a.rotation.y,atan2(hacia.x,hacia.z),minf(1,dt*7))
				continue
			pausa=0.
		var andando:bool=r.oficio=="llevar" or r.oficio=="botica"
		if andando and hacia.length()<.79:
			_andar(r,false)
			continue
		if faenas!=null:
			faenas.avanzar(r,dt)
			continue
		r.tiempo+=dt
		if r.tiempo>=r.periodo:
			r.tiempo-=r.periodo
			r.vueltas+=1
		var t:float=r.tiempo/r.periodo
		var fase:float=r.tiempo*TAU
		var gesto:float=.5-.5*cos(t*TAU)
		r.pose.influence=minf(1.,r.pose.influence+dt*4.)
		r.pose.inclinar=.12+.15*gesto
		r.pose.giro=.12*sin(t*TAU)
		r.pose.derecha=Vector3.ZERO
		r.pose.izquierda=Vector3.ZERO
		var yaw:float=r.yaw
		match r.oficio:
			"llevar","botica":
				yaw=_recorrido(r,t,dt)
			"amasar","remover","hornear":
				yaw=_horno(r,t,fase)
			"atar","forraje","ordeno":
				_cuadra(r,t,fase)
			"devanar","hilar","tejer":
				_telar(r,t,fase,dt)
			_:
				_gremio(r,t,fase)
		a.rotation.y=lerp_angle(a.rotation.y,yaw,minf(1.,dt*7))

func _horno(r:Dictionary,t:float,f:float) -> float:
	var a=r.actor
	var yaw:float=r.yaw
	match r.oficio:
		"amasar":
			var masa:Node3D=mecanismos.amasado.get_node("Masa")
			var cesta:=smoothstep(.59,.71,t)*(1.-smoothstep(.87,1.,t))
			var presion:float=(.5-.5*cos(f))*(1.-cesta)
			var centro:=Vector3(.056,.037,0)
			_girar(masa,centro,Basis.from_scale(Vector3(1.+.13*presion,1.-.235*presion,1.+.11*presion)))
			var p:=_punto(masa,Vector3(.056,.076,.038))+Vector3.UP*(1.-presion)*.079
			p=p.lerp(Vector3(.678,1.038,-2.962),cesta)
			yaw-=.78*cesta
			_mano(r,p+Vector3.RIGHT*.073)
			_mano(r,p-Vector3.RIGHT*.073,true)
			r.pose.inclinar=.17+.19*presion
		"remover":
			var centro:=Vector3(-1.69,1.056,-2.726)
			var punta:=centro+Vector3(.112*cos(f*.52),.014*cos(f*1.04),.115*sin(f*.52))
			var mano:Vector3=a.position+Vector3(-.144,.579+.018*cos(f*.52),-.221)
			r.cazo.position=punta
			# El cuello sale del caldo antes de pasar sobre el borde.
			var cuello:=punta+Vector3.UP*.109
			_entre(r.cuello,punta,cuello,.034)
			var borde:=Vector3(-1.68+.047*cos(f*.52),1.157,-2.407)
			_entre(r.cucharon,cuello,borde,.036)
			_entre(r.mango,borde,mano,.039)
			_mano(r,mano,true)
		"hornear":
			var sacar:=smoothstep(.16,.39,t)*(1.-smoothstep(.67,.94,t))
			var p:=Vector3(2.28,.566+.093*sacar,-3.44+.594*sacar)
			var mano:=Vector3(2.325,.769+.13*sacar,-2.446)
			r.pala.position=p
			r.pan.position=p+Vector3.UP*.096
			_entre(r.palo,p,mano+Vector3.BACK*.14,.044)
			_mano(r,mano)
			_mano(r,mano+Vector3(-.055,-.02,-.099),true)
	return yaw

# El brazo corto puede quedarse antes del destino de la pose. Tomar la muñeca final.
func _ajustar_mango(sk:Skeleton3D,hueso:int,mango:MeshInstance3D,palo:MeshInstance3D) -> void:
	if hueso<0 or not is_visible_in_tree() or not is_instance_valid(mango) or not is_instance_valid(palo): return
	# 31/12 (MS-1067): `is_visible_in_tree` es cierto también fuera del árbol, y la señal llega con la casa sin meter o ya sacada: se miran los dos nodos que se miden.
	if not is_inside_tree() or not sk.is_inside_tree(): return
	var mano:=to_local(sk.to_global(sk.get_bone_global_pose(hueso).origin))
	var borde:=palo.transform*Vector3(0,.5,0)
	_entre(mango,borde,mano+Vector3.BACK*.035,.039)

func _cuadra(r:Dictionary,t:float,f:float) -> void:
	var a=r.actor
	if r.oficio=="ordeno":
		var subir:=smoothstep(.17,.39,t)*(1.-smoothstep(.62,.85,t))
		r.cubo.position=r.suelo+Vector3(.017*sin(f),.162,.109)*subir
		var borde:Vector3=r.cubo.position+Vector3(0,.387,.02)
		_entre(r.asa,borde-Vector3.RIGHT*.175,borde+Vector3.RIGHT*.175,.032)
		_mano(r,borde+Vector3(.136,.04,.109))
		_mano(r,borde+Vector3(-.136,.04,.109),true)
		r.pose.inclinar=.44-.29*subir
		return
	var soltar:=smoothstep(.29,.48,t)*(1.-smoothstep(.69,.92,t))
	var centro:Vector3=a.position+a.basis*Vector3(0,.48+.073*sin(f),.207)
	if r.oficio=="forraje":
		centro=centro.lerp(Vector3(-3.762,.88,1.233),soltar)
		mecanismos.henil.get_node("Heno").position.y=.015*soltar
		r.haz.scale=Vector3.ONE*(1.-.53*soltar)
	r.haz.position=centro
	r.haz.rotation=Vector3(.08*sin(f),a.rotation.y,.18*cos(f*.65))
	_mano(r,centro+a.basis*Vector3(-.139,.049*cos(f),-.069))
	_mano(r,centro+a.basis*Vector3(.11,.065*sin(f),-.084),true)

func _telar(r:Dictionary,t:float,f:float,dt:float) -> void:
	var a=r.actor
	match r.oficio:
		"devanar":
			var hilo:Vector3=a.position+a.basis*Vector3(-.17,.57+.095*cos(f*.7),.198)
			var ovillo:Vector3=a.position+a.basis*Vector3(.165,.52,.176)
			r.lana.position=ovillo
			r.lana.rotation.z=f
			_entre(r.huso,ovillo-Vector3.UP*.159,ovillo+Vector3.UP*.159,.031)
			_entre(r.hilo,hilo,ovillo,.013)
			_mano(r,hilo)
			_mano(r,ovillo,true)
		"hilar":
			var rueca:Node3D=mecanismos.rueca
			var recoger:=smoothstep(.67,.78,t)*(1.-smoothstep(.89,1.,t))
			r.angulo=fmod(r.angulo+dt*4.73*(1.-recoger),TAU)
			_girar(rueca.get_node("Rueda"),Vector3(-.0434,.1775,-.027),Basis(Vector3.BACK,r.angulo))
			_girar(rueca.get_node("Bobina"),Vector3(.08,.143,-.027),Basis(Vector3.RIGHT,-r.angulo*3))
			var lana:Node3D=mecanismos.lanas.get_node("Ovillo")
			lana.position=Vector3(.062,.04,.009)*recoger
			var p:=_punto(lana,Vector3(.073,.193,.018))
			var bobina:=_punto(rueca,Vector3(.08,.153,-.026))
			var mano:Vector3=a.position+Vector3(-.134,.55+.04*sin(f),.169)
			_entre(r.hilo,mano.lerp(p,recoger),bobina,.012)
			_mano(r,mano.lerp(p,recoger))
			_mano(r,bobina,true)
			r.yaw=lerpf(-.22,-1.32,recoger)
		"tejer":
			var p:=Vector3(3.198,.927+.042*sin(f),-2.13+.232*cos(f*.87))
			r.lanzadera.position=p
			_mano(r,p+Vector3(-.075,0,.063))
			_mano(r,p+Vector3(-.075,-.025,-.063),true)

func _recorrido(r:Dictionary,t:float,dt:float) -> float:
	var a=r.actor
	var tienda:bool=r.oficio=="botica"
	var fin:Vector3=Vector3(-1.897,.32,-3.034) if tienda else r.fin
	var ida:=smoothstep(.41,.553,t) if tienda else smoothstep(.16,.435,t)
	var vuelta:=smoothstep(.747,.884,t) if tienda else smoothstep(.624,.9,t)
	var anterior:Vector3=a.position
	a.position=r.base.lerp(fin,ida-vuelta)
	if tienda: a.position.y=lerpf(r.base.y,fin.y,smoothstep(.425,.612,ida-vuelta))
	var dir:Vector3=a.position-anterior
	var andando:=dir.length()>.037*dt
	_andar(r,andando)
	var yaw:=atan2(dir.x,dir.z) if andando else 0.
	if not tienda:
		r.carga.position=a.position+a.basis*Vector3(0,.45,.219)*a.estatura
		r.carga.position.y+=.018*sin(t*TAU*8)
		r.carga.rotation.y=a.rotation.y
		r.pose.derecha=Vector3(-.134,.433,.168)
		r.pose.izquierda=Vector3(.134,.433,.168)
		return yaw
	var puerta:=smoothstep(.565,.62,t)*(1.-smoothstep(.69,.742,t))
	r.cajon.position.z=.06*puerta
	var moler:=smoothstep(.003,.071,t)*(1.-smoothstep(.34,.404,t))
	var fase:=t*TAU*6.
	var pivote:=Vector3(.012,.205,-.015)
	var rot:=Basis(Vector3.UP,.59*sin(fase)*moler)*Basis(Vector3.FORWARD,.206*sin(2* fase)*moler)
	_girar(r.mano,pivote,rot)
	r.mano.position.y+=.036*(1.-cos(fase))*moler
	var recoger:=smoothstep(.623,.698,t)*(1.-smoothstep(.91,.982,t))
	var p:Vector3=a.position+a.basis*Vector3(-.12,.668,.211)
	r.ingrediente.visible=recoger>.015
	r.ingrediente.position=p.lerp(Vector3(-2.04,1.46,-1.815),smoothstep(.88,.96,t))
	if andando:
		r.pose.influence=recoger
		if recoger>0.: _mano(r,p)
	elif ida>vuelta+.5:
		yaw=-2.59
		_mano(r,_punto(r.cajon,Vector3(.05,.225,.102)))
	else:
		var extremo:=_punto(r.mano,Vector3(.15,.428,-.158))
		_mano(r,extremo if t<.41 else r.ingrediente.position)
		_mano(r,Vector3(-1.94,1.23,-1.84),true)
	return yaw

func _gremio(r:Dictionary,t:float,f:float) -> void:
	var a=r.actor
	match r.oficio:
		"pesar":
			var balanza:Node3D=mecanismos.balanza
			var carga:=smoothstep(.14,.326,t)*(1.-smoothstep(.72,.915,t))
			var osc:=maxf(0,t-.326)
			var angulo:=carga*(-.136+.097*sin(osc*72.)*exp(-osc*8.))
			var eje:=Vector3(-.005,.322,.004)
			var rot:=Basis(Vector3.BACK,angulo)
			_girar(balanza.get_node("Brazo"),eje,rot)
			for lado in [-1,1]:
				var punto:=Vector3(.148*lado,.0,0.)
				balanza.get_node("Izq" if lado<0 else "Der").position=rot*punto-punto
			var plato:=_punto(balanza.get_node("Der"),Vector3(.145,.118,.004))
			var inicio:=Vector3(-2.493,1.251,-1.69)
			var ficha:=inicio.lerp(plato,carga)+Vector3(0,.29,-.17)*sin(PI*carga)
			r.ficha.position=ficha
			_mano(r,inicio+Vector3(.031,.01,-.065))
			_mano(r,ficha-Vector3.BACK*.081,true)
			r.pose.giro=lerpf(-.4,.51,carga)
		"pulir":
			var p:Vector3=a.position+a.basis*Vector3(-.12,.564,.153)
			var q:Vector3=a.position+a.basis*Vector3(.236,.669,.204)
			_entre(r.puno,p,p.lerp(q,.24),.049)
			_entre(r.hoja,p.lerp(q,.22),q,.041)
			r.trapo.position=p.lerp(q,.583+.266*sin(f*.86))
			_mano(r,p)
			_mano(r,r.trapo.position,true)
		"tasar":
			var p:Vector3=a.position+a.basis*Vector3(.119,.42+.024*sin(f),.172)
			var q:Vector3=a.position+a.basis*Vector3(-.092,.55+.031*cos(f*.54),.176)
			r.pieza.position=p
			r.gema.position=p+Vector3.UP*.06
			r.lupa.position=q
			_entre(r.mango,q-Vector3.UP*.073,q-Vector3.UP*.187,.027)
			_mano(r,p,true)
			_mano(r,q-Vector3.UP*.125)

