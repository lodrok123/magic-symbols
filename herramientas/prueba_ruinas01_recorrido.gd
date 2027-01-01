extends "res://herramientas/escenario_base.gd"
## 21-22/12/2026 · GONDEMUNDE DE PUNTA A PUNTA, A PIE, CON HECHIZOS REALES Y VIAJANDO DE VERDAD ENTRE SUS NIVELES (Ruinas_01, GondCasas, GondPrision, GondTorre).
## Con el libro de la ruta (fuego y agua al entrar: el agua se gana en Monte Sumicio): se enciende el corredor (dos braseros abren la quinta celda), se baja por la trampilla a la Prisión Moura y se
## devuelven sus tres ramales al aljibe (se guarda y se recarga a mitad), se sale al claustro con el pozo lleno, se hacen las antorchas y el molino, se sube la Torre de Hedra, se coge el sello
## de tierra, se tiende la pasarela de la cima, se baja con la grúa, se pone tierra en la placa del umbral y se pisa la salida. Al final se guarda, se vacía y se recarga.
##   -- C   solo la vuelta a Monte Sumicio (a_sumicio)     -- A   prisión → antorchas → molino     -- B   antorchas → molino → prisión     -- T   solo la torre (obras puestas a mano)
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ruinas01_recorrido.gd -- A
## Acaba con «FALLOS: n». Lo que no hace: no mira las imágenes (eso, las capturas) y la salida a TransitoPantano solo se comprueba hasta pisar la salida.

const Torre = preload("res://escenas/gondemunde_torre.gd")
const RANURA: int = 9
const CARPETA: String = "user://partidas_prueba_gondemunde/"      ## las partidas de esta prueba (también el autoguardado de los viajes) no tocan las de verdad

static var SALAS: String = OS.get_environment("MS_SALAS") if OS.has_environment("MS_SALAS") else "res://docs/conceptos/gondemunde_subniveles/salas.json"

var pz: Node
var obras: Node
var estudio: Node3D
var _teletransportes: int = 0
var _pasos: int = 0
var _salas: Dictionary = {}              ## id de sala → {x, y, pref} (docs/conceptos/gondemunde_subniveles/salas.json)


func _escenario() -> void:
	kit_de_pruebas = false
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var orden: String = a[0] if a.size() > 0 else "A"
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"
	# 22/12/2026: sin este archivo (una copia del repo sin docs/conceptos) la prueba se cortaba aquí y acababa en «FALLOS: 0» sin mirar nada.
	if not FileAccess.file_exists(SALAS):
		_ok("0.0 está " + SALAS, false, "sin él no se prueba nada; pasa otra ruta en MS_SALAS")
		return
	for s in JSON.parse_string(FileAccess.get_file_as_string(SALAS)):
		_salas[String(s["cid"])] = s
	Flags.nuevo()
	Estado.nuevo()
	# Los glifos de cofre de los bosques (Niveles.HECHIZOS_RUTA). 01/01/2027: desde el 31/12 el Pulso (raido) también se gana, en la campana del Bosque 01, y ya no
	# viene con el libro de la ruta: sin él la prueba no podía lanzar «flecha + raido» en la cañería de la prisión («Aún no conoces ese sello») y fallaba en cadena.
	for g in ["raido", "rebote", "buscar", "suelo"]:
		Flags.i().poner("global.glifo." + g)
	await _montar()
	if orden == "C":
		await _canouro()
		return
	_ok("0.1 el libro de entrada es el de la ruta: fuego y agua", Array(Repertoire.active_elements()) == ["fuego", "agua"], str(Repertoire.active_elements()))
	print("   glifos de entrada: ", Repertoire.active_sigils())
	if orden == "H":
		await _casas()
	elif orden == "T":
		Flags.i().poner("ruinas01.obras.pozo")
		Flags.i().poner("ruinas01.obras.antorchas")
		Flags.i().poner("ruinas01.obras.molino")
		await _torre()
	else:
		if orden == "A":
			await _quinta_celda()
			await _prision()
			await _antorchas()
			await _molino(false)
		else:
			await _molino(true)          # 22/12: se llega con agua, así que el molino se puede hacer nada más entrar, sin haber pisado la cárcel
			await _quinta_celda()
			await _antorchas()
			await _prision()
		await _torre()
		await _umbral()
		await _guardar_y_recargar()
	print("   teletransportes: %d · tramos andados: %d" % [_teletransportes, _pasos])
	_ok("8.0 teletransportes: 0 (todo el recorrido se anda de verdad)", _teletransportes == 0, "%d tramos no se completaron" % _teletransportes)
	for n in range(Partida.RANURAS_MAX + 2):
		Partida.borrar(n)


