extends "res://herramientas/escenario_base.gd"

func _escenario() -> void:
	kit_de_pruebas = false
	await cargar("res://escenas/PruebaPtGmCauces.tscn",true)
	# Comprobar mecanismos por separado, sin arrastrar el gasto de tinta entre salas.
	lanzador.tinta = null
	var lab := maqueta.get_node("AtajosPlaytest")
	var z := maqueta.get_node("Puzles") as Puzle3D
	_ok("Montaje",lab.listo and z.avisos.is_empty(),str(z.avisos))
	for i in range(1,7):
		_ok("Sala %d"%i,lab.ir_a(i))
		await avanzar(45)
		var p := "cats%d_"%i
		var c = z.nodo(p+"cofre")
		var o: Vector2i = lab.salas[i-1].rect.position + Vector2i.ONE
		_ok("Libro",Repertoire.element_active("tierra") == (i>=4) and Repertoire.active_sigils().size()==8,str(Repertoire.active_sigils()))
		if i in [1,2,3,5]:
			_ok("Sellado",not c.sellado_cumplido())
		match i:
			1:
				_ok("Frente",lanzar_a_celda("agua",["flecha","linea_z","linea_z"],o+Vector2i(3,3),o+Vector2i(3,6)))
				await avanzar(250)

				if not z._cumple(p+"der","activo"):
					_ok("Segunda boca",lanzar_a_celda("agua",["flecha"],o+Vector2i(4,3),o+Vector2i(6,3)))
					await avanzar(180)
				_ok("Dos pilas",z._cumple(p+"izq","activo") and z._cumple(p+"der","activo"))
				_ok("Hogar",lanzar_a_celda("fuego",["flecha"],o+Vector2i(4,2),o+Vector2i(6,2)))
				await avanzar(200)
			2:
				_ok("Rebote",lanzar_a_celda("agua",["flecha","flecha","rebote","rebote"],o+Vector2i(7,6),o+Vector2i(4,2)))
				await avanzar(360)
				_ok("Por fuera",c.sellado_cumplido())
				_ok("Amarra",lanzar_a_celda("fuego",["flecha"],o+Vector2i(1,4),o+Vector2i(1,5)))
				await avanzar(220)
				_ok("Acceso",z._cumple(p+"rj","abierta"))
				_ok("Dentro",lanzar_a_celda("agua",["flecha"],o+Vector2i(7,1),o+Vector2i(7,3)))
				await avanzar(300)
			3:
				_ok("Cabos",lanzar_a_celda("fuego",["flecha","linea_z","linea_z"],o+Vector2i(4,3),o+Vector2i(4,6)))
				await avanzar(270)
				_ok("Dos tomas",z._cumple(p+"izq","rota") and z._cumple(p+"der","rota"))
				await avanzar(650)
			4:
				_ok("Peso",lanzar_a_celda("tierra",["suelo"],o+Vector2i(3,5),o+Vector2i(3,6)))
				await avanzar(100)
				_ok("Escalera",z._cumple(p+"paso","abierta"))
			5:
				for k in range(4):
					_ok("Piedra",lanzar_a_celda("tierra",[],o+Vector2i(4,4),o+Vector2i(4,5)))
					await avanzar(65)

				await avanzar(160)
			6:
				_ok("Dique",lanzar_a_celda("agua",["flecha"],o+Vector2i(1,5),o+Vector2i(1,7)))
				await avanzar(1700)
				_ok("Pasarela",z._cumple(p+"tablas","a_ras"))
		if i in [1,2,3,5]:
			_ok("Premio %d"%i,c.sellado_cumplido())
