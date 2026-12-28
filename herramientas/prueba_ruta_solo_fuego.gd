extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · LOS PUZLES DE LA RUTA QUE SE SUSTITUYERON POR UNOS DE FUEGO (DECISIONES_VIGENTES §1: «hasta el Canouro solo se juega con fuego»; el Bosque 03, sin flecha ni agua).
## Cada uno se resuelve en la ruta REAL (kit de `Niveles.hechizos_ruta`: fuego, flecha, haz, muro, raido) y sin ningún hechizo de agua ni de tierra. Uno por proceso:
##   -- b2   Bosque 02 (BosqueProto02): riega_pulsador → tres braseros y un cofre (cat9, fuego + flecha); dos_riegos → barril contra el muro (cat10, fuego + flecha);
##           el muíño de la ribera ya no pide agua (cat2: vado de piedras); el cofre legendario del glifo de buscar.
##   -- b3   Bosque 03 (BosqueCabana): estatuas_sellos → las cuatro antorchas del tronco (cat2, fuego + haz, sin flecha); braseros_orden → el peso de la piedra (cat5, sin
##           hechizos); escondite_muro sin muro (cat6); cofre del glifo de suelo; cofre legendario del Brazal en el patio de la cabaña; y sin el Brazal no hay guardia.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ruta_solo_fuego.gd -- b2
##   -- cueva   Cueva de Terra Fina (TerrafinaC): sin rele_braseros (cats5) ni cristal_receptor (cats12) y sin las puertas que abrían; se llega andando a la arena.
## 21/12/2026 (Pablo: «Quítalos», criba de puzles): b2 y b3 miran además que los puzles quitados no dejan piezas sueltas, que los arroyos se cruzan por el
## vado y que los cofres que guardaban se ven y se alcanzan.
## 22/12/2026 (Pablo: «Monta puzzles integrando la fisica»): cat5, cat10 y cat13 son ahora los tres puzles de barriles; sus soluciones las prueba prueba_puzles_fisica.gd.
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
	if cual == "cueva":
		await _cueva()
	elif cual == "b3":
		await _b3()
	else:
		await _b2()


## Casillas a las que se llega andando desde `desde` con el nivel tal como está ahora (de lado, sin diagonales).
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


func _al_lado(v: Dictionary, c: Vector2i) -> bool:
	for d in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if v.has(c + d):
			return true
	return false


func _sin_piezas(ids: Array) -> void:
	var quedan: Array = ids.filter(func(id: String) -> bool: return pz.pieza(id) != null)
	_ok("no queda ninguna pieza de los puzles quitados", quedan.is_empty(), str(quedan))


func _cofre_libre(id: String, v: Dictionary) -> void:
	var c: Node = pz.nodo(id)
	_ok("%s: el cofre se ve y se llega andando" % id, c != null and not c.es_oculto and _al_lado(v, pz.pieza(id).celda))


func _vado(si: Array, no: Vector2i) -> void:
	var libres: Array = si.filter(func(c: Vector2i) -> bool: return not Terreno3D.bloqueada(c))
	_ok("el vado se pisa y el resto del arroyo no", libres.size() == si.size() and Terreno3D.bloqueada(no), "%d de %d" % [libres.size(), si.size()])


