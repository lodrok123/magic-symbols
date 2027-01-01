extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · LOS GLIFOS DE LA CUEVA Y SUS DOS SALAS DEDICADAS (Pablo: «entras a la cueva de terrafina con flecha y consigues haz y muro en la cueva en dos salas dedicadas. Cuando llegas al
## xiganton tienes los 3 glifos»). La cueva de la ruta de verdad, sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_glifos_cueva.gd
## Comprueba: se entra solo con fuego y flecha; de cada sala no se sale sin su glifo y con él sí; el tintero da el haz y el cofre, el muro; arrimada a la pared, el muro de dos rayas sale hacia el
## lado libre; el cofre del barril ya no da glifo; y al llegar a la arena se tienen los tres. (El 27/12 hubo en GitHub otra con este nombre, para los dos cofres: esta la sustituye.) Acaba con «FALLOS: n».

const NIVEL: String = "Cueva_Terrafina"

var pz: Puzle3D


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	await cargar(Niveles.escena_de(NIVEL), true)
	if maqueta == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()                            # se prueban los puzles, no los combates
	await avanzar(30)
	pz = maqueta.get_node("Puzles") as Puzle3D
	_ok("0 el nivel monta sus piezas sin avisos", pz.avisos.is_empty(), str(pz.avisos))
	_ok("1 se entra solo con fuego y flecha", Array(Repertoire.active_elements()) == ["fuego"] and Array(Repertoire.active_sigils()) == ["flecha"],
		"%s %s" % [str(Repertoire.active_elements()), str(Repertoire.active_sigils())])
	# 2 · la sala del haz
	var en_haz := Vector2i(37, 30)
	_ok("2 las dos raíces cierran la salida de la sala del haz", _cerradas([Vector2i(38, 30), Vector2i(39, 30)]) and not _alcance(en_haz).has(Vector2i(40, 30)))
	await _tiro(["flecha"], en_haz, Vector3.RIGHT)
	await avanzar_s(0.4)
	await _tiro(["flecha"], en_haz, Vector3.RIGHT)
	await avanzar_s(7.0)
	_ok("2 dos flechas seguidas no la abren: rebrotan", _cerradas([Vector2i(38, 30), Vector2i(39, 30)]))
	var tintero: TinteroSavia3D = pz.nodo("haz_tintero") as TinteroSavia3D
	_ok("2 el tintero está al lado de donde se pisa y todavía no se tiene el haz", tintero != null and _alcance(en_haz).has(Vector2i(37, 31)) and not Repertoire.sigil_active("haz"))
	colocar_jugador(Vector2i(37, 31))
	await avanzar(10)
	_ok("2 el tintero se usa", tintero.usar())
	for _i in 300:
		if tintero.secuencia != null:
			break
		await avanzar(1)
	await _ceremonia(tintero.secuencia, "2", "haz")
	_ok("2 y todavía no se tiene el muro", not Repertoire.sigil_active("muro"))
	await _tiro(["linea_x"], en_haz, Vector3.RIGHT)      # `linea_x` es el trazo del haz
	await avanzar_s(6.0)
	_ok("2 el haz abre la salida", _alcance(en_haz).has(Vector2i(40, 30)))
	var barril: Puzle3D.CofrePuzle = pz.nodo("cats8_cofre") as Puzle3D.CofrePuzle
	_ok("3 el cofre del barril ya no da glifo", barril != null and barril.glifo == "")
	# 4 · la sala del muro
	var raices: Array = [Vector2i(69, 7), Vector2i(69, 8)]
	var en_muro := Vector2i(68, 8)
	_ok("4 las dos raíces cierran la boca de la arena", _cerradas(raices) and not _alcance(en_muro).has(Vector2i(70, 8)) and not _alcance(en_muro).has(Vector2i(70, 7)))
	await _tiro(["linea_x"], Vector2i(68, 8), Vector3.RIGHT)
	await avanzar_s(0.4)
	await _tiro(["linea_x"], Vector2i(68, 7), Vector3.RIGHT)
	await avanzar_s(7.0)
	_ok("4 dos haces seguidos no la abren: rebrotan", _cerradas(raices))
	var c_muro: Puzle3D.CofrePuzle = pz.nodo("cofre_m1") as Puzle3D.CofrePuzle
	_ok("4 el cofre de la sala da el muro y se llega a él", c_muro != null and c_muro.glifo == "muro" and _alcance(en_muro).has(c_muro.celda + Vector2i(0, 1)))
	colocar_jugador(c_muro.celda + Vector2i(0, 1))
	await avanzar(10)
	_ok("4 el cofre se abre", c_muro.abrir())
	await _ceremonia(c_muro.secuencia, "4", "muro")
	# la regla del 28/12: arrimada a cualquiera de las dos paredes, las casillas son las dos raíces
	var h: Dictionary = {"x": Sigils.RADIO_BASE_V2 + Sigils.PASO_ANCHO_V2 + Sigils.PASO_LUEGO_V2, "z": 0.1}
	for caso in [["arrimada a la pared norte", Vector2(68.5, 7.15)], ["arrimada a la pared sur", Vector2(68.5, 8.85)], ["en medio, un poco al norte", Vector2(68.5, 7.9)], ["en medio, un poco al sur", Vector2(68.5, 8.1)]]:
		var o: Vector2 = caso[1]
		var cs: Array = Lanzador3D.GeometriaV2._celdas_muro_rejilla(h["x"], h["z"], 1.0, o, Vector2.RIGHT, Vector2i(o.floor()))
		cs.sort()
		_ok("4 el muro de dos rayas, %s, cubre las dos raíces" % caso[0], cs == raices, str(cs))
	_ok("4 caben los dos glifos del muro en la página", Grimorio.huecos_abiertos() == 2)
	await _tiro(["linea_z", "linea_z"], Vector2i(68, 7), Vector3.RIGHT, -0.35)      # `linea_z` es el trazo del muro; arrimada a la pared norte, el caso que antes fallaba
	await avanzar_s(6.0)
	_ok("4 el muro de fuego de dos rayas, arrimada a la pared, abre la boca", not Terreno3D.bloqueada(raices[0]) and not Terreno3D.bloqueada(raices[1]))
	# 5 · al llegar al Xigantón
	_ok("5 se llega a la arena con los tres glifos y ninguno más", _igual(Repertoire.active_sigils(), ["flecha", "haz", "muro"]) and _alcance(en_muro).has(Vector2i(72, 8)), str(Repertoire.active_sigils()))
	_ok("5 los dos quedan ganados para la partida", Flags.i().tiene(Puzle3D.FLAG_GLIFO_GANADO + "haz") and Flags.i().tiene(Puzle3D.FLAG_GLIFO_GANADO + "muro"))
	Flags.nuevo()
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + NIVEL)
	_ok("6 una partida nueva vuelve a empezar solo con la flecha", Array(Repertoire.active_sigils()) == ["flecha"], str(Repertoire.active_sigils()))
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "Bosque01Prototipo01")
	_ok("6 el Bosque 01 abierto suelto trae haz y muro", Repertoire.sigil_active("haz") and Repertoire.sigil_active("muro"), str(Repertoire.active_sigils()))


