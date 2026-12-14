extends "res://herramientas/escenario_base.gd"
## 11/12 · MEDIR EL PARPADEO DE LOS GOBLINS. Cuenta los «ping-pong» de animación: ir del clip A al B y volver a A en menos de PING_MAX s (un tirón visible, porque la mezcla
## dura 0,15 s y un `travel` pedido a mitad de fundido espera a que acabe). Se mira el CLIP (`Pj3D.animacion_actual`, fotograma a fotograma) y no solo `ArbolAnimPj.estado_cambiado`,
## porque walk y walk02 son el mismo estado «andar» y el cambio entre ellos no emite señal. Con la señal se cuenta además los cambios de estado, como contraste.
## Es una MEDIDA (no falla): imprime una tabla por caso y goblin y otra por par de clips. Con `-- --ver` imprime también la secuencia de clips de cada caso.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_parpadeo_goblin.gd [-- --ver]
## Casos (20 s simulados cada uno, la jugadora siempre invulnerable):
##   persecucion   la jugadora quieta a 5,2 u del goblin (dentro de RADIO_DETECCION): se acerca, ataca y descansa (guerrero, arquero, asesino)
##   quieta_6_5    el arquero con la jugadora clavada a 6,5 u (ARQUERO_ALCANCE)        quieta_2_4  idem a 2,4 u (ARQUERO_MIN)
##   paseo         la jugadora se pasea a 3 u/s de un lado a otro delante del goblin (todos)
##   fuego         una pared de casillas quemadas entre goblin y jugadora (guerrero y arquero)
##   escudo        guerrero con escudo ardiendo que recibe un golpe cada 1,5 s

const FILA: int = 22        ## la zona abierta del Bosque (x 1..12, filas 20..28); la fila 33 de las otras pruebas es casi toda pared
const DURACION: float = 20.0
const PING_MAX: float = 0.3
var _creados: Array = []
var _ver: bool = false
## clave "caso|goblin" -> {"cambios": int, "estados": int, "pp": int, "pares": {"A>B>A": n}, "sec": Array}
var _res: Dictionary = {}


func _pos(c: Vector2i) -> Vector3:
	return Vector3((float(c.x) + 0.5) * Terreno3D.casilla, Terreno3D.y_pies(c), (float(c.y) + 0.5) * Terreno3D.casilla)


func _enemigo(ids: Array, c: Vector2i) -> Combate3D:
	var p: Vector3 = _pos(c)
	var modelo: Pj3D = maqueta.call("_personaje", ids, p)
	if modelo == null:
		return null
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.position = p
	g.casa = p
	g.health = 100000.0
	g.vida_max = 100000.0
	_creados.append(g)
	_creados.append(modelo)
	return g


func _limpiar() -> void:
	var lista: Variant = maqueta.get("_goblins")
	for n in _creados:
		if is_instance_valid(n):
			if n is Combate3D:
				(n as Combate3D)._quitar_aviso()
			if lista is Array and n is Pj3D:
				(lista as Array).erase(n)
			(n as Node).queue_free()
	_creados.clear()
	for a in get_nodes_in_group(AvisoAtaque3D.GRUPO):
		(a as AvisoAtaque3D).cancelar()
	if Terreno3D.estados != null:
		for c in Terreno3D.estados.celdas(EstadosSuelo3D.QUEMADA):
			Terreno3D.estados.poner(c, EstadosSuelo3D.QUEMADA, false)
	Combate3D.olvidar_fuego()


func _poner_jugadora(p: Vector3) -> void:
	var j: Jugador3D = jugador as Jugador3D
	var pj: Node3D = j.get("pj") as Node3D
	if pj != null:
		pj.position = p
	j.position = p
	j.vida = 100000.0
	j._t_inv = 0.0
	j._roll_cd = 0.0
	j._t_roll = 0.0
	j._empuje = Vector3.ZERO


func _escenario() -> void:
	_ver = OS.get_cmdline_user_args().has("--ver")
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE, false)
	if maqueta == null or jugador == null or lanzador == null:
		return
	Repertoire.activate_all()
	await avanzar(20)
	var guerrero: Array = ["goblin_warrior_chibi"]
	var arquero: Array = ["goblin_archer_chibi"]
	var asesino: Array = ["goblin_asesino", "goblin_warrior_chibi"]
	for ids in [guerrero, arquero, asesino]:
		await _caso("persecucion", ids, "quieta", 5.2)
	await _caso("quieta_6_5", arquero, "persigue", 6.5)
	await _caso("quieta_2_4", arquero, "persigue", 2.4)
	await _caso("borde_6_5", arquero, "borde", 6.5)
	await _caso("borde_2_4", arquero, "borde", 2.4)
	for ids in [guerrero, arquero, asesino]:
		await _caso("paseo", ids, "paseo", 5.2)
	for ids in [guerrero, arquero]:
		await _caso("fuego", ids, "fuego", 5.2)
	await _caso("escudo", guerrero, "escudo", 3.0)
	_informe()
	await _bloqueos_fuego()
	print("FALLOS (bloqueo de fuego): %d" % _fallos)