# ---------------------------------------------------------------------------------------------------------------------
#  Montaje y movimiento
# ---------------------------------------------------------------------------------------------------------------------

func _montar() -> void:
	await cargar(Niveles.escena_de("Ruinas_01"), false)
	current_scene = maqueta                  # los viajes de verdad (Niveles.ir_a) cuelgan el nivel nuevo como escena en curso
	_dir_w = Vector2.ZERO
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
	var v0: int = _cambios()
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
		if _cambios() != v0:
			await _asentar()
			return true
		if not llego:
			_teletransportes += 1
			_ok("andar a %s: llega andando" % str(ruta[j]), false, "se quedó en %s (venía de %s)" % [str(celda_jugador()), str(ruta[i])])
			colocar_jugador(ruta[j])
			await avanzar(3)
		i = j
	return celda_jugador() == meta


## Cuántas veces ha cambiado de sitio sin andar: viajes entre niveles y tramos de escalera.
func _cambios() -> int:
	var n: int = Niveles.viajes.size() * 1000
	var e: Node = get_first_node_in_group("escaleras_planta")
	return n + (int(e.get("veces_planta")) if e != null else 0)


## Espera a que acabe el viaje o el fundido de la escalera y vuelve a apuntar maqueta, jugadora y puzles (el nivel puede ser otro).
func _asentar() -> void:
	await _esperar(func(): return not Niveles.en_curso, 60.0)
	if current_scene != maqueta and current_scene != null:
		maqueta = current_scene
		var t0: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 60000 and not Niveles._lista(self, maqueta):
			await process_frame
		lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
		jugador = lanzador.jugador
		pz = maqueta.get_node_or_null("Puzles")
		obras = maqueta.get_node_or_null("ObrasGondemunde")
		estudio = maqueta.get_node_or_null("Gondemunde") as Node3D
		_dir_w = Vector2.ZERO
		_ok("   %s monta sin avisos de puzle" % str(maqueta.get("nivel")), pz != null and (pz.get("avisos") as Array).is_empty(), str(pz.get("avisos")) if pz != null else "")
		if obras != null:
			await _esperar(func(): return bool(obras.get("listo")), 20.0)
		await avanzar(20)
	var e: Node = get_first_node_in_group("escaleras_planta")
	if e != null:
		await _esperar(func(): return not bool(e.get("en_transicion")), 3.0)
	await avanzar(3)


func _nivel() -> String:
	return String(maqueta.get("nivel"))


## Con E, junto a una salida `modo=usar`.
func _usar_e() -> void:
	var v0: int = _cambios()
	_tecla(KEY_E, true)
	await avanzar(2)
	_tecla(KEY_E, false)
	await _esperar(func(): return _cambios() != v0, 3.0)
	await _asentar()


## La casilla del mapa de una casilla local de una sala; y la pieza de una sala.
func _en(cid: String, x: int, y: int) -> Vector2i:
	return Vector2i(int(_salas[cid]["x"]) + x, int(_salas[cid]["y"]) + y)


func _pza(cid: String, id: String) -> Node:
	return pz.nodo(String(_salas[cid]["pref"]) + id)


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
		if _cambios() != v0 or not is_instance_valid(jugador):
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
	_ok("1.1 la reja de la quinta celda está cerrada y la trampilla dentro", rj != null and not bool(rj.get("abierta")) and pz.nodo("a_prision") != null)
	var d_celda: Vector2i = Vector2i(10, 8)
	_ok("1.2 la casilla de la reja está bloqueada y la del cofre, no es llegable aún", Terreno3D.bloqueada(d_celda) and _camino(Vector2i(9, 28), Vector2i(13, 8)).is_empty())
	# Los cuatro braseros del corredor: los dos de la puerta primero.
	var a: Node3D = pz.nodo("ant_a")
	var b: Node3D = pz.nodo("ant_b")
	_ok("1.3 la jugadora llega a pie al corredor de la cárcel", await _andar(Vector2i(9, 9), 14.0), str(celda_jugador()))
	await _flecha_a(a, Vector2i(9, int(Terreno3D.celda_de(a.global_position).y)))
	_ok("1.4 con un brasero la reja sigue cerrada", bool(a.get("is_lit")) and not bool(rj.get("abierta")), "a=%s" % str(a.get("is_lit")))
	await _flecha_a(b, Vector2i(9, int(Terreno3D.celda_de(b.global_position).y)))
	await avanzar_s(1.0)
	_ok("1.5 con los dos braseros de la puerta, la reja sube", bool(b.get("is_lit")) and await _esperar(func(): return bool(rj.get("abierta")), 3.0))
	_ok("1.6 la reja abierta deja un camino a la celda", not _camino(celda_jugador(), Vector2i(13, 8)).is_empty())
	_ok("1.7 la flag de la reja queda puesta", _flag("ruinas01.celda5.abierta"))
	_ok("1.9 se entra a la celda andando, por encima de la trampilla, sin que se dispare", await _andar(Vector2i(12, 8), 14.0) and _nivel() == "Ruinas_01", str(celda_jugador()))
	_ok("1.10 la celda no da ningún sello: se sigue con fuego y agua", Array(Repertoire.active_elements()) == ["fuego", "agua"], str(Repertoire.active_elements()))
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


