extends "res://herramientas/escenario_base.gd"
const DIR := "res://output/santuarios_abc_v2/"
var lab
var datos := []
var rid: RID
var contador
var cofre

func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600,900)
	Engine.set_meta("lab_sin_raton",true)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/SantuarioABC.tscn",true)
	lab = maqueta.get_node("Comparador")
	for i in 650:
		if lab.listo:
			break
		await process_frame
	_ok("Comparador",lab.listo)
	if not lab.listo:
		return
	await avanzar(55)
	_ok("control antes de medir",jugador.puede_lanzar())
	print("EQUIPO ",RenderingServer.get_video_adapter_name()," ",root.get_texture().get_size()," ",celda_jugador()," ",lab.centro)
	rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var pz = maqueta.get_node("Puzles")
	cofre = pz.nodo("cats8_cofre")
	contador = pz.nodo("cats8_luces")
	_ok("Muro disponible",Repertoire.sigil_active("muro"))
	for n in 3:
		if n>0:
			var clic := InputEventMouseButton.new()
			clic.button_index = MOUSE_BUTTON_LEFT
			clic.position = lab.boton.get_global_rect().get_center()
			clic.pressed = true
			root.push_input(clic,true)
			clic.pressed = false
			root.push_input(clic,true)
			await avanzar(2)
		_ok("botón "+str(n),lab.modo==n)
		await avanzar(24)
		_ok("oculto y apagados",cofre.es_oculto and contador.encendidos==0)
		await foto(n,"apagado")
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_F6
	tecla.pressed = true
	root.push_input(tecla,true)
	tecla.pressed = false
	root.push_input(tecla,true)
	_ok("F6 vuelve a A",lab.modo==0)
	await _laxe(pz)
	for n in [0,1,2,2,1,0]:
		lab.poner(n)
		await avanzar(32)
		await serie(n,"reposo",100)
	for n in 3:
		lab.poner(n)
		await avanzar(15)
		lab.braseros[0].encender_llama()
		await avanzar_s(.32)
		_ok("un fuego",contador.encendidos==1 and cofre.es_oculto)
		await foto(n,"uno")
		await avanzar_s(1.7)
		_ok("caduca",contador.encendidos==0)
	colocar_jugador(Vector2i(23,30))
	maqueta._camara_salto = true
	await avanzar(35)
	for n in [0,1,2,2,1,0]:
		lab.poner(n)
		await avanzar(22)
		_ok("sin llama previa",contador.encendidos==0)
		lanzador.tinta.actual = lanzador.tinta.maxima
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element("fuego")
		for i in 3:
			lanzador.place_sigil("linea_z")
		_ok("lanzamiento",lanzador.lanzar_pagina_ya(0,jugador.position,Vector3.FORWARD))
		await avanzar_s(.32)
		_ok("tres y cofre",contador.completo and contador.encendidos==3 and not cofre.es_oculto,str(contador.encendidos))
		await serie(n,"fuego",24)
		await foto(n,"encendido")
		await avanzar_s(4.0)
	colocar_jugador(Vector2i(23,32))
	maqueta._camara_salto = true
	await avanzar(36)
	for n in 3:
		lab.poner(n)
		await avanzar(16)
		_ok("recompensa visible",not cofre.es_oculto)
		await foto(n,"cofre")
	lab.viajar()
	await avanzar(32)
	lab.poner(2)
	var regalo = pz.nodo("cats10_cofre")
	_ok("Rebote aún por obtener",not Repertoire.sigil_active("rebote"))
	colocar_jugador(Vector2i(14,27))
	await avanzar(12)
	regalo.call("abrir")
	for i in 35:
		await avanzar_s(.4)
		var evento = get_first_node_in_group("ceremonia_cofre_activa")
		if evento!=null:
			evento.call("continuar")
		elif Repertoire.sigil_active("rebote"):
			break
	_ok("La laxe entrega Rebote",Repertoire.sigil_active("rebote"))
	print("FINAL ",cofre.es_oculto," ",contador.encendidos)

func foto(n:int,estado:String) -> void:
	await RenderingServer.frame_post_draw
	_ok("foto "+estado,root.get_texture().get_image().save_jpg(DIR+"ABC"[n]+"_"+estado+".jpg",.97)==OK)

func serie(n:int,estado:String,cantidad:int) -> void:
	var tiempos := []
	var gpu := []
	var t := Time.get_ticks_usec()
	for i in cantidad:
		await process_frame
		var ahora := Time.get_ticks_usec()
		tiempos.append((ahora-t)*.001)
		t = ahora
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		if estado=="fuego" and not contador.completo:
			break
	tiempos.sort()
	gpu.sort()
	print("SERIE ",estado," ","ABC"[n]," cuadros ",tiempos.size()," mediana ",tiempos[tiempos.size()/2]," gpu ",gpu[gpu.size()/2])
	datos.append({"modo":"ABC"[n],"estado":estado,"ms":tiempos,"gpu":gpu})
	FileAccess.open(DIR+"series.json",FileAccess.WRITE).store_string(JSON.stringify(datos))

func _laxe(pz) -> void:
	lab.salto.pressed.emit()
	await avanzar(40)
	_ok("viaje a la laxe",celda_jugador()==Vector2i(14,28))
	for n in [0,1,2,2,1,0]:
		lab.poner(n)
		await avanzar(25)
		await foto(n,"laxe")
		await serie(n,"laxe",100)
		_ok("glifo visible y premio oculto",not pz.nodo("cats10_cofre").es_oculto and pz.nodo("cats10_premio").es_oculto)
	colocar_jugador(Vector2i(11,26))
	maqueta._giro_cam = 50.
	maqueta.cp_dist = 11.
	maqueta._camara_salto = true
	await avanzar(32)
	for n in 3:
		lab.poner(n)
		await avanzar(18)
		await foto(n,"capilla")
	lab.viajar()
	await avanzar(35)
	_ok("regreso",celda_jugador()==Vector2i(23,32))

