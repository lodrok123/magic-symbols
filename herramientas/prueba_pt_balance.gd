extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · PtBalance, el nivel de prueba del balance del combate: carga, tiene sus enemigos repartidos en seis zonas, todas se alcanzan andando, desde otra zona no se ve a nadie, los siete
## interruptores están encendidos dentro, Alt+F3 los alterna y al salir quedan como estaban.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_balance.gd

const RUTA: String = "res://escenas/PruebaPtBalance.tscn"
const Prueba = preload("res://escenas/balance_prueba.gd")

var _zonas: Array = [Rect2i(3, 62, 13, 11), Rect2i(3, 50, 13, 11), Rect2i(3, 38, 13, 11), Rect2i(3, 26, 13, 11), Rect2i(3, 14, 13, 11), Rect2i(3, 2, 13, 11)]


func _alt_f3() -> void:
	for pulsada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_F3
		ev.physical_keycode = KEY_F3
		ev.alt_pressed = true
		ev.pressed = pulsada
		Input.parse_input_event(ev)
	await avanzar(3)


func _zona_de(n: Node3D) -> int:
	var c: Vector2i = Terreno3D.celda_de(n.global_position)
	for i in range(_zonas.size()):
		if (_zonas[i] as Rect2i).has_point(c):
			return i + 1
	return 0


func _libre(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and not Terreno3D.bloqueada(c) and Terreno3D.pisable(c, 0, true, 1, false)


## Casillas a las que se llega andando desde `desde` (4 vecinas).
func _alcanzables(desde: Vector2i) -> Dictionary:
	var vistas: Dictionary = {desde: true}
	var cola: Array = [desde]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = c + d
			if not vistas.has(q) and _libre(q):
				vistas[q] = true
				cola.append(q)
	return vistas


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var antes: Array = Prueba.valores()
	_ok("0 antes de cargar, de serie los seis del balance encendidos (30/12) y el guerrero no corre", antes == [true, true, true, true, true, true, false], str(antes))
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("1 el nodo Puzles no avisa de piezas malas", z != null and (z.avisos as Array).is_empty(), str(z.avisos) if z != null else "sin Puzles")
	var nodo: Node = maqueta.get_node_or_null("Balance")
	_ok("1 está el interruptor del nivel", nodo != null)

	# Enemigos por tipo y zona.
	var cuenta: Dictionary = {}
	var enemigos: Array = []
	for n in get_nodes_in_group("combate3d"):
		var g: Combate3D = n as Combate3D
		if g == null or g.muerto:
			continue
		var tipo: String = "limo_" + String(g.get("elemento")) if g is Limo3D else String(g.pj.id)
		var clave: String = "%d %s" % [_zona_de(g), tipo]
		cuenta[clave] = int(cuenta.get(clave, 0)) + 1
		enemigos.append(g)
	for n in get_nodes_in_group("verraco"):
		var vr: Verraco3D = n as Verraco3D
		var clave_v: String = "%d jabali_%s" % [_zona_de(vr), vr.barda]
		cuenta[clave_v] = int(cuenta.get(clave_v, 0)) + 1
		enemigos.append(vr)
	var esperado: Dictionary = {"1 goblin_warrior_chibi": 1, "2 goblin_warrior_chibi": 2, "2 goblin_archer_chibi": 1, "3 loberno": 1, "4 goblin_asesino": 1, "5 jabali_madera": 1, "6 limo_fuego": 1}
	_ok("2 enemigos por zona y tipo", cuenta.size() == esperado.size() and esperado.keys().all(func(k: String) -> bool: return int(cuenta.get(k, 0)) == int(esperado[k])), str(cuenta))
	var apagados: int = 0
	for r in get_nodes_in_group("reactivo3d"):
		var c: Variant = r.get("celda")
		if str(r.get("tipo")) == "brasero" and c is Vector2i and (_zonas[3] as Rect2i).has_point(c) and not bool(r.get("is_lit")):
			apagados += 1
	_ok("2 dos braseros apagados en la zona del asesino", apagados == 2, str(apagados))

	# Andando desde el inicio se llega a todas las zonas.
	var vistas: Dictionary = _alcanzables(celda_jugador())
	for i in range(_zonas.size()):
		var n_c: int = 0
		for c in vistas:
			if (_zonas[i] as Rect2i).has_point(c):
				n_c += 1
		_ok("3 la zona %d se alcanza andando (%d casillas)" % [i + 1, n_c], n_c > 60)

	# Desde otra zona no lo ve nadie: ni a tiro de detección ni (jabalí) en línea libre.
	var vistos: Array = []
	for e in enemigos:
		var radio: float = Verraco3D.VISTA_CASILLAS * Terreno3D.casilla if e is Verraco3D else Combate3D.RADIO_DETECCION
		var p: Vector3 = (e as Node3D).global_position
		for c in vistas:
			var q: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
			var propia: int = _zona_de(e)
			if not (_zonas[propia - 1] as Rect2i).has_point(c) and Vector2(q.x - p.x, q.z - p.z).length() <= radio and Terreno3D.linea_libre(p, q):
				var en_otra: bool = false
				for i in range(_zonas.size()):
					en_otra = en_otra or (_zonas[i] as Rect2i).has_point(c)
				if en_otra:
					vistos.append("%s desde %s" % [(e as Node).name, str(c)])
	_ok("3 ningún enemigo ve a la jugadora desde otra zona", vistos.is_empty(), "%d: %s" % [vistos.size(), str(vistos.slice(0, 6))])

	# Interruptores y Alt+F3.
	var siete: Array = [true, true, true, true, true, true, true]
	_ok("4 dentro del nivel, los siete encendidos", Prueba.valores() == siete, str(Prueba.valores()))
	_ok("4 rótulo NUEVO", nodo != null and (nodo.get("_rotulo") as Label).text == "Combate: NUEVO · Alt+F3 para comparar")
	await avanzar_s(3.0)
	var despiertos: int = enemigos.filter(func(e: Node) -> bool: return (e is Combate3D and (e as Combate3D).objetivo != null) or (e is Verraco3D and (e as Verraco3D).fase != Verraco3D.Fase.ACECHA)).size()
	_ok("4 al empezar no hay ninguno encima", despiertos == 0, str(despiertos))
	await _alt_f3()
	_ok("5 Alt+F3: los siete apagados", nodo != null and not nodo.nuevo and Prueba.valores() == [false, false, false, false, false, false, false], str(Prueba.valores()))
	_ok("5 rótulo DE ANTES", nodo != null and (nodo.get("_rotulo") as Label).text == "Combate: DE ANTES · Alt+F3 para comparar")
	await _alt_f3()
	_ok("5 Alt+F3 otra vez: los siete encendidos", nodo != null and nodo.nuevo and Prueba.valores() == siete)
	maqueta.queue_free()
	await avanzar(5)
	_ok("6 al salir del nivel quedan como estaban", Prueba.valores() == antes, str(Prueba.valores()))