## La Prisión Moura entera: baja por la trampilla, las tres alas, el aljibe y la salida al claustro. Guarda y recarga con un ramal hecho.
func _prision() -> void:
	_ok("2.b.0 el pozo está seco", not _flag("ruinas01.obras.pozo") and float(obras.get("pozo_nivel")) <= 0.01)
	_ok("2.b.1 se llega a la trampilla de la quinta celda", await _andar(Vector2i(11, 8), 40.0), str(celda_jugador()))
	await _usar_e()
	_ok("2.b.2 E baja a la Prisión Moura", _nivel() == "GondPrision", _nivel())
	if _nivel() != "GondPrision":
		return
	_ok("2.b.3 el libro lleva fuego y agua, como arriba", Repertoire.active_elements().has("fuego") and Repertoire.active_elements().has("agua") and Repertoire.active_sigils().size() >= 4, "%s %s" % [str(Repertoire.active_elements()), str(Repertoire.active_sigils())])
	# Ala este: el último guardia y las bocas de fuego.
	var ca: Node = _pza("gs_calefactor", "ca")
	jugador.set("vida", 100.0)
	await _andar(_en("gs_calefactor", 4, 6), 40.0)
	for _k in 6:
		if not is_instance_valid(ca) or not bool(ca.get("arde_siempre")):
			break
		jugador.set("vida", 100.0)
		await _golpe("agua", ["flecha"], Lanzador3D.celda_de((ca as Node3D).position), celda_jugador())
	_ok("2.b.4a la flecha de agua apaga al guardia: ya no arde por sí solo", not is_instance_valid(ca) or not bool(ca.get("arde_siempre")), "arde_siempre %s, quemando %.1f, vida %.0f, a %.1f u" % [str(ca.get("arde_siempre")), float(ca.get("quemando")), float(ca.get("health")), (ca as Node3D).global_position.distance_to(jugador.global_position)] if is_instance_valid(ca) else "muerto")
	_ok("2.b.4b vencidos el guardia y el limo, se abre su reja", await _vencer(pz.nodo("cat5_vg"), "gondprision.gs_calefactor.limpio"))
	await avanzar_s(1.5)
	await _golpe("agua", ["flecha"], _en("gs_ronda", 0, 5), _en("gs_ronda", 2, 6))
	await _golpe("agua", ["flecha"], _en("gs_ronda", 0, 3), _en("gs_ronda", 3, 4))
	await _golpe("agua", ["flecha"], _en("gs_ronda", 5, 1), _en("gs_ronda", 5, 2))
	_ok("2.b.4 el ramal este corre", await _esperar(func(): return _flag("gondprision.gs_ronda.ramal"), 4.0))
	await _recargar_en("GondPrision", "desde_celda", "2.b.5")
	_ok("2.b.6 tras recargar, el ramal sigue abierto y la reja del guardia también", _flag("gondprision.gs_ronda.ramal") and bool(_pza("gs_calefactor", "rj").get("abierta")))
	# Ala norte: las tres pilas y la cañería.
	# 29/12/2026: una pila sana (8 s) y dos rajadas (0,6 s) en fila: primero la sana y luego el haz a lo largo de las otras dos.
	await _golpe("agua", ["flecha"], _en("gs_tres_pilas", 2, 5), _en("gs_tres_pilas", 4, 3))
	await _golpe("agua", ["linea_x"], _en("gs_tres_pilas", 5, 2), _en("gs_tres_pilas", 4, 2))
	_ok("2.b.7 la pila sana y después un haz a las dos rajadas abren la reja", await _esperar(func(): return bool(_pza("gs_tres_pilas", "rj").get("abierta")), 5.0))
	await _golpe("agua", ["flecha", "raido"], _en("gs_caneria", 4, 3), _en("gs_caneria", 2, 3))
	_ok("2.b.8 el pulso cruza bajo los barrotes: corre el ramal norte", await _esperar(func(): return _flag("gondprision.gs_caneria.ramal"), 5.0))
	# Ala oeste: el paso inundado (se llena hasta que flotan las tablas) y la acequia tapiada.
	var tb: Node3D = _pza("gs_desague", "tablas") as Node3D
	await _haz("agua", ["linea_x"], _en("gs_desague", 3, 5), Vector3(0, 0, -1), 2.5, tb)      # 29/12/2026: el haz llega a 2 casillas
	_ok("2.b.9 con más agua las tablas del paso inundado quedan a ras", await _esperar(func(): return bool(_pza("gs_desague", "tablas").get("a_ras")), 8.0))
	await _golpe("agua", ["flecha", "rebote"], _en("gs_acequia", 6, 5), _en("gs_acequia", 4, 2))
	_ok("2.b.10 la flecha que rebota llena la pila: corre el ramal oeste", await _esperar(func(): return _flag("gondprision.gs_acequia.ramal"), 5.0))
	# El aljibe: primero, la pelea de la nave (se juega en prueba_gondemunde_peleas.gd; aquí se les quita la vida).
	_ok("2.b.10b se vence a los tres de la nave", await _vencer(pz.nodo("vg_nave"), "gondprision.aljibe.limpio"))
	_ok("2.b.11 con los tres ramales el aljibe se llena y se abre la salida", await _esperar(func(): return _flag("gondprision.aljibe.lleno"), 60.0))
	var sa: Vector2i = pz.nodo("a_claustro").get("celdas")[0]
	await _andar(sa, 60.0)
	_ok("2.b.12 se cruza por las tablas y se sale al claustro", _nivel() == "Ruinas_01", "%s %s" % [_nivel(), str(celda_jugador())])
	_ok("2.b.13 el aljibe lleno es la obra del pozo", await _esperar(func(): return _flag("ruinas01.obras.pozo"), 5.0))
	_ok("2.b.14 el agua del pozo sube hasta el brocal", await _esperar(func(): return float(obras.get("pozo_nivel")) >= .99, 8.0), "%.2f" % float(obras.get("pozo_nivel")))


