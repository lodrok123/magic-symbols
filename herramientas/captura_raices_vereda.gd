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
	for i in [9]:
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
	for zona in [[9,3,5,"vereda"]]:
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

