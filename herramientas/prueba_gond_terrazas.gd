extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · LAS TERRAZAS SECAS: el recorrido, las víboras de cada bancal, el agua, las zarzas y el riego.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_gond_terrazas.gd [-- caso=recorrido|bancal|agua|zarzas|riego|volver]
const RUTA := "res://escenas/PruebaGondTerrazas.tscn"
const Vibora = preload("res://escenas/pt_vibora_provisional.gd")
const CASOS := ["bancal", "agua", "zarzas", "riego", "volver", "recorrido"]

var _b: Dictionary = {}


func _escenario() -> void:
	Partida.AUTOGUARDADO = false
	Engine.set_meta("lab_sin_raton", true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("caso="):
			await _empezar()
			await call("_" + a.get_slice("=", 1))
			return
	for c: String in CASOS:
		await _empezar()
		await call("_" + c)


func _empezar(flags: Array = []) -> void:
	Flags.nuevo()
	Estado.nuevo()
	for f: String in flags:
		Flags.i().poner(f)
	# 27/12/2026: se suelta el nivel del caso anterior. Con dos cargados hay dos jugadoras: la prueba miraba la vieja y el teclado movía a otra.
	if is_instance_valid(maqueta):
		maqueta.queue_free()
		await process_frame
		await process_frame
	await cargar(RUTA)
	await avanzar(20)
	_b = maqueta.get_node("Viboras").bancales
	jugador.set("_t_inv", 9999.0)


func _bancal() -> void:
	print("== cada una en su bancal")
	_ok("tres bancales con una, dos y tres", _b["b1"].viboras.size() == 1 and _b["b2"].viboras.size() == 2 and _b["b3"].viboras.size() == 3)
	_ok("cada bancal, un nivel más alto", absf(Terreno3D.y_pies(Vector2i(8, 16)) - Terreno3D.y_pies(Vector2i(8, 25)) - Terreno3D.ALTO_NIVEL) < 0.01
			and absf(Terreno3D.y_pies(Vector2i(8, 9)) - Terreno3D.y_pies(Vector2i(8, 16)) - Terreno3D.ALTO_NIVEL) < 0.01)
	var v: Node3D = _b["b1"].viboras[0]
	colocar_jugador(Vector2i(10, 28))
	await avanzar_s(2.0)
	_ok("desde el rellano no la despiertas", v.estado == Vibora.Estado.AL_SOL, _que(v))
	colocar_jugador(Vector2i(10, 25))
	var fuera: Array = []
	var mordio: Array = [false]
	await avanzar_vigilando(9.0, 0.1, func(_t: float) -> void:
		mordio[0] = mordio[0] or v.mordiscos > 0
		if not Rect2i(2, 20, 15, 8).has_point(Terreno3D.celda_de(v.position)):
			fuera.append(Terreno3D.celda_de(v.position)))
	_ok("al pisar su tierra, caza y muerde", mordio[0], _que(v))
	_ok("sin salirse de su bancal", fuera.is_empty(), str(fuera))
	_ok("las de arriba siguen al sol", _todas("b2", Vibora.Estado.AL_SOL) and _todas("b3", Vibora.Estado.AL_SOL))
	colocar_jugador(Vector2i(9, 29))
	var ok: bool = await _hasta(func() -> bool: return v.estado == Vibora.Estado.AL_SOL, 14.0)
	_ok("si te vas, vuelve a su piedra", ok and v.position.distance_to(v.casa) < 0.05, _que(v))
	var m: int = v.mordiscos
	await avanzar_s(3.0)
	_ok("y ahí se queda", v.estado == Vibora.Estado.AL_SOL and v.mordiscos == m, _que(v))
	# en la losa de la rampa (y arriba) la de abajo ya no caza
	colocar_jugador(Vector2i(10, 21))
	await avanzar_s(2.0)
	colocar_jugador(Vector2i(9, 17))
	ok = await _hasta(func() -> bool: return v.estado == Vibora.Estado.AL_SOL, 14.0)
	_ok("al subir al segundo, la primera se retira", ok, _que(v))
	# un golpe a la que toma el sol la despierta
	colocar_jugador(Vector2i(10, 28))
	await avanzar_s(0.5)
	v._dado_directo(v.maestra.health + 1.0)                 # lo que hace cualquier golpe directo (golpe_en)
	await avanzar_s(0.8)
	_ok("un golpe directo al sol la entierra", v.estado != Vibora.Estado.AL_SOL, _que(v))
	ok = await _hasta(func() -> bool: return v.estado == Vibora.Estado.AL_SOL, 6.0)
	_ok("y sale otra vez si no estás", ok, _que(v))


func _agua() -> void:
	print("== la tierra mojada")
	var b: Node = _b["b2"]
	var v: Node3D = b.viboras[0]
	b.viboras[1].morir()
	await avanzar(4)
	colocar_jugador(Vector2i(9, 15))
	var ok: bool = await _hasta(func() -> bool: return v.bajo_tierra(), 6.0)
	_ok("la despierto", ok, _que(v))
	ok = await _hasta(func() -> bool: return v.bajo_tierra() and Terreno3D.celda_de(v.position) != v.casa_celda, 12.0)
	_ok("caza lejos de su piedra", ok, _que(v))
	var c: Vector2i = Terreno3D.celda_de(v.position)
	for d in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		Terreno3D.estados.poner(c + d, EstadosSuelo3D.MOJADA, true)
	ok = await _hasta(func() -> bool: return v.estado == Vibora.Estado.TENDIDA, 1.0)
	_ok("si se moja donde está, sale", ok, _que(v))
	var t0: float = v.t
	ok = await _hasta(func() -> bool: return v.estado == Vibora.Estado.RETIRA, Vibora.T_TENDIDA + 1.0)
	_ok("tras quedar tendida se retira reptando", ok, "%s, t0 %.1f" % [_que(v), t0])
	var m: int = v.mordiscos
	var peor: Array = [0.0]
	var antes: Array = [v.position]
	await avanzar_vigilando(0.6, 0.034, func(_t: float) -> void:
		peor[0] = maxf(peor[0], antes[0].distance_to(v.position))
		antes[0] = v.position)
	_ok("sin saltos", peor[0] < 0.45, "%.2f u" % peor[0])
	ok = await _hasta(func() -> bool: return v.estado == Vibora.Estado.AL_SOL, 8.0)
	_ok("llega a su piedra, que está seca, sin morder", ok and v.position.distance_to(v.casa) < 0.05 and v.mordiscos == m, _que(v))
	for x in b.casillas_de_tierra():
		Terreno3D.estados.poner(x, EstadosSuelo3D.MOJADA, false)
	ok = await _hasta(func() -> bool: return v.bajo_tierra(), 6.0)
	_ok("cuando se seca, vuelve a cazar", ok, _que(v))
	_ok("el bancal no cuenta como vencido por mojarlo a ratos", not b.resuelto)


func _zarzas() -> void:
	print("== las zarzas")
	var b: Node = _b["b2"]
	var bajo := Vector2i(14, 13)
	_ok("pasan por debajo de las zarzas", b.casilla_excavable(bajo) and Terreno3D.bloqueada(bajo))
	_ok("las zarzas cierran la rampa", Terreno3D.bloqueada(Vector2i(16, 14)) and Terreno3D.bloqueada(Vector2i(15, 14)))
	for v in b.viboras:
		v.morir()
	await avanzar(4)
	var suelto: Array = b.viboras[0].maestra.botin_soltado
	_ok("cada una suelta su botín (oro siempre)", b.viboras.all(func(v: Node3D) -> bool: return v.maestra.tabla_botin_usada == "vibora" and v.maestra.botin_soltado.any(func(d: Dictionary) -> bool: return String(d["que"]) == "oro" and int(d["n"]) == 6)), str(suelto))
	_ok("al matar a las dos, bancal vencido", b.resuelto and Flags.i().tiene("gondterrazas.b2.vencido"))
	# un hechizo de agua de verdad, sobre la terraza
	var sale: bool = await lanzar_a_celda("agua", ["haz"], Vector2i(12, 18), Vector2i(9, 18))
	await avanzar_s(1.0)
	var moja: int = b.celdas_mojadas().size()
	_ok("un hechizo de agua moja la tierra de una terraza", sale and moja > 2, "%d casillas" % moja)
	for c in Terreno3D.estados.celdas(EstadosSuelo3D.MOJADA):
		Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, false)
	colocar_jugador(Vector2i(15, 17))
	await avanzar(10)
	await lanzar("fuego", ["flecha"], Vector3(0, 0, -1))
	var ok: bool = await _hasta(func() -> bool: return not Terreno3D.bloqueada(Vector2i(15, 14)) and not Terreno3D.bloqueada(Vector2i(16, 14)), 20.0)
	_ok("con fuego se abre la rampa", ok)
	await avanzar_s(0.4)
	_ok("donde ardió ya no excavan", b.cocida(Vector2i(15, 14)) and not b.casilla_excavable(Vector2i(15, 14)))
	await mover_hacia(Vector2i(15, 14), 12.0)
	await mover_hacia(Vector2i(15, 11), 12.0)
	_ok("y se sube andando al tercero", celda_jugador().y <= 11 and absf(jugador.position.y - Terreno3D.y_pies(Vector2i(15, 11))) < 0.25, str(celda_jugador()))


