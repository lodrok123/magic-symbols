extends "res://herramientas/escenario_base.gd"
var sala
func tiro(i:int,el:String):
	var p=sala.piezas[i]
	colocar_jugador(p.celda+Vector2i(0,2))
	await avanzar(5)
	var antes:int=p.golpes
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(el)
	lanzador.place_sigil("flecha")
	lanzador.cooldown_left[0]=0
	var ok=lanzador.lanzar_pagina_ya(0,jugador.position,Vector3.FORWARD)
	await avanzar_s(1.95)
	_ok("Flecha "+el+" a "+p.estado.tipo,ok and p.golpes>antes,str(p.estado.datos()))

func _escenario():
	kit_de_pruebas=false
	for i in range(1,7):
		await cargar("res://laboratorios/reactivo_r2/Sala%d.tscn"%i)
		await avanzar(8)
		sala=maqueta.get_node("Reactivo")
		_ok("Montaje %d"%i,sala.lista and Repertoire.active_elements().size()==4 and Partida.carpeta=="user://reactivo_r2/")
		match i:
			1:
				await tiro(0,"agua")
				await tiro(3,"fuego")
				await tiro(3,"agua")
			2:
				await tiro(2,"tierra")
				await tiro(2,"tierra")
				await tiro(1,"fuego")
				await tiro(1,"agua")
			3:
				await tiro(0,"fuego")
				await tiro(1,"agua")
			4:
				await tiro(0,"viento")
				await avanzar_s(2)
			5:
				await tiro(0,"fuego")
				await avanzar_s(2)
			6:
				await tiro(0,"viento")
				await tiro(1,"fuego")
				await tiro(2,"fuego")
				await avanzar_s(5)
		_ok("Objetivo %d"%i,sala.resuelta,str(sala.datos))
		sala.salir("prueba")
		maqueta.queue_free()
		await avanzar(5)