## Quita la vida a los enemigos de un vigía (y a los hijos del limo) hasta que se da por limpio. El combate de verdad se juega en prueba_gondemunde_peleas.gd.
func _vencer(vigia: Node, flag: String) -> bool:
	for _k in 15:
		if _flag(flag):
			return true
		jugador.set("vida", 100.0)
		for e in (vigia.get("vistos") as Array).duplicate():
			if is_instance_valid(e) and not bool(e.get("muerto")):
				e.call("receive_damage", 9999.0)
		await avanzar_s(1.0)
	return _flag(flag)


## Guarda en un subnivel, lo vacía todo y vuelve a cargarlo en la entrada dicha.
func _recargar_en(nivel: String, entrada: String, id: String) -> void:
	_ok("%s se guarda en %s" % [id, nivel], Partida.guardar(RANURA, {"mapa_actual": nivel, "entrada": entrada}))
	maqueta.queue_free()
	await avanzar(10)
	Flags.nuevo()
	Estado.nuevo()
	var d: Dictionary = Partida.cargar(RANURA)
	Partida.borrar(RANURA)
	_ok("%s se carga" % id, not d.is_empty())
	Niveles.entrada_pendiente = entrada
	await cargar(Niveles.escena_de(nivel), false)
	current_scene = maqueta
	pz = maqueta.get_node_or_null("Puzles")
	obras = null
	estudio = null
	_dir_w = Vector2.ZERO
	await avanzar(40)
	print("   recargada en ", nivel, " ", celda_jugador())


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
	var desde: Vector2i = Vector2i(ca.x, ca.y - 1) if ca.y < cb.y else Vector2i(ca.x, ca.y + 1)      # 29/12/2026: pegada a la primera; el haz llega a 2 casillas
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

