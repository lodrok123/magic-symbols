extends "res://herramientas/escenario_base.gd"
## Salas del haz del prototipo de Terra Fina.
## 16/12/2026 · segundo playtest: «en la sala del haz no es posible pasar por las raíces» y «en la sala central el alcance no llega».
## 17/12/2026 · tercer playtest: «la línea no cubre todo» (no encontró el haz sostenido) y «he hecho trampa con flecha» (encendió el brasero de la puerta
## de lleno). Ahora cada sala tiene solo DOS raíces, lo que cubre el haz recién ganado (una ᛁ, sin sostener), y los braseros son `solo_mecha=si`:
##   1 · sala del haz (cats17): el haz desde el este de las dos raíces las consume y la boca queda libre;
##   2 · sala central (cats13): el haz desde el sur de la mecha la consume y la mecha enciende el brasero de la puerta;
##   3 · una flecha a una raíz no basta: rebrota;
##   4 · una flecha de lleno al brasero de la puerta no lo enciende.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_haz_sostenido_proto.gd

const RUTA: String = "res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn"


func _raton(p: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * p
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _apuntar(dir: Vector3) -> void:
	var p: Vector3 = jugador.position + dir * 2.5 * Terreno3D.casilla
	_raton(lanzador.camara.unproject_position(Vector3(p.x, float(jugador.call("y_pies_actual")), p.z)))


func _preparar() -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("linea_x")
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.maxima = Tinta.MAXIMA_INICIAL
		lanzador.tinta.frascos = Tinta.FRASCOS_INICIALES
		lanzador.tinta.rellenar_barra()


func _haz(desde: Vector2i, dir: Vector3) -> void:
	colocar_jugador(desde)
	await avanzar(15)
	_preparar()
	_apuntar(dir)
	await avanzar(2)
	_tecla(KEY_1, true)
	await avanzar(3)
	_tecla(KEY_1, false)
	await avanzar_s(5.0)


func _consumidas(z: Puzle3D, ids: Array) -> int:
	var n: int = 0
	for id in ids:
		var r: Node = z.nodo(String(id))
		if r == null or not is_instance_valid(r) or (r as Reactivo3D).estado == Reactivo3D.EstadoObj.CONSUMIDO:
			n += 1
	return n


func _celda(z: Puzle3D, id: String) -> Vector2i:
	var r: Node = z.nodo(id)
	return r.get("celda") if r != null else Vector2i(-1, -1)


func _montar() -> Puzle3D:
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.queue_free()
		maqueta = null
		await avanzar(5)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, false, 4800)
	if maqueta == null:
		return null
	jugador.set("vida", 9999.0)
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	Repertoire.activate_all()
	return maqueta.get_node_or_null("Puzles") as Puzle3D


func _escenario() -> void:
	var raices: Array = ["cats17_raiz_1", "cats17_raiz_2"]
	var mecha: Array = ["cats13_ma3", "cats13_ma4"]
	var z: Puzle3D = await _montar()
	_ok("0 el nivel carga", z != null)
	if z == null:
		return
	_ok("0 cada sala tiene sus dos raíces", z.nodo("cats17_raiz_3") == null and z.nodo("cats13_ma1") == null and z.nodo("cats17_raiz_2") != null and z.nodo("cats13_ma4") != null)
	var r1: Vector2i = _celda(z, "cats17_raiz_1")
	var r2: Vector2i = _celda(z, "cats17_raiz_2")
	var m3: Vector2i = _celda(z, "cats13_ma3")
	var m4: Vector2i = _celda(z, "cats13_ma4")
	var bf: Node = z.nodo("cats13_bf")
	print("@@CELDAS raíces ", r1, r2, " mecha ", m3, m4, " brasero ", bf.get("celda") if bf != null else null)
	# 3 · una flecha a una raíz: rebrota
	_ok("3 sale la flecha a una raíz", lanzar_a_celda("fuego", ["flecha"], r2, r2 + Vector2i(0, 2)))
	await avanzar_s(12.0)
	_ok("3 con una flecha la raíz rebrota", _consumidas(z, raices) == 0 and Terreno3D.bloqueada(r2))
	# 4 · flecha de lleno al brasero de la puerta
	var bfc: Vector2i = bf.get("celda")
	_ok("4 sale la flecha al brasero", lanzar_a_celda("fuego", ["flecha"], bfc, bfc + Vector2i(1, 2)))
	await avanzar_s(3.0)
	_ok("4 una flecha de lleno no enciende el brasero de la puerta", not bool(bf.get("is_lit")))
	# 1 · haz en la sala del haz
	await _haz(Vector2i(maxi(r1.x, r2.x) + 1, r1.y), Vector3(-1, 0, 0))
	await avanzar_s(8.0)
	_ok("1 sala del haz: el haz consume las dos raíces (%d/2) y abre la boca" % _consumidas(z, raices), _consumidas(z, raices) == 2 and not Terreno3D.bloqueada(r2))
	# 2 · haz en la sala central
	await _haz(Vector2i(m3.x, maxi(m3.y, m4.y) + 1), Vector3(0, 0, -1))
	await avanzar_s(8.0)
	_ok("2 sala central: el haz consume la mecha (%d/2)" % _consumidas(z, mecha), _consumidas(z, mecha) == 2)
	_ok("2 la mecha enciende el brasero de la puerta", bool(bf.get("is_lit")))
