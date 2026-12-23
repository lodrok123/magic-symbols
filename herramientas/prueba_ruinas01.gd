extends SceneTree
## 20/12/2026 · RUINAS 01 (GONDEMUNDE) DENTRO DEL JUEGO (escenas/ruinas01_mundo.gd). Carga el nivel como lo carga un viaje y mira:
## 1) que el estudio está incrustado (sin cámara ni jugadora propias) y la jugadora del juego en la entrada; 2) que manda la solidez por colisión y
## los muros del estudio bloquean; 3) que a pie se va de la entrada a la salida del patio (por el portón, el barrio y la cárcel) y que la rampa de
## la torre está cerrada; 4) la salida al tránsito del pantano (detrás del umbral) y el libro (22/12: se llega con fuego y agua). Pinta el mapa de lo que se pisa.
##   godot --headless --path . --fixed-fps 30 --script res://herramientas/prueba_ruinas01.gd

const ESPERA_MS: int = 120000
var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	_ok("0 Ruinas_01 está dado de alta", Niveles.existe("Ruinas_01"), Niveles.escena_de("Ruinas_01"))
	var escena: Node = (load(Niveles.escena_de("Ruinas_01")) as PackedScene).instantiate()
	root.add_child(escena)
	current_scene = escena
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_MS and not Niveles._lista(self, escena):
		await process_frame
	for _k in range(40):
		await physics_frame
	_ok("1.1 el nivel es Ruinas_01", String(escena.get("nivel")) == "Ruinas_01")
	var estudio: Node3D = escena.get_node_or_null("Gondemunde") as Node3D
	_ok("1.2 el estudio de Gondemunde está montado e incrustado", estudio != null and bool(estudio.get("incrustado")))
	if estudio == null:
		_fin()
		return
	var camaras: int = estudio.find_children("*", "Camera3D", false, false).size()
	_ok("1.3 el estudio no pone cámara ni jugadora propias", camaras == 0 and not (estudio.get("mid") as Node).is_inside_tree())
	var j: Node3D = Niveles._jugador(self) as Node3D
	var celda_j: Vector2i = Terreno3D.celda_de(j.global_position) if j != null else Vector2i(-1, -1)
	_ok("1.4 la jugadora del juego está en la entrada (9,28)", j != null and celda_j.distance_to(Vector2(9, 28)) <= 1.5, str(celda_j))
	var e: Node = Niveles._entrada(self, "desde_canouro")
	_ok("1.5 hay entrada «desde_canouro»", e != null)
	_ok("1.5b hay entrada «desde_sumicio» (22/12: se llega desde Monte Sumicio)", Niveles._entrada(self, "desde_sumicio") != null)
	var suelo_local: float = estudio.to_local(j.global_position).y if j != null else -9.0
	_ok("1.6 los pies de la jugadora a la altura del suelo del estudio", absf(suelo_local - 0.045) < 0.25, "%.3f" % suelo_local)

	_ok("2.1 manda la solidez por colisión", Terreno3D.fuente is Terreno3D.FuenteNodos, Terreno3D.fuente.get_class() if Terreno3D.fuente else "sin fuente")
	# Muro oeste del camino de llegada (tope en x = -4,6, z 13,5..34,5) y casas del barrio.
	_ok("2.2 el muro del camino bloquea su casilla (7,26)", Terreno3D.bloqueada(Vector2i(7, 26)))
	_ok("2.3 el camino de llegada está libre (8,26) y (9,26)", not Terreno3D.bloqueada(Vector2i(8, 26)) and not Terreno3D.bloqueada(Vector2i(9, 26)))

	var alcanzables: Dictionary = _a_pie(celda_j)
	_ok("3.1 a pie se llega a la salida del patio (9,1)", alcanzables.has(Vector2i(9, 1)) or alcanzables.has(Vector2i(8, 1)), "%d casillas a pie" % alcanzables.size())
	_ok("3.2 se cruza el portón (fila 21) y la cárcel (fila 9)", _fila_pisada(alcanzables, 21) and _fila_pisada(alcanzables, 9))
	var pie: Vector3 = estudio.global_transform * (Gondemunde_Hedra.RAMPA * Vector3(0, 0, Gondemunde_Hedra.INICIO - 3.0))
	var c_rampa: Vector2i = Terreno3D.celda_de(pie)
	_ok("3.3 no se sube por la rampa de la torre", not alcanzables.has(c_rampa), str(c_rampa))
	_pintar(alcanzables)

	var sa: Node = null
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and String(s.name) == "a_transito":
			sa = s
	# 21/12/2026 (bloque 2 de la ruta): la salida ya no va a Ruinas 02 sino al tránsito al pantano; está detrás del umbral (reja cerrada).
	_ok("4.1 hay salida al tránsito del pantano", sa != null and String(sa.get("destino")) == "TransitoPantano:desde_ruinas01", String(sa.get("destino")) if sa else "")
	# 21/12/2026: la vuelta, en el extremo sur, detrás de la entrada: nace desarmada, no se dispara al llegar. 22/12: ya no va a la sala vieja del Canouro sino a Monte Sumicio (`a_sumicio`).
	var sc: Node = null
	for s2 in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s2) and String(s2.name) == HiloDemo.SALIDA_SUMICIO:
			sc = s2
	_ok("4.1c hay salida de vuelta a Monte Sumicio (y no a la sala vieja del Canouro)", sc != null and String(sc.get("destino")) == "MonteSumicio:" + HiloDemo.ENTRADA_DESDE_GONDEMUNDE, String(sc.get("destino")) if sc else "")
	_ok("4.1d al llegar a la entrada no se dispara sola (0 viajes)", sc != null and int(sc.get("veces")) == 0)
	_ok("4.1b el umbral está cerrado de entrada (no se llega a la fila 0)", not alcanzables.has(Vector2i(9, 0)))
	var sellos: Array = Array(Repertoire.active_elements())
	_ok("4.2 el libro es el de llegar a Gondemunde: fuego y agua", sellos == ["fuego", "agua"], str(sellos))
	# 22/12/2026 (partida de Gondemunde): con la reja cerrada se viajaba al pantano con solo arrimarse a los barrotes, porque la salida ocupa la casilla de la reja.
	var tocada: Vector2i = await _arrimar_a_la_reja(j)
	_ok("4.1e arrimada a la reja cerrada pisa su casilla (si no, esta prueba no mira nada)", tocada == Vector2i(9, 0), str(tocada))
	var sigue: bool = is_instance_valid(sa) and is_instance_valid(j) and int(sa.get("veces")) == 0
	_ok("4.1f y no se viaja", sigue)
	if not sigue:
		_fin()                               # el nivel ya se está descargando: lo que queda no se puede mirar
		return
	for n in 3:
		(escena.get_node("Puzles") as Puzle3D).nodo("rj_u%d" % (n + 1)).call("abrir")
	for _k in range(30):
		await physics_frame
	_ok("4.1g con la reja abierta, en el mismo sitio, sí se viaja", not is_instance_valid(sa) or int(sa.get("veces")) > 0)
	_fin()


