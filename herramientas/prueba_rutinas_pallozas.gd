extends SceneTree
# Prueba de ciclos y contacto con el cliente en los cinco interiores.
var fallos:=0
func comprobar(ok:bool,detalle:String):
	if not ok: fallos+=1
	print(("OK " if ok else "FALLO ")+detalle)
func _initialize():
	Engine.set_meta("lab_sin_raton",true)
	await process_frame
	Flags.nuevo()
	Misiones.nuevo()
	var m=load("res://escenas/PruebaMonteSumicio.tscn").instantiate()
	root.add_child(m)
	current_scene=m
	for i in 80:
		await process_frame
	var v=m.get_node("Visita")
	Flags.i().poner(v.ADMISION)
	Flags.i().poner(v.COFRE_UNIFORME)
	v._fase=v.Fase.LIBRE
	for puerta in m.get_node("Maqueta").casas():
		v._entrar(puerta,true)
		var s=v._interior
		
		var c=s.get_node("RutinasCasa")
		var e=c.enseres
		v.set_physics_process(false)
		var total=1 if s.tienda else 4
		comprobar(c.vecinos.size()==total,"Trabajadores "+puerta.name)
		comprobar(c.find_children("*","CollisionObject3D",true,false).is_empty(),"Sin cuerpos adicionales "+puerta.name)
		var libre=true
		var finito=true
		var nombre=str(puerta.name)
		for j in 470:
			c.avanzar(.0333333)
			for r in c.vecinos:
				var p=s.to_local(r.actor.global_position)
				if absf(p.x)<.77 and p.z>-.98: libre=false
				if s.has_node("Cofre") and p.distance_to(s.get_node("Cofre").position)<.84: libre=false
				if r.actor.global_position.distance_to(v._mid.global_position)<.54: libre=false
				if not r.actor.transform.is_finite() or not r.pose.derecha.is_finite() or not r.pose.izquierda.is_finite(): finito=false
			if j%55==0: await process_frame
		comprobar(libre,"Paso y cofre "+nombre)
		comprobar(finito,"Poses "+nombre)
		for r in c.vecinos:
			comprobar(r.vueltas>=1,"Ciclo "+str(r.actor.name))
		for k in c.mecanismos:
			var nodo=c.mecanismos[k]
			comprobar(not e.get_node(k).visible and nodo.is_visible_in_tree() and nodo.global_transform.is_equal_approx(e.get_node(k).global_transform),"Sustitución y apoyo "+k)
			var suma=0
			for parte in nodo.get_children():
				suma+=parte.mesh.get_faces().size()
			comprobar(suma==e.get_node(k).mesh.get_faces().size(),"Malla completa "+k)
		var p=c.principal.global_position if nombre=="Iria" else Terreno3D.centro_de(s.centro+s.VECINO,1.355)
		v._colocar_mid(p+Vector3.RIGHT*.66,Vector3.FORWARD)
		var txt="[E] Trueque" if s.gremio else ("[E] Ver mercancía" if s.tienda else "[E] Hablar")
		comprobar(v._pista_interior()==txt,"Aviso "+nombre)
		if not s.tienda and not s.gremio:
			v._interactuar_dentro()
		else: c.conversar()
		var t=c.vecinos[0].tiempo
		for j in 55: c.avanzar(.033)
		comprobar(c.pausa>0. and c.vecinos[0].tiempo==t and c.vecinos[0].pose.influence==0.,"Pausa "+nombre)
		v._colocar_mid(s.to_global(Vector3(0,0,2.4)),Vector3.FORWARD)
		c.avanzar(.1)
		comprobar(c.vecinos[0].tiempo!=t,"Reanuda "+nombre)
		v.set_physics_process(true)
		v._salir()
	m.queue_free()
	for j in 5: await process_frame
	print("FALLOS ",fallos)
	quit(1 if fallos else 0)
