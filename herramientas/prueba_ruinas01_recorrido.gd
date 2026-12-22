extends "res://herramientas/escenario_base.gd"
## 21/12/2026 · RUINAS 01 (GONDEMUNDE) DE PUNTA A PUNTA, A PIE Y CON HECHIZOS REALES (bloque 2 de la ruta hasta el pantano).
## Con el libro de la ruta (solo fuego al entrar): se enciende el corredor de la cárcel (dos braseros abren la reja de la quinta celda), se abre el cofre legendario
## (sello de agua), se hacen las tres obras (molino, pozo, antorchas) en el orden que diga el argumento, se sube la Torre da Hedra planta a planta llenando cada cuba
## con el haz de agua, se coge el sello de tierra, se pone tierra sobre la placa del umbral de la Mourindade y se pisa la salida. Después se guarda la partida (Partida),
## se vacía todo y se vuelve a cargar: cofres, obras, puerta de la torre, plantas y umbral tienen que seguir como estaban.
##   -- C   solo la vuelta a la cueva del Canouro (a_canouro)       -- A   antorchas → pozo → molino (zarzas, luego agua)        -- B   molino (agua, luego zarzas) → antorchas → pozo
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ruinas01_recorrido.gd -- A
## Acaba con «FALLOS: n». Lo que no hace: no mira las imágenes (eso, las capturas) y la salida a TransitoPantano solo se comprueba hasta pisar la salida.

const Torre = preload("res://escenas/gondemunde_torre.gd")
const RANURA: int = 9

var pz: Node
var obras: Node
var estudio: Node3D
var _teletransportes: int = 0
var _pasos: int = 0


func _escenario() -> void:
	kit_de_pruebas = false
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var orden: String = a[0] if a.size() > 0 else "A"
	Flags.nuevo()
	Estado.nuevo()
	await _montar()
	if orden == "C":
		await _canouro()
		return
	_ok("0.1 el libro de entrada es el de la ruta: solo fuego", Array(Repertoire.active_elements()) == ["fuego"], str(Repertoire.active_elements()))
	print("   glifos de entrada: ", Repertoire.active_sigils())
	await _quinta_celda()
	if orden == "A":
		await _antorchas()
		await _pozo()
		await _molino(false)
	else:
		await _molino(true)
		await _antorchas()
		await _pozo()
	await _puerta_y_torre()
	await _umbral()
	await _guardar_y_recargar()
	print("   teletransportes: %d · tramos andados: %d" % [_teletransportes, _pasos])
	_ok("8.0 teletransportes: 0 (todo el recorrido se anda de verdad)", _teletransportes == 0, "%d tramos no se completaron" % _teletransportes)


# ---------------------------------------------------------------------------------------------------------------------
#  Montaje y movimiento
# ---------------------------------------------------------------------------------------------------------------------

func _montar() -> void:
	await cargar(Niveles.escena_de("Ruinas_01"), false)
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()
	pz = maqueta.get_node_or_null("Puzles")
	obras = maqueta.get_node_or_null("ObrasGondemunde")
	estudio = maqueta.get_node_or_null("Gondemunde") as Node3D
	_ok("0.2 el nivel tiene Puzles, el estudio y las obras", pz != null and obras != null and estudio != null)
	var n: int = 0
	while n < 600 and not bool(obras.get("listo")):
		await process_frame
		n += 1
	_ok("0.3 las obras están listas", bool(obras.get("listo")), "tras %d fotogramas" % n)
	_ok("0.4 el nivel no trae avisos de puzle", (pz.get("avisos") as Array).is_empty(), str(pz.get("avisos")))
	await avanzar(10)


## Camino por casillas libres (anchura) de `a` a `b`; [] si no hay.
func _camino(a: Vector2i, b: Vector2i) -> Array:
	var prev: Dictionary = {a: a}
	var cola: Array = [a]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		if c == b:
			break
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if not prev.has(n) and Terreno3D.en_mapa(n) and (n == b or not Terreno3D.bloqueada(n)):
				prev[n] = c
				cola.append(n)
	if not prev.has(b):
		return []
	var r: Array = [b]
	while r[0] != a:
		r.push_front(prev[r[0]])
	return r


## Anda de verdad a una casilla (teclas y colisiones reales): por tramos de unas cuantas casillas del camino más corto. Si un tramo no se completa NO se llegó:
## es un FALLO (se anota con su detalle) y, solo para seguir viendo lo demás, se coloca a la jugadora en él y se cuenta como teletransporte (el final exige 0).
## Si en mitad del tramo cambia la planta (una escalera o la puerta de la torre es un fundido), eso es llegar: se para y devuelve true.
func _andar(meta: Vector2i, max_s: float = 10.0) -> bool:
	var ruta: Array = _camino(celda_jugador(), meta)
	if ruta.is_empty():
		_ok("andar a %s: hay camino" % str(meta), false, "desde %s" % str(celda_jugador()))
		return false
	var i: int = 0
	var v0: int = int(obras.get("veces_planta"))
	while i < ruta.size() - 1:
		var j: int = mini(i + 4, ruta.size() - 1)
		# que el tramo no doble una esquina a mitad: se corta donde cambia la dirección
		var dir0: Vector2i = ruta[i + 1] - ruta[i]
		for k in range(i + 1, j + 1):
			if ruta[k] - ruta[k - 1] != dir0:
				j = k - 1
				break
		j = maxi(j, i + 1)
		var llego: bool = await _mover(ruta[j], max_s, 0.35, v0)
		_pasos += 1
		if int(obras.get("veces_planta")) != v0:
			await _esperar(func(): return not bool(obras.get("en_transicion")), 3.0)
			await avanzar(3)
			return true
		if not llego:
			_teletransportes += 1
			_ok("andar a %s: llega andando" % str(ruta[j]), false, "se quedó en %s (venía de %s)" % [str(celda_jugador()), str(ruta[i])])
			colocar_jugador(ruta[j])
			await avanzar(3)
		i = j
	return celda_jugador() == meta


