extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · LOS GLIFOS DE LA CUEVA (Pablo: «En la cueva de terrafina solo tienes flecha y fuego» y «Consigues haz y muro en la cueva jugando»). La cueva de la ruta, sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_glifos_cueva.gd
## Comprueba: se entra solo con fuego y flecha; la flecha prende el barril, cae el muro agrietado y el cofre legendario da el haz; la puerta 3 se abre con flechas y con el haz; el cofre del claro
## del tesoro da el muro, y el muro de 2 glifos sale; los dos quedan ganados, y quien se los salte los tiene al llegar al Bosque 01. Acaba con «FALLOS: n».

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
	_ok("1 se entra solo con fuego y flecha", Array(Repertoire.active_elements()) == ["fuego"] and Array(Repertoire.active_sigils()) == ["flecha"],
		"%s %s" % [str(Repertoire.active_elements()), str(Repertoire.active_sigils())])
	# 2 · el haz: barril, muro y cofre
	var muro: Node = pz.nodo("cats8_muro")
	var c_haz: Puzle3D.CofrePuzle = pz.nodo("cats8_cofre") as Puzle3D.CofrePuzle
	_ok("2 el muro agrietado tapa el cofre del haz", muro != null and not bool(muro.get("roto_ya")) and c_haz != null and c_haz.glifo == "haz" and Terreno3D.bloqueada(Vector2i(21, 23)))
	colocar_jugador(Vector2i(21, 26))
	await avanzar(5)
	_ok("2 la flecha de fuego sale", lanzar("fuego", ["flecha"], Vector3.FORWARD))
	for _i in 60:
		if bool(muro.get("roto_ya")):
			break
		await avanzar(6)
	_ok("2 el barril explota y tira el muro", bool(muro.get("roto_ya")))
	await avanzar_s(2.0)
	_ok("2 el paso al cofre queda libre", not Terreno3D.bloqueada(Vector2i(21, 23)))
	await _abrir(c_haz, "2", "haz")
	_ok("2 y todavía no se tiene el muro", not Repertoire.sigil_active("muro"))
	_ok("2 la hoja del grimorio sigue en ese cofre", c_haz.botin_dado == [{"que": "hoja_grimorio", "n": 1}], str(c_haz.botin_dado))
	# 3 · practicar el haz: enciende los dos braseros (uno por lanzamiento: un brasero de pie lo para) y abre la puerta 3; con flechas también se puede
	var a: Node = pz.nodo("cats9_luz_a")
	var b: Node = pz.nodo("cats9_luz_b")
	_ok("3 la puerta de los dos braseros está cerrada", Terreno3D.bloqueada(Vector2i(49, 25)))
	for tiro in [["flecha", Vector2i(44, 25), b], ["flecha", Vector2i(47, 27), a], ["linea_x", Vector2i(44, 25), b], ["linea_x", Vector2i(46, 25), a]]:      # `linea_x` es el trazo del haz
		var br: Node = tiro[2]
		if bool(br.get("is_lit")):
			br.call("apagar_llama")
		colocar_jugador(tiro[1])
		await avanzar(20)
		lanzar("fuego", [tiro[0]], (br as Node3D).global_position - Terreno3D.centro_de(tiro[1], 0.0))
		await avanzar_s(2.5)
		_ok("3 un tiro de %s enciende el brasero desde %s" % [tiro[0], str(tiro[1])], bool(br.get("is_lit")))
	_ok("3 con los dos encendidos se abre la puerta", not Terreno3D.bloqueada(Vector2i(49, 25)))
	# 4 · el muro: el cofre del claro del tesoro, camino de la arena
	var c_muro: Puzle3D.CofrePuzle = pz.nodo("cofre_m1") as Puzle3D.CofrePuzle
	_ok("4 el cofre del claro del tesoro es el del muro", c_muro != null and c_muro.glifo == "muro")
	await _abrir(c_muro, "4", "muro")
	colocar_jugador(Vector2i(65, 10))
	await avanzar(5)
	_ok("4 el muro de 2 glifos cabe en la página y sale", Grimorio.huecos_abiertos() == 2 and lanzar("fuego", ["linea_z", "linea_z"], Vector3.RIGHT))      # `linea_z` es el trazo del muro
	# 5 · al salir
	_ok("5 en la cueva no ha aparecido ningún otro glifo", _igual(Repertoire.active_sigils(), ["flecha", "haz", "muro"]), str(Repertoire.active_sigils()))
	_ok("5 los dos quedan ganados para la partida", Flags.i().tiene(Puzle3D.FLAG_GLIFO_GANADO + "haz") and Flags.i().tiene(Puzle3D.FLAG_GLIFO_GANADO + "muro"))
	Flags.nuevo()
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + NIVEL)
	_ok("6 una partida nueva vuelve a empezar solo con la flecha", Array(Repertoire.active_sigils()) == ["flecha"], str(Repertoire.active_sigils()))
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "Bosque01Prototipo01")
	_ok("6 quien se salte los cofres tiene haz y muro en el Bosque 01", Repertoire.sigil_active("haz") and Repertoire.sigil_active("muro"), str(Repertoire.active_sigils()))


## Abre un cofre con `glifo=` y espera a que acabe su ceremonia.
func _abrir(c: Puzle3D.CofrePuzle, n: String, glifo: String) -> void:
	_ok("%s antes de abrir el cofre no se tiene el glifo %s" % [n, glifo], not Repertoire.sigil_active(glifo))
	colocar_jugador(c.celda + Vector2i(0, 1))
	await avanzar(10)
	_ok("%s el cofre se abre" % n, c.abrir())
	var s: CeremoniaCofre3D = c.secuencia
	_ok("%s con la ceremonia del cofre legendario" % n, s != null)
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
	_ok("%s se gana el glifo %s" % [n, glifo], s.hecha and c.es_abierto and Repertoire.sigil_active(glifo), str(Repertoire.active_sigils()))


func _igual(x: PackedStringArray, y: Array) -> bool:
	var p: Array = Array(x)
	p.sort()
	y.sort()
	return p == y
