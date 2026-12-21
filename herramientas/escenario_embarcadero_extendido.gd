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
	# 20/12: era inestable en la batería de física (15/12, a 15 fps y con perfil nuevo): el arquero disparaba ya durante el velo de precalentado de `cargar`,
	# que dura en reloj de PARED, y a veces mataba a la jugadora antes de llegar aquí (diario de la prueba fallida: 9 flechas y «muerte» en 1,3 s). Al
	# reaparecer vuelve a su punto de inicio y la nube ya no queda entre los dos: fallaba «Nube entre los personajes» de la primera ronda. Se espera a
	# que esté viva (condición, con tope) antes de colocarla; `quieto` (arriba) evita flechas nuevas.
	var t_viva: float = await _esperar_hasta(func() -> bool: return not jugador.muerto, 20.0)
	_ok("La jugadora está viva al empezar", t_viva >= 0.0, "sigue muerta tras 20 s de espera" if t_viva < 0.0 else "%.2f s de espera" % t_viva)
	colocar_jugador(Vector2i(6,2))
	for ronda in range(2):
		_ok("Cuenco lleno al inicio del ciclo %d" % (ronda + 1), cuenco.spell_reacts(FUEGO))
		cuenco.on_spell_hit(FUEGO)
		# 20/12: antes, 0,35 s fijos; ahora se espera a que la nube quede ENTRE los dos (tope de 5 s y se dice cuánto tardó).
		var t_nube: float = await _esperar_hasta(func() -> bool: return CoberturaVapor.oculta(arquero.position, jugador.global_position), 5.0)
		print("      ronda %d: la nube tapa la línea de tiro tras %s" % [ronda + 1, "%.2f s" % t_nube if t_nube >= 0.0 else "NADA: 5 s sin nube entre los dos"])
		_ok("El cuenco vacío rechaza más calor", not cuenco.spell_reacts(FUEGO))
		_ok("Nube entre los personajes", not arquero._ve(20) and arquero.motivo_no_ve == "vapor_intermedio", "motivo «%s», jugadora en %s" % [arquero.motivo_no_ve, str(celda_jugador())])
		var t := reloj.t
		while Terreno3D.estados.hay_vapor(cuenco.celda) and reloj.t - t < 15:
			await avanzar(2)
		_ok("La visión se recupera sin vapor", arquero._ve(20), arquero.motivo_no_ve)
		cuenco.on_spell_hit(AGUA)
		# 20/12: antes, 0,4 s fijos; ahora se espera a que el cuenco vuelva a aceptar fuego (tope de 5 s; si no, lo dice la comprobación siguiente).
		var t_recarga: float = await _esperar_hasta(func() -> bool: return cuenco.spell_reacts(FUEGO), 5.0)
		print("      ronda %d: el cuenco se recarga tras %s" % [ronda + 1, "%.2f s" % t_recarga if t_recarga >= 0.0 else "NADA: 5 s sin recargarse"])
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


## Avanza fotogramas hasta que `condicion` se cumple o pasan `tope_s` segundos de simulación. Devuelve lo que tardó, o -1 si se agotó el tope.
func _esperar_hasta(condicion: Callable, tope_s: float) -> float:
	var inicio: float = reloj.t
	while not bool(condicion.call()):
		if reloj.t - inicio >= tope_s:
			return -1.0
		await process_frame
	return reloj.t - inicio