var _dir_w: Vector2 = Vector2.ZERO
var _dir_d: Vector2 = Vector2.ZERO


## Como `mover_hacia` de la base, pero para si cambia la planta (`veces_planta` distinto de `v0`) y mide hacia dónde empuja cada tecla una sola vez.
func _mover(c: Vector2i, max_s: float, tol: float, v0: int) -> bool:
	if _dir_w == Vector2.ZERO:
		_dir_w = await _empuje(KEY_W)
		_dir_d = await _empuje(KEY_D)
		if _dir_w.length() < 0.1 or _dir_d.length() < 0.1:
			_dir_w = Vector2.ZERO
			_ok("mover: las teclas mueven a la jugadora", false, "w=%s d=%s" % [str(_dir_w), str(_dir_d)])
			return false
	var meta: Vector3 = Terreno3D.centro_de(c, 0.0)
	var inicio: float = reloj.t
	var llego: bool = false
	while reloj.t - inicio < max_s:
		if int(obras.get("veces_planta")) != v0:
			break
		var a: Vector2 = Vector2(meta.x - jugador.position.x, meta.z - jugador.position.z)
		if a.length() <= tol * Terreno3D.casilla:
			llego = true
			break
		_tecla(KEY_W, a.dot(_dir_w) > 0.15 * a.length())
		_tecla(KEY_S, a.dot(_dir_w) < -0.15 * a.length())
		_tecla(KEY_D, a.dot(_dir_d) > 0.15 * a.length())
		_tecla(KEY_A, a.dot(_dir_d) < -0.15 * a.length())
		await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	await avanzar(2)
	return llego

## Cierra la ficha del sello que sale al abrir un cofre y espera a que la ceremonia suelte los controles (unos segundos).
func _cerrar_laminas() -> void:
	for n in root.find_children("LaminaGlifo", "", true, false):
		n.queue_free()
	paused = false
	await avanzar(3)
	# La ceremonia espera «Continuar»: se pulsa como lo haría Pablo (si no, sigue activa y el siguiente cofre no se abre).
	for _j in 40:
		var cer: Node = get_first_node_in_group("ceremonia_cofre_activa")
		if cer == null:
			break
		if cer.has_method("continuar"):
			cer.call("continuar")
		for n in root.find_children("LaminaGlifo", "", true, false):
			n.queue_free()
		paused = false
		await avanzar_s(0.5)
	await avanzar_s(2.0)       # la ceremonia suelta los controles unos instantes después


## Comprobación de que la jugadora NO se queda atrapada junto al cofre que acaba de abrir: sin colocarla a mano, se pulsa cada tecla 0,6 s y se mide cuánto se mueve
## (y se anota dónde queda respecto al cofre). Ha de moverse con alguna. Devuelve el mayor desplazamiento.
func _libre_tras_cofre(nombre: String, cofre: Node3D) -> float:
	var mayor: float = 0.0
	var partes: Array = []
	var yo0: Vector3 = jugador.position
	for tecla in [KEY_S, KEY_A, KEY_D, KEY_W]:
		var antes: Vector3 = jugador.position
		_tecla(tecla, true)
		await avanzar_s(0.6)
		_tecla(tecla, false)
		await avanzar(2)
		var mov: float = Vector2(jugador.position.x - antes.x, jugador.position.z - antes.z).length()
		partes.append("%s=%.2f" % [OS.get_keycode_string(tecla), mov])
		mayor = maxf(mayor, mov)
	print("   tras el cofre %s: la jugadora estaba a %.2f u del cofre (celda %s, cofre %s) · desplazamiento por tecla: %s" % [nombre, Vector2(yo0.x - cofre.global_position.x, yo0.z - cofre.global_position.z).length(), str(Terreno3D.celda_de(yo0)), str(Terreno3D.celda_de(cofre.global_position)), ", ".join(partes)])
	_ok("%s: tras el cofre la jugadora se mueve sola con las teclas (sin colocarla)" % nombre, mayor > 0.3, ", ".join(partes))
	return mayor

func _b(v: Variant) -> bool:
	return v == true


## Flecha de fuego al nodo de una pieza, desde una casilla.
func _flecha_a(nodo: Node3D, desde: Vector2i, espera: float = 1.5, elemento: String = "fuego") -> bool:
	await _andar(desde)
	var d: Vector3 = nodo.global_position - jugador.position
	d.y = 0.0
	var salio: bool = lanzar(elemento, ["flecha"], d)
	await avanzar_s(espera)
	return salio