func _riego() -> void:
	print("== el riego")
	var b: Node = _b["b3"]
	colocar_jugador(Vector2i(9, 9))
	await _hasta(func() -> bool: return b.viboras.filter(func(v: Node3D) -> bool: return v.bajo_tierra()).size() >= 2, 6.0)
	colocar_jugador(Vector2i(3, 4))
	await avanzar(6)
	_ok("la compuerta empieza cerrada", not maqueta.get_node("Terrazas").regando())
	await _pulsar_e()
	await avanzar(6)
	_ok("la palanca, con E, abre la compuerta", Flags.i().tiene("gondterrazas.b3.riego") and maqueta.get_node("Terrazas").regando())
	var retiradas: Dictionary = {}
	var ok: bool = await _hasta(func() -> bool:
		for v in b.viboras:
			if v.estado == Vibora.Estado.RETIRA:
				retiradas[v] = true
		return b.regado() and _todas("b3", Vibora.Estado.AL_SOL), 32.0)
	_ok("el agua las echa a las tres a sus piedras", ok, str(b.viboras.map(_que)))
	_ok("alguna se retiró reptando", not retiradas.is_empty(), "%d" % retiradas.size())
	await avanzar_s(1.0)
	_ok("regarlas no las vence: ni flag ni cofre", not b.resuelto and not Flags.i().tiene("gondterrazas.b3.vencido"))
	var v: Node3D = b.viboras[1]
	colocar_jugador(Vector2i(9, 9))
	await avanzar_s(3.0)
	_ok("de lejos ya no cazan", _todas("b3", Vibora.Estado.AL_SOL), str(b.viboras.map(_que)))
	var m: int = v.mordiscos
	var vida: float = jugador.get("vida")
	jugador.set("_t_inv", 0.0)                                  # `_empezar` la protege: aquí se mide el daño
	colocar_jugador(Vector2i(9, 6))
	var bajo: Array = [false]
	ok = await _hasta(func() -> bool:
		bajo[0] = bajo[0] or v.bajo_tierra() or v._agujero_abierto
		return v.mordiscos > m, 6.0)
	_ok("de cerca muerde desde su piedra", ok, _que(v))
	await avanzar_s(0.2)
	_ok("y duele: 12 de daño o más con el veneno", vida - float(jugador.get("vida")) >= 12.0, "%.1f -> %.1f" % [vida, jugador.get("vida")])
	jugador.set("_t_inv", 9999.0)
	colocar_jugador(Vector2i(9, 9))
	ok = await _hasta(func() -> bool:
		bajo[0] = bajo[0] or v.bajo_tierra() or v._agujero_abierto
		return v.estado == Vibora.Estado.AL_SOL, 10.0)
	_ok("y vuelve a enroscarse, sin excavar en ningún momento", ok and not bajo[0] and v.position.distance_to(v.casa) < 0.05, _que(v))
	for x in b.viboras:
		x.morir()
	await avanzar_s(1.0)
	var cofres: Array = maqueta.find_children("cofre_b3", "", true, false)
	_ok("al derrotarlas: vencido y cofre", Flags.i().tiene("gondterrazas.b3.vencido") and not cofres.is_empty() and (cofres[0] as Node3D).is_visible_in_tree())


