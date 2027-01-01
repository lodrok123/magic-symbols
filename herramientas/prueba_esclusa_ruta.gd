extends "res://herramientas/escenario_base.gd"

func _escenario() -> void:
	await cargar("res://escenas/PruebaBosqueProto02.tscn",true)
	if maqueta == null:
		return
	await avanzar_s(1.0)
	var pz := maqueta.get_node("Puzles") as Puzle3D
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	Repertoire.max_glifos = 0
	Repertoire.max_sigils_per_page = 3
	for g in ["raido","rebote","buscar"]:
		Repertoire.unlock_sigil(g)
		_ok("libro " + g, Repertoire.sigil_active(g))
	var umbral := pz.nodo("a_salida_2")
	_ok("perfil de salida", (umbral.get_script() == preload("res://objetos/fin_salida_demo.gd")) == HiloDemo.acaba_en(HiloDemo.FIN_FRAGA))
	colocar_jugador(Vector2i(5,25))
	for dir in [Vector3.FORWARD, Vector3(-1,0,-4),Vector3.FORWARD]:
		await _disparo(["flecha","buscar"],dir)
		if pz.nodo("fr_celosia").abierta:
			break
	print("FAROL: ",pz.nodo("fr_farol").is_lit,Flags.i().tiene("bosqueproto02.farol.paso"))
	_ok("celosía", pz.nodo("fr_celosia").abierta)
	colocar_jugador(Vector2i(22,35))
	_ok("pulso en la noria",lanzar("fuego",["raido"],Vector3.FORWARD))
	await avanzar_s(2.0)
	_ok("freno", pz.nodo("n_freno").activo and not pz.nodo("cat12_cofre").es_oculto)
	var b := pz.nodo("cat14_br") as Reactivo3D
	var puente := pz.nodo("e_puente")
	_ok("puente recogido", not puente.tendido)
	if OS.get_cmdline_user_args().has("peso"):
		colocar_jugador(Vector2i(65,66))
		var roca := pz.nodo("e_roca")
		_ok("empuje", roca.empujar(Vector2i.RIGHT, true))
		await avanzar_s(3.0)
		print("Roca: ",roca.celda)
		_ok("roca sobre placa", pz.nodo("e_pl").activo)
		_ok("alternativa sin encender farol", puente.tendido and not b.is_lit)
		return
	colocar_jugador(Vector2i(68,64))
	await avanzar_s(0.5)
	b.reiniciar_vaiven()
	for dir in [Vector3(1,0,-4),Vector3.FORWARD,Vector3(.4,0,-4)]:
		await _disparo(["flecha","rebote","buscar"],dir)
		if b.is_lit:
			break
	_ok("encendido",b.is_lit)
	_ok("puente tendido por el farol", puente.tendido)

func _disparo(glifos: Array, dir: Vector3) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for glifo in glifos:
		lanzador.place_sigil(glifo)
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = lanzador.tinta.maxima
	lanzador.cast_page(0)
	lanzador._punto_vivo = jugador.position + dir.normalized()*8
	lanzador._calcular_origen_vivo()
	lanzador._pintar_marcadores()
	lanzador._soltar()
	await avanzar_s(2.0)
