extends "res://herramientas/escenario_base.gd"
const DIR := "res://output/terrafina_enlace/"
var pz
var lab
var fin := ""
var casillas := []
var anomalias := 0
var kit := ""
var anterior := Vector3.ZERO
var fotos := false
var numero := 0
var ruta := [[9,50,"Entrada"],[9,48],[10,48],[10,46,"Desvío al este"],[13,46],[13,44,"Cruce de la vagoneta"],[10,44],[10,43,"Vía","vag"],[10,44],[13,44],[13,41,"Giro hacia la galería"],[18,41,"Primer umbral"],[20,41,"Entrada a la galería"],[22,41],[22,40],[25,40],[25,38,"Galería"],[27,38],[27,37],[30,37,"Camino hacia el relé"],[30,32],[31,32,"Relé","rele"],[38,32,"Fin de la fila"],[38,30,"Segundo umbral"],[40,30],[43,30],[43,29],[44,29,"Giro hacia el norte"],[44,27],[45,27,"Dos braseros","izq"],[47,27,"Segunda posición","der"],[48,27],[48,25,"Tercer umbral"],[50,25],[51,25],[51,22,"Cruce del cristal"],[55,22,"Entrada al cristal"],[55,19],[53,19,"Cristal dormido","gema"],[55,19],[55,22],[59,22,"Corredor lateral"],[59,16,"Cuarto umbral"],[61,16,"Sala del tesoro"],[61,13],[61,10],[64,10,"Galería superior"],[64,9],[67,9],[67,8,"Paso final"],[70,8],[73,8,"Boca de salida"],[74,8],[74,6],[76,6,"Hacia el bosque"],[76,7,"Última losa"],[76,8]]
func _equipo() -> String:
	return str(Repertoire.active_elements())+str(Repertoire.active_sigils())
func _salida(destino:String) -> void:
	fin=destino
	print("SALIDA ",destino," en ",celda_jugador()," equipo ",_equipo())

func _registro() -> void:
	if not is_instance_valid(jugador) or fin!="":
		return
	if anterior.distance_to(jugador.position)>Terreno3D.casilla*.48 or _equipo()!=kit:
		anomalias+=1
	anterior=jugador.position
	var c:=celda_jugador()
	if casillas.is_empty() or casillas.back()!=c:
		casillas.append(c)

func _escenario() -> void:
	fotos=DisplayServer.get_name()!="headless"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Engine.set_meta("lab_sin_raton",true)
	if fotos:
		root.size=Vector2i(1280,720)
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas=false
	await cargar("res://laboratorios/PasadizoNatural.tscn",false)
	lab=maqueta.get_node("Pasadizo")
	for i in 550:
		if lab.lab_listo:
			break
		await process_frame
	pz=maqueta.get_node("Puzles")
	kit=_equipo()
	print("INICIO ",celda_jugador()," ",kit," C ",lab.modo)
	if not lab.lab_listo or lab.modo!=1 or celda_jugador()!=Vector2i(9,50):
		_ok("Inicio natural en C",false)
		return
	anterior=jugador.position
	process_frame.connect(_registro)
	pz.nodo("a_salida_2").usada.connect(_salida)
	for i in 4:
		_ok("Cierre inicial "+str(i),Terreno3D.bloqueada(lab.PUERTAS[i]))
	for punto in ruta:
		var meta:=Vector2i(punto[0],punto[1])
		if not await andar(meta):
			_ok("Atasco en "+str(celda_jugador()),false,str(meta)+" pos "+str(jugador.position))
			await foto("Atasco")
			return
		if fin!="":
			break
		if punto.size()>2:
			await foto(punto[2])
		if punto.size()==4 and not await resolver(punto[3]):
			return
	if fin=="":
		await avanzar(12)
	for c in lab.PUERTAS:
		_ok("Cruzada "+str(c),casillas.has(c) and casillas.has(c+Vector2i.RIGHT))
	print("HUELLA ",casillas)
	_ok("Continuidad y equipo",anomalias==0,str(anomalias))
	_ok("Salida al bosque",fin=="Bosque01Prototipo01:inicio")
	process_frame.disconnect(_registro)
	if fin!="Bosque01Prototipo01:inicio":
		return
	for i in 3600:
		if not Niveles.en_curso:
			break
		await process_frame
	_ok("Fundido completo",not Niveles.en_curso)
	maqueta=current_scene
	if not is_instance_valid(maqueta):
		_ok("Escena de llegada",false)
		return
	var bosque=maqueta.get_node_or_null("Comparador")
	if bosque==null:
		_ok("Bosque C",false,maqueta.name)
		return
	for i in 600:
		if bosque.listo and bosque.linde.preparado:
			break
		await process_frame
	lanzador=get_first_node_in_group("spellcaster")
	jugador=lanzador.jugador
	_ok("Entrada natural",celda_jugador()==Vector2i(30,87),str(celda_jugador()))
	_ok("Equipo conservado",kit==_equipo(),_equipo())
	_ok("Bosque C",bosque.listo and bosque.modo==2)
	await foto("Primera vista del bosque")
	await avanzar(78)
	await foto("Claro de llegada")
	fin=""
	anterior=jugador.position
	process_frame.connect(_registro)
	for tramo in [[30,85],[30,84],[31,84],[31,82],[31,81],[29,81],[29,80]]:
		if not await andar(Vector2i(tramo[0],tramo[1])):
			_ok("Avance exterior",false,str(celda_jugador()))
			break
		await foto("Sendero "+str(tramo))
	process_frame.disconnect(_registro)
	_ok("Hasta las raíces",celda_jugador()==Vector2i(29,80) and anomalias==0,str(celda_jugador()))


