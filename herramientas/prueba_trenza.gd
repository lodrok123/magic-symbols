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
	jugador.vida = 9999.
	lab.poner(2)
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


	await avanzar_s(4.)
	for i in 3:
		_ok("Paso abierto "+str(i),not Terreno3D.bloqueada(Vector2i(17+i,51)) and not lab.vestido.nudos[i].visible)