## La torre entera, planta a planta, y la bajada con la grúa.
## Orden H: las cuatro casas del barrio (con fuego o empujando, y el lagar rompiendo sus tinajas). Se entra con E desde la calle, se sale andando y se vuelve a la misma puerta.
## El horno se resuelve aquí con una flecha; el lavadoiro, con la soga y un poco de agua; el barril de la bodega, en prueba_gondemunde_salas.gd.
func _casas() -> void:
	var a_lados: bool = OS.get_cmdline_user_args().has("lados")      # -- H lados: solo las cuatro casas de los lados
	for c in [["horno", Vector2i(7, 17), Vector2i(7, 9)], ["bodega", Vector2i(12, 17), Vector2i(21, 9)],
			["lagar", Vector2i(7, 20), Vector2i(21, 23)], ["lavadoiro", Vector2i(11, 20), Vector2i(7, 24)],
			["forja", Vector2i(4, 18), Vector2i(49, 9)], ["carbonera", Vector2i(4, 21), Vector2i(35, 24)],
			["barca", Vector2i(14, 21), Vector2i(35, 9)], ["aljibero", Vector2i(14, 18), Vector2i(49, 23)]]:
		var id: String = c[0]
		if a_lados and c[1].x != 4 and c[1].x != 14:
			continue
		# Las de los lados: el murete ocupa media casilla y la rejilla da por cerradas las de los pasos; se entra y se sale por la senda (columnas 5 y 13) andando con las teclas.
		var aqui: Vector2i = celda_jugador()
		if aqui.x <= 4 or aqui.x >= 14:
			_ok("%s: del rellano anterior a la senda" % id, await _mover(Vector2i(5 if aqui.x <= 4 else 13, 18 if aqui.y <= 18 else 20), 6.0, 0.35, _cambios()))
		if c[1].x != 4 and c[1].x != 14:
			await _andar(c[1], 30.0)
		else:
			await _andar(Vector2i(5 if c[1].x == 4 else 13, 18 if c[1].y == 18 else 20), 30.0)
			_ok("7.%s de la senda al rellano" % id, await _mover(c[1], 6.0, 0.35, _cambios()), str(celda_jugador()))
			var puerta := Vector2i(3 if c[1].x == 4 else 15, c[1].y)
			_ok("7.%s del rellano a la puerta" % id, await _mover(puerta, 6.0, 0.7, _cambios()))
			print("   a la puerta de %s: %s (se pide %s)" % [id, str(jugador.global_position), str(Terreno3D.centro_de(puerta, 0.0))])
		await _usar_e()
		_ok("7.%s con E se entra en la casa" % id, _nivel() == "GondCasas" and _celda_a_menos(c[2], 1), "%s %s" % [_nivel(), str(celda_jugador())])
		if _nivel() != "GondCasas":
			continue
		if id == "horno":
			_ok("7.horno antes no se llega al arcón", _camino(celda_jugador(), _pza("gs_horno", "cofre").get("celda")).is_empty())
			await _golpe("fuego", ["flecha"], _pza("gs_horno", "cp").get("celda"), _en("gs_horno", 2, 6))
			await _esperar(func(): return not _camino(celda_jugador(), _pza("gs_horno", "cofre").get("celda")).is_empty(), 10.0)
			_ok("7.horno el cabo quemado abre la reja", not _camino(celda_jugador(), _pza("gs_horno", "cofre").get("celda")).is_empty())
		elif id == "lagar":
			await _golpe("fuego", ["flecha"], _en("gs_lagar", 4, 3), _en("gs_lagar", 6, 3))
			await avanzar_s(4.0)
			_ok("7.lagar con una cuba volcada todavía falta", not bool(_pza("gs_lagar", "rj").get("abierta")), "%.2f u" % float(_pza("gs_lagar", "ma").get("profundidad")))
			await _andar(_en("gs_lagar", 5, 6))      # rodeando la pila: con agua no se pisa
			await _golpe("fuego", ["flecha"], _en("gs_lagar", 3, 3), _en("gs_lagar", 1, 3))
			_ok("7.lagar la segunda llega a la marca y abre la reja", await _esperar(func(): return bool(_pza("gs_lagar", "rj").get("abierta")), 8.0), "%.2f u" % float(_pza("gs_lagar", "ma").get("profundidad")))
			await _andar(_en("gs_lagar", 1, 6))      # y otra vez rodeándola para salir
		elif id == "lavadoiro":
			_ok("7.lavadoiro antes no se llega al arcón", _a_mano(_pza("gs_lavadoiro", "cofre")) > 2.7, "%.1f u" % _a_mano(_pza("gs_lavadoiro", "cofre")))
			await _golpe("fuego", ["flecha"], _pza("gs_lavadoiro", "soga").get("celda"), _en("gs_lavadoiro", 3, 5))
			_ok("7.lavadoiro con la soga quemada las dos pilas llegan a la marca y se abre la reja", await _esperar(func(): return bool(_pza("gs_lavadoiro", "rj").get("abierta")), 16.0))
			await _andar(_en("gs_lavadoiro", 2, 2), 12.0)
			await _mover(_en("gs_lavadoiro", 2, 2), 3.0, 0.1, _cambios())
			print("   en %s (se pide %s), arcón a %.2f u" % [str(celda_jugador()), str(_en("gs_lavadoiro", 2, 2)), _pza("gs_lavadoiro", "cofre").global_position.distance_to(jugador.global_position)])
			_tecla(KEY_E, true)
			await avanzar(2)
			_tecla(KEY_E, false)
			await avanzar_s(6.0)
			_cerrar_laminas()
			_ok("7.lavadoiro con E se abre el arcón", _flag("gondcasas.gs_lavadoiro.cofre"))
		elif id == "barca":
			_ok("7.barca antes no se llega al arcón", _a_mano(_pza("gs_barca", "cofre")) > 2.7, "%.1f u" % _a_mano(_pza("gs_barca", "cofre")))
			await _golpe("agua", ["flecha"], _pza("gs_barca", "pila").get("celda"), _en("gs_barca", 3, 5))
			_ok("7.barca con la pila mojada la barca vuelve al muelle", await _esperar(func(): return bool(_pza("gs_barca", "balsa").get("atracada")), 40.0))
			_ok("7.barca y el arcón queda a mano", _a_mano(_pza("gs_barca", "cofre")) <= 2.7, "%.1f u" % _a_mano(_pza("gs_barca", "cofre")))
		elif id == "forja":
			var rjf: Node = _pza("gs_forja", "rj")
			await _golpe("agua", ["flecha"], _pza("gs_forja", "pila").get("celda"), _en("gs_forja", 4, 4))
			_ok("7.forja la pila mojada levanta la reja", await _esperar(func(): return bool(rjf.get("abierta")), 3.0))
			await _mover(_en("gs_forja", 4, 2), 6.0, 0.3, _cambios())
			await avanzar_s(9.0)          # 23/12 (Pablo se quedó encerrado): la pila se seca a los 5 s y la reja sigue arriba
			_ok("7.forja cruzado el umbral, la reja no vuelve a bajar", bool(rjf.get("abierta")) and _flag("gondcasas.gs_forja.puerta"))
		elif id == "aljibero":
			await _haz("agua", ["linea_x"], _en("gs_cubo", 3, 5), Vector3(-1, 0, -0.5), 2.4, _pza("gs_cubo", "cb") as Node3D)
			_ok("7.aljibero el cubo lleno levanta la reja", await _esperar(func(): return bool(_pza("gs_cubo", "rj").get("abierta")), 6.0))
		elif id == "carbonera":
			await _golpe("agua", ["flecha"], _pza("gs_carbonera", "brasa").get("celda"), _en("gs_carbonera", 4, 6))
			await _golpe("agua", ["flecha"], _en("gs_carbonera", 4, 5), _en("gs_carbonera", 4, 7))
			await avanzar_s(3.0)
			_ok("7.carbonera todo apagado: la pasarela no se reaviva y la reja cede", bool(_pza("gs_carbonera", "puente").get("tendido")) and bool(_pza("gs_carbonera", "rj").get("abierta")))
		await _andar(c[2] + Vector2i(0, 1), 20.0)
		await _asentar()
		_ok("7.%s se sale a la misma puerta" % id, _nivel() == "Ruinas_01" and _celda_a_menos(c[1], 1), "%s %s" % [_nivel(), str(celda_jugador())])


