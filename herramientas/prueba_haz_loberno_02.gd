extends "res://herramientas/escenario_base.gd"
## godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_haz_loberno_02.gd
var _ultimo_haz: Dictionary = {}


func _escenario() -> void:
	await cargar("res://escenas/PruebaBosqueProto02.tscn", true)
	if not is_instance_valid(lanzador):
		return
	for otro in get_nodes_in_group("combate3d"):
		otro.set_physics_process(false)
		otro.global_position = Vector3(10, -20, 10)
		otro.pj.global_position = otro.global_position
	lanzador.hechizo_v2.connect(func(_s, _el, vol, _o, _d, _p):
		if vol.has("haz"):
			_ultimo_haz = vol.haz)
	colocar_jugador(Vector2i(62, 48))
	# 30/12: R5 (`LOBERNO_VENDIDO`) viene encendida y un golpe ligero ya no corta el salto; aquí se mide que el haz alcanza POR ALTURA, con la interrupción de antes (R5: `prueba_balance_combate`).
	var balance: GDScript = load("res://nucleo/balance_combate.gd")
	var vendido_antes: bool = balance.LOBERNO_VENDIDO
	balance.LOBERNO_VENDIDO = false
	for runa in ["wind", "water"]:
		var o: Vector3 = jugador.global_position
		var g := Combate3D.invocar_loberno(maqueta, jugador, lanzador, o + Vector3.RIGHT * 5.6)
		_ok("Se crea el loberno", is_instance_valid(g) and g._salto != null)
		if not is_instance_valid(g) or g._salto == null:
			return
		g.estado = "persigue"
		g.objetivo = jugador
		g.pj.mirar(Vector3.LEFT, 1.0)
		g._salto.cd = 4.0
		await avanzar(2)
		g._salto._empezar(jugador)
		g._salto._despegar()
		for f in range(30):
			if g._salto_y >= 0.84:
				break
			await physics_frame
		var y := g._salto_y
		var x := g.position.x
		var salud := g.health
		_ok(runa + " en vuelo", y >= 0.84, str(y))
		_ultimo_haz = {}
		var h := Hechizo.construir(load("res://nucleo/" + runa + "_rune.tres"), {"linea_x": 1})
		# Un segundo cuerpo bajo en la trayectoria asegura que el primero
		# no detiene el agua y que el barrido no descarta toda la fila.
		var otro := Combate3D.invocar_loberno(maqueta, jugador, lanzador, o + Vector3.RIGHT * 5.9)
		otro.set_physics_process(false)
		var salud_otro := otro.health
		h.altura_salida = 0.4 / Terreno3D.casilla
		var previo := HechizoVivo.prever(h, lanzador, o, Vector3.RIGHT)
		_ok(runa + " previsión por debajo del salto", not previo.golpes.any(func(gp: Dictionary) -> bool: return gp.obj == g))
		var bajo := HechizoVivo.crear(h, o, Vector3.RIGHT, lanzador)
		_ok(runa + " sin daño, impulso ni interrupción en vuelo", g.health == salud and g._empuje.is_zero_approx() and g._salto.fase == LobernoSalto.Fase.VUELO)
		_ok(runa + " no consume el contacto en un haz sostenido", not bajo.haz_resultado.tocados.has(g.get_instance_id()))
		_ok(runa + " sin efecto de impacto sobre el que salta", not _ultimo_haz.choques.any(func(ch: Dictionary) -> bool: return ch.get("cuerpo_id", 0) == g.get_instance_id()))
		_ok(runa + " alcanza al enemigo de detrás", otro.health < salud_otro)
		otro.retirar()
		_ultimo_haz = {}
		h = Hechizo.construir(load("res://nucleo/" + runa + "_rune.tres"), {"linea_x": 1})
		h.altura_salida = (y + 0.43) / Terreno3D.casilla
		previo = HechizoVivo.prever(h, lanzador, o, Vector3.RIGHT)
		_ok(runa + " previsión sobre el cuerpo", previo.golpes.any(func(gp: Dictionary) -> bool: return gp.obj == g))
		HechizoVivo.crear(h, o, Vector3.RIGHT, lanzador)
		var impactos: Array = _ultimo_haz.get("choques", []).filter(func(ch: Dictionary) -> bool: return ch.get("cuerpo_id", 0) == g.get_instance_id())
		_ok(runa + " un contacto en el cuerpo elevado", impactos.size() == 1 and impactos[0].punto.y > g.position.y + y)
		_ok(runa + " interrumpe el salto y aplica un impulso", g.health < salud and g._empuje.x > 0.0 and not g._salto.activo())
		await avanzar(1)
		_ok(runa + " conserva la altura al inicio del retroceso", g._salto_y >= y - 0.12, str(g._salto_y))
		await avanzar_s(0.48)
		_ok(runa + " cae más lejos sin completar el ataque", g.position.x > x + 0.25 and g._salto_y < 0.02 and g._salto.aciertos == 0)
		g.retirar()
		await avanzar(4)
	balance.LOBERNO_VENDIDO = vendido_antes
