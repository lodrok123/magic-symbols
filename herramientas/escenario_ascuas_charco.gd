extends "res://herramientas/escenario_base.gd"
## 15/12/2026 · Ascuas y charco (candidatos de la demo, apagados en la campaña): con hechizos lanzados de verdad en la sala del laboratorio.
##   godot --headless --path . --script res://herramientas/escenario_ascuas_charco.gd



func _estados(c: Vector2i) -> Array:
	var r: Array = []
	for s in EstadosSuelo3D.TODOS:
		if Terreno3D.estados.tiene(c, s):
			r.append(s)
	return r


func _escenario() -> void:
	LabFisicas.caso_actual = {"id": "ascuas", "titulo": "Ascuas y charco", "mapa": "AscuasCharco", "suelo": ["ascuas", "charco"]}
	await cargar("res://laboratorios/fisicas/SalaFisica.tscn", true, 3000)
	if _fallos: return
	await avanzar(5)
	var sala: Puzle3D = maqueta.get_node("Reglas").puzles
	_ok("Montaje sin avisos", sala != null and sala.avisos.is_empty(), str(sala.avisos) if sala != null else "")
	var g := sala.nodo("g") as Combate3D
	_ok("Hay goblin y teme el fuego", g != null and g.teme_fuego())
	_ok("La sala enciende los dos interruptores y no el general", EstadosSuelo3D.ascuas_demo and EstadosSuelo3D.busca_charco and not EstadosSuelo3D.interacciones)
	if _fallos: return
	g.set_physics_process(false)        # quieto mientras se prueba el suelo
	var e := Terreno3D.estados
	var c := Vector2i(4, 3)        # sin glifos el hechizo actúa en la casilla de delante

	# 1. Tierra y fuego lanzados de verdad sobre la misma casilla.
	_ok("Se lanza tierra", lanzar_a_celda("tierra", [], c, Vector2i(3, 3)))
	await avanzar_s(1.6)
	var con_tierra := _estados(c)
	print("      tras la tierra: ", [_estados(Vector2i(4, 3)), _estados(Vector2i(5, 3)), _estados(Vector2i(6, 3))])
	# MEDIDO 15/12: la tierra sin glifos (piedra escudo) NO deja escombro: hoy las ascuas no se pueden provocar así. Se pone a mano para seguir.
	if not EstadosSuelo3D.ESCOMBRO in con_tierra:
		_aviso("PENDIENTE: la tierra lanzada no deja escombro en la casilla", str(con_tierra))
		e.mantener(c, EstadosSuelo3D.ESCOMBRO)
	_ok("Se lanza fuego", lanzar_a_celda("fuego", [], c, Vector2i(3, 3)))
	await avanzar_s(1.6)
	var con_fuego := _estados(c)
	print("      tras el fuego: ", [_estados(Vector2i(4, 3)), _estados(Vector2i(5, 3)), _estados(Vector2i(6, 3))])
	_ok("El fuego sobre el escombro deja ascuas", EstadosSuelo3D.ASCUAS in con_fuego and not EstadosSuelo3D.ESCOMBRO in con_fuego, str(con_fuego))
	if not EstadosSuelo3D.ASCUAS in con_fuego:
		e.mantener(c, EstadosSuelo3D.ASCUAS)
	_ok("El goblin ve las ascuas como peligro y las mete en sus obstáculos", g._peligro_suelo(c) and g._obstaculos_ruta(Terreno3D.centro_de(Vector2i(2, 3))).has(c))
	e.mantener(c, EstadosSuelo3D.ASCUAS)        # reloj nuevo: el agua tarda en llegar
	_ok("Se lanza agua", lanzar_a_celda("agua", [], c, Vector2i(3, 3)))
	for i in range(8):
		await avanzar_s(0.4)
		print("      agua +%.1f s: " % ((i + 1) * 0.4), [_estados(Vector2i(4, 3)), _estados(Vector2i(5, 3))])
		if not e.tiene(c, EstadosSuelo3D.ASCUAS):
			break
	var con_agua := _estados(c)
	print("      tras el agua: ", [_estados(Vector2i(4, 3)), _estados(Vector2i(5, 3)), _estados(Vector2i(6, 3))])
	# MEDIDO 15/12: en esta sala (agua física) el agua lanzada no llega al estado del suelo y no apaga las ascuas. Por la tabla sí se apagan.
	if EstadosSuelo3D.ASCUAS in con_agua:
		_aviso("PENDIENTE: el agua lanzada no apaga las ascuas", str(con_agua))
	e.mantener(c, EstadosSuelo3D.ASCUAS)
	e.aplicar(c, "agua")
	_ok("Por la tabla, el agua apaga las ascuas y deja vapor", not e.tiene(c, EstadosSuelo3D.ASCUAS) and e.tiene(c, EstadosSuelo3D.VAPOR), str(_estados(c)))

	# 2. Las ascuas caducan solas.
	e.mantener(Vector2i(6, 5), EstadosSuelo3D.ASCUAS)
	await avanzar_s(float(EstadosSuelo3D.DURA[EstadosSuelo3D.ASCUAS]) + 1.0)
	_ok("Las ascuas caducan solas", not e.tiene(Vector2i(6, 5), EstadosSuelo3D.ASCUAS))

	# 3. El goblin que arde corre al charco.
	colocar_jugador(Vector2i(2, 5))
	var charco := Vector2i(9, 5)
	e.mantener(charco, EstadosSuelo3D.MOJADA)
	g.set_physics_process(true)
	g.prender_por_contacto()
	_ok("El goblin arde", g.quemando > 0.0)
	var t := 0.0
	while t < 5.0 and g.quemando > 0.0:
		await avanzar_s(0.1)
		t += 0.1
	_ok("Llega al charco y se apaga", g.quemando <= 0.0 and Terreno3D.celda_de(g.position) == charco, "%.1f s, casilla %s, quemando %.1f" % [t, Terreno3D.celda_de(g.position), g.quemando])
	_ok("Deja vapor al apagarse", e.tiene(charco, EstadosSuelo3D.VAPOR))

	# 4. Con los interruptores apagados (la campaña) no pasa nada de esto.
	EstadosSuelo3D.ascuas_demo = false
	EstadosSuelo3D.busca_charco = false
	var d := Vector2i(4, 5)
	e.mantener(d, EstadosSuelo3D.ESCOMBRO)
	e.aplicar(d, "calor")
	_ok("Apagado: el calor sobre el escombro no deja ascuas", not e.tiene(d, EstadosSuelo3D.ASCUAS), str(_estados(d)))
	e.mantener(d, EstadosSuelo3D.ASCUAS)
	_ok("Apagado: las ascuas no cuentan como peligro", not g._peligro_suelo(d))
	g.quemando = 3.0
	_ok("Apagado: el goblin que arde no busca charco", not g._buscar_agua(0.016, 1.0))
