extends "res://jugador/bajo_tunica_3d.gd"

# El zurrón tiene un enlace rígido propio. La correa flexible se queda
# sobre el torso y el ojal de suspensión corre por el cinturón.
var _bolsa := -1
var _brazo := PackedInt32Array()
var _pierna := -1
var _angulo := 0.58
var _caida := 0.0

func preparar(sk: Skeleton3D) -> void:
	super.preparar(sk)
	_pierna = Equipo3D._hueso(sk,"LeftLeg")
	sk.child_entered_tree.connect(_al_anadir)
	_bolsa = sk.find_bone("capa_zurron_sumicio")
	for nombre in ["LeftForeArm","LeftHand","LeftHandMiddle3"]:
		_brazo.append(Equipo3D._hueso(sk,nombre))

# El grimorio añade modificadores de los brazos al empezar a apuntar.
# Evaluar la bolsa después para recoger también la posición final de la mano.
func _al_anadir(nodo: Node) -> void:
	if nodo is SkeletonModifier3D:
		_ordenar.call_deferred()

func _ordenar() -> void:
	if is_inside_tree() and get_index() < get_parent().get_child_count()-1:
		get_parent().move_child(self,-1)

func _process_modification_with_delta(delta: float) -> void:
	super._process_modification_with_delta(delta)
	if _pierna < 0 or _bolsa < 0 or _brazo.has(-1) or not active:
		return
	var sk := get_skeleton()
	var pelvis := sk.get_bone_global_pose(_cadera)
	var reposo := sk.get_bone_global_rest(_cadera)
	var local := reposo*pelvis.affine_inverse()
	var rodilla := _rodilla(sk,0,local)
	var flexion := smoothstep(0.31,1.34,_flexion(rodilla))
	var codo := local*sk.get_bone_global_pose(_brazo[0]).origin
	var mano := local*sk.get_bone_global_pose(_brazo[1]).origin
	var dedo := local*sk.get_bone_global_pose(_brazo[2]).origin
	var preferido := lerpf(0.58,1.54,flexion)
	var muslo := local*sk.get_bone_global_pose(_muslos[0]).origin
	rodilla = local*sk.get_bone_global_pose(_pierna).origin
	var menor := INF
	var giro_final := preferido
	var caida_final := 0.0
	var avance := move_toward(_angulo,preferido,clampf(delta*4.0,0.0,0.35))
	var bajada := move_toward(_caida,0.0,delta*3.0)
	var orientacion := Basis(Vector3.UP,0.48)*Basis(Vector3.BACK,0.074)
	# Primero seguir el cinturón. Si no queda sitio bajo el brazo,
	# dejar caer el bolso desde la trabilla en lugar de doblar la solapa.
	const POSICIONES := 26
	for i in 1+3*POSICIONES:
		var giro := avance if i == 0 else 0.16+0.082*((i-1)%POSICIONES)
		var caida := bajada if i == 0 else floorf(float(i-1)/POSICIONES)*0.5
		var coste := 0.00026*pow(giro-preferido,2)+0.00028*pow(giro-_angulo,2)
		coste += 0.00012*pow(caida,2)+0.00008*pow(_caida-caida,2)
		if coste >= menor:
			continue
		var pose := _pose_bolsa(giro,flexion,caida)
		var inv := Transform3D(pose.basis*orientacion,pose.origin).inverse()
		var roce := _contacto(inv,muslo,rodilla,0.093)
		roce += _contacto(inv,codo,mano,0.058)
		roce += _contacto(inv,mano,dedo,0.046)
		coste += 6.0*roce
		if coste < menor:
			menor = coste
			giro_final = giro
			caida_final = caida
		if i == 0 and roce == 0.0:
			break
	_angulo = giro_final
	_caida = caida_final
	sk.set_bone_pose(_bolsa,reposo.affine_inverse()*_pose_bolsa(_angulo,flexion,_caida))

func _pose_bolsa(a: float, flexion: float, caida: float) -> Transform3D:
	var base := Basis(Vector3.UP,a-0.58)*Basis(Vector3.RIGHT,-0.35*flexion-0.21*caida)
	var x := (0.229+0.04*flexion+0.031*caida)*sin(a)
	var z := 0.021+(0.236+0.063*flexion+0.031*caida)*cos(a)
	return Transform3D(base,Vector3(x,0.832+0.032*flexion-(0.059+0.017*smoothstep(1.7,2.1,a))*caida,z))

func _contacto(inv: Transform3D, inicio: Vector3, fin: Vector3, radio: float) -> float:
	var p := inv*inicio
	var paso := inv.basis*(fin-inicio)/11.0
	var d := radio*radio
	for i in 12:
		var borde := (p.abs()-Vector3(0.066,0.075,0.034)).max(Vector3.ZERO)
		d = minf(d,borde.length_squared())
		p += paso
	return maxf(0.0,radio*radio-d)