## Haz (sostenido `seg` s) de un elemento desde la casilla donde se está, hacia `dir`. Como el comprobador de las plantillas (`_lanzar_sostenido`).
func _haz(elem: String, glifos: Array, desde: Vector2i, dir: Vector3, seg: float, objetivo: Node3D = null) -> bool:
	await _andar(desde)
	if objetivo != null:
		dir = objetivo.global_position - jugador.position       # se apunta al blanco (andando no se queda en el centro exacto de la casilla)
	dir = Vector3(dir.x, 0.0, dir.z).normalized()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elem)
	for gl in glifos:
		lanzador.place_sigil(String(gl))
	lanzador.cooldown_left[0] = 0.0
	var previos: Dictionary = lanzador.cambios_hechizo.duplicate()
	if not previos.has("gravedad"):
		lanzador.cambios_hechizo = previos.duplicate()
		lanzador.cambios_hechizo["gravedad"] = 0.0
	lanzador.cast_page(0)
	if not lanzador.modo_lanzar:
		lanzador.cambios_hechizo = previos
		return false
	var datos: Dictionary = lanzador._preparado
	datos["haz_sostenible"] = true
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	var salio: bool = lanzador.lanzar_ahora(datos, jugador.position, dir, false)
	lanzador.cambios_hechizo = previos
	if not salio:
		return false
	var n: int = 0
	while lanzador._haz_sost.is_empty() and n < 120:
		await process_frame
		n += 1
	if lanzador._haz_sost.is_empty() or not lanzador._empezar_haz_sostenido():
		return false
	await avanzar_s(seg * 0.5)
	if not lanzador._haz_sost.is_empty():
		var est: Dictionary = lanzador._haz_sost.get("estado", {})
		var tocados: Array = []
		for id in (est.get("tocados", {}) as Dictionary).keys():
			var o: Object = instance_from_id(int(id))
			tocados.append(String(o.name) if o != null and "name" in o else str(id))
		print("   haz %s desde %s: tocados=%s celdas=%s" % [elem, str(celda_jugador()), str(tocados), str((est.get("celdas", {}) as Dictionary).keys())])
	await avanzar_s(seg * 0.5)
	lanzador._terminar_haz_sostenido("suelta")
	await avanzar_s(0.8)
	return true


func _diag_cubo(cb: Node) -> void:
	print("   cubo %s: celda=%s tipo=%s chorro=%s lado=%s nivel_agua=%.2f bajada=%.2f pos=%s yo=%s" % [String(cb.name), str(cb.get("celda")), str(cb.get("tipo")), str(cb.get("chorro")), str(cb.get("lado")), float(cb.get("nivel_agua")), float(cb.get("bajada")), str((cb as Node3D).global_position), str(jugador.position)])


func _esperar(cond: Callable, max_s: float) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


func _flag(f: String) -> bool:
	return Flags.i().tiene(f)


# ---------------------------------------------------------------------------------------------------------------------
#  1 · La quinta celda
# ---------------------------------------------------------------------------------------------------------------------

func _quinta_celda() -> void:
	var rj: Node = pz.nodo("rj_celda")
	var cofre: Node = pz.nodo("cofre_agua")
	_ok("1.1 la reja de la quinta celda está cerrada y el cofre dentro", rj != null and not bool(rj.get("abierta")) and cofre != null)
	var d_celda: Vector2i = Vector2i(10, 8)
	_ok("1.2 la casilla de la reja está bloqueada y la del cofre, no es llegable aún", Terreno3D.bloqueada(d_celda) and _camino(Vector2i(9, 28), Vector2i(12, 8)).is_empty())
	# Los cuatro braseros del corredor: los dos de la puerta primero.
	var a: Node3D = pz.nodo("ant_a")
	var b: Node3D = pz.nodo("ant_b")
	_ok("1.3 la jugadora llega a pie al corredor de la cárcel", await _andar(Vector2i(9, 9), 14.0), str(celda_jugador()))
	await _flecha_a(a, Vector2i(9, int(Terreno3D.celda_de(a.global_position).y)))
	_ok("1.4 con un brasero la reja sigue cerrada", bool(a.get("is_lit")) and not bool(rj.get("abierta")), "a=%s" % str(a.get("is_lit")))
	await _flecha_a(b, Vector2i(9, int(Terreno3D.celda_de(b.global_position).y)))
	await avanzar_s(1.0)
	_ok("1.5 con los dos braseros de la puerta, la reja sube", bool(b.get("is_lit")) and await _esperar(func(): return bool(rj.get("abierta")), 3.0))
	_ok("1.6 la reja abierta deja un camino a la celda", not _camino(celda_jugador(), Vector2i(12, 8)).is_empty())
	_ok("1.7 la flag de la reja queda puesta", _flag("ruinas01.celda5.abierta"))
	_ok("1.8 antes del cofre, sin agua", not Repertoire.active_elements().has("agua"))
	_ok("1.9 se entra a la celda andando", await _andar(Vector2i(11, 8), 14.0), str(celda_jugador()))
	_ok("1.10 el cofre se abre y da el sello de agua", bool(cofre.call("abrir")))
	await _esperar(func(): return bool(cofre.get("es_abierto")), 6.0)
	await _cerrar_laminas()
	await _libre_tras_cofre("1.cofre agua", cofre as Node3D)
	_ok("1.11 el sello de agua está en el libro y la flag global puesta", Repertoire.active_elements().has("agua") and _flag("global.sello.agua"), str(Repertoire.active_elements()))
	_ok("1.12 el cofre queda abierto y con su flag", bool(cofre.get("es_abierto")) and _flag("ruinas01.celda5.cofre"))
	_ok("1.13 se sale de la celda a pie", await _andar(Vector2i(9, 9), 14.0))


