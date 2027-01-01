extends "res://herramientas/escenario_base.gd"
const DIR := "res://output/bosque_raices/"
const IDS := ["salidas","muro","sendero","capilla","oculta","doble","laxe","braseros","entrada","vereda","limos","antorchas","triangulo","cortina","emboscada","contra","chaman","paso","salida"]

func bloqueos() -> PackedByteArray:
	var r := PackedByteArray()
	for y in 92:
		for x in 40:
			r.append(int(Terreno3D.bloqueada(Vector2i(x,y))))
	return r

func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Engine.set_meta("lab_sin_raton",true)
	root.size = Vector2i(1440,810)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/SantuarioABC.tscn",true)
	var lab = maqueta.get_node("Comparador")
	for i in 300:
		if lab.listo and lab.linde.preparado:
			break
		await process_frame
	_ok("Preparación",lab.listo and lab.linde.preparado)
	if not lab.listo or not lab.linde.preparado:
		return
	lab.boton.get_parent().visible = false
	var pz = maqueta.get_node("Puzles")
	_ok("Sin colisiones añadidas",lab.vestido.find_children("*","CollisionObject3D",true,false).is_empty() and lab.linde.orla.find_children("*","CollisionObject3D",true,false).is_empty())
	lab.ver_tramo(0)
	await avanzar_s(.7)
	for e in pz.nodo("vigia_7").vistos:
		if is_instance_valid(e) and not e.muerto:
			e.recibir_golpe_cuerpo(Vector3.FORWARD,999.,0.)
	await avanzar_s(2.6)
	jugador.vida = 9999.
	for i in [9,15,6,7,1,13,8,10,11,12,2,14,0,3,4,5,16,17,18]:
		lab.ver_tramo(i)
		if i==16:
			await avanzar_s(.5)
			for e in pz.nodo("vigia_13").vistos:
				if is_instance_valid(e) and not e.muerto:
					e.recibir_golpe_cuerpo(Vector3.FORWARD,999.,0.)
			await avanzar_s(2.4)
		await avanzar(22)
		var v = lab.VISTAS[i]
		_ok("Punto "+IDS[i],celda_jugador()==Vector2i(v[1],v[2]),str(celda_jugador()))
		var titulo := root.get_node_or_null("RotuloZona")
		if titulo!=null:
			titulo.visible = false
		var prev := bloqueos()
		for c in {3:[Vector2i(9,25),Vector2i(9,26)],4:[Vector2i(8,15)],5:[Vector2i(7,5),Vector2i(8,5)]}.get(i,[]):
			_ok("Pretil cerrado a pie y abierto al proyectil "+str(c),Terreno3D.bloqueada(c) and not Terreno3D.celda_solida(c,0))
		for n in [0,1,2]:
			lab.poner(n)
			await avanzar(8)
			_ok("Paso "+"ABC"[n],prev==bloqueos())
			await RenderingServer.frame_post_draw
			_ok("Captura "+IDS[i]+" "+str(n),root.get_texture().get_image().save_jpg(DIR+"ABC"[n]+"_"+IDS[i]+".jpg",.96)==OK)
	var arb = lab.vestido
	_ok("Nueve nudos",arb.setos.size()==9 and arb.nudos.size()==9)
	for i in 9:
		_ok("Anclaje "+str(i),is_instance_valid(arb.setos[i]) and arb.nudos[i].visible and arb.setos[i].celda==Terreno3D.celda_de(arb.nudos[i].position))
	for zona in [[9,3,5,"vereda"],[15,5,9,"contra"]]:
		lab.ver_tramo(zona[0])
		await avanzar(12)
		var primero = arb.setos[zona[1]]
		if not is_instance_valid(primero):
			continue
		if zona[0]==9:
			_ok("Familia de dos",primero.rebrote_familia.size()==2)
			primero.ignite()
			await avanzar_s(4.)
			_ok("Rebrote de la vereda",is_instance_valid(primero) and not primero.is_lit and arb.nudos[3].visible)
		for j in range(zona[1],zona[2]):
			arb.setos[j].ignite()
		await avanzar_s(.53)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(DIR+zona[3]+"_fuego.jpg",.96)
		await avanzar_s(5.)
		for j in range(zona[1],zona[2]):
			_ok("Raíz consumida "+str(j),not arb.nudos[j].visible and not Terreno3D.bloqueada(Terreno3D.celda_de(arb.nudos[j].position)))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(DIR+zona[3]+"_libre.jpg",.96)
	lab.ver_tramo(13)
	await avanzar(12)
	var setos = lab.vestido.setos
	_ok("Familia de tres",setos[0].rebrote_familia.size()==3)
	setos[1].ignite()
	await avanzar(5)
	_ok("Fuego individual",setos[1].is_lit)
	await avanzar_s(4.)
	_ok("Rebrote",is_instance_valid(setos[1]) and not setos[1].is_lit and Terreno3D.bloqueada(Vector2i(18,51)))
	colocar_jugador(Vector2i(18,52))
	maqueta._camara_salto = true
	await avanzar(9)
	lanzador.tinta.actual = lanzador.tinta.maxima
	_ok("Fuego transversal",lanzar_a_celda("fuego",["linea_z","linea_z","linea_z"],Vector2i(18,51),Vector2i(18,52)))
	await avanzar_s(.53)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(DIR+"fuego.jpg",.96)
	await avanzar_s(9.)
	lab.ver_tramo(13)
	await avanzar(12)
	for i in 3:
		_ok("Paso abierto "+str(i),not Terreno3D.bloqueada(Vector2i(17+i,51)) and not lab.vestido.nudos[i].visible)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(DIR+"libre.jpg",.96)
	lab.ver_tramo(11)
	colocar_jugador(Vector2i(31,62))
	maqueta._camara_salto = true
	await avanzar(12)
	lanzador.tinta.actual = lanzador.tinta.maxima
	# 29/12: haz de 2 casillas, dos antorchas a cada lado del hueco
	_ok("Haz lanzado",lanzar_a_celda("fuego",["linea_x"],Vector2i(33,62),Vector2i(31,62)))
	await avanzar_s(1.0)
	_ok("Segundo haz lanzado",lanzar_a_celda("fuego",["linea_x"],Vector2i(29,62),Vector2i(31,62)))
	var encendido := false
	for k in 100:
		await process_frame
		if pz.nodo("cats3_luces").completo:
			encendido = true
			break
	_ok("Haz de cuatro antorchas",encendido)
	await avanzar_s(2.5)
	lab.ver_tramo(7)
	colocar_jugador(Vector2i(23,30))
	maqueta._camara_salto = true
	await avanzar(10)
	lanzador.tinta.actual = lanzador.tinta.maxima
	var ok_muro := lanzar_a_celda("fuego",["linea_z","linea_z","linea_z"],Vector2i(23,29),Vector2i(23,30))
	await avanzar_s(.43)
	_ok("Muro activa fila",ok_muro and pz.nodo("cats8_luces").completo)
	await avanzar_s(3.)
	Repertoire.unlock_sigil("rebote")
	for caso in [["cats10_br_capilla",Vector2i(10,25),Vector2i(0,22),["flecha","flecha","rebote"]],["cats11_br",Vector2i(7,14),Vector2i(9,17),["flecha","rebote"]],["cats12_br",Vector2i(8,6),Vector2i(1,2),["flecha","rebote","rebote"]]]:
		lab.ver_tramo(3+["cats10_br_capilla","cats11_br","cats12_br"].find(caso[0]))
		lanzador.tinta.actual = lanzador.tinta.maxima
		colocar_jugador(caso[1])
		maqueta._camara_salto = true
		await avanzar(12)
		var rotulo := root.get_node_or_null("RotuloZona")
		if rotulo!=null:
			rotulo.visible=false
		var prende := false
		var pasos := [Vector2.ZERO]
		if caso[0]=="cats10_br_capilla":
			pasos = [Vector2(-.30,.62),Vector2.ZERO,Vector2(-.26,.76),Vector2(-.24,.52),Vector2(-.33,.89),Vector2(-.27,.68)]
		for paso in pasos:
			var origen:Vector3 = Terreno3D.centro_de(caso[1],Terreno3D.y_pies(caso[1]))
			colocar_jugador(caso[1])
			await avanzar(5)
			var alcanzable := true
			for k in range(1,13):
				var objetivo:Vector3 = origen+Vector3(paso.x,0,paso.y)*Terreno3D.casilla*float(k)/12.
				if not jugador.call("_puede_estar",objetivo):
					alcanzable = false
					break
				jugador.pj.position = objetivo
				jugador.position = objetivo
			if not alcanzable:
				continue
			maqueta._camara_salto = true
			await avanzar(5)
			var d:Vector3 = Terreno3D.centro_de(caso[2],0.)-origen
			if paso!=Vector2.ZERO:
				d = Terreno3D.centro_de(Vector2i(5,23),0.)-jugador.position
			d.y = 0.
			lanzador.tinta.actual = lanzador.tinta.maxima
			var salio := lanzar("fuego",caso[3],d)
			print("LANZAMIENTO ",caso[0]," celda ",celda_jugador()," offset ",paso," vector ",d," disparo ",salio)
			for i in 150:
				await process_frame
				if i==10:
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg(DIR+caso[0]+"_tiro.jpg",.96)
				if pz.nodo(caso[0]).is_lit:
					prende = true
					await avanzar_s(.34)
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg(DIR+caso[0]+"_prende.jpg",.96)
					break
			if prende:
				break
		_ok("Tiro de catálogo "+caso[0],prende)

