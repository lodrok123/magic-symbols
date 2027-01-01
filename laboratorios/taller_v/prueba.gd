extends "res://herramientas/escenario_base.gd"
var s
func tiro(c:Vector2i,el:String,gs:Array=["flecha"],dir:=Vector3.FORWARD,t:=1.75):
	colocar_jugador(c)
	await avanzar(5)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(el)
	for g in gs:lanzador.place_sigil(g)
	lanzador.cooldown_left[0]=0
	if lanzador.tinta!=null:lanzador.tinta.actual=lanzador.tinta.maxima
	var ok=lanzador.lanzar_pagina_ya(0,jugador.position,dir)
	_ok(el+" "+str(gs),ok)
	await avanzar_s(t)
	print("TIRO ",s.numero," ",s.ultimo)
func usar(x,z):
	colocar_jugador(Vector2i(x,z))
	await avanzar(6)
	var tecla:=InputEventKey.new()
	tecla.keycode=KEY_E
	tecla.pressed=true
	s._input(tecla)
	await avanzar(3)
func tiro_en(x,el):
	await tiro(Vector2i(x,7),el)
func _escenario():
	kit_de_pruebas=false
	var casos="1,2,3,4,5,6,11,12,13,14,15,21,25"
	if OS.get_cmdline_user_args().size():casos=OS.get_cmdline_user_args()[0]
	for k in casos.split(","):
		var caso:=int(k)
		var i:=caso%10
		await cargar("res://laboratorios/taller_v/Sala%d.tscn"%i)
		await avanzar(8)
		s=maqueta.get_node("Reactivo")
		var tecla:=InputEventKey.new()
		tecla.keycode=KEY_F7
		tecla.pressed=true
		s._input(tecla)
		s.refrescar()
		s._input(tecla)
		match caso:
			1,11,21:
				if caso==1:
					await tiro_en(5,"agua")
					await tiro_en(7,"agua")
				if caso==11:
					await usar(5,6)
					await usar(3,7)
					await usar(7,6)
					await usar(9,7)
				await tiro_en(6,"fuego")
				await avanzar_s(2.)
				await usar(6,4)
			2,12:
				await tiro_en(6,"fuego")
				if caso==2:await usar(6,6)
				else:await tiro_en(6,"agua")
			3:
				await usar(4,6)
				await usar(8,5)
				await tiro_en(7,"agua")
				await tiro_en(8,"fuego")
			13:
				await usar(3,6)
				await usar(9,6)
				await tiro_en(9,"fuego")
			4:
				await tiro_en(6,"agua")
				await tiro_en(4,"fuego")
			14:
				await usar(8,6)
				await usar(5,5)
			5:
				await tiro_en(5,"agua")
				await tiro_en(7,"agua")
			15:
				await usar(5,6)
				await usar(3,7)
				await usar(7,6)
				await usar(9,7)
			25:await tiro_en(6,"fuego")
			6:
				await usar(4,7)
				await usar(5,6)
				_ok("Ocupado",s.lleva!=null)
				await usar(4,8)
				_ok("Traslado",s.movidas==1)
				await tiro_en(6,"fuego")
		await avanzar_s(13. if i==5 else 7.)
		print("CASO ",caso," ",s.resuelta," ",s.via," ",s.salud()," ",s.ultimo)
		_ok("Resultado %d"%caso,s.resuelta==(i!=6 and caso<20))
		s.salir("prueba")
		maqueta.queue_free()
		await avanzar(6)
