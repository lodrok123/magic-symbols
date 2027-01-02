extends Node3D
## La animación empieza al levantarse el velo de carga, antes de entregar el control.
const BOTAS = preload("res://arte/meshy/cabana_guardabosques/modelos/botas_guardabosques.glb")
const DURACION := 10.0
const ALERTA := 3.4
const SUELTA := 4.1
const RUGIDO := 6.5
var onda := MeshInstance3D.new()
var brillos: Array[OmniLight3D] = []
var piel_original := {}
const ROSTRO = preload("res://presentacion/rostro_elfa.res")
var cara: MeshInstance3D
var malla_previa: Mesh
var materiales_previos: Array[Material]=[]
var respuesta: Reaccion
var posiciones := {}
var giros := {}
var luz_ella := OmniLight3D.new()
var foco_cara := Vector3.ZERO
var rumbo_cara := Vector3.ZERO

var oreja := -1
var reposo := Quaternion.IDENTITY
const SONIDOS := [
	[1.88,"tronco_cruje",-.18,-13.], [2.91,"tronco_cruje",-.24,-10.],
	[4.42,"golpe_sordo",.18,-2.], [4.57,"golpe_sordo",.25,-11.],
	[5.18,"respiradero_sopla",-.27,-13.]]
var cam := Camera3D.new()
var original: Camera3D
var segundos := 0.
var iniciada := false
var titulado := false
var control_lanzador := false
var omitir := false
var capas: Array[CanvasLayer] = []
var candil := OmniLight3D.new()
var cartel := CanvasLayer.new()
var pista := Label.new()
var agarre := Vector3.ZERO
var presa:=Node3D.new()
var silueta := Node3D.new()
var bloqueada := false
var entrada := true
var hueso: StandardMaterial3D
var jugador: Jugador3D
var antes := Vector3.ZERO