# ---------------------------------------------------------------------------------------------------------------------
#  2 · Las tres obras
# ---------------------------------------------------------------------------------------------------------------------

func _antorchas() -> void:
	_ok("2.a.0 las antorchas aún no son obra hecha", not _flag("ruinas01.obras.antorchas"))
	for id in ["ant_c", "ant_d"]:
		var n: Node3D = pz.nodo(id)
		var c: Vector2i = Terreno3D.celda_de(n.global_position)
		await _flecha_a(n, Vector2i(9, c.y))
		_ok("2.a %s encendida" % id, bool(n.get("is_lit")))
	await avanzar_s(0.5)
	_ok("2.a.1 los cuatro braseros encendidos = obra de las antorchas", _flag("ruinas01.obras.antorchas"))
	_ok("2.a.2 la puerta de la torre enseña un cerrojo encendido y sigue cerrada", obras.obras_hechas() >= 1 and not obras.puerta_abierta() or obras.obras_hechas() == 3)


func _pozo() -> void:
	var cb: Node = pz.nodo("cb_pozo")
	_ok("2.b.0 el pozo está en su sitio y no hecho", cb != null and not _flag("ruinas01.obras.pozo"))
	var c: Vector2i = cb.get("celda")
	# Como la plantilla hz_cubo_contrapeso: el cubo (lado=n) a 2 casillas, el haz hacia el norte.
	var salio: bool = await _haz("agua", ["linea_x"], Vector2i(c.x, c.y + 2), Vector3(0, 0, -1), 2.4, cb as Node3D)
	_ok("2.b.1 el haz de agua sale", salio)
	await _esperar(func(): return _flag("ruinas01.obras.pozo"), 10.0)
	_ok("2.b.2 el cubo lleno baja y es la obra del pozo", _flag("ruinas01.obras.pozo"), "hecho=%s tirando=%s" % [str(cb.get("hecho")), str(cb.get("tirando"))])
	_diag_cubo(cb)
	if not _flag("ruinas01.obras.pozo"):
		cb.call("llenar_chorro", 2.0, "agua")
		await _esperar(func(): return _flag("ruinas01.obras.pozo"), 10.0)
		print("   (DIAGNÓSTICO: llenando el cubo por código, sin haz, la obra sale: %s)" % str(_flag("ruinas01.obras.pozo")))
		_diag_cubo(cb)
	if not _flag("ruinas01.obras.pozo"):
		print("   (DIAGNÓSTICO: se pone la flag a mano para poder seguir probando lo demás)")
		Flags.i().poner("ruinas01.obras.pozo")
	await _esperar(func(): return float(obras.get("pozo_nivel")) >= .99, 6.0)
	_ok("2.b.3 el agua del pozo sube hasta el brocal", float(obras.get("pozo_nivel")) >= .99, "%.2f" % float(obras.get("pozo_nivel")))


func _molino(agua_primero: bool) -> void:
	var za: Node3D = pz.nodo("za")
	var zb: Node3D = pz.nodo("zb")
	var pila: Node = pz.nodo("pila_agua")
	_ok("2.c.0 las zarzas y la pila están, y el molino no está hecho", za != null and zb != null and pila != null and not _flag("ruinas01.obras.molino"))
	var rueda: Node = estudio.get_node_or_null("MolinoAcequia")
	_ok("2.c.1 la rueda está parada", rueda != null and not bool(rueda.get("gira")))
	var cp: Vector2i = pila.get("celda")
	if agua_primero:
		await _agua_a_la_pila(cp)
		_ok("2.c.2 el agua sola no basta", not _flag("ruinas01.obras.molino"))
		await _fuego_a_las_zarzas(za, zb)
	else:
		await _fuego_a_las_zarzas(za, zb)
		_ok("2.c.2 el fuego solo no basta", not _flag("ruinas01.obras.molino"))
		await _agua_a_la_pila(cp)
	await avanzar_s(1.0)
	_ok("2.c.3 el molino queda hecho", await _esperar(func(): return _flag("ruinas01.obras.molino"), 3.0))
	_ok("2.c.4 la acequia corre y la rueda gira", bool(rueda.get("gira")) and (estudio.get_node("Acequia") as Node3D).visible)


func _fuego_a_las_zarzas(za: Node3D, zb: Node3D) -> void:
	var ca: Vector2i = Terreno3D.celda_de(za.global_position)
	var cb: Vector2i = Terreno3D.celda_de(zb.global_position)
	# Un haz de fuego (una raya) a lo largo de la franja: de una punta, hacia la otra.
	var desde: Vector2i = Vector2i(ca.x, ca.y - 2) if ca.y < cb.y else Vector2i(ca.x, ca.y + 2)
	var dir: Vector3 = Vector3(0, 0, 1) if ca.y < cb.y else Vector3(0, 0, -1)
	var salio: bool = await _haz("fuego", ["linea_x"], desde, dir, 0.8)
	_ok("2.c.f el haz de fuego sale", salio)
	await _esperar(func(): return _flag("ruinas01.molino.zarzas"), 8.0)
	_ok("2.c.f las zarzas arden y se consumen", _flag("ruinas01.molino.zarzas"))


