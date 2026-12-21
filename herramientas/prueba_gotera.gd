extends "res://herramientas/escenario_base.gd"

func _escenario() -> void:
	kit_de_pruebas = false
	await cargar("res://escenas/PruebaPtGotera.tscn",true)
	var lab := maqueta.get_node("AtajosPlaytest")
	var z := maqueta.get_node("Puzles") as Puzle3D
	_ok("Montaje",lab.listo and z.avisos.is_empty(),str(z.avisos))
	_ok("Libro",Repertoire.active_elements()==PackedStringArray(["fuego"]) and Repertoire.max_sigils_per_page==3,str(Repertoire.active_elements())+" "+str(Repertoire.active_sigils()))
	for i in [3,2,1]:
		_ok("Sala %d"%i,lab.ir_a(i))
		await avanzar(12)
		var pref := "cats%d_"%i
		var b := z.nodo(pref+"brasero") as Reactivo3D
		var g := z.nodo(pref+"gotera") as TrampaDragon3D
		var c := z.nodo(pref+"cuerda") as Cuerda3D
		var cofre = z.nodo(pref+"cofre")
		_ok("Sellado",not cofre.abrir())
		var origen := b.celda + Vector2i(0,3)
		colocar_jugador(origen)
		# Comenzar la prueba en la pausa, sin alterar la duración del ciclo.
		for k in range(450):
			if g._t_ciclo < 0.4:
				break
			await process_frame
		match i:
			3:
				_ok("Muro viajero",lanzar("fuego",["flecha","linea_z","linea_z"],Vector3.FORWARD))
				await avanzar(170)
				_ok("Un lanzamiento",c.rota_ya and not g.activa and b.is_lit,"cuerda=%s agua=%s brasero=%s"%[c.rota_ya,g.activa,b.is_lit])
			2:
				_ok("Flecha al cabo",lanzar_a_celda("fuego",["flecha"],c.celda,c.celda+Vector2i(0,2)))
				await avanzar(180)
				_ok("Solo la válvula",c.rota_ya and not g.activa and not b.is_lit)
				_ok("Flecha al fuego",lanzar_a_celda("fuego",["flecha"],b.celda,origen))
				await avanzar(150)
			1:
				_ok("Tiro directo",lanzar("fuego",["flecha"],Vector3.FORWARD))
				await avanzar(145)
				_ok("Ventana breve",b.is_lit and not c.rota_ya and cofre.sellado_cumplido())
				await avanzar(290)
				_ok("El agua vuelve a sellar",not b.is_lit and not cofre.sellado_cumplido())
				_ok("Reintento",lanzar_a_celda("fuego",["flecha"],b.celda,b.celda+Vector2i(2,0)))
				await avanzar(120)
		if i!=1:
			await avanzar(430)
			_ok("Permanece encendido",b.is_lit)
		colocar_jugador(cofre.celda+Vector2i.DOWN)
		_ok("Abre el cofre %d"%i,cofre.abrir())
		await avanzar(90)
		_ok("Botín %d"%i,z._cumple(pref+"cofre","abierto"))
