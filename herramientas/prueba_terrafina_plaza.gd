extends "res://herramientas/escenario_base.gd"
## La plaza alta de la Mourindade (escenas/PrototipoTerraFinaPlaza.tscn): se cruza por el puente, no se atraviesan fachadas,
## barandas ni borde sur, cuelgan las dos escenas exportadas, va a 1/2,2 y no se lanzan hechizos (es ciudad).
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_plaza
## No escribe en la partida de Pablo: la carpeta de guardado se desvía.

const ESCENA := "res://escenas/PrototipoTerraFinaPlaza.tscn"
const INICIO := Vector2i(4, 4)
const SinHechizos := preload("res://herramientas/sin_hechizos_comun.gd")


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
	for c: Vector2i in [Vector2i(2, 4), Vector2i(5, 5), Vector2i(6, 5), Vector2i(7, 5), Vector2i(10, 4), Vector2i(10, 6)]:
		_ok("2 por casillas se llega a %s" % c, alcance.has(c))
	var cerradas: Array[Vector2i] = []
	for x in range(2, 11):
		cerradas.append(Vector2i(x, 3))      # al norte de las fachadas
	cerradas.append_array([Vector2i(6, 4), Vector2i(6, 6), Vector2i(6, 7), Vector2i(4, 7)])
	var coladas: Array[Vector2i] = []
	for c in cerradas:
		if alcance.has(c) or Terreno3D.pisable(c, 0, false, 0, false):
			coladas.append(c)
	_ok("3 fuera del empedrado y barranco no se pisan", coladas.is_empty(), str(coladas))

	# La escala, contra cifras escritas aquí: el empedrado tiene 41,4 m de ancho, 18,82 u a 1/2,2 (25,09 a 1/1,65).
	var ancho: float = ((maqueta.call("punto_maqueta", 20.7, 0.0) as Vector3) - (maqueta.call("punto_maqueta", -20.7, 0.0) as Vector3)).x
	var escala := (maqueta.find_child("Mourindade", true, false) as Node3D).global_transform.basis.get_scale()
	_ok("3 la plaza va a 1/2,2 (±2 %) y sin deformar", absf(ancho - 41.4 / 2.2) < 0.02 * 41.4 / 2.2 and absf(escala.x - 1.0 / 2.2) < 0.01 and absf(escala.x - escala.y) < 0.001 and absf(escala.x - escala.z) < 0.001,
		"%.2f u, escala %s" % [ancho, escala])

	# Andando de verdad, con las teclas.
	# Se empieza lejos de la puerta: un paso al norte desde el inicio ya entra en la casa.
	colocar_jugador(Vector2i(4, 5))
	await avanzar(5)
	var cruza := await mover_hacia(Vector2i(8, 5), 30.0, 0.5)
	_ok("4 cruza el puente andando", cruza and _en_maqueta().x > 3.66, str(_en_maqueta()))
	colocar_jugador(Vector2i(5, 5))
	await mover_hacia(Vector2i(6, 5), 8.0, 0.4)
	var altura := Terreno3D.perfil_relieve.call(jugador.position) as float
	_ok("4 en el puente pisa las losas, no la altura de la plaza", altura < -0.05, "%.2f u en %s" % [altura, _en_maqueta()])

	# Llega a 0,15 u o menos de cada borde y no lo pasa. Cifras de la maqueta: barandas a ±3,66 m, fachadas z = -10,9, borde sur -1,35,
	# extremos ±20,7 y pretiles a -6,95 y -3,05. `hueco` es lo que queda hasta el borde, en u (negativo = lo ha pasado).
	for z: float in [-9.0, -2.2]:
		await _llega("baranda del río, lado este (z %.1f)" % z, Vector2(6.0, z), Vector2(0.0, z), func(p: Vector2) -> float: return (p.x - 3.66) / 2.2)
		await _llega("baranda del río, lado oeste (z %.1f)" % z, Vector2(-6.0, z), Vector2(0.0, z), func(p: Vector2) -> float: return (-3.66 - p.x) / 2.2)
	for x: float in [-6.0, 8.5, 12.0]:      # en x = 6 está el marco de la subida al valle: ahí se viaja
		await _llega("fachada norte (x %.0f)" % x, Vector2(x, -9.0), Vector2(x, -14.0), func(p: Vector2) -> float: return (p.y + 10.9) / 2.2)
		await _llega("borde sur (x %.0f)" % x, Vector2(x, -2.5), Vector2(x, 1.5), func(p: Vector2) -> float: return (-1.35 - p.y) / 2.2)
	for lado: float in [-1.0, 1.0]:
		await _llega("extremo %s" % ("este" if lado > 0.0 else "oeste"), Vector2(lado * 18.0, -4.0), Vector2(lado * 24.0, -4.0), func(p: Vector2) -> float: return (20.7 - absf(p.x)) / 2.2)
	await _llega("pretil norte del puente", Vector2(0.0, -5.0), Vector2(0.0, -9.0), func(p: Vector2) -> float: return (p.y + 6.95) / 2.2)
	await _llega("pretil sur del puente", Vector2(0.0, -5.0), Vector2(0.0, -1.0), func(p: Vector2) -> float: return (-3.05 - p.y) / 2.2)

	# En la ciudad no se lanzan hechizos.
	colocar_jugador(Vector2i(4, 5))
	await avanzar(10)
	await SinHechizos.comprobar(self)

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


func _llega(nombre: String, desde: Vector2, hacia: Vector2, hueco: Callable) -> void:
	_poner(desde.x, desde.y)
	await avanzar(5)
	await _andar(hacia.x, hacia.y, 7.0)
	var queda: float = hueco.call(_en_maqueta())
	_ok("5 llega a %s y no pasa" % nombre, queda >= -0.005 and queda <= 0.15, "queda %.3f u en %s" % [queda, _en_maqueta()])


## Anda con las teclas hacia un punto de la maqueta (cámara mirando al norte), hasta llegar o agotar `max_s`.
func _andar(x: float, z: float, max_s: float) -> void:
	var inicio: float = reloj.t
	while reloj.t - inicio < max_s and not Niveles.en_curso:
		var d := Vector2(x, z) - _en_maqueta()
		if d.length() < 0.25:
			break
		_tecla(KEY_W, d.y < -0.15)
		_tecla(KEY_S, d.y > 0.15)
		_tecla(KEY_A, d.x < -0.15)
		_tecla(KEY_D, d.x > 0.15)
		await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	await avanzar(2)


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
