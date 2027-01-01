extends "res://herramientas/escenario_base.gd"
var lab:Node
func _escenario():
	kit_de_pruebas=false
	for k in "1,11,2,12,3,13,4,14,5,15,6,16,7,17".split(","):
		var i:=int(k)%10
		await cargar("res://laboratorios/reactivo_ii1/Sala%s.tscn"%(i+3))
		await avanzar(5)
		lab=maqueta.get_node("RutaV2")
		if not lab.get("listo"):
			_ok("sala lista",false)
			return
		_ok("sala %d montada"%i,lab.pz.avisos.is_empty() and not lab.resuelto and Repertoire.max_sigils_per_page==3)
		print("KIT ",Repertoire.active_sigils(),Repertoire.active_elements())
		for p in lab.pz.piezas():
			print(p.id," ",lab.n(p.id))
		await caso(int(k))
		_ok("Cuenta los lanzamientos",lab.lanzados>0,lab.via+" "+str(lab.lanzados))
		maqueta.queue_free()
		await avanzar(4)



func tiro(x:int,y:int,u:int,v:int,el:String="fuego",gs:Array=["flecha"],t:float=1.6):
	colocar_jugador(Vector2i(x,y))
	await avanzar(5)
	var dir:=Vector3(u-x,0,v-y).normalized()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(el)
	for g in gs:lanzador.place_sigil(g)
	lanzador.cooldown_left[0]=0.
	var salio:=lanzador.lanzar_pagina_ya(0,jugador.position,dir)
	_ok("%s %s desde %d,%d"%( [el,str(gs),x,y] ),salio)
	await avanzar_s(t)
	print("PASO ",lab.indicador)
	if lab.numero==1:
		for b in lanzador.barreras_vivas: print("BARRERA ",b.pos, " ",b.vivo.get_ref())
	if lab.numero==4:
		for a in lanzador.suelos_vivos():print("SUELO ",a.celda,a.elemento,a.resta)
	if lab.numero==5:
		print("SETOS ",lab.n("zarza_a"),lab.n("zarza_b"))

func empujar(id:String,d:Vector2i):
	var b:Variant=lab.n(id)
	colocar_jugador(b.celda-d)
	await avanzar(4)
	_ok("Empuje "+id,b.empujar(d,true))
	for f in 180:
		await process_frame
		if not b.moviendo:break
	await avanzar(5)

func usar(x:int,y:int):
	colocar_jugador(Vector2i(x,y))
	await avanzar(4)
	var e:=InputEventAction.new()
	e.action="interactuar"
	e.pressed=true
	Input.parse_input_event(e)
	await avanzar(3)
	e.pressed=false
	Input.parse_input_event(e)
	await avanzar(3)

func observar(v:HechizoVivo):
	v.rebotado.connect(func(q:Vector3,d:Vector3):print("REBOTE ",q,d))
	v.terminado.connect(func(c:String,q:Vector3,_n:Vector3,_m:String):print("FIN ",c,q,Terreno3D.celda_de(q)))

func caso(i:int):
	match i:
		1,11:
			if i==11:await tiro(8,5,8,4,"fuego",["linea_z"],.6)
			await tiro(2,8,2,6)
			await avanzar_s(3.0)
			print("CARRO ",lab.n("carro").celda,lab.n("carga").global_position)
			if i==1:await tiro(9,6,9,4)
			await avanzar_s(3.3)
		2:
			await tiro(8,7,8,5)
			await tiro(10,7,10,5)
		12:
			lanzador.hechizo_vivo_creado.connect(observar)
			await tiro(4,5,44,-47,"fuego",["flecha","rebote","raido"],4.)
		3:
			await tiro(4,5,5,5)
			await tiro(9,5,8,5)
		13:
			for z in 2:await empujar("roca",Vector2i.RIGHT)
			lanzador.hechizo_vivo_creado.connect(observar)
			for d in [Vector2i(-4,-1),Vector2i(-4,0),Vector2i(1,-2),Vector2i(1,0)]:
				if lanzador.tinta!=null:lanzador.tinta.actual=lanzador.tinta.maxima
				await tiro(2,7,2+d.x,7+d.y,"fuego",["flecha","rebote","buscar"],1.7)
				if lab.n("farol").is_lit:break
			await avanzar_s(9.)
		4,14:
			for z in 2:await empujar("peso",Vector2i.UP)
			if i==4:await tiro(5,7,5,5)
			else:await tiro(6,5,6,4,"fuego",["suelo"],.5)
			await usar(8,6)
			await avanzar_s(3.8)
		5,15:
			await tiro(5,3,5,4,"fuego",["flecha"],5.5)
			await tiro(7,3,7,4,"fuego",["flecha"],5.5)
			if i==5:await tiro(8,7,8,5,"agua",["linea_x"])
			else:
				for id in ["tapon_a","tapon_b"]:await empujar(id,Vector2i.UP)
				await tiro(2,7,2,5,"agua",["linea_x"])
				await usar(3,8)
			for j in 12:
				await avanzar_s(1.)
				print("RUEDA ",lab.n("rueda").velocidad,lab.n("rueda").flujo(),lab.indicador)
		16:
			await tiro(7,6,7,5,"agua",["suelo"],1.2)
			await tiro(7,6,7,5,"fuego",["suelo"])
			await avanzar_s(4.)
		6:
			await tiro(5,7,5,5,"agua",["linea_x"])
			await tiro(5,7,5,5,"fuego",["linea_x"])
			await usar(9,7)
			await avanzar_s(8.)
		7,17:
			await tiro(4,7,4,5,"fuego",["flecha"],5.5)
			await tiro(10,8,10,6,"fuego",["flecha","raido"])
			await tiro(7,7,7,5,"tierra",["flecha"])
			if i==7:await tiro(3,7,3,5,"agua",["linea_x"])
			else:await tiro(7,7,7,5,"tierra",["flecha"])
			await avanzar_s(2.)
	if i in [3,13]:
		await avanzar_s(1.)
		_ok("Puente apoyado en la orilla",lab.n("paso").tendido)
		if i==13:_ok("Ramal largo y farol",lab.estado.has("cambio") and lab.n("farol").is_lit)
	if i==15:_ok("Dos tapones y descarga",lab.n("fuga_a").activo and lab.n("fuga_b").activo and lab.n("valvula").veces>0 and lab.energia==0.)
	if i==16:_ok("Vapor sin valvula",lab.n("llave").veces==0 and not lab.n("horno").llena)
	_ok("Solucion %d"%i,lab.resuelto and lab.n("reja").abierta,lab.indicador)
