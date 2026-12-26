extends Node3D
## Rueda de corriente inferior. El cauce avanza hacia -Z.
const Taller=preload("res://escenas/gondemunde_materiales.gd")
const EJE:=Vector3(3.4,1.08,14.9)
const NIVEL:=.055
const CORRIENTE:=.78
const PALAS:=22
# Mezcla local de water_flowing (rubberduck, CC0) y creak1–3 (Kenney, CC0).
const AGUA=preload("res://audio/gondemunde_molino_cauce.res")
const MADERA=preload("res://audio/gondemunde_molino_eje.res")
const CAPACIDAD:=144
var rotor:=MeshInstance3D.new()
var gotas:=MultiMesh.new()
var azar:=RandomNumberGenerator.new()
var puntos:Array[Vector3]=[]
var velocidades:Array[Vector3]=[]
var radios:Array[float]=[]
var espuma:Array[bool]=[]
var radios_pala:=PackedFloat32Array()
var angulo:=0.
var ambiente:AudioStreamPlayer3D
var cojinete:AudioStreamPlayer3D
var vuelta_impar:=false

func montar(rng:RandomNumberGenerator):
	name="MolinoAcequia"
	position=EJE
	azar.seed=1837
	var taller:=Taller.new()
	for i in PALAS:
		var giro:=Basis(Vector3.RIGHT,TAU*i/PALAS)
		for lado in [-1,1]:
			var p:=giro*Vector3(lado*.218,.898,0.)
			taller.pieza(Transform3D(giro,p),Vector3(.12,.143,.266),Color(.165,.079,.031),Taller.ROBLE,rng)
		var alto:=.303+.031*cos(i*3.47)
		radios_pala.append(.967+alto*.5)
		taller.pieza(Transform3D(giro,giro*Vector3(0,.967,0)),Vector3(.421,alto,.073),Color(.165,.079,.031),Taller.ROBLE,rng)
	taller.molino()
	taller.mat.set_shader_parameter("rotor",true)
	var malla:=ArrayMesh.new()
	taller.volcar(malla)
	rotor.mesh=malla
	rotor.name="Rueda"
	add_child(rotor)
	var instancia:=MultiMeshInstance3D.new()
	instancia.name="Salpicaduras"
	var gota:=SphereMesh.new()
	gota.radius=1.
	gota.height=2.
	gota.radial_segments=6
	gota.rings=3
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(.73,.93,.91)
	mat.roughness=.21
	mat.emission_enabled=true
	mat.emission=Color(.28,.53,.52)
	mat.emission_energy_multiplier=.59
	gota.material=mat
	gotas.transform_format=MultiMesh.TRANSFORM_3D
	gotas.mesh=gota
	gotas.instance_count=CAPACIDAD
	gotas.visible_instance_count=0
	instancia.multimesh=gotas
	instancia.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instancia)

func _voz(clip:AudioStream,p:Vector3,db:float,tono:=1.,inicio:=0.)->AudioStreamPlayer3D:
	var voz:=AudioStreamPlayer3D.new()
	voz.stream=clip
	voz.position=p
	voz.max_distance=14.
	voz.unit_size=2.7
	voz.max_db=db+1.
	voz.volume_db=db
	voz.pitch_scale=tono
	add_child(voz)
	voz.bus=Sfx3D.bus_para(voz)
	voz.play(inicio)
	return voz

## 21/12/2026 (obras de Gondemunde): dentro del juego la rueda está parada hasta que el molino se arregla (escenas/gondemunde_obras.gd). Suelta, gira siempre.
var gira:=true