func parar() -> void:
	for k in [KEY_W,KEY_S,KEY_D,KEY_A]:
		_tecla(k,false)
	Input.action_release("correr")

func andar(c:Vector2i) -> bool:
	var obj:=Terreno3D.centro_de(c,0.)
	var cerca:=.127
	for i in 470:
		if fin!="":
			parar()
			return true
		var resta:=obj-jugador.position
		var dx:=absf(resta.x)
		var dz:=absf(resta.z)
		if dx<cerca and dz<cerca:
			parar()
			await avanzar(3)
			return true
		if maxf(dx,dz)>1.:
			Input.action_press("correr")
		else:
			Input.action_release("correr")
		_tecla(KEY_W,resta.z < -cerca)
		_tecla(KEY_S,resta.z > cerca)
		_tecla(KEY_A,resta.x < -cerca)
		_tecla(KEY_D,resta.x > cerca)
		await process_frame
	parar()
	return false

func resolver(id:String) -> bool:
	var n:=["vag","rele","izq","der","gema"].find(id)
	var puerta:Vector2i=lab.PUERTAS[[0,1,2,2,3][n]]
	var ok:=Terreno3D.bloqueada(puerta)
	if id=="vag":
		_tecla(KEY_W,true)
		for j in 430:
			await process_frame
			if pz.nodo("cats2_vag").celda==Vector2i(10,39) and not Terreno3D.bloqueada(puerta):
				break
		parar()
		await avanzar(27)
		ok=ok and pz.nodo("cats2_placa").activo
	else:
		var c:Vector2i=[Vector2i.ZERO,Vector2i(31,30),Vector2i(45,25),Vector2i(47,25),Vector2i(53,17)][n]
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element("fuego")
		lanzador.place_sigil("flecha")
		var d:=Terreno3D.centro_de(c,0.)-jugador.position
		d.y=0.
		var sale:=lanzador.lanzar_pagina_ya(0,jugador.position,d.normalized())
		print("FLECHA ",celda_jugador()," -> ",c," ",sale)
		ok=ok and sale
		for j in 340:
			await process_frame
			if id=="izq" and pz.nodo("cats9_luz_b").is_lit:
				break
			if id!="izq" and not Terreno3D.bloqueada(puerta):
				break
		if id=="izq":
			ok=ok and pz.nodo("cats9_luz_b").is_lit and not pz.nodo("cats9_luz_a").is_lit
		if id=="gema":
			ok=ok and pz.nodo("cats12_receptor").activo
		await avanzar(9)
	ok=ok and Terreno3D.bloqueada(puerta)==(id=="izq")
	_ok("Mecanismo "+id,ok,str(puerta))
	await foto("Resultado "+id)
	return ok

func foto(titulo:String) -> void:
	print("VISTA ",numero," ",titulo," ",celda_jugador())
	if fotos:
		await avanzar(5)
		await RenderingServer.frame_post_draw
		_ok("Imagen "+str(numero),root.get_texture().get_image().save_jpg(DIR+str(numero)+".jpg",.94)==OK)
	numero+=1



