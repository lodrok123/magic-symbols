extends "res://herramientas/escenario_base.gd"

func _escenario() -> void:
	root.size = Vector2i(1600,900)
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	await cargar("res://laboratorios/CuevaPintada.tscn",false)
	await avanzar(185)
	var p = maqueta.get_node("Pintura")
	_ok("pintura",p.modo == 4 and p.variantes.size() >= 2)
	if p.modo != 4:
		return
	await capturas(p)

func capturas(p: Node) -> void:
	for cl in root.find_children("*","CanvasLayer",true,false):
		cl.visible = false
	for zona in [["entrada"],["brasero",16,106],["mina",53,38]]:
		if zona.size()>1:
			colocar_jugador(Vector2i(zona[1],zona[2]))
			maqueta._camara_salto = true
			await avanzar(50)
		Engine.time_scale = 0.
		for v in [0,1,2,3,4]:
			p.poner(v)
			await avanzar(6)
			var ruta = "res://output/cueva_referencias/"+zona[0]+"_"+str(v)+".jpg"
			_ok(ruta,root.get_texture().get_image().save_jpg(ruta,.96)==OK)
		Engine.time_scale = 1.
	p.poner(0)
	for c in p.cambios:
		if is_instance_valid(c[0]):
			if not is_same(c[0].get(c[1]),c[2]) and c[0].get(c[1]) != c[2]:
				_ok("restaurar "+c[1],false)
				return
	_ok("restaurar",true)





	if "--movimiento" in OS.get_cmdline_user_args():
		await medir(p)

func medir(p: Node) -> void:
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var datos := []
	for v in [2,3,3,2]:
		p.poner(v)
		colocar_jugador(Vector2i(13,112))
		maqueta._camara_salto = true
		await avanzar(65)
		var serie := []
		var distancia := 0.
		var anterior: Vector3 = jugador.position
		var origen := anterior
		var tiempo := Time.get_ticks_usec()
		# Misma trayectoria sobre la sala abierta independientemente de la orientación de cámara.
		for i in 240:
			var angulo := TAU*(i+1)/240.
			var punto := origen+Vector3(2.8*sin(angulo),0.,2.15*(cos(angulo)-1.))
			jugador.pj.position = punto
			jugador.position = punto
			await process_frame
			var ahora := Time.get_ticks_usec()
			distancia += anterior.distance_to(jugador.position)
			anterior = jugador.position
			serie.append([(ahora-tiempo)*.001,RenderingServer.viewport_get_measured_render_time_gpu(rid)])
			tiempo = ahora
		_ok("movimiento "+str(v),distancia>14. and distancia<17.,str(distancia))
		datos.append({"version":v-1,"distancia":distancia,"ms":serie})
		FileAccess.open("res://output/cueva_referencias/movimiento.json",FileAccess.WRITE).store_string(JSON.stringify(datos))