## Lo cerca que se llega de `n` andando desde donde está la jugadora, sin pisar agua ni fosos (E alcanza 2,7 u).
func _a_mano(n: Node3D) -> float:
	var vistas: Dictionary = {celda_jugador(): true}
	var cola: Array = [celda_jugador()]
	var mejor: float = INF
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		var p: Vector3 = Terreno3D.centro_de(c, 0.0)
		mejor = minf(mejor, Vector2(p.x - n.global_position.x, p.z - n.global_position.z).length())
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not vistas.has(c + d) and Caminos3D.transitable(c + d) and not Terreno3D.bloqueada(c + d):
				vistas[c + d] = true
				cola.append(c + d)
	return mejor


func _celda_a_menos(c: Vector2i, n: int) -> bool:
	var d: Vector2i = (celda_jugador() - c).abs()
	return maxi(d.x, d.y) <= n


func _torre() -> void:
	_ok("3.0 las tres obras hechas: la puerta de la torre se abre", obras.obras_hechas() == 3 and await _esperar(func(): return obras.puerta_abierta(), 4.0))
	await avanzar_s(2.0)
	var p: Vector3 = estudio.to_global(Torre.puerta_pos())
	await _andar(Terreno3D.celda_de(p + Vector3(0, 0, 0.9)), 40.0)
	await _esperar(func(): return _nivel() == "GondTorre" or Niveles.en_curso, 4.0)
	await _asentar()
	_ok("3.1 al cruzar la puerta se entra a la Torre de Hedra", _nivel() == "GondTorre", _nivel())
	if _nivel() != "GondTorre":
		return
	await _golpe("agua", ["flecha"], _en("gs_pozo", 6, 6), _en("gs_pozo", 4, 7))
	_ok("3.2 el pozo se llena y las tablas suben", await _esperar(func(): return bool(_pza("gs_pozo", "rj").get("abierta")), 40.0))
	await _subir("3.3", _en("gs_pozo", 4, 0), "gs_cal")
	await _golpe("fuego", ["flecha"], _en("gs_cal", 6, 3), _en("gs_cal", 4, 3))
	await _golpe("agua", ["flecha"], _en("gs_cal", 6, 3), _en("gs_cal", 4, 3))
	await avanzar_s(1.5)
	await _subir("3.4", _en("gs_cal", 7, 3), "gt_caldera")
	await _golpe("agua", ["flecha"], _en("gt_caldera", 5, 3), _en("gt_caldera", 5, 6))
	await _golpe("fuego", ["flecha"], _en("gt_caldera", 5, 3), _en("gt_caldera", 5, 6))
	_ok("3.4b la caldera hierve y la rueda sube la reja", await _esperar(func(): return bool(_pza("gt_caldera", "rj").get("abierta")), 8.0))
	await _subir("3.4c", _en("gt_caldera", 4, 0), "gs_dos_tomas")
	# 29/12/2026: un cuenco que gotea junto a la reja y la otra toma, lejos.
	await _golpe("agua", ["linea_z"], _en("gs_dos_tomas", 5, 2), _en("gs_dos_tomas", 5, 3))
	# Corriendo: el cuenco aguanta 7,6 s y la flecha tarda 2 s en llegar al rincón; andando (5,2 s de camino) se vacía una décima antes.
	Input.action_press("correr")
	await _golpe("agua", ["flecha"], _en("gs_dos_tomas", 1, 7), _en("gs_dos_tomas", 3, 4))
	Input.action_release("correr")
	_ok("3.5 el cuenco lleno y la toma lejana abren la reja", await _esperar(func(): return bool(_pza("gs_dos_tomas", "rj").get("abierta")), 5.0))
	await _subir("3.6", _en("gs_dos_tomas", 4, 0), "gt_vigas")
	# Solo fuego: las tablas arden, caen y vuelven solas (es el camino lento; los de mojar y apagar los miden las `; prueba` de la sala).
	await _golpe("fuego", ["flecha"], _en("gt_vigas", 4, 2), _en("gt_vigas", 4, 6))
	_ok("3.6b las raíces arden", await _esperar(func(): return bool(_pza("gt_vigas", "pas").get("quemadas")), 8.0))
	await avanzar_s(14.0)
	_ok("3.6c pasado el fuego la pasarela está entera", bool(_pza("gt_vigas", "pas").get("entera")))
	await _subir("3.6d", _en("gt_vigas", 4, 0), "gs_hiedra")
	await _golpe("agua", ["flecha"], _en("gs_hiedra", 3, 5), _en("gs_hiedra", 3, 7))
	_ok("3.7 la hiedra tiende el paso", await _esperar(func(): return bool(_pza("gs_hiedra", "trama").get("tendido")), 12.0))
	await avanzar_s(5.0)          # la hiedra crece casilla a casilla (unos 4 s)
	await _subir("3.8", _en("gs_hiedra", 4, 0), "gs_cima")
	var cofre: Node = _pza("gs_cima", "cofre_tierra")
	_ok("3.9 se llega al cofre de la cima", await _andar(_en("gs_cima", 4, 5), 12.0), str(celda_jugador()))
	_ok("3.10 el cofre se abre y da el sello de tierra", bool(cofre.call("abrir")))
	await _esperar(func(): return bool(cofre.get("es_abierto")), 6.0)
	await _cerrar_laminas()
	await _libre_tras_cofre("3.cofre tierra", cofre as Node3D)
	_ok("3.11 el sello de tierra está en el libro", Repertoire.active_elements().has("tierra") and _flag("global.sello.tierra"), str(Repertoire.active_elements()))
	_ok("3.12 sin pasarela no se llega a la grúa", _camino(celda_jugador(), _en("gs_cima", 4, 0)).is_empty())
	await _mover(_en("gs_cima", 3, 5), 6.0, 0.35, _cambios())          # la prueba de las teclas la deja pegada al cofre: se rodea
	await _golpe("tierra", ["suelo", "flecha"], _en("gs_cima", 4, 2), _en("gs_cima", 4, 3))
	await _mover(_en("gs_cima", 4, 1), 8.0, 0.35, _cambios())          # en línea recta y con las teclas: las losas no quitan la sima del mapa de casillas
	_ok("3.13 la pasarela de tierra cruza el hueco", celda_jugador().y == _en("gs_cima", 4, 1).y, str(celda_jugador()))
	await _andar(_en("gs_cima", 4, 0), 10.0)
	_ok("3.14 la grúa baja a la calle", _nivel() == "Ruinas_01", _nivel())
	var v1: int = _cambios()
	var salida: Vector2i = celda_jugador()
	var destino: Vector2i = _celda_a_distancia(salida, 4)
	_ok("3.15 se anda 4 casillas sin que la torre se la vuelva a tragar", destino != Vector2i(-1, -1) and await _andar(destino, 12.0) and _cambios() == v1 and _nivel() == "Ruinas_01", "de %s a %s" % [str(salida), str(celda_jugador())])


