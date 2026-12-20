extends "res://herramientas/escenario_base.gd"
const DIR := "res://output/rebote_integracion/"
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
	_ok("Sin colisiones añadidas",lab.vestido.find_children("*","CollisionObject3D",true,false).is_empty() and lab.linde.orla.find_children("*","CollisionObject3D",true,false).is_empty())
	lab.poner(2)
	Repertoire.unlock_sigil("rebote")
	var b = pz.nodo("cats10_br_capilla")
	for c in [Vector2i(9,25),Vector2i(9,26),Vector2i(8,15),Vector2i(7,5),Vector2i(8,5)]:
		print("HUECO ",c," suelo ocupado ",Terreno3D.bloqueada(c)," proyectil ",Terreno3D.celda_solida(c,0))
	for desde in [Vector2i(10,26),Vector2i(10,25),Vector2i(11,26),Vector2i(11,27)]:
		colocar_jugador(desde)
		await avanzar(5)
		for a in [0.,-.25,.25,-.5,.5,-.75,.75,-1.,1.]:
			lanzador.tinta.actual = lanzador.tinta.maxima
			var d := Vector3(5.-desde.x,0,23.-desde.y+a)
			var dispara := lanzar("fuego",["flecha","flecha","rebote"],d)
			await avanzar(100)
			print("RESULTADO ",desde," ",d," disparo ",dispara," llama ",b.is_lit)
			if b.is_lit:
				b.apagar_llama()
				await avanzar(12)

