extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · LOS PUZLES DE LA RUTA QUE SE SUSTITUYERON POR UNOS DE FUEGO (DECISIONES_VIGENTES §1: «hasta el Canouro solo se juega con fuego»; el Bosque 03, sin flecha ni agua).
## Cada uno se resuelve en la ruta REAL (kit de `Niveles.hechizos_ruta`: fuego, flecha, haz, muro, raido) y sin ningún hechizo de agua ni de tierra. Uno por proceso:
##   -- b2   Bosque 02 (BosqueProto02): riega_pulsador → tres braseros y un cofre (cat9, fuego + flecha); dos_riegos → barril contra el muro (cat10, fuego + flecha);
##           el muíño de la ribera ya no pide agua (cat2: vado de piedras); el cofre legendario del glifo de buscar.
##   -- b3   Bosque 03 (BosqueCabana): estatuas_sellos → las cuatro antorchas del tronco (cat2, fuego + haz, sin flecha); braseros_orden → el peso de la piedra (cat5, sin
##           hechizos); escondite_muro sin muro (cat6); cofre del glifo de suelo; cofre legendario del Brazal en el patio de la cabaña; y sin el Brazal no hay guardia.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ruta_solo_fuego.gd -- b2
## Acaba con «FALLOS: n».

var pz: Puzle3D


func _mover(id: String, dir: Vector2i, veces: int) -> void:
	var r = pz.nodo(id)
	for i in range(veces):
		colocar_jugador(r.celda - dir)
		await avanzar(3)
		var salio: bool = r.empujar(dir, true)
		_ok("Empuje %s %d" % [id, i + 1], salio, str(r.celda))
		if not salio:
			return
		for t in range(220):
			await process_frame
			if not r.moviendo:
				break
		await avanzar(4)


func _tira(el: String, glifos: Array, desde: Vector2i, dir: Vector3, espera: float = 2.5) -> bool:
	colocar_jugador(desde)
	await avanzar(5)
	var salio: bool = lanzar(el, glifos, dir)
	await avanzar_s(espera)
	return salio


func _glifos_de_agua_o_tierra() -> bool:
	var s: PackedStringArray = Repertoire.active_elements()
	return s.has("agua") or s.has("tierra")


func _escenario() -> void:
	kit_de_pruebas = false
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var cual: String = a[0] if a.size() > 0 else "b2"
	if cual == "b3":
		await _b3()
	else:
		await _b2()


func _preparar(escena: String) -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(escena, true)
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()
	await avanzar(6)
	pz = maqueta.get_node("Puzles")
	_ok("el kit de la ruta no trae agua ni tierra", not _glifos_de_agua_o_tierra(), str(Repertoire.active_elements()))


func _b2() -> void:
	await _preparar("res://escenas/PruebaBosqueProto02.tscn")
	# cat9 · tres braseros y un cofre (antes: el pulsador de agua)
	_ok("cat9: el cofre empieza oculto y no queda el pulsador de agua", pz.nodo("cofre_m1").es_oculto and pz.nodo("cat9_placa") == null)
	await _tira("fuego", ["flecha"], Vector2i(70, 26), Vector3.FORWARD)
	await _tira("fuego", ["flecha"], Vector2i(74, 26), Vector3.FORWARD)
	_ok("cat9: con dos braseros no sale el cofre", not pz.nodo("cat9_luces").completo and pz.nodo("cofre_m1").es_oculto)
	await _tira("fuego", ["flecha"], Vector2i(72, 28), Vector3.FORWARD)
	_ok("cat9: con los tres braseros encendidos sale el cofre", pz.nodo("cat9_luces").completo and not pz.nodo("cofre_m1").es_oculto)
	# cat10 · barril contra el muro (antes: dos pulsadores de agua a la vez)
	_ok("cat10: el muro agrietado está entero y el cofre, detrás", not pz.nodo("cat10_muro").roto_ya and pz.nodo("cat10_barril") != null and pz.nodo("cat10_cofre") != null and pz.nodo("cat10_riego_a") == null)
	var salio10: bool = await _tira("fuego", ["flecha"], Vector2i(60, 12), Vector3.FORWARD)
	for _k in range(20):                      # la mecha del barril tarda unos segundos
		if pz.nodo("cat10_barril").explotado:
			break
		await avanzar_s(0.5)
	await avanzar_s(1.0)
	_ok("cat10: la flecha de fuego prende el barril y rompe el muro", pz.nodo("cat10_barril").explotado and pz.nodo("cat10_muro").roto_ya,
		"salió %s · barril explotado %s encendido %s · muro roto %s · jugador %s" % [str(salio10), str(pz.nodo("cat10_barril").explotado), str(pz.nodo("cat10_barril").encendido), str(pz.nodo("cat10_muro").roto_ya), str(celda_jugador())])
	# cat2 · el muíño de la ribera sin agua
	_ok("cat2: ya no hay compuerta, rueda ni puente y el cofre está", pz.nodo("cat2_compuerta") == null and pz.nodo("cat2_molino") == null and pz.nodo("cat2_puente") == null and pz.nodo("cat2_cofre") != null)
	# buscar
	var cb: Variant = pz.nodo("b2_cofre_buscar")
	_ok("el cofre legendario de buscar está en el claro de la entrada", cb != null and String(cb.glifo) == "buscar", str(cb.glifo) if cb != null else "")