## Sube por la escalera de una planta a la siguiente.
func _subir(id: String, escalera: Vector2i, a: String) -> void:
	await _andar(escalera, 20.0)
	var s: Dictionary = _salas[a]
	_ok("%s se sube a %s" % [id, a], Rect2i(int(s["x"]), int(s["y"]), int(s["w"]), int(s["h"])).has_point(celda_jugador()), str(celda_jugador()))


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
	await _andar(cp, 6.0)
	await avanzar_s(0.5)
	_ok("4.2b pisar la losa sin que ceda dice qué le falta", int(obras.get("avisos_losa")) == 1 and not bool(rj.get("abierta")), str(obras.get("avisos_losa")))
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
	# 22/12/2026 (hito 9): con la build acabando en Ruinas_01 la última reja NO viaja: enseña el final (señal «fin:Ruinas_01», flag demo.ruinas01.fin). Con la del pantano, viaja como antes.
	if HiloDemo.acaba_en(HiloDemo.FIN_RUINAS01):
		_ok("6.2 al pisar la salida sale el final de la build y no se viaja", viajes == ["fin:Ruinas_01"] and FinDemo.terminada(HiloDemo.FIN_RUINAS01) and not Niveles.en_curso, "viajes %s" % str(viajes))
	else:
		_ok("6.2 al pisar la salida se dispara el viaje a TransitoPantano:desde_ruinas01", viajes == ["TransitoPantano:desde_ruinas01"], "viajes %s · existe el nivel destino: %s" % [str(viajes), str(Niveles.existe("TransitoPantano"))])