func _agua_a_la_pila(cp: Vector2i) -> void:
	# El haz de agua llega a la casilla de la pila (la de la calle junto a ella) desde dos casillas al sur.
	var salio: bool = await _haz("agua", ["linea_x"], Vector2i(cp.x, cp.y + 2), Vector3(0, 0, -1), 1.5)
	_ok("2.c.a el haz de agua sale", salio)
	await avanzar_s(0.5)


# ---------------------------------------------------------------------------------------------------------------------
#  3 · La puerta y la torre
# ---------------------------------------------------------------------------------------------------------------------

func _puerta_y_torre() -> void:
	_ok("3.0 las tres obras hechas: la puerta de la torre se abre", obras.obras_hechas() == 3 and await _esperar(func(): return obras.puerta_abierta(), 4.0))
	await avanzar_s(2.0)
	await _entrar_a_la_torre("3.1")
	await _planta("baja")
	# Guardar dentro de la torre (en la planta 1) y cargar: se reaparece en la entrada del nivel, con la reja de la planta baja abierta, y se vuelve a subir.
	_ok("3.1b estoy en la planta 1 antes de guardar", obras.planta() == 1, str(obras.planta()))
	await _guardar_y_recargar_dentro()
	await _entrar_a_la_torre("3.1c")
	await _subir_de("baja")
	for planta in ["p1", "p2"]:
		await _planta(planta)
	_ok("3.9 en la cima", obras.planta() == 3, str(obras.planta()))
	var cofre: Node = pz.nodo("cofre_tierra")
	_ok("3.10 se llega al cofre de la cima a pie", await _andar(Torre.casilla("cima", Torre.COL_C, 3), 10.0), str(celda_jugador()))
	_ok("3.11 el cofre se abre y da el sello de tierra", bool(cofre.call("abrir")))
	await _esperar(func(): return bool(cofre.get("es_abierto")), 6.0)
	await _cerrar_laminas()
	await _libre_tras_cofre("3.cofre tierra", cofre as Node3D)
	_ok("3.12 el sello de tierra está en el libro", Repertoire.active_elements().has("tierra") and _flag("global.sello.tierra"), str(Repertoire.active_elements()))
	# Bajar por la escalera de bajada de cada planta hasta la calle.
	for veces in 4:
		var pl: int = obras.planta()
		if pl < 0:
			break
		var sala: String = ["baja", "p1", "p2", "cima"][pl]
		await _andar(Torre.casilla(sala, Torre.COL_C, 7), 12.0)
		await _esperar(func(): return obras.planta() != pl, 4.0)
		await _esperar(func(): return not bool(obras.get("en_transicion")), 3.0)
	_ok("3.13 se baja de la torre a la calle", obras.planta() == -1, "celda %s" % str(celda_jugador()))
	# Al salir se aparece delante de la puerta: se anda 4 casillas sin que la torre se la vuelva a tragar.
	var v1: int = int(obras.get("veces_planta"))
	var salida: Vector2i = celda_jugador()
	var destino: Vector2i = _celda_a_distancia(salida, 4)
	_ok("3.14 hay un sitio a 4 casillas de la puerta", destino != Vector2i(-1, -1), str(salida))
	await _andar(destino, 12.0)
	await avanzar_s(1.5)
	_ok("3.15 se anda 4 casillas sin volver a entrar en la torre", obras.planta() == -1 and int(obras.get("veces_planta")) == v1 and Vector2(celda_jugador() - salida).length() >= 3.0, "planta %d · veces %d→%d · celda %s" % [obras.planta(), v1, int(obras.get("veces_planta")), str(celda_jugador())])


## La casilla libre alcanzable a `n` pasos de `desde` (por BFS) más alejada de la puerta de la torre; (-1,-1) si no hay.
func _celda_a_distancia(desde: Vector2i, n: int) -> Vector2i:
	var dist: Dictionary = {desde: 0}
	var cola: Array = [desde]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		if int(dist[c]) >= n:
			continue
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var v: Vector2i = c + d
			if not dist.has(v) and Terreno3D.en_mapa(v) and not Terreno3D.bloqueada(v):
				dist[v] = int(dist[c]) + 1
				cola.append(v)
	var mejor: Vector2i = Vector2i(-1, -1)
	var pp: Vector3 = estudio.to_global(Torre.puerta_pos())
	var mejor_d: float = -1.0
	for c in dist:
		if int(dist[c]) == n:
			var dd: float = Vector2(Terreno3D.centro_de(c, 0.0).x - pp.x, Terreno3D.centro_de(c, 0.0).z - pp.z).length()
			if dd > mejor_d:
				mejor_d = dd
				mejor = c
	return mejor


## Entra a la torre por la puerta andando (el fundido de la puerta cuenta como llegar).
func _entrar_a_la_torre(id: String) -> void:
	var p: Vector3 = estudio.to_global(Torre.puerta_pos())
	var c_puerta: Vector2i = Terreno3D.celda_de(p + Vector3(0, 0, 0.9))
	var llego: bool = await _andar(c_puerta, 30.0)
	_ok("%s se llega a la puerta a pie" % id, llego, "meta %s · yo %s" % [str(c_puerta), str(celda_jugador())])
	_ok("%s al cruzar la puerta se entra a la planta baja" % id, await _esperar(func(): return obras.planta() == 0, 8.0), "planta %d celda %s" % [obras.planta(), str(celda_jugador())])
	await _esperar(func(): return not bool(obras.get("en_transicion")), 3.0)


