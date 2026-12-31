extends Node3D
const Q=preload("res://laboratorios/reactivo_ii1/quemadura.gd")
var sala
var poleas:=[]
var testigos:=[]
var cerrojo:MeshInstance3D
var aguja:Node3D
var laton:="c99147"
var hierro:="45505c"
var roble:="69412c"
var bloqueo:=0.0
var manguera:=[]
var hub:Vector3
var inicial:Vector3

func tramo(a:Vector3,b:Vector3,r:float,c:String):
	return Q.vara(self,a,b,r,c)

func montar(s):
	sala=s
	hub=s.rueda.position
	inicial=s.peso.position
	for lado in [-1,1]:
		var pie=hub+Vector3(lado*1.16,-1.45,-.39)
		tramo(pie,hub+Vector3(0,0,-.39),.122,roble)
		tramo(pie-Vector3.UP*.1,pie+Vector3.UP*.34,.17,hierro)
	tramo(hub+Vector3(0,0,-.58),hub+Vector3(0,0,.4),.18,laton)
	for i in 12:
		var a=Vector3(cos(i*PI/6),sin(i*PI/6),0)
		var b=Vector3(cos((i+1)*PI/6),sin((i+1)*PI/6),0)
		Q.vara(s.rueda,a*.91+Vector3.BACK*.13,b*.91+Vector3.BACK*.13,.065,roble)
		Q.vara(s.rueda,a*.91+Vector3.BACK*.12,a*.91+Vector3.BACK*.21,.064,laton)
	var alto=hub+Vector3(1.38,1.35,-.12)
	tramo(alto-Vector3.UP*2.83+Vector3.FORWARD*.38,alto+Vector3.FORWARD*.38,.12,roble)
	tramo(alto+Vector3.FORWARD*.45,alto+Vector3.BACK*.23,.2,laton)
	tramo(hub+Vector3(0,.92,0),alto,.042,"e6bf78")
	tramo(alto,inicial-Vector3.UP*1.9,.05,"d1b17e")
	for y in [-.24,.24]:
		s.piezas[0].bloque(s.peso,Vector3(0,y,0),Vector3(.68,.1,.64),laton)
	var palanca=hub+Vector3(-1.06,-.67,0)
	tramo(palanca,hub-Vector3.UP*.21,.07,hierro)
	for p in s.piezas:
		if not p.estado.movil:continue
		var fin=p.origen+Vector3(0,.45,-3.6)
		var guia=fin+Vector3(0,.15,-.61)
		var pivote=Vector3(palanca.x,guia.y,guia.z)
		tramo(fin,guia,.064,laton)
		if pivote.distance_to(guia)>.03:tramo(guia,pivote,.06,"e1b572")
		tramo(pivote,palanca,.065,"e1b572")
		tramo(guia-Vector3.UP*.55,guia+Vector3.UP*.12,.12,roble)
		poleas.append(tramo(guia-Vector3.BACK*.09,guia+Vector3.BACK*.09,.21,hierro))
		testigos.append(s.piezas[0].bloque(self,fin,Vector3(1.5,.15,.28),"ce7542"))
	if s.numero!=3:return
	var amarre=s.piezas[1].origen+Vector3(.79,1.24,0)
	var freno=hub+Vector3(-.84,-.38,.26)
	tramo(amarre,freno,.055,"d5ad72").name="Ramal"
	cerrojo=s.piezas[0].bloque(self,freno,Vector3(.56,.28,.38),"b64b2a")
	var olla=s.piezas[2].origen+Vector3(0,.67,0)
	var codo=Vector3(olla.x,olla.y,hub.z+.67)
	var inyector=Vector3(hub.x+.82,olla.y,hub.z+.67)
	for ab in [[olla,codo],[codo,inyector],[inyector,inyector+Vector3.UP*.44]]:
		var tubo=tramo(ab[0],ab[1],.112,"986337")
		manguera.append(tubo)
		for f in [.08,.87]:
			tramo(ab[0].lerp(ab[1],f),ab[0].lerp(ab[1],f+.045),.146,laton)
	var pos=codo+Vector3.UP*.54
	tramo(codo,pos,.063,laton)
	tramo(pos-Vector3.BACK*.08,pos,.39,laton)
	tramo(pos,pos+Vector3.BACK*.05,.32,"f3ddab")
	aguja=Node3D.new()
	add_child(aguja)
	aguja.position=pos+Vector3.BACK*.08
	Q.vara(aguja,Vector3.ZERO,Vector3.UP*.28,.033,"b63219")

func mover(dt:float):
	for i in testigos.size():
		var a:float=sala.piezas[i].estado.recorrido
		testigos[i].material_override.albedo_color=Color("78e8ab") if a>=3.55 else Color("ce7542")
		testigos[i].position.y=sala.piezas[i].origen.y+.45-.16*clampf(a-2.6,0,1)
		poleas[i].rotation.z=-a
	if sala.numero==3:
		var libre:bool=sala.piezas[1].estado.integridad<=0
		bloqueo=move_toward(bloqueo,1.0 if libre else 0.0,dt*2)
		cerrojo.position.y=hub.y-.38-.69*bloqueo
		cerrojo.rotation.z=.87*bloqueo
		get_node("Ramal").visible=not libre
		var pres:float=sala.piezas[2].estado.presion
		aguja.rotation.z=lerpf(1.25,-1.25,minf(1,pres*3))
		for t in manguera:
			t.material_override.albedo_color=Color("986337").lerp(Color("71dcde"),minf(1,pres*4))

