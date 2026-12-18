extends "res://herramientas/escenario_base.gd"
## 15/12 (pruebas de física): circuitos de placas (`salida=`, `minimo=`, `memoria=`, `demora=`) y placa que pisan los goblins (`goblins=si`).
##   godot --headless --path . --script res://herramientas/prueba_logica_sala.gd

const Logica = preload("res://objetos/mecanismos/logica_sala.gd")
const PLACA := Vector2i(11, 33)


func centro(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _escenario() -> void:
	var memoria := Logica.new(["a", "b"], 1, true)
	memoria.poner("b", true)
	memoria.poner("b", false)
	_ok("OR con memoria", memoria.activo)
	memoria.reiniciar()
	_ok("reinicio", not memoria.activo)
	var todas := Logica.new(["a", "b", "c"], 3)
	todas.poner("a", true)
	todas.poner("b", true)
	_ok("AND: faltando una no abre", not todas.activo)
	todas.poner("c", true)
	_ok("AND: con todas abre", todas.activo)
	todas.poner("a", false)
	_ok("AND sin demora cierra al soltar", not todas.activo)

	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE, false)
	await avanzar(20)
	colocar_jugador(Vector2i(2, 21))
	# Cauce temporal de la prueba. El mapa en disco queda intacto.
	Terreno3D.poner_letra(Vector2i(12, 32), "c")
	var sala := Puzle3D.new()
	maqueta.add_child(sala)
	sala.iniciar(maqueta, "Circuito", """; pieza placa pulsador 11 33 modo=presencia goblins=si salida=dique
; pieza sello pulsador 10 32 modo=magia salida=dique
; pieza dique compuerta 12 32 minimo=2 demora=1""")
	_ok("la plantilla monta el circuito sin avisos", sala._circuitos.size() == 1 and sala.avisos.is_empty(), str(sala.avisos))
	if sala._circuitos.is_empty():
		return
	var placa := sala.nodo("placa") as Pulsador3D
	var sello := sala.nodo("sello") as Pulsador3D
	var puerta := sala.nodo("dique") as Compuerta3D
	var logica: Logica = sala._circuitos[0]
	_ok("la placa acepta goblins", placa.acepta_goblins and not sello.acepta_goblins)
	_ok("empieza cerrada", not puerta.abierta and not placa.activo)

	var p := centro(PLACA)
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], p)
	var g := Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.altura = 0.85
	g.quieto = true
	g.position = p
	g.casa = p
	for i in 60:
		await avanzar(1)
		if placa.activo:
			break
	_ok("un goblin en la casilla pisa la placa", placa.activo)
	_ok("con una de dos no abre", not puerta.abierta)
	sello.pulsar()
	_ok("dos entradas abren", puerta.abierta)
	sello._rearmar()
	logica.avanzar(0.6)
	_ok("cierre diferido", puerta.abierta)
	sello.pulsar()
	logica.avanzar(1.0)
	_ok("reactivar cancela el cierre", puerta.abierta)
	g.position = centro(Vector2i(8, 33))
	for i in 120:
		await avanzar(1)
		if not placa.activo:
			break
	_ok("al irse el goblin la placa se suelta", not placa.activo)
	await avanzar_s(1.3)
	_ok("pasada la demora, cierra", not puerta.abierta)

	var mala := Puzle3D.new()
	maqueta.add_child(mala)
	mala.iniciar(maqueta, "CircuitoMalo", """; pieza a pulsador 11 31 modo=magia salida=nadie""")
	_ok("salida sin compuerta avisa", mala._circuitos.is_empty() and not mala.avisos.is_empty())
