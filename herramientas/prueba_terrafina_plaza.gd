extends "res://herramientas/escenario_base.gd"
## La plaza alta de la Mourindade (escenas/PrototipoTerraFinaPlaza.tscn): se cruza por el puente, no se atraviesan fachadas,
## barranco ni borde sur, cuelgan las dos escenas exportadas y el agua de un hechizo queda en el suelo.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_plaza
## No escribe en la partida de Pablo: la carpeta de guardado se desvía.

const ESCENA := "res://escenas/PrototipoTerraFinaPlaza.tscn"
const INICIO := Vector2i(5, 4)


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	Partida.carpeta = "user://prueba_terrafina_plaza/"
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ESCENA)
	if jugador == null:
		return
	jugador.vida = 9999.0

	for nombre: String in ["MourindadePlaza", "MourindadeFondo"]:
		var nodo := maqueta.find_child(nombre, true, false)
		var triangulos := 0
		if nodo != null:
			for m: MeshInstance3D in nodo.find_children("*", "MeshInstance3D", true, false):
				if m.mesh != null:
					triangulos += m.mesh.get_faces().size() / 3
		_ok("1 la escena %s cuelga y tiene geometría" % nombre, triangulos > 10000, "%d triángulos" % triangulos)

	_ok("2 la jugadora empieza en la S, delante de la Casa de Mid", celda_jugador() == INICIO, str(celda_jugador()))
	var alcance := _alcance(INICIO)
	for c: Vector2i in [Vector2i(3, 4), Vector2i(6, 5), Vector2i(8, 5), Vector2i(9, 5), Vector2i(11, 5), Vector2i(14, 4)]:
		_ok("2 por casillas se llega a %s" % c, alcance.has(c))
	var cerradas: Array[Vector2i] = []
	for x in range(2, 16):
		cerradas.append(Vector2i(x, 3))      # fachadas del norte
	cerradas.append_array([Vector2i(8, 4), Vector2i(9, 4), Vector2i(8, 6), Vector2i(9, 6), Vector2i(8, 7), Vector2i(4, 7)])
	var coladas: Array[Vector2i] = []
	for c in cerradas:
		if alcance.has(c) or Terreno3D.pisable(c, 0, false, 0, false):
			coladas.append(c)
	_ok("3 fachadas, barranco y sur no se pisan", coladas.is_empty(), str(coladas))

	# Andando de verdad, con las teclas.
	# Se empieza lejos de la puerta: un paso al norte desde el inicio ya entra en la casa.
	colocar_jugador(Vector2i(6, 5))
	await avanzar(5)
	var cruza := await mover_hacia(Vector2i(12, 5), 30.0, 0.5)
	_ok("4 cruza el puente andando", cruza and _en_maqueta().x > 3.5, str(_en_maqueta()))
	colocar_jugador(Vector2i(6, 5))
	await mover_hacia(Vector2i(8, 5), 8.0, 0.2)
	var altura := Terreno3D.perfil_relieve.call(jugador.position) as float
	_ok("4 en el puente pisa las losas, no la altura de la plaza", altura < -0.05, "%.2f u" % altura)

	colocar_jugador(Vector2i(4, 4))
	await mover_hacia(Vector2i(4, 2), 5.0)
	_ok("5 la fachada norte la para", _en_maqueta().y > -11.4, str(_en_maqueta()))
	_poner(6.0, -2.3)
	await mover_hacia(Vector2i(8, 6), 5.0, 0.1)
	_ok("5 la baranda del río la para", _en_maqueta().x > 3.5, str(_en_maqueta()))
	colocar_jugador(Vector2i(8, 5))
	await mover_hacia(Vector2i(8, 4), 5.0, 0.1)
	_ok("5 el pretil del puente la para", _en_maqueta().y > -6.95, str(_en_maqueta()))
	colocar_jugador(Vector2i(4, 5))
	await mover_hacia(Vector2i(4, 7), 6.0)
	_ok("5 el borde sur la para", _en_maqueta().y < -1.35, str(_en_maqueta()))

	# El agua de un hechizo queda en el suelo, y la lámina que lo enseña está puesta.
	colocar_jugador(Vector2i(4, 5))
	await avanzar(10)
	var antes := Terreno3D.estados.cuantas(EstadosSuelo3D.MOJADA)
	lanzador.tinta.actual = lanzador.tinta.maxima
	lanzar("agua", ["suelo"], Vector3.RIGHT)
	await avanzar_s(1.5)
	_ok("6 el glifo Suelo de agua moja el empedrado", Terreno3D.estados.cuantas(EstadosSuelo3D.MOJADA) > antes,
		"%d casillas" % (Terreno3D.estados.cuantas(EstadosSuelo3D.MOJADA) - antes))
	var lamina := maqueta.find_child("EstadosSobreEmpedrado", true, false) as MeshInstance3D
	var mat: ShaderMaterial = lamina.material_override as ShaderMaterial if lamina != null else null
	_ok("6 la lámina de estados está puesta y lee el estado del suelo",
		lamina != null and lamina.visible and lamina.mesh.get_faces().size() > 0 and mat.get_shader_parameter("estado_juego") != null)

	# Terra Fina es de antes del Canouro: sin el Brazal en la mochila no se ve en el antebrazo ni hay guardia; con él, sí.
	var pieza := (jugador.get("pj") as Node3D).call("pieza_equipo", Equipo3D.BRAZAL_ID) as Node3D
	_ok("7 el modelo de Mid tiene la pieza del Brazal", pieza != null)
	if pieza != null:
		await avanzar(5)
		_ok("7 sin el Brazal en la mochila no se ve en el antebrazo ni hay guardia", not pieza.visible and not jugador.guardia._activa())
		Input.action_press("guardia")
		await avanzar_s(0.5)
		_ok("7 sin el Brazal la guardia no sube", not jugador.guardia.levantada)
		Input.action_release("guardia")
		Estado.i().agregar(Guardia.ID_OBJETO_BRAZAL, 1)
		await avanzar(5)
		_ok("7 con el Brazal en la mochila se ve y hay guardia", pieza.visible and jugador.guardia._activa())


func _poner(x: float, z: float) -> void:
	var p: Vector3 = maqueta.call("punto_maqueta", x, z)
	(jugador.get("pj") as Node3D).position = p
	jugador.position = p


## Posición de la jugadora en coordenadas (x, z) de la maqueta.
func _en_maqueta() -> Vector2:
	var cero: Vector3 = maqueta.call("punto_maqueta", 0.0, 0.0)
	var uno: Vector3 = maqueta.call("punto_maqueta", 1.0, 0.0)
	var k := uno.x - cero.x
	return Vector2((jugador.position.x - cero.x) / k, (jugador.position.z - cero.z) / k)


func _alcance(inicio: Vector2i) -> Dictionary:
	var visitadas: Dictionary = {inicio: true}
	var cola: Array[Vector2i] = [inicio]
	var i := 0
	while i < cola.size():
		var celda := cola[i]
		i += 1
		for paso: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var vecina := celda + paso
			if visitadas.has(vecina) or not Terreno3D.pisable(vecina, 0, false, 0, false):
				continue
			visitadas[vecina] = true
			cola.append(vecina)
	return visitadas
