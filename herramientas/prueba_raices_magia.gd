extends "res://herramientas/escenario_base.gd"
const DIR := "res://output/raices_magia/"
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
	lab.poner(2)
	arb = lab.vestido
	lab.ver_tramo(9)
	await avanzar(12)
	disparo(["flecha"],Vector2i(29,78))
	await observar(150)
	disparo(["linea_x","linea_x"],Vector2i(29,77))
	await observar(180)
	lab.ver_tramo(15)
	await avanzar(14)
	disparo(["flecha"],Vector2i(26,23))
	await observar(300)

var arb
func disparo(glifos:Array,destino:Vector2i) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for glifo in glifos:
		lanzador.place_sigil(glifo)
	var d:Vector3 = Terreno3D.centro_de(destino,0.)-jugador.position
	d.y = 0.
	print("TIRO ",celda_jugador()," -> ",destino," ",glifos," tinta ",lanzador.tinta.actual," cambios ",lanzador.cambios_hechizo)
	_ok("Lanzamiento "+str(glifos),lanzador.lanzar_pagina_ya(0,jugador.position,d.normalized()))

func estado() -> String:
	var s := ""
	for i in range(3,9):
		var r = arb.setos[i]
		s += "-" if not is_instance_valid(r) else ("F" if r.is_lit else "o")
	return s+" puerta "+str(Terreno3D.bloqueada(Vector2i(23,21)))

func observar(n:int) -> void:
	var ultimo := ""
	for k in n:
		await process_frame
		var s := estado()
		if s!=ultimo:
			print("CAMBIO ",k," ",s)
			ultimo = s

