extends RefCounted
## Las estaciones son los propios interlocutores de la torre. Solo avanza la planta activa.
const Pose = preload("res://escenas/pose_aprendiz.gd")
const TINTAS = ["ff9050","50dcff","ffdf79"]
# Los tres trazos de la pizarra, en orden de escritura.
const TRAZOS = [
	[Vector2(.33,.48),Vector2(-.33,0),Vector2(.33,-.48)],
	[Vector2(-.29,-.48),Vector2(-.29,.48),Vector2(.32,0)],
	[Vector2(-.43,-.48),Vector2(-.43,.48),Vector2(0,0),Vector2(.43,.48),Vector2(.43,-.48)]]
var grupos := [[],[],[],[],[]]
var materiales := {}
var mid: Node3D
var despacho: Node3D
var lector: Node3D
var escriba

func montar(torre: Node3D, jugadora: Node3D, maestre: Node3D) -> void:
	mid = jugadora
	despacho = maestre
	var plantas := torre.get_node("Plantas")
	# Cada paso contiene segundos, tarea y orientación, o el destino local de un paseo.
	# La demostración y los ensayos del aula se alternan en un ciclo de 18 segundos.
	var aula := plantas.get_child(0).get_node("Habitantes")
	_alta(0,aula.get_node("MarimantaEnAula"),[[4.8,"agua",0],[4.6,"explicar",-33],[4.3,"mostrar",19],[4.3,"explicar",38]])
	_alta(0,aula.get_node("AprendizUno"),[[3.7,"atender",148],[5.3,"agua",-30],[6.8,"leer",-27],[2.2,"atender",148]])
	_alta(0,aula.get_node("AprendizDos"),[[4.8,"leer",37],[3.1,"atender",137],[5.4,"fuego",28],[4.7,"atender",-145]])
	_alta(0,aula.get_node("AprendizTres"),[[6.2,"leer",22],[5.8,"atender",166],[5.3,"tierra",22],[.7,"atender",140]])
	var estudio := plantas.get_child(1).get_node("Habitantes")
	_alta(1,estudio.get_node("AprendizUno"),[[5.8,"leer",48],[5.7,"tierra",58],[4.1,"atender",-14]])
	_alta(1,estudio.get_node("AprendizDos"),[[4.7,"anotar",-169],[4.6,"leer",-58],[2.8,"atender",-139],[6.4,"anotar",174]])
	_alta(1,estudio.get_node("AprendizTres"),[[5.3,"leer",-38],[2.8,"ir",Vector2(2.84,3.04)],[4.6,"agua",-38],[3.1,"atender",157],[2.8,"ir",Vector2(.9,3.02)]])
	if preload("res://escenas/rutinas_pallozas.gd").BUCLES:
		var puesto := plantas.get_child(1).get_node_or_null("Muebles/Puesto1")
		var nueva := preload("res://escenas/escriba_sumicio.gd").new()
		if puesto!=null and nueva.montar(puesto.get_node_or_null("MiraMossfang")):
			escriba=nueva
	var biblioteca := plantas.get_child(2).get_node("Habitantes")
	lector = biblioteca.get_node("Lector")
	_alta(2,lector,[[2.6,"buscar",-136],[1.8,"ir",Vector2(2.32,-2.36)],[6.5,"leer",-33],[3.4,"anotar",-49],[1.8,"ir",Vector2(2.56,-3.48)],[2.1,"devolver",-136]])
	_alta(2,biblioteca.get_node("AyudanteArchivo"),[[3.4,"anotar",98],[2.5,"ir",Vector2(1.82,4.35)],[5.9,"leer",-52],[2.5,"ir",Vector2(3.4,4.35)],[2.7,"atender",104]])
	var celdas := plantas.get_child(3).get_node("Habitantes")
	_alta(3,celdas.get_node("AprendizEnCelda"),[[6.3,"leer",42],[3.6,"atender",126],[4.9,"anotar",54]])
	_alta(3,celdas.get_node("AprendizEnCeldaNorte"),[[3.7,"atender",-124],[2.2,"ir",Vector2(1.48,-3.13)],[7.6,"leer",-34],[2.2,"ir",Vector2(2.72,-3.45)],[3.4,"atender",168]])
	# No desplazar el marcador de audiencia ni entrar en el radio de los cofres.
	_alta(4,maestre,[[5.5,"anotar",32],[4.3,"explicar",-34],[4.9,"mostrar",-39],[5.3,"leer",22],[3.2,"atender",0]])

func _caja(padre: Node3D, pos: Vector3, medida: Vector3, color: String, energia:=0.0) -> MeshInstance3D:
	var clave := color+str(energia)
	if not materiales.has(clave):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		if energia>0:
			mat.emission_enabled=true
			mat.emission=Color(color)
			mat.emission_energy_multiplier=energia
		materiales[clave]=mat
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.material_override=materiales[clave]
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(m)
	m.position=pos
	m.scale=medida
	return m