func _volver() -> void:
	print("== morir y volver")
	var b: Node = _b["b2"]
	b.viboras[0].morir()
	await avanzar(4)
	b.reiniciar()
	await avanzar(4)
	_ok("si mueres, el bancal a medias empieza de nuevo", b.viboras.size() == 2 and b.viboras.filter(func(v: Node3D) -> bool: return v.muerta).is_empty())
	await _empezar(["gondterrazas.b1.vencido", "gondterrazas.b3.riego", "gondterrazas.b3.vencido"])
	await avanzar_s(1.0)
	_ok("los vencidos no vuelven a salir", _b["b1"].viboras.is_empty() and _b["b3"].viboras.is_empty() and _b["b2"].viboras.size() == 2)
	_ok("y el tercero sigue regado", _b["b3"].regado())


func _recorrido() -> void:
	print("== de abajo arriba, andando y sin matar a ninguna")
	_ok("se empieza en el rellano", celda_jugador() == Vector2i(15, 28), str(celda_jugador()))
	for c: Vector2i in [Vector2i(11, 27), Vector2i(3, 22), Vector2i(3, 19), Vector2i(8, 18), Vector2i(15, 17)]:
		_ok("se llega a %s" % c, await mover_hacia(c, 34.0, 0.3), str(celda_jugador()))
	for k in 4:                                                 # hasta que prenda: las víboras empujan
		await lanzar("fuego", ["flecha"], Vector3(0, 0, -1))
		if await _hasta(func() -> bool: return not Terreno3D.bloqueada(Vector2i(15, 14)), 7.0):
			break
	for c: Vector2i in [Vector2i(15, 14), Vector2i(15, 11), Vector2i(15, 7), Vector2i(15, 3)]:
		_ok("se llega a %s" % c, await mover_hacia(c, 34.0, 0.5), str(celda_jugador()))
	_ok("nadie ha muerto", not _b["b1"].resuelto and not _b["b2"].resuelto and not _b["b3"].resuelto)
	await mover_hacia(Vector2i(16, 3), 8.0, 0.15)                # centrada en el paso
	_tecla(KEY_D, true)
	var ok: bool = await _hasta(func() -> bool: return Niveles.en_curso, 9.0)
	_tecla(KEY_D, false)
	_ok("por arriba, al este, se sale", ok, str(celda_jugador()))
	_ok("y el atajo queda abierto", Flags.i().tiene("gondterrazas.b3.atajo"))


func _que(v: Node3D) -> String:
	return "%s %s mord %d" % [Vibora.Estado.keys()[v.estado], Terreno3D.celda_de(v.position), v.mordiscos]


func _todas(id: String, estado: int) -> bool:
	return _b[id].viboras.all(func(v: Node3D) -> bool: return v.muerta or v.estado == estado)


func _hasta(cumple: Callable, max_s: float) -> bool:
	var t: float = 0.0
	while t < max_s:
		if bool(cumple.call()):
			return true
		await avanzar(1)
		t += 1.0 / 30.0
	return bool(cumple.call())


func _pulsar_e() -> void:
	for pulsada: bool in [true, false]:
		for e in InputMap.action_get_events("interactuar"):
			if e is InputEventKey:
				var k: InputEventKey = e.duplicate()
				k.pressed = pulsada
				Input.parse_input_event(k)
				break
		await avanzar(3)