## Monta un goblin a (10, FILA) con la jugadora a `dist` u hacia el oeste (modo: quieta, paseo, fuego, escudo) y mide DURACION s.
func _caso(nombre: String, ids: Array, modo: String, dist: float) -> void:
	var g: Combate3D = null
	if modo == "escudo":
		var p: Vector3 = _pos(Vector2i(10, FILA))
		g = Escudo3D.invocar_goblin_escudo(maqueta, p, jugador as Jugador3D, lanzador)
		if g != null:
			g.casa = p
			g.health = 100000.0
			g.vida_max = 100000.0
			_creados.append(g)
			_creados.append(g.pj)
	else:
		g = _enemigo(ids, Vector2i(10, FILA))
	if g == null:
		print("NO SE PUDO MONTAR %s %s" % [nombre, str(ids)])
		return
	var etiqueta: String = "escudo" if modo == "escudo" else String(ids[0]).replace("goblin_", "").replace("_chibi", "")
	var base: Vector3 = g.position
	var lado: Vector3 = Vector3(-1.0, 0.0, 0.0)
	_poner_jugadora(base + lado * dist)
	if modo == "fuego":
		for dz in range(-4, 7):
			var c: Vector2i = Vector2i(9, FILA + dz)
			Terreno3D.estados.poner(c, EstadosSuelo3D.QUEMADA, true, 1.0, 0.0)       # 0 = no caduca
		Combate3D.olvidar_fuego()
	await avanzar(3)
	if modo == "escudo":
		g.escudo.prender()
	if modo == "persigue" or modo == "borde":
		g.estado = "persigue"
		g.objetivo = jugador
	var ev: Array = []                # [t, clip]
	var ev_s: Array = []              # [t, estado del árbol] (la señal `estado_cambiado`: ve también los A→B→A dentro de un mismo fotograma)
	var arbol: ArbolAnimPj = g.pj.arbol()
	var t0: float = reloj.t
	if arbol != null:
		arbol.estado_cambiado.connect(func(_de: String, a: String) -> void: ev_s.append([reloj.t - t0, a]))
	var ultimo: String = ""
	var prox_golpe: float = 1.0
	while reloj.t - t0 < DURACION:
		await process_frame
		var t: float = reloj.t - t0
		if not is_instance_valid(g) or g.muerto:
			break
		match modo:
			"quieta", "persigue", "fuego":
				_poner_jugadora(Vector3(base.x - dist, base.y, base.z))      # clavada en el mundo (no se mueve con el goblin)
			"paseo":
				# de ida y vuelta por la línea del goblin, a 3 u/s, entre 3 y 13 u delante
				var fase: float = fmod(t * 3.0, 20.0)
				var d: float = 3.0 + (fase if fase < 10.0 else 20.0 - fase)
				_poner_jugadora(Vector3(g.position.x - d, base.y, base.z))
			"borde":
				# la distancia a la jugadora oscila ±0,6 u alrededor de `dist` (periodo 3 s), medida desde el goblin (que se mueve)
				_poner_jugadora(Vector3(g.position.x - dist - 0.6 * sin(t * TAU / 3.0), base.y, g.position.z))
			"escudo":
				_poner_jugadora(Vector3(base.x - 4.0, base.y, base.z))
		if modo == "escudo" and t >= prox_golpe:
			prox_golpe += 1.5
			g.receive_damage(1.0)
		if _ver and int(t * 30.0) % 60 == 0:
			print("  [%s|%s t=%.1f] estado=%s moviendo=%d v=%.2f dist=%.2f clip=%s" % [nombre, etiqueta, t, g.estado, g.moviendo, g._v_avance, g.position.distance_to(jugador.position), g.pj.animacion_actual])
		var clip: String = g.pj.animacion_actual
		if clip != "" and clip != ultimo:
			ev.append([t, clip])
			ultimo = clip
	_contar(nombre + "|" + etiqueta, ev, ev_s)
	_limpiar()
	await avanzar(5)


func _pingpong(ev: Array) -> Dictionary:
	var r: Dictionary = {"cambios": maxi(ev.size() - 1, 0), "pp": 0, "pares": {}}
	for i in range(ev.size() - 2):
		var a: String = ev[i][1]
		var b: String = ev[i + 1][1]
		var c: String = ev[i + 2][1]
		if a == c and a != b and float(ev[i + 2][0]) - float(ev[i + 1][0]) < PING_MAX:
			r["pp"] = int(r["pp"]) + 1
			var par: String = "%s<>%s" % [a, b] if a < b else "%s<>%s" % [b, a]
			(r["pares"] as Dictionary)[par] = int((r["pares"] as Dictionary).get(par, 0)) + 1
	return r


func _contar(clave: String, ev: Array, ev_s: Array) -> void:
	_res[clave] = {"clip": _pingpong(ev), "estado": _pingpong(ev_s), "sec": ev, "sec_s": ev_s}