func _alta(planta: int, actor: Node3D, pasos: Array) -> void:
	var pose := Pose.new()
	var sk := actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	sk.add_child(pose)
	pose.preparar(actor)
	pose.influence=0
	var libro := Node3D.new()
	libro.name="CuadernoDeClase"
	actor.add_child(libro)
	libro.visible=false
	# La página que gira y la pluma siguen animadas sobre el cuaderno.
	var volumen := preload("res://escenas/taller_interiores.gd").pieza(libro,"Cuaderno",Vector3.ZERO,Vector3(.41,0,0),PI)
	volumen.position.y = -.002
	var pagina := Node3D.new()
	libro.add_child(pagina)
	_caja(pagina,Vector3(.182/2,0,0),Vector3(.182,.005,.227),"ffe3ab")
	var pluma := Node3D.new()
	libro.add_child(pluma)
	_caja(pluma,Vector3(0,.088,0),Vector3(.009,.18,.009),"724529")
	_caja(pluma,Vector3(0,.18,0),Vector3(.047,.128,.018),"f5d490").rotation.z=.15
	var hechizo := Node3D.new()
	hechizo.name="Ensayo"
	actor.add_child(hechizo)
	hechizo.visible=false
	var lineas := []
	var luz := OmniLight3D.new()
	hechizo.add_child(luz)
	luz.omni_range=1.18
	var punta := _caja(hechizo,Vector3.ZERO,Vector3.ONE*.065,"fff3bd",3.0)
	punta.mesh=SphereMesh.new()
	var motas := []
	var tipo := -1
	for paso in pasos:
		var elemento := ["fuego","agua","tierra","mostrar"].find(paso[1])
		if elemento>=0:
			tipo=1 if elemento==3 else elemento
			if paso[1]!="mostrar":
				break
	if tipo>=0:
		luz.light_color=Color(TINTAS[tipo])
		for i in 6:
			var chispa := _caja(hechizo,Vector3.ZERO,Vector3.ONE,TINTAS[tipo],2.2)
			chispa.rotation.z=PI*.25
			motas.append(chispa)
		for j in 4:
			lineas.append(_caja(hechizo,Vector3.ZERO,Vector3.ONE,TINTAS[tipo],1.85))
	grupos[planta].append({"actor":actor,"pose":pose,"pasos":pasos,"indice":0,"tiempo":0.0,
		"libro":libro,"pagina":pagina,"pluma":pluma,"magia":hechizo,"punta":punta,
		"luz":luz,"motas":motas,"lineas":lineas,"tipo":tipo,"pausa":0.0,"andando":false,"voz":false})

func conversar(personaje: Node) -> void:
	for grupo in grupos:
		for r in grupo:
			r.pausa=12.0 if r.actor==personaje else 0.0

func avanzar(n: int, delta: float) -> void:
	if n==1 and escriba!=null:
		escriba.avanzar(delta)
	for r in grupos[n]:
		if r.actor.is_visible_in_tree():
			_paso(r,delta)

func _paso(r: Dictionary,dt: float) -> void:
	var a: Node3D = r.actor
	var paso: Array = r.pasos[r.indice]
	var accion: String = paso[1]
	var dur: float = paso[0]
	var hacia := mid.global_position-a.global_position
	hacia.y=0
	r.pausa=maxf(0,r.pausa-dt)
	var distancia := hacia.length()
	if distancia>(2.85 if a==despacho else 1.96):
		r.pausa=0.
	var cerca: bool = distancia<.76 or r.pausa>0 or (accion=="ir" and distancia<1.26)
	var camina: bool = accion=="ir" and not cerca
	var yaw := a.rotation.y
	if cerca:
		yaw=atan2(hacia.x,hacia.z)
	elif camina:
		var punto: Vector2 = paso[2]
		var destino := Vector3(punto.x,a.position.y,punto.y)
		var camino := destino-a.position
		yaw=atan2(camino.x,camino.z)
		if hacia.dot(camino)>0 and hacia.length()<1.36:
			camina=false
		elif absf(angle_difference(a.rotation.y,yaw))<.55:
			a.position=a.position.move_toward(destino,dt*.83)
			if a.position.is_equal_approx(destino):
				r.tiempo=dur
		else:
			camina=false
	else:
		yaw=deg_to_rad(paso[2])
		r.tiempo+=dt
	a.rotation.y=lerp_angle(a.rotation.y,yaw,minf(1,dt*6))
	if camina!=r.andando:
		a.andar(camina)
		r.andando=camina
	var voz: bool = (cerca and r.pausa>0) or (not cerca and accion=="explicar")
	if a.oficio==3 and voz!=r.voz:
		a._modelo.jugar("talk" if voz else "idle")
		r.voz=voz
	if cerca or (accion=="ir" and a!=lector):
		accion="reposo"
	var t: float = clampf(r.tiempo/dur,0,1)
	var peso := smoothstep(0,.14,t)*(1-smoothstep(.86,1,t))
	var pose = r.pose
	pose.derecha=Vector3.ZERO
	pose.izquierda=Vector3.ZERO
	pose.giro=sin(t*TAU)*.15
	pose.inclinar=.035*sin(t*TAU*2)
	pose.influence=0.0 if accion=="reposo" or voz else peso
	r.libro.visible=false
	r.magia.visible=false
	match accion:
		"leer","anotar","buscar","devolver":
			_lectura(r,accion,t,peso)
		"agua","fuego","tierra","mostrar":
			_trazo(r,t,peso)
	if a==lector and not cerca:
		var carga := 1.0
		if accion=="buscar":
			carga=smoothstep(.04,.31,t)
		elif accion=="devolver":
			carga=1.-smoothstep(.72,.98,t)
		if accion=="ir":
			_lectura(r,"llevar",.12,carga)
		r.libro.scale=Vector3.ONE*a.estatura*maxf(.001,carga)
		r.libro.visible=carga>.01
		pose.influence=carga
	if r.tiempo>=dur:
		r.tiempo=0.
		r.indice=(r.indice+1)%r.pasos.size()

