extends Node3D
## La animación empieza al levantarse el velo de carga, antes de entregar el control.
const BOTAS = preload("res://arte/meshy/cabana_guardabosques/modelos/botas_guardabosques.glb")
const DURACION := 7.25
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
	hueso=_material("d6bd91")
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
	add_child(silueta)
	silueta.global_position=g.jefe.position+Vector3(.60,.016,1.38)
	_restos()
	add_child(cam)
	cam.fov=39.
	cam.near=.04
	add_child(candil)
	candil.global_position=silueta.global_position+Vector3(1.4,1.9,1.65)
	candil.light_color=Color("ffb068")
	candil.light_energy=3.4
	candil.omni_range=6.
	candil.shadow_enabled=true
	add_child(cartel)
	cartel.layer=16
	cartel.add_child(pista)
	pista.add_theme_font_size_override("font_size",19)
	pista.add_theme_constant_override("outline_size",6)
	pista.add_theme_color_override("font_color",Color("ecd6ad"))
	pista.hide()
	g.jefe._niebla.disipar(0.01)
	g.actuacion.tocar(30)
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
	# Suelta el hueso antes de levantar el hocico.
	var caida:=clampf((t-2.37)/.32,0.,1.)
	presa.rotation.z=(.39+.055*sin(t*10.47))*(1.-caida*caida)+.085*sin(PI*clampf((t-2.69)/.16,0.,1.))
	var velado:=smoothstep(4.67,5.86,t)
	var gesto:=smoothstep(3.66,4.03,t)*(1.-smoothstep(4.37,4.88,t))
	var giro:=smoothstep(2.42,4.77,t)
	var direccion: Vector3=(jugador.position-jefe.position).normalized()
	jefe.mirada=antes.lerp(direccion,giro).normalized()
	jefe.pj.mirar(jefe.mirada,dt)
	var id:=30 if t<2.4 else (31 if t<3.70 else (32 if t<4.77 else 33))
	if id==33 and g.actuacion.actual!=33:
		jefe._niebla.rebrotar(1.45)
		Sfx3D.play(jefe,"verraco_carga",-7.,.77)
	g.actuacion.tocar(id,0.,.16)
	g.actuacion.mover(dt)
	# Punto bajo los incisivos en coordenadas de reposo de la malla.
	if t < 2.37:
		var sk := jefe.pj._esqueleto()
		var punto := Vector3(-.035,.322,.523)
		var cabeza := sk.find_bone("Head")
		var mandibula := sk.find_bone("Jaw")
		var arriba := sk.get_bone_global_pose(cabeza)*sk.get_bone_global_rest(cabeza).affine_inverse()*punto
		var abajo := sk.get_bone_global_pose(mandibula)*sk.get_bone_global_rest(mandibula).affine_inverse()*punto
		agarre = silueta.to_local(sk.to_global(arriba.lerp(abajo,.54))) - presa.basis * Vector3(.415,0.,-.142)
	var suelo := Vector3(-.47,.063,.20)
	presa.position = agarre.lerp(suelo,caida*caida)
	presa.position.y = maxf(suelo.y,presa.position.y)
	g.aspecto.actualizar(dt,gesto,0.,0.,1.,1)
	for mat in g.aspecto.pieles:
		mat.set_shader_parameter("velo",1.)
		mat.set_shader_parameter("mueca",gesto)
	g.aspecto.vapor.set_shader_parameter("densidad",velado*1.4)
	g.aspecto.vapor.set_shader_parameter("ribete",velado*0.45)
	if t>5.48 and not titulado:
		titulado=true
		g.presentacion.mostrar_titulo(.35,1.07,.35)
	for em in jefe._niebla.emisores:
		em.amount_ratio=velado
	g._contraluz.light_energy=2.2+velado*1.6
	var p:=jefe.global_position
	var acerca:=smoothstep(0.,3.85,t)
	var retirada:=smoothstep(4.4,6.38,t)
	var volver:=smoothstep(6.10,DURACION,t)
	var vista:=p+Vector3(4.14,1.04,2.77).lerp(Vector3(1.39,1.40,2.64),acerca)+Vector3(2.42,.66,2.7)*retirada
	vista+=Vector3(-1.28,.17,.35)*smoothstep(3.66,4.76,t)
	var centro:=p+Vector3(.54,.44,1.35).lerp(Vector3(.02,1.31,1.21),smoothstep(2.,3.67,t))
	centro+=Vector3(0.,-.10,-.54)*retirada
	cam.global_position=vista
	cam.look_at(centro)
	if is_instance_valid(original):
		cam.global_transform=cam.global_transform.interpolate_with(original.global_transform,volver)
		cam.fov=lerpf(39.,original.fov,volver)
	pista.position=Vector2(34,get_viewport().get_visible_rect().size.y-64)
	pista.visible=t<5.4
	pista.text="Las botas del guardabosques…" if t<2.7 else "Espacio   ·   Omitir"
	if not omitir and t<DURACION:
		return true
	for capa in capas:
		if is_instance_valid(capa): capa.show()
	if is_instance_valid(original):original.make_current()
	cam.queue_free()
	cartel.queue_free()
	candil.light_energy=.45
	entrada=false
	jugador.bloquear(bloqueada)
	jugador.lanz.set_process_unhandled_input(control_lanzador)
	for mat in g.aspecto.pieles:mat.set_shader_parameter("mueca",0.)
	for em in jefe._niebla.emisores:em.amount_ratio=1.
	jefe._niebla.rebrotar(.1)
	g.aspecto.vapor.set_shader_parameter("ribete",.12)
	if not titulado:g.presentacion.mostrar_titulo(.22,.62,.22)
	g.despierto=true
	jefe.quieto=false
	return false