## Lanza desde `c`, `dz` casillas movida hacia el sur dentro de ella.
func _tiro(glifos: Array, c: Vector2i, dir: Vector3, dz: float = 0.0) -> void:
	colocar_jugador(c)
	var pj: Node3D = jugador.get("pj") as Node3D
	var mueve := Vector3(0.0, 0.0, dz * Terreno3D.casilla)
	if pj != null:
		pj.position += mueve
	jugador.position += mueve
	_ok("  sale fuego + %s desde %s" % [str(glifos), str(c)], lanzar("fuego", glifos, dir))
	await avanzar(1)


func _cerradas(celdas: Array) -> bool:
	return celdas.all(func(c: Vector2i) -> bool: return Terreno3D.bloqueada(c))


func _alcance(desde: Vector2i) -> Dictionary:
	var vistas: Dictionary = {desde: true}
	var cola: Array[Vector2i] = [desde]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var q: Vector2i = c + d
			if not vistas.has(q) and Terreno3D.en_mapa(q) and not Terreno3D.bloqueada(q):
				vistas[q] = true
				cola.append(q)
	return vistas


## Espera a que acabe la ceremonia que entrega un glifo, pulsando cuando lo pide.
func _ceremonia(s: CeremoniaCofre3D, n: String, glifo: String) -> void:
	_ok("%s con su ceremonia" % n, s != null)
	if s == null:
		return
	for _i in 1200:
		if s.esperando_input:
			break
		await avanzar(1)
	for _i in 600:
		if s.hecha:
			break
		s._pulsar_continuar()
		await avanzar(1)
	await avanzar(10)
	_ok("%s se gana el glifo %s" % [n, glifo], s.hecha and Repertoire.sigil_active(glifo), str(Repertoire.active_sigils()))


func _igual(x: PackedStringArray, y: Array) -> bool:
	var p: Array = Array(x)
	p.sort()
	y.sort()
	return p == y