func _cueva() -> void:
	await _preparar("res://escenas/TerrafinaC.tscn")
	var lab: Node = maqueta.get_node_or_null("Pasadizo")
	if lab == null:
		for n in maqueta.get_children():
			if n.get("lab_listo") != null:
				lab = n
	for _i in range(900):
		if lab != null and bool(lab.get("lab_listo")):
			break
		await process_frame
	_ok("el vestido de la cueva (pasadizo y lectura) termina de montarse", lab != null and bool(lab.get("lab_listo")))
	await avanzar(30)
	_sin_piezas(["cats5_a", "cats5_b", "cats5_c", "cats5_d", "cats5_luces", "cats12_cristal", "cats12_veta", "cats12_receptor", "puerta_2", "puerta_4"])
	# 28/12: la sala del relé es ahora la del haz, y su salida la tapan dos raíces; la boca de la arena, las otras dos (que se quemen, en prueba_glifos_cueva)
	_ok("el paso del cristal está abierto, y las raíces cierran la sala del haz y la del muro", not Terreno3D.bloqueada(Vector2i(60, 16)) and Terreno3D.bloqueada(Vector2i(39, 30)) and Terreno3D.bloqueada(Vector2i(69, 7)) and Terreno3D.bloqueada(Vector2i(69, 8)))
	_ok("las otras dos puertas siguen cerradas", Terreno3D.bloqueada(Vector2i(19, 41)) and Terreno3D.bloqueada(Vector2i(49, 25)))
	var v: Dictionary = _alcance(celda_jugador())
	_ok("sin la vagoneta no se pasa de la primera puerta", not v.has(Vector2i(22, 41)))
	v = _alcance(Vector2i(22, 41))
	_ok("de la galería se llega al tintero del haz, y ahí paran las raíces", _al_lado(v, pz.pieza("haz_tintero").celda) and not v.has(Vector2i(40, 30)))
	v = _alcance(Vector2i(40, 30))
	_ok("quemadas, se llega a los dos braseros, y ahí para la puerta 3", v.has(Vector2i(45, 27)) and not v.has(Vector2i(51, 25)))
	v = _alcance(Vector2i(51, 25))
	_ok("pasada la puerta 3 se llega al cofre del muro y a la marca, y ahí paran las raíces", _al_lado(v, pz.pieza("cofre_m1").celda) and v.has(Vector2i(68, 8)) and not v.has(Vector2i(70, 8)))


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
	_sin_piezas(["cat5_pa", "cat5_pb", "cat5_rm", "cat5_rp", "cat8_cauce", "cat8_tapon", "cat8_puente", "cat8_cuerda", "cat13_br"])
	_vado([Vector2i(16, 49), Vector2i(16, 50), Vector2i(17, 49), Vector2i(17, 50)], Vector2i(20, 49))
	var v: Dictionary = _alcance(celda_jugador())
	_ok("cat8: se llega a las dos orillas del arroyo", v.has(Vector2i(16, 48)) and v.has(Vector2i(16, 51)))
	for id in ["cat5_cofre", "cat13_cofre"]:
		_ok("%s: el cofre está y, sin resolver su puzle, no se llega andando" % id, pz.nodo(id) != null and not _al_lado(v, pz.pieza(id).celda))
	# cat9 · tres braseros y un cofre (antes: el pulsador de agua)
	_ok("cat9: el cofre empieza oculto y no queda el pulsador de agua", pz.nodo("cofre_m1").es_oculto and pz.nodo("cat9_placa") == null)
	await _tira("fuego", ["flecha"], Vector2i(70, 26), Vector3.FORWARD)
	await _tira("fuego", ["flecha"], Vector2i(74, 26), Vector3.FORWARD)
	_ok("cat9: con dos braseros no sale el cofre", not pz.nodo("cat9_luces").completo and pz.nodo("cofre_m1").es_oculto)
	await _tira("fuego", ["flecha"], Vector2i(72, 28), Vector3.FORWARD)
	_ok("cat9: con los tres braseros encendidos sale el cofre", pz.nodo("cat9_luces").completo and not pz.nodo("cofre_m1").es_oculto)
	# cat10 · barril contra el muro (antes: dos pulsadores de agua a la vez)
	_ok("cat10: el muro agrietado está entero y el cofre, detrás", not pz.nodo("cat10_muro").roto_ya and pz.nodo("cat10_barril") != null and pz.nodo("cat10_cofre") != null and pz.nodo("cat10_riego_a") == null)
	var br: Barril3D = pz.nodo("cat10_barril")
	var salio10: bool = await _tira("fuego", [], br.celda + Vector2i.DOWN, Vector3.FORWARD, 0.0)      # el toque: mecha larga
	for _k in range(90):
		if br.encendido:
			break
		await process_frame
	GolpeCuerpo.impactar(jugador, Vector3.FORWARD)
	for _k in range(20):                      # la mecha del barril tarda unos segundos
		if br.explotado:
			break
		await avanzar_s(0.5)
	await avanzar_s(1.0)
	_ok("cat10: el toque de fuego y el golpe mandan el barril encendido y rompe el muro", br.explotado and pz.nodo("cat10_muro").roto_ya,
		"salió %s · explotado %s · muro roto %s · jugador %s" % [str(salio10), str(br.explotado), str(pz.nodo("cat10_muro").roto_ya), str(celda_jugador())])
	# cat2 · el muíño de la ribera sin agua
	_ok("cat2: ya no hay compuerta, rueda ni puente y el cofre está", pz.nodo("cat2_compuerta") == null and pz.nodo("cat2_molino") == null and pz.nodo("cat2_puente") == null and pz.nodo("cat2_cofre") != null)
	# buscar
	var cb: Variant = pz.nodo("b2_cofre_buscar")
	_ok("el cofre legendario de buscar está en el claro de la entrada", cb != null and String(cb.glifo) == "buscar", str(cb.glifo) if cb != null else "")


func _b3() -> void:
	await _preparar("res://escenas/PruebaBosqueCabana.tscn")
	_sin_piezas(["cat3_cauce", "cat3_tapon", "cat3_desague", "cat3_puente", "cat3_cuerda", "cat7_dragon", "cat7_brasero"])
	_vado([Vector2i(8, 54), Vector2i(8, 55), Vector2i(9, 54), Vector2i(9, 55)], Vector2i(12, 54))
	var v: Dictionary = _alcance(celda_jugador())
	_ok("cat3: se llega a las dos orillas del arroyo", v.has(Vector2i(8, 53)) and v.has(Vector2i(8, 56)))
	_cofre_libre("cat7_cofre", v)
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
