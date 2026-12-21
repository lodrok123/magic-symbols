extends "res://herramientas/escenario_base.gd"
## --headless --fixed-fps 30 --script res://herramientas/prueba_haz_puzles_02.gd
var pz: Puzle3D

func _mover(id: String, dir: Vector2i, veces: int) -> void:
	var r = pz.nodo(id)
	for i in range(veces):
		colocar_jugador(r.celda - dir)
		await avanzar(3)
		var salio: bool = r.empujar(dir, true)
		_ok("Empuje %s %d" % [id, i+1], salio, str(r.celda))
		if not salio:
			return
		for t in range(220):
			await process_frame
			if not r.moviendo:
				break
		await avanzar(4)

func _fuego(c: Vector2i, dir: Vector3) -> void:
	colocar_jugador(c)
	await avanzar(5)
	_ok("Haz de fuego desde %s" % c, await lanzar("fuego", ["linea_x"], dir))
	await avanzar_s(2.0)

func _escenario() -> void:
	kit_de_pruebas = false
	await cargar("res://escenas/PruebaBosqueProto02.tscn", true)
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()
	await avanzar(6)
	pz = maqueta.get_node("Puzles")
	_ok("La vagoneta no sale de la vía y el cofre está oculto", not pz.nodo("cat12_vag").puede_moverse(Vector2i.RIGHT) and pz.nodo("cat12_cofre").es_oculto)
	await _mover("cat12_vag", Vector2i.UP, 2)
	await _mover("cat12_vag", Vector2i.LEFT, 3)
	_ok("La vagoneta activa la placa y muestra el cofre", pz.nodo("cat12_placa").activo and not pz.nodo("cat12_cofre").es_oculto)
	_ok("El seto impide el paso de la roca", not pz.nodo("cat6_roca").puede_moverse(Vector2i.RIGHT) and pz.nodo("cat6_cofre").es_oculto)
	await _fuego(Vector2i(50,25), Vector3.BACK)
	for intento in range(50):
		if pz.nodo("cat6_roca").puede_moverse(Vector2i.RIGHT):
			break
		await avanzar_s(0.5)
	_ok("Tras el fuego se libera el paso sin resolver la placa", pz.nodo("cat6_roca").puede_moverse(Vector2i.RIGHT) and not pz.nodo("cat6_placa").activo)
	await _mover("cat6_roca", Vector2i.RIGHT, 2)
	_ok("La roca activa la placa y revela el premio", pz.nodo("cat6_placa").activo and not pz.nodo("cat6_cofre").es_oculto)
	# 21/12: peso_y_brasero (cat13) y rocas_dos_placas (cat5) ya no están en el mapa (criba de puzles de Pablo).