func _informe() -> void:
	print("")
	print("=== PING-PONG (A>B>A en < %.1f s) por caso y goblin, en %.0f s simulados ===" % [PING_MAX, DURACION])
	print("%-24s | CLIPS (pp = ping-pong, pares)         | ESTADOS DEL ARBOL (señal)" % "caso|goblin")
	var total_c: int = 0
	var total_s: int = 0
	var pares: Dictionary = {}
	for k in _res:
		var c: Dictionary = _res[k]["clip"]
		var e: Dictionary = _res[k]["estado"]
		total_c += int(c["pp"])
		total_s += int(e["pp"])
		for src in [["clip", c], ["estado", e]]:
			for p in (src[1]["pares"] as Dictionary):
				var kk: String = "%s [%s]" % [p, src[0]]
				pares[kk] = int(pares.get(kk, 0)) + int((src[1]["pares"] as Dictionary)[p])
		print("%-24s | cambios %3d pp %3d %s | cambios %3d pp %3d %s" % [k, c["cambios"], c["pp"], str(c["pares"]), e["cambios"], e["pp"], str(e["pares"])])
	print("TOTAL ping-pong: clips %d · estados %d" % [total_c, total_s])
	print("--- por par ---")
	for p in pares:
		print("  %-30s %d" % [p, pares[p]])
	if _ver:
		for k in _res:
			var s1: PackedStringArray = []
			for e in (_res[k]["sec"] as Array):
				s1.append("%.2f:%s" % [float(e[0]), e[1]])
			print("SEC %s  %s" % [k, " ".join(s1)])
			var s2: PackedStringArray = []
			for e in (_res[k]["sec_s"] as Array):
				s2.append("%.2f:%s" % [float(e[0]), e[1]])
			print("SEC_ESTADOS %s  %s" % [k, " ".join(s2)])


## 11/12 · El fuego que da DE FRENTE al escudo: primero el gesto del bloqueo (lanzar_bloqueo) y después, si arde, el bucle del brazo (lanzar_brazo_ardiendo), sin ping-pong
## entre ellos ni pasos por idle/walk. Tres casos, con el goblin quieto de cara a la jugadora, el impacto a 1 s y 2,5 s mirados después:
##   seco       → [lanzar_bloqueo, lanzar_brazo_ardiendo]
##   mojado     → [lanzar_bloqueo] y luego lo que toque (el escudo se seca y no arde; sin empuje)
##   ya ardia   → [lanzar_brazo_ardiendo (antes del impacto), lanzar_bloqueo, lanzar_brazo_ardiendo]
func _bloqueos_fuego() -> void:
	var fuego: Hechizo = Hechizo.construir(load("res://nucleo/fire_rune.tres") as RuneData, {})
	for modo in ["seco", "mojado", "ya_ardia"]:
		var p: Vector3 = _pos(Vector2i(10, FILA))
		var g: Combate3D = Escudo3D.invocar_goblin_escudo(maqueta, p, jugador as Jugador3D, lanzador)
		if g == null:
			continue
		_creados.append(g)
		_creados.append(g.pj)
		g.casa = p
		g.health = 100000.0
		g.vida_max = 100000.0
		g.quieto = true
		g.mirada = Vector3(-1.0, 0.0, 0.0)
		g.pj.mirar(g.mirada, 1.0)
		_poner_jugadora(p + Vector3(-4.0, 0.0, 0.0))
		await avanzar(5)
		var e: Escudo3D = g.escudo
		if modo == "mojado":
			e.mojado_t = 6.0
		if modo == "ya_ardia":
			e.prender()
		var ev_s: Array = []
		var t0: float = reloj.t
		g.pj.arbol().estado_cambiado.connect(func(_de: String, a: String) -> void: ev_s.append([reloj.t - t0, a]))
		await avanzar_s(1.0)
		var n0: int = ev_s.size()
		var para: bool = e.para(Vector3(1.0, 0.0, 0.0), fuego)          # la bola viaja hacia el este: da de frente al goblin que mira al oeste
		await avanzar_s(2.5)
		var nombres: Array = []
		for x in ev_s:
			nombres.append(String(x[1]))
		var tras: Array = nombres.slice(n0)
		var pp: Dictionary = _pingpong(ev_s)
		print("BLOQUEO_FUEGO %s: estados %s · tras el impacto %s · pp %d" % [modo, str(nombres), str(tras), int(pp["pp"])])
		_ok("F0 %s: el escudo para la bola de frente" % modo, para)
		_ok("F0 %s: sin ping-pong de estados" % modo, int(pp["pp"]) == 0)
		match modo:
			"seco":
				_ok("F1 fuego sobre escudo seco: lanzar_bloqueo y luego lanzar_brazo_ardiendo, nada más", tras == ["lanzar_bloqueo", "lanzar_brazo_ardiendo"])
			"mojado":
				_ok("F2 fuego sobre escudo mojado: lanzar_bloqueo (y el escudo no arde)", tras.size() >= 1 and tras[0] == "lanzar_bloqueo" and not e.esta_ardiendo() and not tras.has("lanzar_brazo_ardiendo"))
			"ya_ardia":
				_ok("F3 fuego sobre escudo que ya arde: lanzar_bloqueo corto y vuelve el bucle", tras == ["lanzar_bloqueo", "lanzar_brazo_ardiendo"])
		_limpiar()
		await avanzar(5)
