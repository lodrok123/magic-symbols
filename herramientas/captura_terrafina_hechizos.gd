extends "res://herramientas/escenario_base.gd"
const DIR := "res://output/terrafina_hechizos/"
func limites() -> PackedByteArray:
	var r := PackedByteArray()
	for y in 55:
		for x in 83:
			var c := Vector2i(x,y)
			r.append(int(Terreno3D.bloqueada(c))+2*int(Terreno3D.celda_solida(c,0)))
	return r
func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Engine.set_meta("lab_sin_raton",true)
	root.size = Vector2i(1440,810)
	LuzTitila3D.activo = false
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	await cargar("res://laboratorios/PasadizoNatural.tscn",false)
	var lab = maqueta.get_node("Pasadizo")
	for i in 550:
		if lab.lab_listo:
			break
		await process_frame
	_ok("Preparación",lab.lab_listo)
	if not lab.lab_listo:
		return
	for n in get_nodes_in_group("combate3d"):
		n.quieto = true
	await avanzar(22)
	_ok("Sin colisiones añadidas",lab.decor.find_children("*","CollisionObject3D",true,false).is_empty())
	pz = maqueta.get_node("Puzles")
	print("KIT ",Repertoire.active_elements(),Repertoire.active_sigils())
	for c in lab.PUERTAS:
		_ok("Cerrada "+str(c),Terreno3D.bloqueada(c))
	_ok("C inicial",lab.modo==1)
	# El viento sólo se habilita en esta ejecución aislada.
	Repertoire.unlock_element("viento")
	_ok("Viento de laboratorio",Repertoire.element_active("viento"))
	for j in 4:
		var c:Vector2i=lab.PUERTAS[j]
		await sitio(c.x-1,c.y)
		await foto(str(j+1)+"_cerrada")
	await sitio(10,43)
	await foto("1_antes")
	for i in 2:
		if i==1:
			await sitio(10,42)
		await tiro("viento",Vector2i(10,41-i))
		await avance(1,151)
		_ok("Movimiento de vagoneta "+str(i),pz.nodo("cats2_vag").celda==Vector2i(10,40-i))
		await foto("1_"+str(i+1))
	_ok("Placa",pz.nodo("cats2_placa").activo)
	await paso(1)
	await sitio(31,32)
	await foto("2_antes")
	await tiro("fuego",Vector2i(31,30))
	await avance(2,36)
	await foto("2_1")
	await avance(2,54)
	await foto("2_2")
	await avance(2,42)
	await foto("2_3")
	await avance(2,42)
	await foto("2_4")
	_ok("Relé",pz.nodo("cats5_luces").completo)
	await avanzar(22)
	await paso(2)
	await sitio(45,27)
	await foto("3_antes")
	await tiro("fuego",Vector2i(45,25))
	await avance(3,72)
	_ok("Una sola no abre",not pz.nodo("puerta_3").abierta and pz.nodo("cats9_luz_b").is_lit)
	await foto("3_1")
	await sitio(47,27)
	await tiro("fuego",Vector2i(47,25))
	await avance(3,53)
	_ok("Pareja",pz.nodo("cats9_luces").completo)
	await foto("3_2")
	await paso(3)
	await sitio(53,19)
	await foto("4_antes")
	await tiro("fuego",Vector2i(53,17))
	await avance(4,31)
	await foto("4_1")
	await avance(4,22)
	_ok("Receptor",pz.nodo("cats12_receptor").activo)
	await foto("4_2")
	await paso(4)

var pz
func sitio(x:int,z:int) -> void:
	colocar_jugador(Vector2i(x,z))
	maqueta._camara_salto=true
	await avanzar(14)
	_ok("Posición "+str(Vector2i(x,z)),celda_jugador()==Vector2i(x,z))
	print("POS ",celda_jugador()," ",estado())

func tiro(elemento:String,destino:Vector2i) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.place_sigil("flecha")
	var d:Vector3 = Terreno3D.centro_de(destino,0.)-jugador.position
	d.y=0.
	print("TIRO ",celda_jugador()," hacia ",destino," tinta ",lanzador.tinta.actual," cambios ",lanzador.cambios_hechizo)
	_ok("Flecha "+elemento,lanzador.lanzar_pagina_ya(0,jugador.position,d.normalized()))
	await process_frame

func estado() -> String:
	var s:=str(pz.nodo("cats2_vag").celda)+" "
	for id in ["cats5_a","cats5_b","cats5_c","cats5_d","cats9_luz_a","cats9_luz_b"]:
		s += "F" if pz.nodo(id).is_lit else "."
	for i in 4:
		s+="+" if pz.nodo("puerta_"+str(i+1)).abierta else "-"
	return s
func avance(n:int,k:int) -> void:
	var ultimo:=""
	for i in k:
		await process_frame
		var s:=estado()
		if s!=ultimo:
			print("CAMBIO ",n," ",i," ",s," elfa ",celda_jugador())
			ultimo=s
func paso(n:int) -> void:
	var puerta=pz.nodo("puerta_"+str(n))
	_ok("Apertura "+str(n),puerta.abierta and not Terreno3D.bloqueada(puerta.celda))

	var c:Vector2i=puerta.celda
	await sitio(c.x-1,c.y)
	await avanzar(17)
	await foto(str(n)+"_abierta")
	if not puerta.abierta:
		return
	_tecla(KEY_D,true)
	for j in 235:
		await process_frame
		if j%45==0:
			print("CRUCE ",n," ",j," ",jugador.position)
		if jugador.position.x>=Terreno3D.centro_de(c,0.).x+Terreno3D.casilla*.83:
			break
	_tecla(KEY_D,false)
	await avanzar(2)
	_ok("Cruce andando "+str(n),celda_jugador()==c+Vector2i.RIGHT,str(celda_jugador()))
	await foto(str(n)+"_paso")

func foto(id:String) -> void:
	_ocultar_ui(root)
	await RenderingServer.frame_post_draw
	_ok("Foto "+id,root.get_texture().get_image().save_jpg(DIR+id+".jpg",.96)==OK)
func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)




