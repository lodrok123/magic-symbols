extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · PtIaGoblins, el nivel de prueba de la IA nueva de los goblins: carga, tiene sus ocho goblins (6 guerreros y 2 arqueros, guerreros con escudo de madera, sin corazas) repartidos en cuatro zonas,
## los ocho interruptores están encendidos dentro y como estaban al salir, Alt+F8 los alterna y al empezar no hay ninguno despierto.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_ia_goblins.gd

const RUTA: String = "res://escenas/PruebaPtIaGoblins.tscn"
const Ia = preload("res://escenas/ia_goblins_prueba.gd")


func _alt_f8() -> void:
	for pulsada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_F8
		ev.physical_keycode = KEY_F8
		ev.alt_pressed = true
		ev.pressed = pulsada
		Input.parse_input_event(ev)
	await avanzar(3)


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var antes: Array = Ia.valores()
	_ok("0 antes de cargar, los ocho interruptores encendidos de serie (30/12)", antes.size() == 8 and not antes.has(false), str(antes))
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("1 el nodo Puzles no avisa de piezas malas", z != null and (z.avisos as Array).is_empty(), str(z.avisos) if z != null else "sin Puzles")
	var ia: Node = maqueta.get_node_or_null("IaGoblins")
	_ok("1 está el interruptor del nivel", ia != null)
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
	_ok("2 ocho goblins: %d guerreros y %d arqueros (otros %d)" % [guerreros.size(), arqueros.size(), otros], guerreros.size() == 6 and arqueros.size() == 2 and otros == 0)
	var limpios: bool = true
	var con_lo_suyo: bool = true
	for g in guerreros:
		var e: Escudo3D = (g as Combate3D).escudo
		limpios = limpios and e != null and e.material == Escudo3D.MATERIAL_MADERA and e.estado == "entero" and (g as Combate3D).coraza == null
		con_lo_suyo = con_lo_suyo and (g as Combate3D)._embestida != null
	for g in arqueros:
		limpios = limpios and (g as Combate3D).escudo == null and (g as Combate3D).coraza == null and not (g as Combate3D).fijo
		con_lo_suyo = con_lo_suyo and (g as Combate3D)._tactica != null
	_ok("2 guerreros con escudo de madera, arqueros sin escudo y en movimiento, sin corazas", limpios)
	_ok("2 los guerreros tienen embestida y los arqueros táctica", con_lo_suyo)
	# por zonas, de abajo arriba
	var zonas: Array = [Rect2i(3, 34, 13, 13), Rect2i(3, 24, 13, 9), Rect2i(3, 14, 13, 9), Rect2i(3, 2, 13, 11)]
	var esperado: Array = [[1, 0], [3, 0], [0, 1], [2, 1]]
	for i in range(4):
		var en_zona := func(g: Combate3D) -> bool: return (zonas[i] as Rect2i).has_point(Terreno3D.celda_de(g.position))
		var w: int = guerreros.filter(en_zona).size()
		var a: int = arqueros.filter(en_zona).size()
		_ok("2 zona %d: %d guerreros y %d arqueros" % [i + 1, w, a], w == int(esperado[i][0]) and a == int(esperado[i][1]))
	_ok("3 dentro del nivel, los ocho encendidos", not Ia.valores().has(false))
	await avanzar_s(3.0)
	var despiertos: int = (guerreros + arqueros).filter(func(g: Combate3D) -> bool: return g.objetivo != null).size()
	_ok("3 al empezar no hay ninguno encima (%d despiertos)" % despiertos, despiertos == 0)
	await _alt_f8()
	_ok("4 Alt+F8: la IA de antes (los ocho apagados)", ia != null and not ia.nueva and not Ia.valores().has(true))
	await _alt_f8()
	_ok("4 Alt+F8 otra vez: la nueva (los ocho encendidos)", ia != null and ia.nueva and not Ia.valores().has(false))
	maqueta.queue_free()
	await avanzar(5)
	_ok("5 al salir del nivel quedan como estaban", Ia.valores() == antes, str(Ia.valores()))