## La vuelta a Monte Sumicio (`a_sumicio`, extremo sur; hasta el 22/12 `a_canouro`, a la sala vieja del Canouro): al llegar no se dispara sola; al alejarse y volver a pisarla, sí.
func _canouro() -> void:
	var sa: Node = _salida(HiloDemo.SALIDA_SUMICIO)
	_ok("7.0 existe la salida de vuelta a Monte Sumicio (22/12: ya no a la sala vieja del Canouro)", sa != null and String(sa.get("destino")) == "MonteSumicio:" + HiloDemo.ENTRADA_DESDE_GONDEMUNDE, String(sa.get("destino")) if sa else "")
	await avanzar_s(3.0)
	_ok("7.1 al llegar no se dispara sola", int(sa.get("veces")) == 0 and celda_jugador().y >= 28, "veces %d · celda %s" % [int(sa.get("veces")), str(celda_jugador())])
	_ok("7.2 se anda al norte, fuera de la salida", await _andar(Vector2i(9, 25), 20.0), str(celda_jugador()))
	_ok("7.3 sin pisarla sigue sin viajar", int(sa.get("veces")) == 0)
	var viajes: Array = await _pisar_salida(sa, Vector2i(9, 29))
	_ok("7.4 al volver a pisarla se viaja a MonteSumicio:desde_gondemunde", viajes == ["MonteSumicio:" + HiloDemo.ENTRADA_DESDE_GONDEMUNDE], "viajes %s · existe el nivel destino: %s" % [str(viajes), str(Niveles.existe("MonteSumicio"))])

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
	_ok("5.7 la reja de la quinta celda sigue abierta", bool(pz.nodo("rj_celda").get("abierta")))
	_ok("5.8 los braseros del corredor siguen encendidos", await _esperar(func(): return bool(pz.nodo("ant_a").get("is_lit")) and bool(pz.nodo("ant_d").get("is_lit")), 3.0))
	_ok("5.11 el umbral sigue abierto", bool(pz.nodo("rj_u1").get("abierta")) and bool(pz.nodo("rj_u3").get("abierta")))
	_ok("5.12 el libro tiene fuego, agua y tierra", Repertoire.active_elements().has("agua") and Repertoire.active_elements().has("tierra"), str(Repertoire.active_elements()))
	# Y no se queda encerrada: desde la entrada se llega a la salida del umbral y a la puerta de la torre.
	_ok("5.13 desde la entrada se llega a la salida", not _camino(Vector2i(9, 28), Vector2i(9, 0)).is_empty())
	await _salir()