func _lectura(r: Dictionary,accion: String,t: float,peso: float) -> void:
	var pose = r.pose
	var libro: Node3D = r.libro
	var h: float = r.actor.estatura
	var escribe := accion=="anotar"
	var estante := accion=="buscar" or accion=="devolver"
	var altura := .625 if r.actor.oficio==3 else .455
	libro.visible=peso>.01
	libro.scale=Vector3.ONE*h*maxf(.01,peso)
	libro.position=Vector3(0,altura+.009*sin(t*TAU*2),.247)*h
	libro.rotation=Vector3(.49,0,.03*sin(TAU*t))
	pose.inclinar=.33+.04*sin(t*TAU*3)
	pose.izquierda=Vector3(.142,altura-.035,.197)
	pose.derecha=Vector3(-.14,altura-.035,.197)
	r.pluma.visible=escribe
	r.pagina.visible=accion=="leer"
	if accion=="llevar":
		pose.inclinar=.08
		libro.rotation.x=.24
	elif estante:
		var alcance := 1.-smoothstep(.15,.83,t if accion=="buscar" else 1.-t)
		libro.position+=Vector3(0,.19,.148)*alcance
		libro.rotation.x+=alcance*.97
		pose.derecha.y+=alcance*.2
		pose.izquierda.y+=alcance*.2
	elif escribe:
		var x := -.136+.103*fmod(t*4,1.)
		r.pluma.position=Vector3(x,.022,-.067+.04*floor(t*4))
		r.pluma.rotation=Vector3(.42,.22,.52+.12*cos(t*TAU*9))
		pose.derecha=Vector3(x-.034,altura+.055,.18+.026*sin(t*TAU*6))
	else:
		var vuelta := smoothstep(.34,.66,t)
		r.pagina.rotation.z=.19+vuelta*(PI-.38)
		r.pagina.position.y=.019
		pose.derecha+=Vector3(.092,.098,.014)*sin(vuelta*PI)

func _trazo(r: Dictionary,t: float,peso: float) -> void:
	var origen: Node3D = r.magia
	var puntos: Array = TRAZOS[r.tipo]
	var avance := smoothstep(.08,.67,t)*(puntos.size()-1)
	origen.visible=peso>.01
	var lado := -.58 if r.actor.oficio==3 else -.365
	var subir := smoothstep(.7,1,t)
	origen.global_position=r.actor.global_position+Vector3(lado,1.31+.12*subir,.155)*r.actor.estatura
	origen.global_rotation=Vector3(-.44,0,0)
	var escala := .62 if r.actor.oficio==3 else .48
	origen.scale=Vector3.ONE*escala*maxf(.01,peso)
	var fin: Vector2 = puntos[0]
	for i in r.lineas.size():
		var linea: MeshInstance3D = r.lineas[i]
		linea.visible=i<puntos.size()-1 and avance>i
		if not linea.visible:
			continue
		var inicio: Vector2 = puntos[i]
		fin=inicio.lerp(puntos[i+1],minf(1,avance-i))
		linea.position=Vector3(inicio.x+fin.x,inicio.y+fin.y,0)*.5
		linea.rotation.z=(fin-inicio).angle()
		linea.scale=Vector3(maxf(.01,inicio.distance_to(fin)),.063,.052)
	r.punta.position=Vector3(fin.x,fin.y,.01)
	r.punta.scale=Vector3.ONE*(.105+.022*sin(20*t))
	for i in r.motas.size():
		var mota: MeshInstance3D = r.motas[i]
		var angulo: float = i*TAU/6.+t*2.
		var radio: float = .39+subir*.55+.21*smoothstep(.45,.7,t)
		mota.position=Vector3(cos(angulo),sin(angulo),0)*radio
		mota.scale=Vector3.ONE*(.009+.046*smoothstep(.46,.69,t))*(.8+.2*sin(angulo*3.))
	r.luz.light_energy=peso*(.46+.15*sin(t*TAU))
	r.pose.derecha=Vector3(-.235+fin.x*.18,.68+fin.y*.21,.161)
	r.pose.izquierda=Vector3(.2,.48,.15)
	r.pose.inclinar=-.2
	r.pose.giro=-fin.x*.25