const Gondemunde_Hedra = preload("res://escenas/gondemunde_hedra.gd")


## Lleva a la jugadora desde (9,1) hacia el norte hasta donde el juego la deja estar, y espera a que la salida la mire.
func _arrimar_a_la_reja(j: Node3D) -> Vector2i:
	j.global_position = Terreno3D.centro_de(Vector2i(9, 1), j.global_position.y)
	for _k in range(12):
		await physics_frame
	for _k in range(80):
		var p: Vector3 = j.global_position + Vector3(0.0, 0.0, -0.05)
		if not bool(j.call("_puede_estar", p)):
			break
		j.global_position = p
	var tocada: Vector2i = Terreno3D.celda_de(j.global_position)
	for _k in range(30):
		await physics_frame
	return tocada


func _a_pie(desde: Vector2i) -> Dictionary:
	var vistas: Dictionary = {desde: true}
	var cola: Array = [desde]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if not vistas.has(n) and Terreno3D.en_mapa(n) and not Terreno3D.bloqueada(n):
				vistas[n] = true
				cola.append(n)
	return vistas


func _fila_pisada(v: Dictionary, fila: int) -> bool:
	for c in v.keys():
		if (c as Vector2i).y == fila:
			return true
	return false


func _pintar(v: Dictionary) -> void:
	print("   mapa (o = a pie, # = bloqueada, . = libre sin llegar):")
	for y in range(49):
		var s := "   %2d " % y
		for x in range(15):
			var c := Vector2i(x, y)
			s += "o" if v.has(c) else ("#" if Terreno3D.bloqueada(c) else ".")
		print(s)


func _fin() -> void:
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
