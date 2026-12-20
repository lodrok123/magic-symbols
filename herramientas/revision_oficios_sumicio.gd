extends SceneTree
## Diagnóstico de la aldea. En modo gráfico guarda las vistas en APPDATA, usar un perfil aislado.
func _initialize():
	Engine.set_meta("lab_sin_raton",true)
	await process_frame
	var m=load("res://escenas/PruebaMonteSumicio.tscn").instantiate()
	root.add_child(m)
	current_scene=m
	for i in 85:
		await process_frame
	var a=m.get_node("Maqueta")
	var mid=get_first_node_in_group("spellcaster").jugador
	print("PUNTOS ",a.guardia.global_position," ",a.torre.global_position," ",a.obrador.global_position," ",a.caco.global_position)
	for c in a.casas():
		print("CASA ",c.name," ",c.global_position)
	var fallos:int=revisar(m)
	var original=root.get_camera_3d()
	if DisplayServer.get_name()!="headless":
		await foto("entrada")
	var vis=m.get_node("Visita")
	mid.position=a.guardia.global_position+Vector3.RIGHT
	mid.pj.position=mid.position
	for i in 12:
		await process_frame
	_tecla(KEY_E,true)
	await process_frame
	_tecla(KEY_E,false)
	for i in 1500:
		await process_frame
		var d=vis._guardia.position-mid.position
		if i%90==0:
			print("SIGUE ",i," ",mid.position," ",vis._guardia.position," ",vis._paso," ",d)
		_tecla(KEY_W,d.z < -.83)
		_tecla(KEY_D,d.x>.09)
		_tecla(KEY_A,d.x<-.09)
		if i in [180,360,485,670,805] and DisplayServer.get_name()!="headless":
			await foto("escolta"+str(i))
		if vis._fase==2:
			break
	for k in [KEY_A,KEY_D,KEY_W]:
		_tecla(k,false)
	print("ESCOLTA ",vis._fase," ",mid.position," ",a.porton_abierto())
	if vis._fase!=2 or not a.porton_abierto():
		fallos+=1
	for j in 920:
		await process_frame
	for t in m.get_node("Oficios").turnos:
		print("CICLO ",t.actor.name," ",t.ciclos)
		if t.actor.oficio==9 and not is_instance_valid(t.get("fardo")):
			fallos+=1
		if t.ciclos<1:
			fallos+=1
	var oficios=m.get_node("Oficios")
	print("ENTREGAS ",oficios.entregas)
	if oficios.entregas<1:
		fallos+=1
	print("FALLOS: ",fallos)
	if DisplayServer.get_name()=="headless":
		quit(1 if fallos else 0)
		return
	print("CAMARA ",original.get_path())
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation.x=-PI/2
	cam.size=26
	cam.position=Vector3(24,62,24)
	cam.current=true
	await foto("plano")
	cam.position.z=43
	await foto("sur")
	original.current=true
	cam.queue_free()
	for p in [[26.45,39],[25,35],[24,27],[30,28],[24,38],[27,32],[24,29.1],[32,22],[16,29],[13,18.5],[17.25,25.2],[12.65,29.7],[19.55,34.2],[35.65,20.8],[24.8,31.2]]:
		var v=Vector3(p[0],0,p[1])
		v.y=Terreno3D.y_pies(Terreno3D.celda_de(v))
		mid.position=v
		mid.pj.position=v
		for i in 42:
			await process_frame
		print("META ",mid.position," ",root.get_camera_3d().position)
		await foto(str(p[1]))
		if p[1]==31.2:
			for k in 8:
				for j in 71:
					await process_frame
				await foto("plaza"+str(k))
	# Plano continuo del relevo. Se conserva la llegada además de la conversación.
	var encuentro:=false
	var fotos:Array[PackedByteArray]=[]
	for i in 1450:
		await process_frame
		if i%3!=0:
			continue
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		img.resize(800,450,Image.INTERPOLATE_LANCZOS)
		fotos.append(img.save_jpg_to_buffer(.87))
		if oficios.encuentro>0.:
			encuentro=true
		if not encuentro and fotos.size()>26:
			fotos.pop_front()
		if encuentro and fotos.size()>=80:
			break
	if encuentro:
		for i in fotos.size():
			var archivo:=FileAccess.open(OS.get_environment("APPDATA")+"/trato"+str(i)+".jpg",FileAccess.WRITE)
			archivo.store_buffer(fotos[i])
			archivo.close()
	print("RELEVO ",encuentro," ",fotos.size())
	quit(1 if fallos else 0)
func _tecla(k:Key,b:bool):
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=b
	Input.parse_input_event(ev)
func foto(n):
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OS.get_environment("APPDATA")+"/"+n+".jpg",.95)
	print("VISTA ",n)
func revisar(m) -> int:
	var oficios=m.get_node("Oficios")
	var errores:=0
	var bola:=SphereShape3D.new()
	bola.radius=.22
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=bola
	q.collision_mask=Terreno3D.CAPA_SOLIDO
	for t in oficios.turnos:
		var actor=t.actor
		print("CLIPS ",actor.name," ",actor._animador.get_animation_list())
		var obstaculos:Dictionary={}
		for i in t.puntos.size():
			var a=t.puntos[i]
			var b=t.puntos[(i+1)%t.puntos.size()]
			var p1=Vector2(a[0],a[1])
			var p2=Vector2(b[0],b[1])
			for j in 35:
				var p=p1.lerp(p2,j/35.)
				q.transform=Transform3D(Basis(),oficios.sitio(p.x,p.y)+Vector3.UP*.43)
				for choque in root.get_world_3d().direct_space_state.intersect_shape(q,3):
					var id=choque.collider.get_path()
					if not obstaculos.has(id):
						obstaculos[id]=p
						print("CHOQUE ",actor.name," ",p," ",id)
						errores+=1
	print("OBSTACULOS ",errores)
	return errores

