extends "res://herramientas/escenario_base.gd"
## 25/12/2026 · LOS TRES ATAJOS DE LA PRISIÓN MOURA («se abren desde el final de cada ramal» hacia la orilla SUR del vaso). Con el nivel recién cargado están cerrados y desde el aljibe
## no se entra por ellos; con el `ramal` de la sala puesto se abren, van y vuelven andando y no dan a la orilla norte.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_gondemunde_atajos.gd
const RUTA: String = "res://escenas/PruebaGondPrision.tscn"
## [nombre, ramal, rejas, casilla del final del ramal, casilla de la orilla sur, casillas del camino]
const ATAJOS: Array = [
	["acequia", "gs_acequia", ["atajo_acequia"], Vector2i(18, 7), Vector2i(22, 8), [Vector2i(19, 7), Vector2i(21, 7), Vector2i(21, 8)]],
	["bocas", "gs_ronda", ["atajo_bocas"], Vector2i(33, 4), Vector2i(30, 8), [Vector2i(31, 4), Vector2i(31, 8)]],
	["cañería", "gs_caneria", ["atajo_caneria", "atajo_caneria_b"], Vector2i(6, 3), Vector2i(22, 10), [Vector2i(20, 10)]],
]
const ORILLA_NORTE: Array = [Vector2i(23, 4), Vector2i(29, 4), Vector2i(26, 3)]
var z: Puzle3D = null


## Casillas a las que llega la jugadora andando desde `ini` con su choque de verdad (`_puede_estar`, a pasos de PASO u, como prueba_gondemunde_cierres: los muros finos dejan
## repisas que una inundación por casillas no ve), sin bajar al vaso (letra «c»: eso ya se podía antes) y con las escaleras de planta como paso.
const PASO: float = 0.23

func _alcanza(ini: Vector2i) -> Dictionary:
	var tramos: Dictionary = {}
	for e in get_nodes_in_group("escaleras_planta"):
		e.set_process(false)                         # al colocarla no debe viajar
		tramos.merge(e.get("tramos") as Dictionary)
	colocar_jugador(ini)
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var y0: float = jugador.global_position.y
	var cola: Array = [Terreno3D.centro_de(ini, y0)]
	var vistos: Dictionary = {_clave(cola[0]): true}
	var celdas: Dictionary = {ini: true}
	var usados: Dictionary = {}
	var i: int = 0
	while i < cola.size():
		var q: Vector3 = cola[i]
		i += 1
		var cq: Vector2i = Terreno3D.celda_de(q)
		if tramos.has(cq) and not usados.has(cq):
			usados[cq] = true
			var d: Vector3 = Terreno3D.centro_de(tramos[cq]["a"], y0)
			vistos[_clave(d)] = true
			celdas[tramos[cq]["a"]] = true
			cola.append(d)
		jugador.position = q
		for dir in [Vector3(PASO, 0, 0), Vector3(-PASO, 0, 0), Vector3(0, 0, PASO), Vector3(0, 0, -PASO)]:
			var n: Vector3 = q + dir
			var cn: Vector2i = Terreno3D.celda_de(n)
			if vistos.has(_clave(n)) or not Terreno3D.en_mapa(cn) or Terreno3D.letra_de(cn) == "c" or not bool(jugador.call("_puede_estar", n)):
				continue
			vistos[_clave(n)] = true
			celdas[cn] = true
			cola.append(n)
	jugador.set_physics_process(true)
	jugador.set_process(true)
	for e in get_nodes_in_group("escaleras_planta"):
		e.set_process(true)
	return celdas


func _clave(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / PASO), roundi(p.z / PASO))


