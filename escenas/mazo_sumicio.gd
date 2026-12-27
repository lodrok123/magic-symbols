extends RefCounted
## 26/12/2026 · EL MAZO DEL GUARDA DE LOS CORRALES. En su parada junto a la cerca clava una estaca a dos manos, cinco golpes enteros; el resto de la ronda lo lleva a la
## espalda. Antes hacía `dig` (escarbar de rodillas, un clip de 16 s cortado a los 3) y no se entendía. Solo mueve la pose: la ronda la sigue llevando monte_sumicio_oficios.gd.
const Pose = preload("res://escenas/pose_aprendiz.gd")
const Faenas = preload("res://escenas/faenas_pallozas.gd")
const GOLPE := 1.0                 ## s por golpe; la parada dura 5 s
var actor: Node3D
var pose: SkeletonModifier3D
var mazo: Node3D

static func _pieza(padre: Node3D, m: Mesh, p: Vector3, color: Color) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=.9
	n.mesh=m
	n.material_override=mat
	padre.add_child(n)
	n.position=p
	return n

static func _palo(radio: float, largo: float) -> CylinderMesh:
	var m:=CylinderMesh.new()
	m.top_radius=radio
	m.bottom_radius=radio
	m.height=largo
	m.radial_segments=9
	return m

static func estaca(padre: Node3D, p: Vector3) -> void:
	_pieza(padre,_palo(.055,.42),p+Vector3.UP*.21,Color("8a5a34")).name="EstacaDelGuarda"
	_pieza(padre,_palo(.062,.03),p+Vector3.UP*.41,Color("d9b27c"))

func montar(quien: Node3D) -> void:
	actor=quien
	var sk:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	pose=Pose.new()
	sk.add_child(pose)
	pose.preparar(actor)
	pose.estira=1.3
	pose.influence=0.
	# Mango hacia +Y con el agarre en el origen; la cabeza, arriba y atravesada.
	mazo=Node3D.new()
	mazo.name="Mazo"
	actor.add_child(mazo)
	_pieza(mazo,_palo(.02,.46),Vector3(0,.13,0),Color("8a5a34"))
	_pieza(mazo,_palo(.082,.22),Vector3(0,.33,0),Color("6b4428")).rotation.x=PI*.5
	avanzar(0.,-1.)

## `t`: s dentro de la parada, o -1 si va de ronda.
func avanzar(dt: float, t: float) -> void:
	pose.influence=move_toward(pose.influence,1. if t>=0. else 0.,dt*4.)
	var h: float=actor.estatura
	var k:=fmod(maxf(t,0.),GOLPE)/GOLPE
	var alza:=Faenas.s(.12,.52,k)*(1.-Faenas.s(.58,.76,k))
	var rebote:=Faenas.arco(.76,.94,k)
	var agarre:=Vector3(-.02,lerpf(.42,.70,alza)+.02*rebote,lerpf(.17,.10,alza))*h
	var cabeza:=Vector3(-.01,lerpf(.52,1.02,alza)+.05*rebote,lerpf(.44,-.08,alza))*h
	var eje:=(cabeza-agarre).normalized()
	var trabajo:=Transform3D(Basis(Vector3.RIGHT,eje,Vector3.RIGHT.cross(eje)).orthonormalized(),agarre)
	var guardado:=Transform3D(Basis(Vector3.BACK,.6)*Basis(Vector3.UP,PI*.5),Vector3(.08,.42,-.21)*h)
	mazo.transform=guardado.interpolate_with(trabajo,smoothstep(0.,1.,pose.influence))
	pose.derecha=(agarre+eje*.10)/h
	pose.izquierda=(agarre-eje*.04)/h
	pose.torso=Vector3(.42-.60*alza,.10*alza,0)
	pose.cadera=Vector3(0,-.05*(1.-alza),-.02*alza)
	pose.inclinar=-.12+.1*alza
	pose.giro=0.
