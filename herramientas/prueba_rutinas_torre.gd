extends SceneTree
# Pruebas de ciclos, pausas, conversación y accesos con perfil de prueba.
var fallos:=0
func comprobar(ok:bool,detalle:String):
	if not ok:
		fallos+=1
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
	v._entrar(m.get_node("Maqueta").torre,true)
	var torre=v._interior
	var ciclos=v._clase
	v.set_physics_process(false)
	for n in 5:
		torre.ir_a_planta(n)
		var sala=torre.get_node("Plantas").get_child(n)
		var grupo=ciclos.grupos[n]
		var origen=torre.global_position
		var contador={}
		var tareas={}
		var libre=true
		var anterior=null
		var cerca=true
		v._colocar_mid(origen+Vector3(-1.6,0,2.95),Vector3.FORWARD)
		for j in 1450:
			ciclos.avanzar(n,.03333)
			for r in grupo:
				var pos=r.actor.global_position-origen
				var tarea=r.pasos[r.indice][1]
				tareas[tarea]=true
				if absf(pos.x)>3.56 or Vector2(pos.x,pos.z).length()<1.66:
					libre=false
				if not contador.has(r.actor):
					contador[r.actor]={}
				contador[r.actor][r.indice]=true
				if r.magia.visible and (r.libro.visible or r.magia.global_position.y<=r.actor.global_position.y+.9):
					cerca=false
			if j%60==0:
				await process_frame
		print("PRUEBA ",n," ",tareas)
		comprobar(libre,"Pasos y barandilla "+str(n))
		comprobar(cerca,"Gestos y altura de la magia "+str(n))
		for r in grupo:
			var a=r.actor
			comprobar(contador.has(a) and contador[a].size()==r.pasos.size(),"Ciclo completo "+str(n)+" "+a.name)
			var punto=a.global_position
			var antes=r.tiempo
			v._colocar_mid(punto+Vector3(.34,0,.25),Vector3.FORWARD)
			if a.oficio!=3:
				var uso=torre.uso_cerca(v._mid.position)
				comprobar(not uso.is_empty() and sala.get_node(uso.nodo)==a,"Interlocutor "+str(n)+" "+a.name)
			if anterior!=null:
				anterior.pausa=5.
			ciclos.conversar(a)
			if anterior!=null:
				comprobar(anterior.pausa==0,"Cambio de interlocutor "+a.name)
			anterior=r
			for j in 60:
				ciclos.avanzar(n,.03333)
			comprobar(r.tiempo==antes and a.global_position.is_equal_approx(punto) and not r.magia.visible and not r.libro.visible,"Pausa "+a.name)
			v._colocar_mid(origen+Vector3(0,0,-2.36 if a.position.z>0 else 2.36),Vector3.FORWARD)
			for j in 35:
				ciclos.avanzar(n,.033)
			comprobar(r.pausa==0 and (r.tiempo!=antes or not a.global_position.is_equal_approx(punto)),"Reanuda "+a.name)
		if n==2:
			comprobar(torre.uso_cerca(origen+Vector3(4.16,0,2.95)).get("pista")=="[E] Archivo de mapas","Archivo")
		if n==3:
			comprobar(torre.uso_cerca(origen+Vector3(-2.27,0,3.54)).get("accion")=="descansar","Descansar")
		if n==4:
			comprobar(torre.uso_cerca(origen+Vector3(-1.41,0,-3.42)).get("pista")=="[E] Mirar el escritorio","Escritorio")
	v._salir()
	print("FALLOS ",fallos)
	quit(1 if fallos else 0)
