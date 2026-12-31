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
	print("TRAZA ",s.numero," ",s.red.geometria," ",s.red.estado," ",s.datos)

func _escenario():
	kit_de_pruebas=false
	var casos=[4,1,2,3,5,6,7,8,9,10,11,12,13,14,15,16,17,18]
	if OS.get_cmdline_user_args().size():casos=Array(OS.get_cmdline_user_args()[0].split(","))
	for caso in casos:
		var k=int(caso)
		var i=[0,1,1,1,1,2,2,3,3,3,11,12,12,13,13,13,3,12,13][k]
		await cargar("res://laboratorios/reactivo_ii1/Sala%d.tscn"%i)
		await avanzar(6)
		s=maqueta.get_node("Reactivo")
		_ok("Sala %d"%i,s.lista and not s.resuelta and Partida.carpeta=="user://reactivo_ii1/")
		match k:
			1:
				for x in [5,6,7]:await tiro(Vector2i(x,7),"fuego")
			2:await tiro(Vector2i(3,5),"fuego",["linea_x"],Vector3.RIGHT)
			3:await tiro(Vector2i(6,7),"fuego",["flecha","raido"])
			4:await tiro(Vector2i(6,6),"fuego",["linea_z"])
			5:
				for j in 2:await tiro(Vector2i(6,7),"agua")
				for x in [5,7]:await tiro(Vector2i(x,7),"fuego")
			6:
				for x in [4,8]:
					for j in 3:await tiro(Vector2i(x,7),"tierra")
			7,8,9:
				await tiro(Vector2i(3,7),"viento")
				await tiro(Vector2i(6,7),"fuego",["flecha"],Vector3.FORWARD,4.0)
				if k==7:await tiro(Vector2i(9,7),"fuego")
				if k==8:await tiro(Vector2i(10,6),"fuego")
				if k==9:await tiro(Vector2i(9,7),"viento",["linea_x"])
			11,17:
				if k==11:
					for x in [5,7]:await tiro(Vector2i(x,7),"agua")
				await tiro(Vector2i(6,7),"fuego")
			12:
				for j in 3:await tiro(Vector2i(6,7),"tierra")
			13,14,15,18:
				if k in [13,15]:
					for j in (2 if k==13 else 1):await tiro(Vector2i(6,7),"agua")
				for x in ([5,7] if k in [13,18] else ([4,4,8,8] if k==14 else [4,4,7])):await tiro(Vector2i(x,7),"fuego")
			16:
				await tiro(Vector2i(3,7),"fuego",["flecha"],Vector3.FORWARD,6.)
				_ok("Carga perdida",s.piezas[0].estado.integridad==0)
				await tiro(Vector2i(3,7),"tierra")
				_ok("Repuesto",s.piezas[0].has_node("Lastre"))
				await tiro(Vector2i(6,7),"fuego",["flecha"],Vector3.FORWARD,4.0)
				await tiro(Vector2i(9,7),"fuego")
			10:
				await tiro(Vector2i(8,7),"fuego")
				await tiro(Vector2i(8,7),"agua")
		await avanzar_s(8 if i in [2,12,13] else 4)
		_ok("RUTA %d"%k,(not s.resuelta and s.red.perdio) if k>=17 else s.resuelta,s.red.estado+" "+s.red.via)
		_ok("Coste %d"%k,s.lanzamientos==[0,3,1,1,1,4,6,3,3,3,2,3,3,4,4,4,4,1,2][k],str(s.lanzamientos))
		s.salir("prueba")
		maqueta.queue_free()
		await avanzar(5)
