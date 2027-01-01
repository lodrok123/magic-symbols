extends "res://herramientas/escenario_base.gd"
const DIR := "res://output/bosque_integracion/"
const IDS := ["salidas","muro","sendero","capilla","oculta","doble","laxe","braseros"]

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
	lab.recorrido.pressed.emit()
	await avanzar_s(.7)
	for e in pz.nodo("vigia_7").vistos:
		if is_instance_valid(e) and not e.muerto:
			e.recibir_golpe_cuerpo(Vector3.FORWARD,999.,0.)
	await avanzar_s(2.6)
	_ok("Salidas despejadas",not pz.nodo("cerrojo_7").cerrado)
	_ok("Sin colisiones añadidas",lab.vestido.find_children("*","CollisionObject3D",true,false).is_empty() and lab.linde.orla.find_children("*","CollisionObject3D",true,false).is_empty())
	for i in IDS.size():
		if i>0:
			lab.recorrido.pressed.emit()
		await avanzar(22)
		var v = lab.VISTAS[i]
		_ok("Punto "+IDS[i],celda_jugador()==Vector2i(v[1],v[2]),str(celda_jugador()))
		var titulo := root.get_node_or_null("RotuloZona")
		if titulo!=null:
			titulo.visible = false
		var prev := bloqueos()
		for n in [0,1,2]:
			lab.poner(n)
			await avanzar(8)
			_ok("Paso "+"ABC"[n],prev==bloqueos())
			await RenderingServer.frame_post_draw
			_ok("Captura "+IDS[i]+" "+str(n),root.get_texture().get_image().save_jpg(DIR+"ABC"[n]+"_"+IDS[i]+".jpg",.96)==OK)
	lab.braseros[0].encender_llama()
	await avanzar_s(.38)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(DIR+"C_uno.jpg",.96)
	_ok("Solo una señal",lab.linde.luces.filter(func(l):return l.visible).size()==1)
	await avanzar_s(1.7)
	_ok("Fin de señal",not lab.linde.luces[0].visible)

	Repertoire.unlock_sigil("rebote")
	for caso in [["cats11_br",Vector2i(7,14),Vector2i(9,17),["flecha","rebote"]],["cats12_br",Vector2i(8,6),Vector2i(1,2),["flecha","rebote","rebote"]]]:
		lanzador.tinta.actual = lanzador.tinta.maxima
		colocar_jugador(caso[1])
		maqueta._camara_salto = true
		await avanzar(12)
		var salio := lanzar_a_celda("fuego",caso[3],caso[2],caso[1])
		var prende := false
		for i in 180:
			await process_frame
			if pz.nodo(caso[0]).is_lit:
				prende = true
				break
		_ok("Tiro de catálogo "+caso[0],salio and prende)

