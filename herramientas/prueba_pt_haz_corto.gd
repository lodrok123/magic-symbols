extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · PtHazCorto, el nivel de prueba del haz corto con daño sostenido: carga, tiene sus cinco guerreros y su arquero (guerreros con escudo de madera desde el 30/12, sin corazas) repartidos en cuatro zonas y sus cuatro
## antorchas de la primera, los dos interruptores están encendidos dentro y como estaban al salir, Alt+F10 alterna SOLO el haz y al empezar no hay ningún goblin despierto.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_haz_corto.gd

const RUTA: String = "res://escenas/PruebaPtHazCorto.tscn"
const Haz = preload("res://escenas/haz_corto_prueba.gd")


func _alt_f10() -> void:
	for pulsada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_F10
		ev.physical_keycode = KEY_F10
		ev.alt_pressed = true
		ev.pressed = pulsada
		Input.parse_input_event(ev)
	await avanzar(3)


## Las columnas de las antorchas de la primera zona que arden.
func _encendidas() -> Array:
	var r: Array = []
	for o in get_nodes_in_group("reactivo3d"):
		var c: Variant = o.get("celda")
		if str(o.get("tipo")) == "brasero" and c is Vector2i and (c as Vector2i).y == 35 and bool(o.get("is_lit")):
			r.append((c as Vector2i).x)
	r.sort()
	return r


func _haz_desde_la_marca() -> void:
	colocar_jugador(Vector2i(7, 35))
	await avanzar(3)
	_ok("3 el haz de fuego sale desde la marca (kit demo)", lanzar("fuego", ["linea_x"], Vector3.RIGHT))
	await avanzar_s(1.5)


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var antes: Array = Haz.valores()
	_ok("0 antes de cargar, el haz de 2 casillas encendido de serie (Pablo, 29/12) y el guerrero que corre, apagado", antes == [true, false], str(antes))
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("1 el nodo Puzles no avisa de piezas malas", z != null and (z.avisos as Array).is_empty(), str(z.avisos) if z != null else "sin Puzles")
	var nodo: Node = maqueta.get_node_or_null("HazCorto")
	_ok("1 está el interruptor del nivel", nodo != null)
	var guerreros: Array = []
	var arqueros: Array = []
	var otros: int = 0
	for n in get_nodes_in_group("combate3d"):
		var g: Combate3D = n as Combate3D
		if g == null or g.muerto:
			continue
		if g.pj.id == "goblin_warrior_chibi":
			guerreros.append(g)
		elif g.pj.id == "goblin_archer_chibi":
			arqueros.append(g)
		else:
			otros += 1
	_ok("2 cinco guerreros y un arquero: %d y %d (otros %d)" % [guerreros.size(), arqueros.size(), otros], guerreros.size() == 5 and arqueros.size() == 1 and otros == 0)
	var limpios: bool = true
	for g in guerreros:
		var e: Escudo3D = (g as Combate3D).escudo
		limpios = limpios and e != null and e.material == Escudo3D.MATERIAL_MADERA and (g as Combate3D).coraza == null
	for g in arqueros:
		limpios = limpios and (g as Combate3D).escudo == null and (g as Combate3D).coraza == null
	_ok("2 guerreros con escudo de madera (30/12, todo guerrero del mapa), arquero sin escudo, sin corazas", limpios)
	var zonas: Array = [Rect2i(3, 34, 13, 13), Rect2i(3, 24, 13, 9), Rect2i(3, 14, 13, 9), Rect2i(3, 2, 13, 11)]
	var esperado: Array = [[0, 0], [1, 0], [3, 0], [1, 1]]
	for i in range(4):
		var en_zona := func(g: Combate3D) -> bool: return (zonas[i] as Rect2i).has_point(Terreno3D.celda_de(g.position))
		var w: int = guerreros.filter(en_zona).size()
		var a: int = arqueros.filter(en_zona).size()
		_ok("2 zona %d: %d guerreros y %d arqueros" % [i + 1, w, a], w == int(esperado[i][0]) and a == int(esperado[i][1]))
	var antorchas: Array = []
	for r in get_nodes_in_group("reactivo3d"):
		var c: Variant = r.get("celda")
		if str(r.get("tipo")) == "brasero" and c is Vector2i and (c as Vector2i).y == 35:
			antorchas.append((c as Vector2i).x)
	antorchas.sort()
	_ok("2 cuatro antorchas en fila a 1, 2, 3 y 4 casillas de la marca", antorchas == [8, 9, 10, 11], str(antorchas))
	_ok("3 dentro del nivel, los dos encendidos", Haz.valores() == [true, true])
	_ok("3 el rótulo cuenta 2 casillas", nodo != null and String((nodo.get("_rotulo") as Label).text).contains("CORTO (2 casillas"), (nodo.get("_rotulo") as Label).text if nodo != null else "")
	await avanzar_s(3.0)
	var despiertos: int = (guerreros + arqueros).filter(func(g: Combate3D) -> bool: return g.objetivo != null).size()
	_ok("3 al empezar no hay ninguno encima (%d despiertos)" % despiertos, despiertos == 0)
	await _haz_desde_la_marca()
	var cortas: Array = _encendidas()
	_ok("3 con el haz corto, desde la marca se encienden las antorchas a 1 y 2 casillas", cortas == [8, 9], str(cortas))
	await _alt_f10()
	_ok("4 Alt+F10: el haz de antes, y el guerrero sigue corriendo", nodo != null and not nodo.corto and Haz.valores() == [false, true])
	_ok("4 el rótulo cuenta 4 casillas", nodo != null and String((nodo.get("_rotulo") as Label).text).contains("DE ANTES (4 casillas"), (nodo.get("_rotulo") as Label).text if nodo != null else "")
	await avanzar_s(6.0)               # que la página se recargue
	await _haz_desde_la_marca()
	var largas: Array = _encendidas()
	_ok("4 con el de antes, las cuatro", largas == [8, 9, 10, 11], str(largas))
	await _alt_f10()
	_ok("4 Alt+F10 otra vez: el corto", nodo != null and nodo.corto and Haz.valores() == [true, true])
	# el guerrero de «Uno que viene» persigue corriendo: la jugadora se planta en su sala
	var solo: Array = guerreros.filter(func(g: Combate3D) -> bool: return (zonas[1] as Rect2i).has_point(Terreno3D.celda_de(g.position)))
	if solo.size() == 1:
		var g1: Combate3D = solo[0]
		colocar_jugador(Vector2i(11, 26))
		var vel: float = 0.0
		var clip: String = ""
		for i in range(60):
			await avanzar(1)
			if g1.estado == "persigue" and float(g1.get("_v_avance")) > vel:
				vel = float(g1.get("_v_avance"))
			if g1.estado == "persigue" and int(g1.get("moviendo")) > 0 and g1.pj.animacion_actual in ["walk", "walk02", "run"]:
				clip = g1.pj.animacion_actual
		_ok("4 el guerrero persigue corriendo (%.2f u/s; andando serían %.2f) con el clip «%s»" % [vel, g1.v_base("walk02"), clip], vel > g1.v_base("walk02") * 2.0 and clip == "run")
	maqueta.queue_free()
	await avanzar(5)
	_ok("5 al salir del nivel quedan como estaban", Haz.valores() == antes, str(Haz.valores()))