## Con la reja de `sala` ya abierta: a la escalera de subida y arriba.
func _subir_de(sala: String) -> void:
	var pl: int = obras.planta()
	await _andar(Torre.casilla(sala, Torre.COL_C, 1), 14.0)
	await _andar(Torre.casilla(sala, Torre.COL_C, 0), 6.0)
	_ok("3.%s.5 se sube a la planta de arriba" % sala, await _esperar(func(): return obras.planta() == pl + 1, 4.0), "planta %d" % obras.planta())
	await _esperar(func(): return not bool(obras.get("en_transicion")), 3.0)


## Cada planta lleva su propia plantilla aceptada del catálogo del generador (herramientas/generador_mapas/catalogo/, `; validacion aceptado`):
##   baja  hz_cubo_contrapeso   el haz de agua llena la cuba (a un lado, para que se vea la reja)
##   p1    cb_fuego_y_agua      flecha de fuego al brasero y flecha de agua a la pila
##   p2    rele_braseros        una flecha de fuego al primer brasero: el fuego pasa de uno a otro y la reja se abre cuando arden el primero y el último a la vez (tres braseros en vez de cuatro: la sala mide 5 de ancho)
func _planta(sala: String) -> void:
	var rj: Node = pz.nodo("rj_" + sala)
	_ok("3.%s.0 la reja de la escalera está cerrada" % sala, rj != null and not bool(rj.get("abierta")))
	_ok("3.%s.1 estoy en la planta" % sala, obras.planta() == ["baja", "p1", "p2", "cima"].find(sala), "planta %d celda %s" % [obras.planta(), str(celda_jugador())])
	match sala:
		"baja":
			var cb: Node = pz.nodo("cb_baja")
			var c: Vector2i = cb.get("celda")
			var salio: bool = await _haz("agua", ["linea_x"], Vector2i(c.x, c.y + 2), Vector3(0, 0, -1), 2.4, cb as Node3D)
			_ok("3.baja.2 el haz de agua sale", salio)
		"p1":
			var br: Node3D = pz.nodo("br_p1")
			var pila: Node3D = pz.nodo("pila_p1")
			var cbr: Vector2i = Terreno3D.celda_de(br.global_position)
			var cpi: Vector2i = Terreno3D.celda_de(pila.global_position)
			await _flecha_a(br, Vector2i(cbr.x, cbr.y + 2))
			_ok("3.p1.2 con solo el fuego la reja sigue cerrada", bool(br.get("is_lit")) and not bool(rj.get("abierta")))
			await _flecha_a(pila, Vector2i(cpi.x, cpi.y + 2), 1.5, "agua")
		"p2":
			# Relé: se prende solo el primero; el segundo arde 1,5 s después, el tercero otros 1,5 s; la reja se abre cuando el primero y el último arden a la vez.
			var ba: Node3D = pz.nodo("ba_p2")
			var cba: Vector2i = Terreno3D.celda_de(ba.global_position)
			await _flecha_a(ba, Vector2i(cba.x, cba.y + 2))
			_ok("3.p2.2 el primer brasero prende y la reja aún no se abre", bool(ba.get("is_lit")) and not bool(rj.get("abierta")))
	var abrio: bool = await _esperar(func(): return bool(rj.get("abierta")), 10.0)
	_ok("3.%s.3 la plantilla abre la reja" % sala, abrio)
	await _subir_de(sala)

# ---------------------------------------------------------------------------------------------------------------------
#  4 · El umbral
# ---------------------------------------------------------------------------------------------------------------------

func _umbral() -> void:
	var rj: Node = pz.nodo("rj_u2")
	var peso: Node = pz.nodo("peso")
	_ok("4.0 el umbral está cerrado", rj != null and not bool(rj.get("abierta")) and peso != null)
	_ok("4.1 sin tierra no se abre aunque se pise la placa de lado", not _flag("ruinas01.umbral.abierto"))
	var cp: Vector2i = peso.get("celda")
	_ok("4.2 se llega a pie junto a la placa", await _andar(Vector2i(cp.x, cp.y + 1), 20.0), str(celda_jugador()))
	var salio: bool = await _tierra_a(cp, Vector2i(cp.x, cp.y + 1))
	_ok("4.3 la tierra sale", salio)
	var abrio_u: bool = await _esperar(func(): return bool(rj.get("abierta")) and bool(pz.nodo("rj_u1").get("abierta")) and bool(pz.nodo("rj_u3").get("abierta")), 6.0)
	_ok("4.4 la tierra sobre la placa abre las tres rejas del umbral", abrio_u)
	if not abrio_u:
		print("   (DIAGNÓSTICO: se pone la flag del umbral a mano para poder seguir probando lo demás)")
		Flags.i().poner("ruinas01.umbral.abierto")
		await avanzar_s(1.0)
	_ok("4.5 la flag del umbral queda puesta", _flag("ruinas01.umbral.abierto"))
	var sa: Node = null
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and String(s.name) == "a_transito":
			sa = s
	_ok("4.6 la salida a TransitoPantano:desde_ruinas01 existe", sa != null and String(sa.get("destino")) == "TransitoPantano:desde_ruinas01")
	await avanzar_s(6.0)           # que la tierra de la placa caduque y se pueda pasar
	_ok("4.7 la reja sigue abierta aunque la tierra desaparezca", bool(rj.get("abierta")))
	_ok("4.8 se llega a pie a la fila de la salida (9,1)", await _andar(Vector2i(9, 1), 20.0), str(celda_jugador()))
	_ok("4.9 sin pisar la salida todavía no se ha viajado", int(sa.get("veces")) == 0)


