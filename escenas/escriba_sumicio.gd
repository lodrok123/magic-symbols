extends RefCounted
## 26/12/2026 · MIRA, LA ESCRIBA DE LA SALA DE ESTUDIO: escribe cuatro renglones que van apareciendo en la hoja, moja la pluma, se lo piensa con la pluma en alto y pasa
## la hoja. El clip `escribir` del modelo mueve las manos un par de centímetros y parecía parada. Mismo sistema que las pallozas (pose_aprendiz.gd) y mismo interruptor
## (`BUCLES` en rutinas_pallozas.gd). Lo avanza rutinas_torre.gd con la planta activa.
const Pose = preload("res://escenas/pose_aprendiz.gd")
const Faenas = preload("res://escenas/faenas_pallozas.gd")
const PERIODO := 11.0
const RENGLONES := 4
const CENTRO := Vector3(.03,.541,.245)          ## del pergamino, en metros y en el espacio de Mira (el tablero está a 0,53)
const FILA := Vector3(0,0,-.19)                 ## del primer renglón (el más lejano) al último
const ANCHO := .20
const TINTERO := Vector3(-.06,.565,.44)
var actor: Node3D
var pose: SkeletonModifier3D
var tiempo := 0.0
var tinta: Array[MeshInstance3D] = []

func montar(mira: Node3D) -> bool:
	if mira==null:
		return false
	actor=mira
	var sk:=mira.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	pose=Pose.new()
	sk.add_child(pose)
	pose.preparar(mira)
	pose.estira=1.35
	# El pupitre que se ve lo pone taller_interiores.gd (tablero liso) y atrezo_interiores_sumicio.gd apila dos tomos a su derecha: el pergamino va en el hueco libre,
	# en el lado que da a la cámara.
	var papel:=StandardMaterial3D.new()
	papel.albedo_color=Color("f4e4bd")
	papel.roughness=.95
	var hoja:=BoxMesh.new()
	hoja.size=Vector3(.25,.008,.27)
	_pieza(hoja,papel).position=CENTRO
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("2f2540")
	for i in RENGLONES: tinta.append(_pieza(BoxMesh.new(),mat))
	var frasco:=CylinderMesh.new()
	frasco.top_radius=.03
	frasco.bottom_radius=.042
	frasco.height=.07
	_pieza(frasco,mat).position=TINTERO
	return true

func _pieza(m: Mesh, mat: Material) -> MeshInstance3D:
	var p:=MeshInstance3D.new()
	p.mesh=m
	p.material_override=mat
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.add_child(p)
	return p

func _renglon(n: float, x: float) -> Vector3:
	return CENTRO-FILA*(.5-n/(RENGLONES-1))+Vector3(lerpf(ANCHO*.5,-ANCHO*.5,x),.012,0)

func avanzar(dt: float) -> void:
	tiempo=fmod(tiempo+dt,PERIODO)
	var t:=tiempo/PERIODO
	var u:=clampf(t/.54,0.,1.)*RENGLONES
	var n:=minf(floorf(u),RENGLONES-1.)
	var k:=u-n
	var x:=Faenas.s(.0,.76,k)
	var vuelve:=Faenas.s(.80,1.,k) if n<RENGLONES-1. else 0.
	var escribe:=Faenas.v(-.1,0.,.76,.82,k)*float(t<.54)
	var pasa:=Faenas.v(.86,.90,.955,.985,t)
	var punta:=_renglon(n,x).lerp(_renglon(minf(n+1.,RENGLONES-1.),0.),vuelve)+Vector3.UP*.07*Faenas.arco(.78,1.,k)
	punta+=Vector3(0,.012*absf(sin(tiempo*17.)),.016*sin(tiempo*17.))*escribe
	# Piensa con la pluma en alto, moja dos veces y vuelve al primer renglón.
	var piensa:=Faenas.v(.54,.59,.68,.73,t)
	var moja:=Faenas.v(.68,.74,.82,.87,t)
	punta=punta.lerp(Vector3(-.17,CENTRO.y+.33+.02*sin(tiempo*9.),.25),piensa)
	punta=punta.lerp(TINTERO+Vector3.UP*(.05+.09*absf(cos(clampf((t-.74)/.08,0.,1.)*TAU))),moja)
	punta=punta.lerp(_renglon(0.,0.)+Vector3.UP*.05,Faenas.s(.83,.99,t))
	var h: float=actor.estatura
	pose.derecha=(punta+Vector3(0,.05,-.065)*h)/h
	# La otra mano sujeta la hoja; al acabar la barre de lado a lado y queda en blanco.
	var sujeta:=CENTRO+Vector3(ANCHO*.5+.02,.03,-.05)
	var barre:=CENTRO+Vector3(lerpf(ANCHO*.5,-ANCHO*.55,Faenas.s(.89,.945,t)),.05+.07*Faenas.arco(.88,.96,t),-.02)
	pose.izquierda=sujeta.lerp(barre,pasa)/h
	for i in RENGLONES:
		var lleno:=1. if (n>i or t>=.54) else (x if n==i else 0.)
		lleno*=1.-Faenas.s(.90,.94,t)
		var a:=_renglon(i,0.)
		var b:=_renglon(i,maxf(lleno,.001))
		tinta[i].position=(a+b)*.5-Vector3.UP*.006
		tinta[i].scale=Vector3(maxf(a.distance_to(b),.001),.004,.013)
		tinta[i].visible=lleno>.01
	pose.torso=Vector3(.10*escribe-.24*piensa-.03,.14*(x-.5)*escribe-.18*moja+.25*pasa*(Faenas.s(.89,.945,t)-.5),.10*piensa)
	pose.inclinar=.10*escribe-.42*piensa+.05*sin(t*TAU*3.)
	pose.giro=-.16*(x-.5)*escribe-.3*moja+.22*piensa*sin(clampf((t-.56)/.15,0.,1.)*TAU)
