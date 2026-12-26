extends "res://herramientas/escenario_base.gd"
const DIR := "res://output/bosque_sendas/"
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
	for i in [1,13]:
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
	lab.ver_tramo(13)
	await avanzar(12)
	var setos = lab.vestido.setos
	_ok("Familia de tres",setos[0].rebrote_familia.size()==3)
	setos[1].ignite()
	await avanzar(10)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(DIR+"individual.jpg",.96)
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
	await avanzar_s(4.)
	lab.ver_tramo(13)
	await avanzar(12)
	for i in 3:
		_ok("Paso abierto "+str(i),not Terreno3D.bloqueada(Vector2i(17+i,51)) and not lab.vestido.nudos[i].visible)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(DIR+"libre.jpg",.96)

