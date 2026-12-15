extends "res://herramientas/escenario_base.gd"

const AGUA := preload("res://nucleo/water_rune.tres")
const FUEGO := preload("res://nucleo/fire_rune.tres")
var atraques := 0

func _escenario() -> void:
	var anterior := CoberturaVapor.activa
	await cargar("res://laboratorios/Embarcadero.tscn", true, 3000)
	if _fallos: return
	await avanzar(5)
	var lab = maqueta.get_node("Reglas")
	var b: Balsa3D = lab.balsa
	var cuenco: Reactivo3D
	var arquero: Combate3D
	for n in get_nodes_in_group("reactivo3d"):
		if n is Reactivo3D and n.tipo == "cuenco":
			cuenco = n
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and n.arquero:
			arquero = n
	_ok("Actores de la segunda prueba", b != null and cuenco != null and arquero != null)
	if _fallos: return
	arquero.quieto = true
	colocar_jugador(Vector2i(6,2))
	for ronda in range(2):
		_ok("Cuenco lleno al inicio del ciclo %d" % (ronda + 1), cuenco.spell_reacts(FUEGO))
		cuenco.on_spell_hit(FUEGO)
		await avanzar_s(0.35)
		_ok("El cuenco vacío rechaza más calor", not cuenco.spell_reacts(FUEGO))
		_ok("Nube entre los personajes", not arquero._ve(20) and arquero.motivo_no_ve == "vapor_intermedio")
		var t := reloj.t
		while Terreno3D.estados.hay_vapor(cuenco.celda) and reloj.t - t < 15:
			await avanzar(2)
		_ok("La visión se recupera sin vapor", arquero._ve(20), arquero.motivo_no_ve)
		cuenco.on_spell_hit(AGUA)
		await avanzar_s(0.4)
	_ok("Recarga tras dos ciclos", cuenco.spell_reacts(FUEGO))
	var sim := Terreno3D.agua_sim
	b.atraca.connect(func(): atraques += 1)
	var origen := b.celda_actual()
	var siguiente := b.ruta[1]
	sim.llenar_casilla(origen, Terreno3D.y_pies(origen) + 0.7)
	b._physics_process(0.016)
	_ok("Sin agua delante queda varada", b.flota and b.varada and b.indice == 0)
	for c in b.ruta:
		sim.llenar_casilla(c, Terreno3D.y_pies(c) + 0.7)
	sim.helar_casilla(siguiente, true)
	b._physics_process(0.016)
	_ok("El hielo de la casilla siguiente también bloquea", b.bloqueada_por_hielo and b.velocidad_actual == 0.0)
	sim.helar_casilla(siguiente, false)
	b._physics_process(0.016)
	b.soplar(Vector3.LEFT, Lanzador3D.FUERZA_EMPUJE)
	b._physics_process(0.016)
	_ok("El viento contrario frena sin invertir el rumbo", b.velocidad_actual > 0 and b.velocidad_actual < b.vel)
	for paso in range(2400):
		if b.atracada: break
		b._physics_process(1.0 / 60.0)
	_ok("Un atraque y cofre en el muelle", atraques == 1 and b.cofre.celda == b.ruta.back() and b.cofre.call("sellado_cumplido"))
	sim.llenar_casilla(b.celda_actual(), -100.0)
	b._physics_process(0.1)
	_ok("El vaciado conserva el atraque", not b.flota and b.atracada and b.cofre.call("sellado_cumplido"))
	sim.llenar_casilla(b.celda_actual(), Terreno3D.y_pies(b.celda_actual()) + 0.7)
	b._physics_process(0.1)
	_ok("Rellenar no duplica el atraque", b.flota and atraques == 1)
	lab.free()
	_ok("Cobertura restaurada", CoberturaVapor.activa == anterior)