func _process(dt:float):
	if not gira:
		if is_instance_valid(ambiente):
			ambiente.queue_free()
			ambiente=null
			cojinete.queue_free()
			cojinete=null
		if gotas.visible_instance_count>0:
			puntos.clear()
			velocidades.clear()
			radios.clear()
			espuma.clear()
			gotas.visible_instance_count=0
		return
	var antes:=angulo
	# La pala cede parte de la velocidad de la corriente a la carga del eje.
	angulo+=dt*CORRIENTE*.81/(EJE.y-NIVEL)
	rotor.rotation.x=angulo
	var cam:=get_viewport().get_camera_3d()
	var distancia:=cam.global_position.distance_to(global_position) if cam else INF
	var oido:=get_viewport().get_audio_listener_3d()
	var alcance:=oido.global_position.distance_to(global_position) if oido else distancia
	var audible:=alcance<14. and CalidadPresentacion.permite("sonido")
	if audible and not is_instance_valid(ambiente):
		ambiente=_voz(AGUA,Vector3(-.32,NIVEL-EJE.y,0),-14.)
		# La madera ocupa dos vueltas. Recuperar la fase al volver a la acequia.
		var fase:float=(float(vuelta_impar)+antes/TAU)*.5
		var tono:float=MADERA.get_length()*CORRIENTE*.81/(2.*TAU*(EJE.y-NIVEL))
		cojinete=_voz(MADERA,Vector3(-.32,0,0),-10.,tono,fase*MADERA.get_length())
	elif not audible and is_instance_valid(ambiente):
		ambiente.queue_free()
		ambiente=null
		cojinete.queue_free()
		cojinete=null
	if distancia<24.:
		for i in PALAS:
			var r:=radios_pala[i]
			var arco:=acos((NIVEL-EJE.y)/r)
			var a:=fposmod(antes+i*TAU/PALAS,TAU)
			var b:=a+angulo-antes
			if a<arco and b>=arco: _contacto(r*sin(arco),true)
			if a<TAU-arco and b>=TAU-arco: _contacto(-r*sin(arco),false)
			# Cada borde suelta el agua adherida en tres puntos del ascenso.
			for j in 3:
				var salida:=TAU-arco+.118+.189*j
				if a<salida and b>=salida:
					for k in 5-j:
						if puntos.size()>=CAPACIDAD:break
						puntos.append(Vector3(azar.randf_range(-.207,.207),r*cos(salida),r*sin(salida)))
						velocidades.append(Vector3(azar.randf_range(-.24,.24),.03,azar.randf_range(-.53,-.25)))
						radios.append(azar.randf_range(.009,.021))
						espuma.append(false)
	if angulo>=TAU: vuelta_impar=not vuelta_impar
	angulo=fposmod(angulo,TAU)
	_avanzar(dt)

func _contacto(z:float,entra:bool):
	var origen:=Vector3(0,NIVEL-EJE.y+.008,z)
	for k in (32 if entra else 21):
		if puntos.size()>=CAPACIDAD:break
		var x:=azar.randf_range(-.21,.21)
		var plana:=k%3==0
		puntos.append(origen+Vector3(x,0,azar.randf_range(-.036,.036)))
		var vy:=azar.randf_range(1.24,2.78) if entra else azar.randf_range(.77,2.11)
		velocidades.append(Vector3(x*4.5+azar.randf_range(-.24,.24),0. if plana else vy,azar.randf_range(-.94,.49)))
		radios.append(azar.randf_range(.023,.055) if plana else azar.randf_range(.009,.023))
		espuma.append(plana)

func _avanzar(dt:float):
	for i in range(puntos.size()-1,-1,-1):
		if espuma[i]:
			radios[i]-=.069*dt
			velocidades[i].z=-CORRIENTE*.83
		else:
			velocidades[i].y-=9.81*dt
		puntos[i]+=velocidades[i]*dt
		if puntos[i].y<NIVEL-EJE.y or radios[i]<=.002 or absf(puntos[i].z)>1.16:
			puntos.remove_at(i)
			velocidades.remove_at(i)
			radios.remove_at(i)
			espuma.remove_at(i)
	for i in puntos.size():
		var escala:=Vector3(1.,.21,1.73) if espuma[i] else Vector3(1.,1.+absf(velocidades[i].y)*.64,1.)
		gotas.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(escala*radios[i]),puntos[i]))
	gotas.visible_instance_count=puntos.size()