## Anda hacia el tramo de escalera `c` y suelta las teclas en cuanto cambia de planta.
func _pisar(c: Vector2i) -> void:
	var e: Node = get_first_node_in_group("escaleras_planta")
	var v0: int = int(e.get("veces_planta"))
	var w: Vector2 = await _empuje(KEY_W)
	var d: Vector2 = await _empuje(KEY_D)
	var meta: Vector3 = Terreno3D.centro_de(c, 0.0)
	var t0: float = reloj.t
	while reloj.t - t0 < 12.0 and int(e.get("veces_planta")) == v0:
		var a: Vector2 = Vector2(meta.x - jugador.position.x, meta.z - jugador.position.z)
		_tecla(KEY_W, a.dot(w) > 0.15 * a.length())
		_tecla(KEY_S, a.dot(w) < -0.15 * a.length())
		_tecla(KEY_D, a.dot(d) > 0.15 * a.length())
		_tecla(KEY_A, a.dot(d) < -0.15 * a.length())
		await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	await avanzar_s(1.0)


func _montar(flags: Array) -> void:
	Flags.nuevo()
	Estado.nuevo()
	for f in flags:
		Flags.i().poner(String(f))
	if maqueta != null:
		maqueta.queue_free()
		maqueta = null
		await avanzar(8)
	await cargar(RUTA, false)
	z = maqueta.get_node_or_null("Puzles") as Puzle3D
	jugador.set("vida", 1.0e6)
	await avanzar_s(1.0)


## Anda casilla a casilla por `ruta` desde donde está; true si llega a la última.
func _andar_por(ruta: Array) -> bool:
	for c in ruta:
		if not await mover_hacia(c, 12.0, 0.2):
			return false
	return true


func _escenario() -> void:
	await _montar([])
	var desde_aljibe: Dictionary = _alcanza(Vector2i(22, 8))
	for a in ATAJOS:
		for reja in a[2]:
			_ok("%s: la reja %s nace cerrada" % [a[0], reja], not bool(z.nodo(String(reja)).get("abierta")))
		_ok("%s: cerrado, desde la orilla sur no se llega al final del ramal" % a[0], not desde_aljibe.has(a[3]))
	# Con UN ramal puesto se abre el suyo y solo el suyo.
	for a in ATAJOS:
		await _montar(["gondprision.%s.ramal" % a[1]])
		for b in ATAJOS:
			for reja in b[2]:
				_ok("%s puesto: la reja %s %s" % [a[1], reja, "abierta" if a == b else "cerrada"], bool(z.nodo(String(reja)).get("abierta")) == (a == b))
		var ida: Dictionary = _alcanza(a[3])
		_ok("%s: del final del ramal se llega a la orilla sur" % a[0], ida.has(a[4]))
		_ok("%s: y de la orilla sur se vuelve" % a[0], _alcanza(a[4]).has(a[3]))
		for c in ORILLA_NORTE:
			_ok("%s: no da a la orilla norte %s" % [a[0], c], not ida.has(c))
		# Andando de verdad, ida y vuelta.
		var camino: Array = (a[5] as Array).duplicate()
		colocar_jugador(a[3])
		await avanzar_s(0.5)
		if a[1] == "gs_caneria":
			await _pisar(Vector2i(6, 1))
			_ok("cañería: la escalera lleva a la hornacina", celda_jugador() == Vector2i(20, 10), str(celda_jugador()))
			_ok("cañería: de la hornacina se sale al aljibe andando", await _andar_por([a[4]]), str(celda_jugador()))
			_ok("cañería: y se vuelve a la hornacina", await _andar_por([Vector2i(21, 10)]), str(celda_jugador()))
			await _pisar(Vector2i(20, 10))
			_ok("cañería: la escalera devuelve a la cañería", celda_jugador() == Vector2i(6, 1), str(celda_jugador()))
		else:
			camino.append(a[4])
			_ok("%s: ida andando" % a[0], await _andar_por(camino), str(celda_jugador()))
			camino.reverse()
			camino.remove_at(0)
			camino.append(a[3])
			_ok("%s: vuelta andando" % a[0], await _andar_por(camino), str(celda_jugador()))
		# Abierto para siempre: se recuerda aunque se recargue sin el ramal.
		await _montar(["gondprision.atajo_%s.abierto" % {"gs_acequia": "acequia", "gs_ronda": "bocas", "gs_caneria": "caneria"}[a[1]]])
		for reja in a[2]:
			_ok("%s: recargado, la reja %s sigue abierta" % [a[0], reja], bool(z.nodo(String(reja)).get("abierta")))
