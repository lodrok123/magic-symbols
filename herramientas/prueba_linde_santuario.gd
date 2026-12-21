extends "res://herramientas/escenario_base.gd"

func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton",true)
	await cargar("res://laboratorios/SantuarioABC.tscn",true)
	var lab = maqueta.get_node("Comparador")
	for i in 300:
		if lab.listo and lab.linde.preparado:
			break
		await process_frame
	_ok("Escena con el borde listo",lab.listo and lab.linde.preparado)
	if not lab.listo or not lab.linde.preparado:
		return
	var antes := _bloqueos()
	for n in [1,2,0,2]:
		lab.poner(n)
		await avanzar(3)
		_ok("Colisiones idénticas en "+"ABC"[n],antes==_bloqueos())
	_ok("Decorado sin cuerpos",lab.vestido.find_children("*","CollisionObject3D",true,false).is_empty() and lab.linde.orla.find_children("*","CollisionObject3D",true,false).is_empty())
	var contador = maqueta.get_node("Puzles").nodo("cats8_luces")
	for i in 3:
		lab.braseros[i].encender_llama()
		await avanzar(6)
		_ok("Solo se ilumina el brasero "+str(i),contador.encendidos==1 and lab.linde.luces[i].visible and lab.linde.luces.filter(func(l):return l.visible).size()==1)
		lab.poner(1)
		_ok("B recupera luz original",not lab.linde.luces[i].visible)
		lab.poner(2)
		await avanzar(52)
		_ok("Apagado "+str(i),contador.encendidos==0 and not lab.linde.luces[i].visible)
	var pared := lanzar_a_celda("fuego",["linea_z","linea_z","linea_z"],Vector2i(23,29),Vector2i(23,30))
	await avanzar(14)
	_ok("Muro activa los tres",pared and contador.completo)
	await avanzar(150)
	print("Bocanadas con material suave ",lab.linde.ajustados," finales ",lab.linde.final_ajustado)
	lab.viajar()
	await avanzar(24)
	_ok("Entrada a la laxe",celda_jugador()==Vector2i(14,28))
	lab.viajar()
	await avanzar(24)
	_ok("Regreso a los braseros",celda_jugador()==Vector2i(23,32))

func _bloqueos() -> PackedByteArray:
	var resultado := PackedByteArray()
	for y in 92:
		for x in 40:
			resultado.append(int(Terreno3D.bloqueada(Vector2i(x,y))))
	return resultado

