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
	for zona in [[9,"vereda"],[15,"contra"]]:
		lab.ver_tramo(zona[0])
		await avanzar(16)
		var prev := bloqueos()
		for n in 3:
			lab.poner(n)
			await avanzar(7)
			_ok("Mismos pasos "+str(n),bloqueos()==prev)
			await foto("ABC"[n]+"_"+zona[1])
	lab.ver_tramo(9)
	await avanzar(12)
	disparo(["flecha"],Vector2i(29,78))
	await seguir("solo",150,0)
	_ok("Rebrote de la vereda",estado().begins_with("oo") and Terreno3D.bloqueada(Vector2i(29,78)))
	await foto("rebrota")
	disparo(["linea_x","linea_x"],Vector2i(29,77))
	await seguir("doble",159,0)
	_ok("Vereda abierta",estado().begins_with("--") and arb.umbrales[0][1].visible)
	await foto("vereda_libre")
	lab.ver_tramo(15)
	colocar_jugador(Vector2i(26,25))
	maqueta._camara_salto = true
	await avanzar(14)
	await foto("apuntar")
	disparo(["flecha"],Vector2i(26,23))
	await seguir("cadena",275,2)
	if Terreno3D.bloqueada(Vector2i(23,21)):
		colocar_jugador(Vector2i(23,25))
		maqueta._camara_salto = true
		await avanzar(12)
		disparo(["flecha"],Vector2i(23,23))
		await seguir("segunda",240,2)
	lab.ver_tramo(15)
	await avanzar(15)
	_ok("Contrafuego abierto",arb.umbrales[2][1].visible and not Terreno3D.bloqueada(Vector2i(23,21)))
	await foto("contra_libre")

func foto(id:String) -> void:
	await RenderingServer.frame_post_draw
	_ok("Captura "+id,root.get_texture().get_image().save_jpg(DIR+id+".jpg",.96)==OK)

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


func seguir(id:String,n:int,umbral:int) -> void:
	var ultimo := ""
	var vistos := {}
	var primer := -1
	var apertura := -1
	var estable := true
	var grupos := [3,4] if umbral==0 else [5,6,7,8]
	for k in n:
		await process_frame
		var s := estado()
		if s!=ultimo:
			print("CAMBIO ",k," ",s)
			ultimo = s
		var activos := 0
		for i in grupos:
			if is_instance_valid(arb.setos[i]) and arb.setos[i].is_lit:
				activos += 1
		if activos>0 and primer<0:
			primer = k
		if primer>=0 and k==primer+6:
			await foto(id+"_inicio")
		if activos>1 and k>primer+7 and not vistos.has(activos):
			vistos[activos] = true
			await foto(id+"_"+str(activos))
		if arb.umbrales[umbral][1].visible and apertura<0:
			apertura=k
		if k==primer+23 and primer>=0:
			await foto(id+"_arde")
		if apertura>=0 and k==apertura+22:
			await foto(id+"_abre")
		if k>0 and k%12==0:
			var libre := true
			for c in arb.umbrales[umbral][0]:
				if Terreno3D.bloqueada(c):
					libre = false
			if libre!=arb.umbrales[umbral][1].visible:
				await RenderingServer.frame_post_draw
				if libre!=arb.umbrales[umbral][1].visible:
					estable = false
	_ok("Prende "+id,primer>=0)
	_ok("Señal de apertura "+id,estable and ((apertura<0)==(id=="solo")))