func _b3() -> void:
	await _preparar("res://escenas/PruebaBosqueCabana.tscn")
	# cat2 · las cuatro antorchas del tronco, con el haz (sin flecha)
	_ok("cat2: el cofre épico empieza oculto y ya no hay estatuas", pz.nodo("cat2_cofre").es_oculto and pz.nodo("cat2_estatuas") == null)
	await _tira("fuego", ["flecha"], Vector2i(76, 12), Vector3.LEFT)
	_ok("cat2: una flecha no enciende las cuatro (se apagan a los 2 s)", not pz.nodo("cat2_luces").completo and pz.nodo("cat2_cofre").es_oculto)
	var salio2: bool = await _tira("fuego", ["linea_x", "linea_x"], Vector2i(76, 12), Vector3.LEFT, 0.8)
	var junto: bool = pz.nodo("cat2_luces").completo
	await avanzar_s(0.5)
	_ok("cat2: el haz de dos rayas las enciende juntas y sale el cofre épico", junto and not pz.nodo("cat2_cofre").es_oculto,
		"salió %s · juntas %s · cofre oculto %s" % [str(salio2), str(junto), str(pz.nodo("cat2_cofre").es_oculto)])
	# cat5 · el peso de la piedra
	_ok("cat5: el cofre empieza oculto y no queda la secuencia de braseros", pz.nodo("cat5_cofre").es_oculto and pz.nodo("cat5_orden") == null and pz.nodo("cat5_mural") == null)
	await _mover("cat5_bloque", Vector2i.UP, 2)
	_ok("cat5: la piedra sobre la placa (peso 3) saca el cofre", pz.nodo("cat5_placa").activo and not pz.nodo("cat5_cofre").es_oculto)
	# cat6 · escondite sin muro
	_ok("cat6: ya no hay muro agrietado y el cofre está al alcance", pz.nodo("cat6_muro") == null and pz.nodo("cat6_cofre") != null)
	# glifo de suelo y Brazal
	var cs: Variant = pz.nodo("b3_cofre_suelo")
	_ok("el cofre legendario del suelo está en el claro de la entrada", cs != null and String(cs.glifo) == "suelo", str(cs.glifo) if cs != null else "")
	var cz: Variant = pz.nodo("cat1_cab_cofre_brazal")
	var da_brazal: bool = false
	if cz != null:
		for it in (cz.da as Array):
			if String((it as Dictionary).get("que", "")) == "brazal_resguardo":
				da_brazal = true
	_ok("el cofre legendario de la cabaña da el Brazal del Resguardo", da_brazal)
	# la guardia depende del Brazal en la ruta
	var g: Guardia = jugador.guardia
	_ok("hay guardia en el jugador", g != null)
	if g == null:
		return
	Input.action_press("guardia")
	await avanzar(20)
	_ok("sin el Brazal la guardia no sube en un nivel de la ruta", not g.levantada)
	Input.action_release("guardia")
	await avanzar(10)
	Estado.i().agregar("brazal_resguardo", 1)
	Input.action_press("guardia")
	await avanzar(20)
	_ok("con el Brazal en la mochila la guardia sube", g.levantada)
	Input.action_release("guardia")
	await avanzar(5)