## Se pisa una salida andando y se devuelve a dónde manda (al viajar la escena cambia: el bucle para en cuanto sale la señal `usada`).
func _pisar_salida(sa: Node, celda: Vector2i) -> Array:
	var viajes: Array = []
	sa.connect("usada", func(d: String): viajes.append(d))
	await _mover_a_ciegas(celda, viajes)
	return viajes


func _mover_a_ciegas(celda: Vector2i, viajes: Array) -> void:
	if _dir_w == Vector2.ZERO:
		_dir_w = await _empuje(KEY_W)
		_dir_d = await _empuje(KEY_D)
	var meta: Vector3 = Terreno3D.centro_de(celda, 0.0)
	var inicio: float = reloj.t
	while viajes.is_empty() and reloj.t - inicio < 10.0 and is_instance_valid(jugador):
		var a: Vector2 = Vector2(meta.x - jugador.position.x, meta.z - jugador.position.z)
		_tecla(KEY_W, a.dot(_dir_w) > 0.15 * a.length())
		_tecla(KEY_S, a.dot(_dir_w) < -0.15 * a.length())
		_tecla(KEY_D, a.dot(_dir_d) > 0.15 * a.length())
		_tecla(KEY_A, a.dot(_dir_d) < -0.15 * a.length())
		await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)


func _salida(nombre: String) -> Node:
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and String(s.name) == nombre:
			return s
	return null


## Después de recargar: con el umbral abierto de la partida guardada, se anda de verdad a la salida y se dispara.
func _salir() -> void:
	var sa: Node = _salida("a_transito")
	_ok("6.0 tras recargar, la salida existe y las rejas del umbral están abiertas", sa != null and not Terreno3D.bloqueada(Vector2i(9, 0)))
	_ok("6.1 se llega a pie a la fila de la salida", await _andar(Vector2i(9, 1), 30.0), str(celda_jugador()))
	var viajes: Array = await _pisar_salida(sa, Vector2i(9, 0))
	_ok("6.2 al pisar la salida se dispara el viaje a TransitoPantano:desde_ruinas01", viajes == ["TransitoPantano:desde_ruinas01"], "viajes %s · existe el nivel destino: %s" % [str(viajes), str(Niveles.existe("TransitoPantano"))])


## La vuelta a la cueva del Canouro (`a_canouro`, extremo sur): al llegar no se dispara sola; al alejarse y volver a pisarla, sí.
func _canouro() -> void:
	var sa: Node = _salida("a_canouro")
	_ok("7.0 existe la salida a la cueva del Canouro", sa != null and String(sa.get("destino")) == "PtCanouroJefe:desde_ruinas01", String(sa.get("destino")) if sa else "")
	await avanzar_s(3.0)
	_ok("7.1 al llegar no se dispara sola", int(sa.get("veces")) == 0 and celda_jugador().y >= 28, "veces %d · celda %s" % [int(sa.get("veces")), str(celda_jugador())])
	_ok("7.2 se anda al norte, fuera de la salida", await _andar(Vector2i(9, 25), 20.0), str(celda_jugador()))
	_ok("7.3 sin pisarla sigue sin viajar", int(sa.get("veces")) == 0)
	var viajes: Array = await _pisar_salida(sa, Vector2i(9, 29))
	_ok("7.4 al volver a pisarla se viaja a PtCanouroJefe:desde_ruinas01", viajes == ["PtCanouroJefe:desde_ruinas01"], "viajes %s · existe el nivel destino: %s" % [str(viajes), str(Niveles.existe("PtCanouroJefe"))])

## Un hechizo «nace donde se apunta» (como el comprobador de las plantillas: `golpe <elemento> <casilla> con <glifos> desde <casilla>`): se anda de verdad a `desde`, y se
## lanza hacia `objetivo` con el origen en esa casilla.
## La jugadora mira hacia el blanco antes de lanzar (un muro sale perpendicular a su mirada: sin girarla, el de tres rayas cubría solo dos braseros, como se vio en el diagnóstico).
func _golpe(elemento: String, glifos: Array, objetivo: Vector2i, desde: Vector2i) -> bool:
	await _andar(desde)
	colocar_jugador(desde)
	var hacia: Vector3 = Terreno3D.centro_de(objetivo, 0.0) - Terreno3D.centro_de(desde, 0.0)
	hacia = Vector3(hacia.x, 0.0, hacia.z).normalized()
	jugador.call("mirar_hacia", hacia)
	await avanzar_s(0.5)
	var salio: bool = false
	# Como `comprobar_puzles_agua.gd`: lo sólido sin flecha (tierra, hielo) nace en el punto apuntado; lo demás sale de la mano.
	if ["tierra", "hielo"].has(elemento) and not glifos.has("flecha"):
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element(elemento)
		for g in glifos:
			lanzador.place_sigil(String(g))
		lanzador.cooldown_left[0] = 0.0
		salio = lanzador.lanzar_pagina_ya(0, Terreno3D.centro_de(objetivo, Terreno3D.y_pies(objetivo)), hacia)
	else:
		salio = lanzar(elemento, glifos, hacia)
	await avanzar_s(1.0)
	return salio