func _material(color: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.roughness=0.86
	return m

func _pieza(geo: Mesh, p: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh=geo
	n.material_override=mat
	silueta.add_child(n)
	n.position=p
	return n

func _bola(p: Vector3, tam: Vector3, mat: Material) -> MeshInstance3D:
	var geo := SphereMesh.new()
	geo.radial_segments=12
	geo.rings=6
	var m:=_pieza(geo,p,mat)
	m.scale=tam
	return m

func _tramo(a: Vector3,b: Vector3,r: float,mat: Material) -> void:
	var geo := CylinderMesh.new()
	geo.height=a.distance_to(b)
	geo.top_radius=r*0.88
	geo.bottom_radius=r
	geo.radial_segments=9
	var m := _pieza(geo,(a+b)*0.5,mat)
	m.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _femur(a: Vector3,b: Vector3) -> void:
	_tramo(a,b,0.038,hueso)
	var lateral := Vector3.UP.cross((a-b).normalized())*0.034
	for p in [a,b]:
		for lado in [-1,1]:
			_bola(p+lateral*lado,Vector3(.113,.057,.12),hueso)

func _restos() -> void:
	hueso=_material("c2af8e")
	var oscuro:=_material("312522")
	silueta.add_child(presa)
	presa.position=Vector3(-.47,.063,.20)
	_femur(presa.position,Vector3(.16,.063,-.015))
	for parte in silueta.get_children():
		if parte!=presa: parte.reparent(presa,true)
	_femur(Vector3(-.85,.075,.47),Vector3(-.34,.075,.25))
	_femur(Vector3(.11,.06,.42),Vector3(.61,.07,.21))
	_femur(Vector3(-.68,.08,-.48),Vector3(-.4,.08,-.09))
	# Costillas partidas, aún unidas por la columna.
	for i in 6:
		var base := Vector3(-.64+.068*i,.05,.22+.051*i)
		_bola(base,Vector3(.1,.05,.09),hueso)
		var prev := base
		for j in 6:
			var a := (j+1)*.44
			var q := base+Vector3(-.14*(1.-cos(a)),.21*sin(a),.11*(1.-cos(a)))*(1.-i*.052)
			_tramo(prev,q,.017,hueso)
			prev=q
	# Botas del guardabosques y su hacha junto a los restos.
	var botas := BOTAS.instantiate() as Node3D
	silueta.add_child(botas)
	for parte in botas.find_children("*","MeshInstance3D",true,false):
		var cuero := _material("56362a")
		var base: Material = parte.get_active_material(0)
		if base is StandardMaterial3D:
			cuero.albedo_texture = base.albedo_texture
		parte.material_override = cuero
	var caja := AABB()
	for n in botas.find_children("*","MeshInstance3D",true,false):
		var a: AABB = (botas.global_transform.affine_inverse()*n.global_transform)*n.get_aabb()
		caja=caja.merge(a) if caja.has_volume() else a
	if caja.has_volume():
		var esc:=.49/caja.size[caja.get_longest_axis_index()]
		botas.scale*=esc
		botas.rotation.y=-.63
		botas.position=Vector3(.89,.01,-.28)-Vector3(caja.get_center().x,caja.position.y,caja.get_center().z)*esc
	var metal:=_material("778091")
	_tramo(Vector3(.26,.065,.66),Vector3(1.18,.065,.19),.037,_material("8e5230"))
	var hoja := CSGPolygon3D.new()
	hoja.polygon = PackedVector2Array([Vector2(-.085,.11),Vector2(.085,.11),Vector2(.079,-.04),Vector2(.152,-.19),Vector2(.07,-.218),Vector2(-.08,-.212),Vector2(-.17,-.17),Vector2(-.069,-.041)])
	hoja.depth = .067
	hoja.rotation = Vector3(-PI*.5,.46,0)
	hoja.position = Vector3(.98,.11,.29)
	hoja.material = metal
	silueta.add_child(hoja)
	_tramo(Vector3(.97,.042,.3),Vector3(.97,.124,.3),.028,_material("dcc78a"))
	_tramo(Vector3(.36,.06,.58),Vector3(.57,.06,.50),.044,oscuro)

func preparar(g) -> void:
	jugador=g._jug
	_preparar_cara()
	respuesta=Reaccion.new()
	jugador.pj._esqueleto().add_child(respuesta)
	add_child(luz_ella)
	luz_ella.light_color=Color("ffd19b")
	luz_ella.omni_range=2.8
	luz_ella.light_energy=0.
	add_child(silueta)
	silueta.global_position=g.jefe.position+Vector3(.60,.016,1.38)
	_restos()
	add_child(cam)
	cam.fov=39.
	cam.near=.04
	add_child(candil)
	candil.global_position=silueta.global_position+Vector3(1.4,1.9,1.65)
	candil.light_color=Color("ffb068")
	candil.light_energy=1.65
	candil.omni_range=6.
	candil.shadow_enabled=true
	add_child(cartel)
	cartel.layer=16
	cartel.add_child(pista)
	pista.add_theme_font_size_override("font_size",19)
	pista.add_theme_constant_override("outline_size",6)
	pista.add_theme_color_override("font_color",Color("ecd6ad"))
	pista.hide()
	var sk: Skeleton3D = g.jefe.pj._esqueleto()
	oreja = sk.find_bone("Ear1.L")
	for aro in g.halos.values():
		aro.hide()
	_preparar_onda(g.jefe.global_position)
	g.jefe._niebla.disipar(0.01)
	g.actuacion.tocar(30,3.55)
	antes=Vector3(.41,0,.91).normalized()
	g.jefe.mirada=antes
	g.jefe.pj.mirar(antes,1.)

func _input(event: InputEvent) -> void:
	if iniciada and entrada and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_SPACE:
		omitir=true
		get_viewport().set_input_as_handled()

func avanzar(g,dt: float) -> bool:
	if not entrada:
		return false
	if g._m.get("_velo")!=null:
		return true
	if not iniciada:
		iniciada=true
		original=get_viewport().get_camera_3d()
		bloqueada=jugador.bloqueado
		jugador.bloquear(true)
		control_lanzador=jugador.lanz.is_processing_unhandled_input()
		jugador.lanz.set_process_unhandled_input(false)
		for n in g._m.find_children("*","CanvasLayer",true,false):
			if n!=cartel and n!=g.presentacion and n.visible:
				capas.append(n)
				n.hide()
		cam.make_current()
		pista.show()
	var zona:=get_tree().root.get_node_or_null("RotuloZona") as CanvasLayer
	if zona!=null: zona.hide()
	segundos+=dt
	var t:=segundos
	var jefe: Combate3D=g.jefe
	respuesta.t=t
	_expresion(t)
	jugador.pj.mirar(jefe.global_position-jugador.global_position,1.)
	_reponer(jefe.pj._esqueleto())
	if not omitir:
		for sonido in SONIDOS:
			if t-dt < sonido[0] and t >= sonido[0]:
				Sfx.play_en(jefe,sonido[1],silueta.global_position,sonido[2],sonido[3])
	var caida := clampf((t-SUELTA)/.32,0.,1.)
	presa.rotation.z=(.39+.055*sin(minf(t,ALERTA)*10.47))*(1.-caida*caida)+.085*sin(PI*clampf((t-4.42)/.16,0.,1.))
	var velado := smoothstep(6.15,7.6,t)
	# Primero mide la distancia, después descubre el colmillo y sostiene la mirada.
	var acecho := smoothstep(4.55,5.48,t)*(1.-smoothstep(6.47,6.99,t))
	var gesto := smoothstep(5.46,5.97,t)*(1.-smoothstep(6.42,6.8,t))
	if omitir:
		acecho=0.
		gesto=0.
	var giro := smoothstep(4.38,6.48,t)
	var direccion: Vector3=(jugador.position-jefe.position).normalized()
	jefe.mirada=antes.lerp(direccion,giro).normalized()
	jefe.pj.mirar(jefe.mirada,dt)
	var id := 30 if t<SUELTA else (31 if t<5.55 else (32 if t<RUGIDO else 33))
	if id==33 and g.actuacion.actual!=33 and not omitir:
		jefe._niebla.rebrotar(1.45)
		Sfx3D.play(jefe,"jefe_rugido",-4.,.84)
	var sk := jefe.pj._esqueleto()
	if oreja>=0 and t-dt<ALERTA and t>=ALERTA:
		reposo=sk.get_bone_pose_rotation(oreja)
	g.actuacion.tocar(id,3.55 if id==30 else (1.45 if id==31 else 0.),.16)
	if t<ALERTA or t>=SUELTA:
		g.actuacion.mover(dt)
	elif oreja>=0:
		var escucha := smoothstep(3.4,3.58,t)*(1.-smoothstep(3.87,4.1,t))
		sk.set_bone_pose_rotation(oreja,reposo*Quaternion(Vector3.UP,.64*escucha))
	# Superponer el gesto sobre la pose recién muestreada, sin acumular giros.
	# La piel superpuesta y su base deben compartir el mismo relieve en el primer plano.
	var labio:=acecho>0. and t<RUGIDO
	if labio and piel_original.is_empty():
		for pieza in jefe._niebla.cuerpo:
			if pieza.material_overlay in g.aspecto.pieles:
				piel_original[pieza]=[pieza.material_override,pieza.material_overlay]
				pieza.material_override=pieza.material_overlay
				pieza.material_overlay=null
	elif not labio and not piel_original.is_empty():
		for pieza in piel_original:
			pieza.material_override=piel_original[pieza][0]
			pieza.material_overlay=piel_original[pieza][1]
		piel_original.clear()
	var cabeza_id := sk.find_bone("Head")
	if acecho>0.:
		_agazapar(sk,t,acecho)
		var giro_lateral := smoothstep(5.04,5.53,t)-smoothstep(5.89,6.36,t)
		var rot := sk.get_bone_pose_rotation(cabeza_id)
		giros[cabeza_id]=rot
		rot *= Quaternion(Vector3.RIGHT,-.076*acecho)
		rot *= Quaternion(Vector3.UP,.045*acecho)
		rot *= Quaternion(Vector3.BACK,.06*acecho-.18*giro_lateral)
		sk.set_bone_pose_rotation(cabeza_id,rot)
		var oreja_atras := sk.find_bone("Ear1.R")
		if oreja_atras>=0:
			giros[oreja_atras]=sk.get_bone_pose_rotation(oreja_atras)
			sk.set_bone_pose_rotation(oreja_atras,sk.get_bone_rest(oreja_atras).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,-.43*acecho))
	if t < SUELTA:
		var punto := Vector3(-.035,.322,.523)
		var cabeza := sk.find_bone("Head")
		var mandibula := sk.find_bone("Jaw")
		var arriba := sk.get_bone_global_pose(cabeza)*sk.get_bone_global_rest(cabeza).affine_inverse()*punto
		var abajo := sk.get_bone_global_pose(mandibula)*sk.get_bone_global_rest(mandibula).affine_inverse()*punto
		agarre = silueta.to_local(sk.to_global(arriba.lerp(abajo,.54))) - presa.basis * Vector3(.415,0.,-.142)
	var suelo := Vector3(-.32,.063,.38)
	presa.position = agarre.lerp(suelo,caida*caida)
	presa.position.y = maxf(suelo.y,presa.position.y)
	g.aspecto.actualizar(dt,gesto*.23,0.,0.,1.,1)
	var a_reposo := sk.get_bone_global_rest(cabeza_id)*(sk.global_transform*sk.get_bone_global_pose(cabeza_id)).affine_inverse()
	var cara:=a_reposo.affine_inverse()
	foco_cara=cara*Vector3(-.028,.393,.462)
	rumbo_cara=((cara*Vector3(-.038,.33,.567))-foco_cara).slide(Vector3.UP).normalized()
	for mat in g.aspecto.pieles:
		mat.set_shader_parameter("velo",1.)
		mat.set_shader_parameter("mueca",gesto*(1.-smoothstep(6.32,6.49,t)))
		mat.set_shader_parameter("acecho",acecho)
		if acecho>0.:
			mat.set_shader_parameter("a_reposo",a_reposo)
		mat.set_shader_parameter("mirada",.13+smoothstep(6.43,6.97,t)*1.12)
		mat.set_shader_parameter("despertar",smoothstep(6.15,7.28,t)*(1.-smoothstep(8.43,9.85,t)))
	g.aspecto.vapor.set_shader_parameter("densidad",velado*(.42+.98*smoothstep(8.8,10.,t)))
	g.aspecto.vapor.set_shader_parameter("ribete",velado*.58)
	if t>=7.32 and not titulado and not omitir:
		titulado=true
		g.presentacion.mostrar_titulo(.25,1.04,.34)
	for em in jefe._niebla.emisores:
		var anclaje := em.get_parent() as BoneAttachment3D
		var alto := anclaje!=null and (anclaje.bone_name=="Head" or anclaje.bone_name.begins_with("Neck"))
		em.amount_ratio=smoothstep(9.,10.,t) if alto else velado
	g._contraluz.light_energy=1.2+velado*2.6
	_arena(g,t)
	_encuadre(jefe.global_position,t)
	pista.position=Vector2(34,get_viewport().get_visible_rect().size.y-64)
	pista.visible=t<2.93 or (t>4.32 and t<5.12)
	pista.text="Las botas del guardabosques…" if t<3.4 else "Espacio   ·   Omitir"
	if not omitir and t<DURACION:
		return true
	_reponer(sk)
	_restaurar_cara()
	respuesta.active=false
	respuesta.queue_free()
	luz_ella.queue_free()
	_arena(g,DURACION)
	# El texto de diagnóstico del laboratorio no debe cruzar la cara del jefe.
	if is_instance_valid(g._hud):
		g._hud.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		g._hud.size.x=get_viewport().get_visible_rect().size.x*.38
	for luz in brillos:
		luz.queue_free()
	onda.queue_free()
	if omitir:
		presa.position=suelo
		presa.rotation.z=0.
		if oreja>=0 and t>=ALERTA and t<SUELTA:
			sk.set_bone_pose_rotation(oreja,reposo)
	for capa in capas:
		if is_instance_valid(capa): capa.show()
	if is_instance_valid(original):original.make_current()
	cam.queue_free()
	cartel.queue_free()
	candil.light_energy=.45
	entrada=false
	jugador.bloquear(bloqueada)
	jugador.lanz.set_process_unhandled_input(control_lanzador)
	for mat in g.aspecto.pieles:
		mat.set_shader_parameter("acecho",0.)
		mat.set_shader_parameter("mirada",1.)
		mat.set_shader_parameter("despertar",0.)
		mat.set_shader_parameter("mueca",0.)
	for em in jefe._niebla.emisores:em.amount_ratio=1.
	jefe._niebla.rebrotar(.1)
	g.aspecto.vapor.set_shader_parameter("ribete",.12)
	if not titulado:g.presentacion.mostrar_titulo(.22,.62,.22)
	g.despierto=true
	jefe.quieto=false
	return false

func _encuadre(p: Vector3,t: float) -> void:
	# La cámara recorre los restos y se detiene a la altura de los ojos.
	var detalle := smoothstep(0.,2.85,t)
	var frente := smoothstep(2.65,5.51,t)
	var alza := smoothstep(4.27,5.18,t)
	var retira := smoothstep(6.32,7.69,t)
	var volver := smoothstep(8.42,DURACION,t)
	var vista := Vector3(2.07,.59,2.55).lerp(Vector3(2.52,.68,2.49),detalle)
	vista = vista.lerp(Vector3(1.65,1.38,3.02),frente)
	vista += Vector3(-1.34,.10,.12)*smoothstep(5.47,6.52,t)
	vista += Vector3(-1.85,.26,1.46)*retira
	var centro := Vector3(1.48,.06,1.76).lerp(Vector3(.48,.37,1.33),detalle)
	centro = centro.lerp(Vector3(.24,1.48,1.18),alza)
	centro.y += .31*smoothstep(6.34,6.93,t)*(1.-smoothstep(7.23,7.77,t))
	centro += Vector3(-.24,-.34,-.53)*retira
	# Vemos el lado del colmillo, sin ocultar la garra al levantarla.
	var cerca:=smoothstep(4.22,5.34,t)*(1.-smoothstep(6.53,7.44,t))
	var sonrisa:=smoothstep(5.33,6.08,t)
	var angulo:=deg_to_rad(25.-18.*sonrisa)
	var rumbo:=rumbo_cara.rotated(Vector3.UP,angulo).lerp(Vector3(.85,0.,.527),.26).normalized()
	var objetivo:=foco_cara+Vector3.DOWN*(.34-.31*sonrisa)
	var desde:=objetivo+rumbo*(4.55-2.12*sonrisa)+Vector3.UP*(.66-.35*sonrisa)
	cam.fov=lerpf(39.,29.-4.*sonrisa,cerca)
	cam.global_position=(p+vista).lerp(desde,cerca)
	cam.look_at((p+centro).lerp(objetivo,cerca))
	luz_ella.light_energy=0.
	if t>=2.94 and t<4.18:
		var alto:float=jugador.pj.alto_modelo()*jugador.pj.scale.y
		var mira:=(p-jugador.global_position).slide(Vector3.UP).normalized()
		var lateral:=mira.cross(Vector3.UP)
		var ojos:=jugador.global_position+Vector3.UP*alto*.845
		cam.global_position=ojos+(mira*.90+lateral*.44)*alto*(1.02-.09*smoothstep(2.94,4.18,t))
		cam.look_at(ojos+lateral*alto*.055)
		cam.fov=26.
		luz_ella.global_position=ojos+mira*.81+Vector3.UP*.43-lateral*.52
		luz_ella.light_energy=1.32
		return
	if is_instance_valid(original):
		cam.global_transform=cam.global_transform.interpolate_with(original.global_transform,volver)
		cam.fov=lerpf(cam.fov,original.fov,volver)

func _preparar_onda(p: Vector3) -> void:
	var plano := PlaneMesh.new()
	plano.size=Vector2(24,24)
	onda.mesh=plano
	onda.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader=Shader.new()
	material.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float tiempo;
void fragment(){
	vec2 p=(UV-.5)*24.;
	float r=length(p);
	float n=sin(4.*p.x+tiempo*3.)*cos(3.*p.y-tiempo)+.5*sin(7.*p.y+p.x);
	float centro=mix(3.2,.6,smoothstep(5.6,6.5,tiempo))+8.*smoothstep(6.5,8.5,tiempo);
	float d=r-centro+.18*n;
	float a=exp(-d*d*1.6)*smoothstep(5.6,6.55,tiempo)*(1.-smoothstep(7.,8.5,tiempo));
	ALBEDO=vec3(.22,.41,.69);
	ALPHA=a*(.34+.12*n);
}"""
	onda.material_override=material
	add_child(onda)
	onda.global_position=p+Vector3.UP*.09
	onda.hide()

func _arena(g,t: float) -> void:
	onda.visible=t>5.6 and t<8.5
	if onda.visible:
		onda.material_override.set_shader_parameter("tiempo",t)
	for i in g.antorchas.size():
		var r: Reactivo3D=g.antorchas[i]
		var aro: MeshInstance3D=g.halos[r]
		var inicio:=8.76+minf(1.,r.global_position.distance_to(onda.global_position)/12.)*.52
		var pulso:=smoothstep(inicio,inicio+.68,t)
		aro.visible=r.is_lit and pulso>0.
		aro.scale=Vector3(pulso,1.,pulso)
		if i>=brillos.size():
			var luz:=OmniLight3D.new()
			add_child(luz)
			luz.global_position=r.global_position+Vector3.UP*1.25
			luz.light_color=Color("ffac51")
			luz.omni_range=4.
			brillos.append(luz)
		brillos[i].light_energy=sin(PI*pulso)*5. if r.is_lit else 0.

# Desplazamientos aditivos en coordenadas del esqueleto. Los pies independientes
# mantienen los apoyos y el clip de Blender recupera sus claves al salir.
func _reponer(sk: Skeleton3D) -> void:
	for i in posiciones:
		sk.set_bone_pose_position(i,posiciones[i])
	posiciones.clear()
	for i in giros:
		sk.set_bone_pose_rotation(i,giros[i])
	giros.clear()

func _desplazar(sk: Skeleton3D,hueso: String,delta: Vector3) -> void:
	var i:=sk.find_bone(hueso)
	if i<0:return
	var padre:=sk.get_bone_parent(i)
	var base:=sk.get_bone_global_pose(padre).basis if padre>=0 else Basis.IDENTITY
	posiciones[i]=sk.get_bone_pose_position(i)
	sk.set_bone_pose_position(i,sk.get_bone_pose_position(i)+base.inverse()*delta)

func _agazapar(sk: Skeleton3D,t: float,k: float) -> void:
	var paso:=smoothstep(4.72,5.36,t)*(1.-smoothstep(6.15,6.62,t))
	var carga:=smoothstep(4.57,5.25,t)*(1.-smoothstep(6.43,6.95,t))
	# Los dedos están pesados al antebrazo. Resolver dos segmentos hasta
	# la muñeca mantiene la longitud de los huesos y el pie de apoyo fijo.
	var pies: Array[Vector3]=[]
	for lado in ["L","R"]:
		var codo:=sk.get_bone_global_pose(sk.find_bone("FrontLowerLeg."+lado)).origin
		pies.append(Vector3(codo.x,.012,codo.z+.013))
	_desplazar(sk,"Torso",Vector3(-.005,.007,.004)*k)
	_desplazar(sk,"Torso2",Vector3(-.005,-.037,.012)*carga)
	_desplazar(sk,"Torso3",Vector3(0.,-.015,.011)*k)
	_desplazar(sk,"Neck1",Vector3(0.,-.022,.014)*k)
	_desplazar(sk,"Neck2",Vector3(0.,-.016,.011)*k)
	for i in 2:
		var lado: String=["L","R"][i]
		var levanta:=paso if i==0 else 0.
		var brazo:=sk.find_bone("FrontUpperLeg."+lado)
		var antebrazo:=sk.find_bone("FrontLowerLeg."+lado)
		var a:=sk.get_bone_global_pose(brazo).origin
		var b:=sk.get_bone_global_pose(antebrazo).origin
		var pie:=pies[i]+Vector3(-.005,.007,.004)*k+Vector3(-.005,-.037,.012)*carga
		var meta:=pies[i]+Vector3(.008,.066,.079)*levanta
		var eje:=(meta-a).normalized()
		var l:=a.distance_to(b)
		var r:=b.distance_to(pie)
		var d:=clampf(meta.distance_to(a),absf(l-r)+.0001,l+r-.0001)
		var x:=(l*l+d*d-r*r)/(2.*d)
		var pliegue:=Vector3(0.,0.,-1.).slide(eje).normalized()
		var codo:=a+eje*x+pliegue*sqrt(maxf(0.,l*l-x*x))
		var mezcla:=smoothstep(0.,.32,k)
		var q:=Quaternion.IDENTITY.slerp(Quaternion((b-a).normalized(),(codo-a).normalized()),mezcla)
		var q2:=Quaternion.IDENTITY.slerp(Quaternion((pie-b).normalized(),(meta-codo).normalized()),mezcla)
		var rotacion:=sk.get_bone_global_pose(antebrazo).basis
		_rotar(sk,brazo,Basis(q)*sk.get_bone_global_pose(brazo).basis)
		_rotar(sk,antebrazo,Basis(q2)*rotacion)

func _rotar(sk: Skeleton3D,i: int,base: Basis) -> void:
	giros[i]=sk.get_bone_pose_rotation(i)
	var local:=sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.inverse()*base
	sk.set_bone_pose_rotation(i,local.orthonormalized().get_rotation_quaternion())

# Capa temporal sobre la animación de la jugadora. SkeletonModifier3D
# restaura automáticamente la pose base después de cada fotograma.
class Reaccion extends SkeletonModifier3D:
	var t:=0.
	func _giro(sk: Skeleton3D,nombre: String,eje: Vector3,grados: float) -> void:
		var i:=sk.find_bone("mixamorig_"+nombre)
		if i>=0:
			sk.set_bone_pose_rotation(i,sk.get_bone_pose_rotation(i)*Quaternion(eje,deg_to_rad(grados)))
	func _process_modification() -> void:
		var sk:=get_skeleton()
		var aire:=sin(t*3.1)
		var escucha:=smoothstep(3.21,3.55,t)
		var susto:=smoothstep(3.42,3.63,t)*(1.-smoothstep(3.68,4.15,t))
		var alerta:=smoothstep(6.4,6.74,t)*(1.-smoothstep(9.68,10.,t))
		var fin:=1.-smoothstep(9.73,10.,t)
		_giro(sk,"Head",Vector3.UP,(10.-13.*escucha+3.*susto)*fin)
		_giro(sk,"Head",Vector3.RIGHT,(5.-7.*escucha-5.*susto+aire*.75)*fin)
		_giro(sk,"Spine2",Vector3.RIGHT,(aire*1.35-3.8*susto)*fin+3.4*alerta)
		for lado in ["Left","Right"]:
			var signo:=1. if lado=="Left" else -1.
			_giro(sk,lado+"Shoulder",Vector3.BACK,signo*((1.2*aire+4.3*susto)*fin+3.1*alerta))
			_giro(sk,lado+"ForeArm",Vector3.UP,signo*(4.*susto+9.*alerta))

# Los controles se esculpieron sobre la superficie piel de jugadora_intermedia.
# Mantener los materiales por instancia conserva ropa, recortes y luz del juego.
func _preparar_cara() -> void:
	if omitir or jugador.pj.id!="jugadora_intermedia":return
	cara=jugador.pj._esqueleto().find_child("JugadoraIntermedia",true,false) as MeshInstance3D
	if cara==null:return
	malla_previa=cara.mesh
	for i in malla_previa.get_surface_count():
		materiales_previos.append(cara.get_surface_override_material(i))
	_cambiar_cara(ROSTRO)

func _cambiar_cara(m:Mesh) -> void:
	cara.mesh=m
	for i in materiales_previos.size():
		cara.set_surface_override_material(i,materiales_previos[i])

func _restaurar_cara() -> void:
	if not is_instance_valid(cara):return
	_cambiar_cara(malla_previa)
	materiales_previos.clear()
	malla_previa=null
	cara=null

func _expresion(t:float) -> void:
	if not is_instance_valid(cara):return
	var escucha:=smoothstep(2.62,3.3,t)
	var golpe:=smoothstep(3.32,3.53,t)
	var sostiene:=smoothstep(3.65,4.21,t)
	var fin:=1.-smoothstep(9.68,10.,t)
	var parpadeo:=smoothstep(3.18,3.285,t)*(1.-smoothstep(3.29,3.395,t))
	var aire:=smoothstep(3.36,3.62,t)*(1.-.39*sostiene)
	cara.set("blend_shapes/Parpadeo",parpadeo)
	cara.set("blend_shapes/Alarma",golpe*(1.-.36*sostiene)*fin)
	cara.set("blend_shapes/Cejas",(.36*escucha+.64*golpe-.14*sostiene)*fin)
	cara.set("blend_shapes/Comisuras",(.78*escucha+.22*golpe)*fin)
	cara.set("blend_shapes/Aire",aire*fin)