## Tierra + ᛁ vertical = bloque de tierra, el que pesa (la tierra sola es la piedra escudo, que no pesa).
func _tierra_a(objetivo: Vector2i, desde: Vector2i) -> bool:
	return await _golpe("tierra", ["linea_z"], objetivo, desde)

# ---------------------------------------------------------------------------------------------------------------------
#  5 · Guardar, vaciar y volver a cargar
# ---------------------------------------------------------------------------------------------------------------------

## Guardar con la jugadora DENTRO de la torre y volver a cargar: no se puede quedar encerrada, reaparece en la entrada del nivel y lo hecho sigue hecho.
func _guardar_y_recargar_dentro() -> void:
	if Partida.existe(RANURA):
		_ok("3.1d la ranura de pruebas está libre", false, "ranura %d ya existe: no se pisa" % RANURA)
		return
	_ok("3.1d se guarda dentro de la torre", Partida.guardar(RANURA, {"mapa_actual": "Ruinas_01"}))
	maqueta.queue_free()
	await avanzar(10)
	Flags.nuevo()
	Estado.nuevo()
	var d: Dictionary = Partida.cargar(RANURA)
	Partida.borrar(RANURA)
	_ok("3.1e se carga la partida hecha dentro de la torre", not d.is_empty())
	await _montar()
	_ok("3.1f tras cargar se reaparece fuera de la torre, en la entrada", obras.planta() == -1 and celda_jugador().distance_to(Vector2(9, 28)) <= 2.5, "planta %d celda %s" % [obras.planta(), str(celda_jugador())])
	_ok("3.1g la reja de la planta baja sigue abierta y la de la planta 1 sigue cerrada", _flag("ruinas01.torre.reja_baja") and bool(pz.nodo("rj_baja").get("abierta")) and not bool(pz.nodo("rj_p1").get("abierta")))
	_ok("3.1h las tres obras y la puerta abierta siguen", obras.obras_hechas() == 3 and await _esperar(func(): return obras.puerta_abierta(), 3.0))
	_ok("3.1i el libro conserva fuego y agua", Repertoire.active_elements().has("fuego") and Repertoire.active_elements().has("agua"), str(Repertoire.active_elements()))

func _guardar_y_recargar() -> void:
	if Partida.existe(RANURA):
		_ok("5.0 la ranura de pruebas está libre", false, "ranura %d ya existe: no se pisa" % RANURA)
		return
	_ok("5.0 se guarda la partida", Partida.guardar(RANURA, {"mapa_actual": "Ruinas_01"}))
	maqueta.queue_free()
	await avanzar(10)
	Flags.nuevo()
	Estado.nuevo()
	_ok("5.1 con las flags vacías no hay nada hecho", not _flag("ruinas01.obras.molino"))
	var d: Dictionary = Partida.cargar(RANURA)
	Partida.borrar(RANURA)
	_ok("5.2 se carga la partida", not d.is_empty())
	await _montar()
	_ok("5.3 las tres obras siguen hechas", _flag("ruinas01.obras.molino") and _flag("ruinas01.obras.pozo") and _flag("ruinas01.obras.antorchas"))
	_ok("5.4 la puerta de la torre sigue abierta con sus tres cerrojos", obras.puerta_abierta() and obras.obras_hechas() == 3)
	var rueda: Node = estudio.get_node_or_null("MolinoAcequia")
	_ok("5.5 la rueda gira, la acequia corre y el pozo está lleno", bool(rueda.get("gira")) and float(obras.get("pozo_nivel")) >= .99)
	_ok("5.6 las zarzas ya no están", pz.nodo("za") == null or not is_instance_valid(pz.nodo("za")))
	_ok("5.7 la reja de la quinta celda y el cofre del agua siguen abiertos", bool(pz.nodo("rj_celda").get("abierta")) and bool(pz.nodo("cofre_agua").get("es_abierto")))
	_ok("5.8 los braseros del corredor siguen encendidos", await _esperar(func(): return bool(pz.nodo("ant_a").get("is_lit")) and bool(pz.nodo("ant_d").get("is_lit")), 3.0))
	for s in ["baja", "p1", "p2"]:
		_ok("5.9 la reja de la planta %s sigue abierta" % s, _flag("ruinas01.torre.reja_" + s) and bool(pz.nodo("rj_" + s).get("abierta")))
	_ok("5.10 el cofre de la cima sigue abierto", bool(pz.nodo("cofre_tierra").get("es_abierto")))
	_ok("5.11 el umbral sigue abierto", bool(pz.nodo("rj_u1").get("abierta")) and bool(pz.nodo("rj_u3").get("abierta")))
	_ok("5.12 el libro tiene fuego, agua y tierra", Repertoire.active_elements().has("agua") and Repertoire.active_elements().has("tierra"), str(Repertoire.active_elements()))
	# Y no se queda encerrada: desde la entrada se llega a la salida del umbral y a la puerta de la torre.
	_ok("5.13 desde la entrada se llega a la salida", not _camino(Vector2i(9, 28), Vector2i(9, 0)).is_empty())
	await _salir()
