extends "res://herramientas/escenario_base.gd"
## ENGANCHE DE CLIPS Y EFECTOS DEL CHAMÁN Y DEL DRUIDA (27/12/2026). Sobre las dos salas reales: en cada estado suena su clip y existe su efecto, y con los interruptores apagados
## (Chaman3D.CLIP_TRAZO / CLIP_CLAVAR, EscudoNaturaleza3D.ESCUDO_BURBUJA, Druida3D.LLAMA_ORBE_NUEVA) vuelve lo de antes.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_enganche_chaman_druida.gd

const SALA_CHAMAN: String = "res://escenas/PruebaSalaChaman.tscn"
const SALA_DRUIDA: String = "res://escenas/PruebaSalaDruida.tscn"
var _j: Jugador3D = null


func _pos(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _plano(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _jugadora(p: Vector3) -> void:
	_j.pj.position = p
	_j.position = p
	_sanar()


func _sanar() -> void:
	_j.vida = 100000.0
	_j._t_inv = 0.0
	_j._empuje = Vector3.ZERO
	_j.curar_estado("veneno")


func _hasta(cond: Callable, max_s: float) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		_sanar()
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


## Los nodos de la maqueta que cumplen `es`.
func _nodos(es: Callable) -> Array:
	return maqueta.find_children("*", "", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion() and bool(es.call(n)))


func _guerreros() -> Array:
	var r: Array = []
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and not (n is Chaman3D) and not (n as Combate3D).muerto:
			r.append(n)
	return r


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await _chaman()
	if maqueta != null:
		maqueta.queue_free()
		await avanzar(5)
	Flags.nuevo()
	Estado.nuevo()
	await _druida()
	Chaman3D.CLIP_TRAZO = "trazar_bajo"
	Chaman3D.CLIP_CLAVAR = "clavar_dos_manos"
	EscudoNaturaleza3D.ESCUDO_BURBUJA = true
	Druida3D.LLAMA_ORBE_NUEVA = true


## Corre un ritual entero y apunta los clips, el centro de la runa y dónde acaba la punta.
func _ritual(ch: Chaman3D) -> Dictionary:
	var r: Dictionary = {"trazo": "", "clavar": "", "centro_punta": 99.0, "centro_pies": 99.0, "activo": false}
	ch._cd_ritual = 0.0
	if not await _hasta(func() -> bool: return ch.c_estado == "ritual", 20.0):
		return r
	await avanzar(4)
	r["trazo"] = ch.pj.animacion_actual
	if not await _hasta(func() -> bool: return ch.ritual != null and ch.ritual.fase == "clavar", 10.0):
		return r
	await avanzar(3)
	r["clavar"] = ch.pj.animacion_actual
	if not await _hasta(func() -> bool: return ch.ritual != null and ch.ritual.runa.estado == "activa", 4.0):
		return r
	r["activo"] = true
	var runa: RunaSuelo3D = ch.ritual.runa
	await avanzar(2)
	r["centro_punta"] = _plano(runa.global_position - ch.pj.baston().punta_global()).length()
	r["centro_pies"] = _plano(runa.global_position - ch.pj.global_position).length()
	r["hojas"] = not runa.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is OndaHojas).is_empty()
	return r


func _chaman() -> void:
	await cargar(SALA_CHAMAN, true)
	if maqueta == null or jugador == null:
		return
	_j = jugador as Jugador3D
	await avanzar(10)
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var ch: Chaman3D = z.nodo("chaman_a") as Chaman3D
	_ok("0 la sala del chamán tiene chamán de apoyo", ch != null and not (ch is Druida3D) and Chaman3D.CHAMAN_APOYO)
	if ch == null:
		return
	var gs: Array = _guerreros()
	for g in gs:
		(g as Combate3D).quieto = true
	_jugadora(_pos(Vector2i(8, 5)))

	print("--- 2 · ritual con los clips nuevos")
	var r: Dictionary = await _ritual(ch)
	_ok("2.1 traza con `trazar_bajo` y clava con `clavar_dos_manos`", r["trazo"] == "trazar_bajo" and r["clavar"] == "clavar_dos_manos", "(%s, %s)" % [r["trazo"], r["clavar"]])
	_ok("2.2 la runa activa queda centrada donde clava la punta", r["activo"] and float(r["centro_punta"]) < 0.08, "(a %.3f u de la punta, %.3f de sus pies)" % [r["centro_punta"], r["centro_pies"]])
	_ok("2.3 y lleva la onda de hojas", bool(r.get("hojas", false)))

	print("--- 5 · escudo en burbuja")
	var con: bool = await _hasta(func() -> bool: return gs.all(func(g: Variant) -> bool: return (g as Combate3D).escudo_natural != null), 4.0)
	_ok("5.1 la onda pone escudo a los dos, y se ve como `EscudoBurbujaVfx`", con and gs.all(func(g: Variant) -> bool: return (g as Combate3D).escudo_natural.barrera is EscudoBurbujaVfx))
	var e: EscudoNaturaleza3D = (gs[0] as Combate3D).escudo_natural
	var bur: EscudoBurbujaVfx = e.barrera as EscudoBurbujaVfx
	(gs[0] as Combate3D).receive_damage(10.0)
	_ok("5.2 un golpe llega a la burbuja (golpe y vida) y la regla es la de siempre", bur.golpes_recibidos() == 1 and is_equal_approx(bur.frac_vida, 0.6) and is_equal_approx(e.vida, 15.0), "(vida %.0f, frac %.2f)" % [e.vida, bur.frac_vida])
	(gs[0] as Combate3D).receive_damage(20.0)
	_ok("5.3 al agotarse la burbuja se rompe", bur.estado == "roto" and (gs[0] as Combate3D).escudo_natural == null, "(%s)" % bur.estado)

	print("--- 1 · acecha detrás del grupo")
	var acecha: bool = await _hasta(func() -> bool: return ch.pj.animacion_actual == "acechar" and ch.moviendo == 0, 25.0)
	_ok("1.1 en su sitio detrás de los goblins, quieto: `acechar`", acecha, "(%s, clip %s)" % [ch.c_estado, ch.pj.animacion_actual])

	print("--- 4 · cura")
	var g0: Combate3D = gs[0]
	g0.health = g0.vida_max * 0.2
	ch._cd_ritual = 0.0
	var curado: bool = await _hasta(func() -> bool: return ch.curas_dadas > 0, 25.0)
	await avanzar(2)
	_ok("4.1 la cura deja un `CuraVfx` sobre el curado", curado and not _nodos(func(n: Node) -> bool: return n is CuraVfx and (n as CuraVfx).objetivo == g0).is_empty())
	_ok("4.2 y el «+20» sale por los números flotantes de siempre", not _nodos(func(n: Node) -> bool: return n is Label3D and String((n as Label3D).text).begins_with("+")).is_empty())

	print("--- 3 · ritual roto")
	await _hasta(func() -> bool: return ch.c_estado == "vigila", 6.0)
	for g in gs:
		if (g as Combate3D).escudo_natural != null:
			(g as Combate3D).escudo_natural.queue_free()
			(g as Combate3D).escudo_natural = null
	ch._cd_ritual = 0.0
	var traza: bool = await _hasta(func() -> bool: return ch.c_estado == "ritual", 25.0)
	await avanzar_s(0.8)
	var runa: RunaSuelo3D = ch.ritual.runa if traza and ch.ritual != null else null
	ch.receive_damage(1.0)
	await avanzar(6)
	_ok("3.1 cortado por un golpe: `ritual_roto`", traza and ch.pj.animacion_actual == "ritual_roto", "(%s)" % ch.pj.animacion_actual)
	_ok("3.2 el sello se rompe en trozos, con chispazo en el golpe", runa != null and is_instance_valid(runa) and runa.estado == "cancelada" and runa.fragmentos() > 0 and runa._chispazo_pos != Vector3.ZERO)

	print("--- 7 · interruptores apagados")
	Chaman3D.CLIP_TRAZO = "trazar"
	Chaman3D.CLIP_CLAVAR = "clavar"
	EscudoNaturaleza3D.ESCUDO_BURBUJA = false
	r = await _ritual(ch)
	_ok("7.1 vuelve a `trazar` y `clavar`", r["trazo"] == "trazar" and r["clavar"] == "clavar", "(%s, %s)" % [r["trazo"], r["clavar"]])
	_ok("7.2 con la runa centrada en sus pies, como antes", r["activo"] and float(r["centro_pies"]) < 0.05, "(%.3f u)" % r["centro_pies"])
	con = await _hasta(func() -> bool: return gs.any(func(g: Variant) -> bool: return (g as Combate3D).escudo_natural != null), 4.0)
	_ok("7.3 y el escudo vuelve a ser la barrera de hojas", con and gs.all(func(g: Variant) -> bool: return (g as Combate3D).escudo_natural == null or (g as Combate3D).escudo_natural.barrera is NaturalezaBarreraToy))
	Chaman3D.CLIP_TRAZO = "trazar_bajo"
	Chaman3D.CLIP_CLAVAR = "clavar_dos_manos"
	EscudoNaturaleza3D.ESCUDO_BURBUJA = true

	print("--- 6 · huye solo")
	await _hasta(func() -> bool: return ch.c_estado == "vigila", 6.0)
	for g in gs:
		(g as Combate3D).receive_damage(10000.0)
	await avanzar_s(0.5)
	var p0: Vector3 = ch.position
	_jugadora(p0 + Vector3(-3.0, 0.0, 0.0))
	var huye: bool = await _hasta(func() -> bool: return ch.pj.animacion_actual == "huir", 3.0)
	await avanzar_s(1.0)
	var polvo: Array = _nodos(func(n: Node) -> bool: return n is PolvoPasos)
	_ok("6.1 sin aliados huye con `huir`", huye and _plano(ch.position - p0).length() > 0.3, "(%s, %.2f u)" % [ch.pj.animacion_actual, _plano(ch.position - p0).length()])
	_ok("6.2 y levanta polvo en las pisadas", not polvo.is_empty() and (polvo[0] as PolvoPasos).zancadas >= 2, "(%d)" % (int((polvo[0] as PolvoPasos).zancadas) if not polvo.is_empty() else 0))


func _druida() -> void:
	await cargar(SALA_DRUIDA, true)
	if maqueta == null or jugador == null:
		return
	_j = jugador as Jugador3D
	await avanzar(10)
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var dr: Druida3D = z.nodo("druida_a") as Druida3D
	_ok("0 la sala del druida tiene druida", dr != null)
	if dr == null:
		return
	for g in _guerreros():
		(g as Combate3D).quieto = true
		(g as Combate3D).position = _pos(Vector2i(18, 10))
	dr._cd_flecha = 0.0
	_jugadora(_pos(Vector2i(13, 5)))

	print("--- 8 · dardo")
	var tira: bool = await _hasta(func() -> bool: return dr.c_estado == "lanzando" and dr._tipo_lanzar == "flecha", 4.0)
	var t0: float = reloj.t
	await avanzar(3)
	_ok("8.1 la flecha se tira con `disparar`", tira and dr.pj.animacion_actual == "disparar", "(%s)" % dr.pj.animacion_actual)
	var f0: int = dr.flechas
	var sale: bool = await _hasta(func() -> bool: return dr.flechas > f0, 3.0)
	var t_suelta: float = reloj.t - t0
	var esperado: float = AnimacionesChaman.INSTANTE_LANZAR / dr.ritmo()
	_ok("8.2 y sale cuando siempre (la línea de mira dura lo mismo)", sale and absf(t_suelta - esperado) < 0.12, "(%.2f s, antes %.2f)" % [t_suelta, esperado])
	var flecha: Node3D = dr.ultima_flecha
	var mallas: Array = flecha.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return n.get_parent() == flecha)
	_ok("8.3 lo que vuela se ve como `DardoVeneno` y la flecha de madera no se ve", flecha.get_node_or_null("DardoVeneno") != null and flecha.get_node_or_null("LlamaVeneno") == null and mallas.all(func(n: Node) -> bool: return not (n as MeshInstance3D).visible))
	var wf: WeakRef = weakref(flecha)
	await _hasta(func() -> bool: return wf.get_ref() == null, 4.0)
	await avanzar(2)
	_ok("8.4 al llegar salpica", not _nodos(func(n: Node) -> bool: return n is ImpactoVeneno).is_empty())

	print("--- 9 · corre agachado")
	var corre: bool = await _hasta(func() -> bool: return dr.c_estado == "cubriendose" and dr.pj.animacion_actual == "correr_agachado", 8.0)
	await avanzar_s(0.7)
	var polvo: Array = _nodos(func(n: Node) -> bool: return n is PolvoPasos)
	_ok("9.1 cubriéndose: `correr_agachado` con polvo", corre and not polvo.is_empty(), "(%s, %s)" % [dr.c_estado, dr.pj.animacion_actual])

	print("--- 7 · asomar y lanzar por alto")
	var cubierto: bool = await _hasta(func() -> bool: return dr.c_estado == "cubierto" or (dr.c_estado == "lanzando" and dr._tipo_lanzar == "bola"), 30.0)
	if dr.c_estado == "lanzando":
		await _hasta(func() -> bool: return dr.c_estado == "cubierto", 6.0)
	dr._cd_bola = 3.0
	var asoma: bool = await _hasta(func() -> bool: return dr.pj.animacion_actual == "asomar", 3.0)
	_ok("7.1 cubierto y a punto de tirar: `asomar`", cubierto and asoma and dr.c_estado == "cubierto" and dr.bolas >= 0, "(%s, %s, cd %.2f)" % [dr.c_estado, dr.pj.animacion_actual, dr._cd_bola])
	var lanza: bool = await _hasta(func() -> bool: return dr.c_estado == "lanzando", 4.0)
	t0 = reloj.t
	await avanzar(3)
	_ok("7.2 la bola por encima: `lanzar_alto`", lanza and dr.pj.animacion_actual == "lanzar_alto", "(%s)" % dr.pj.animacion_actual)
	_ok("7.3 con la llama del orbe del druida", dr.llama_baston is LlamaOrbeDruida)
	var b0: int = dr.bolas
	sale = await _hasta(func() -> bool: return dr.bolas > b0, 3.0)
	t_suelta = reloj.t - t0
	esperado = AnimacionesChamanDruida.INSTANTE_LANZAR_ALTO / dr.ritmo()
	_ok("7.4 la bola sale en el instante del clip", sale and absf(t_suelta - esperado) < 0.12, "(%.2f s, clip %.2f)" % [t_suelta, esperado])

	print("--- 10 · aviso de tres anillos e impacto")
	var b: BolaVeneno3D = dr.ultima_bola
	_ok("10.1 aviso de anillos, con el mismo radio y la misma duración", b.anillos != null and is_equal_approx(b.anillos.radio, BolaVeneno3D.RADIO) and is_equal_approx(b.anillos.segundos, b.t_vuelo))
	_ok("10.2 el círculo naranja no se dibuja, pero sigue contando para la esquiva", b.aviso != null and not b.aviso.visible and b.aviso.is_in_group(AvisoAtaque3D.GRUPO))
	var wb: WeakRef = weakref(b)
	await _hasta(func() -> bool: return wb.get_ref() == null or (wb.get_ref() as BolaVeneno3D).llego, 6.0)
	await avanzar(2)
	_ok("10.3 al caer, `ImpactoVeneno` del radio de la bola", not _nodos(func(n: Node) -> bool: return n is ImpactoVeneno and is_equal_approx((n as ImpactoVeneno).radio, BolaVeneno3D.RADIO)).is_empty())
	var otra: BolaVeneno3D = BolaVeneno3D.lanzar(maqueta, _pos(Vector2i(4, 3)) + Vector3(0, 0.8, 0), _pos(Vector2i(6, 3)), null, _j, lanzador)
	_ok("10.4 la bola que no es del druida sigue con su círculo y sin anillos", otra.anillos == null and otra.aviso != null and otra.aviso.visible)

	print("--- 9 · retirada")
	await _hasta(func() -> bool: return dr.c_estado != "lanzando", 3.0)
	var p0: Vector3 = dr.position
	_jugadora(p0 + Vector3(-2.0, 0.0, 0.0))
	var retira: bool = await _hasta(func() -> bool: return dr.c_estado == "huyendo" and dr.pj.animacion_actual == "retirada", 3.0)
	_ok("9.2 con ella encima: `retirada`", retira, "(%s, %s)" % [dr.c_estado, dr.pj.animacion_actual])

	print("--- 11 · la seta")
	dr.quieto = true
	dr._marchitar_setas(0.0)
	await avanzar_s(4.5)
	dr.setas.clear()
	_jugadora(_pos(Vector2i(2, 2)))
	dr._sembrar(_pos(Vector2i(6, 5)))
	dr._sembrar(_pos(Vector2i(9, 5)))
	dr._sembrar(_pos(Vector2i(12, 5)))
	var s1: Respiradero3D = dr.setas[0]
	var s2: Respiradero3D = dr.setas[1]
	var v1: SetaVenenoVfx = s1.vfx
	var v2: SetaVenenoVfx = s2.vfx
	_ok("11.1 brota al sembrarse (`SetaVenenoVfx`)", v1 != null and v1.estado_actual == "brotando" and not s1._seta.visible, "(%s)" % (v1.estado_actual if v1 != null else "-"))
	var hincha: bool = await _hasta(func() -> bool: return v1.estado_actual == "hinchada", 4.0)
	_ok("11.2 se hincha antes de exhalar", hincha and s1.exhalaciones == 0)
	var exhala: bool = await _hasta(func() -> bool: return s1.exhalaciones == 1, 2.0)
	await avanzar(2)
	_ok("11.3 exhala, y la nube que daña es la de siempre", exhala and v1.estado_actual == "exhalando" and s1.ultima != null and is_instance_valid(s1.ultima), "(%s)" % v1.estado_actual)
	s2.on_spell_hit(load("res://nucleo/water_rune.tres") as RuneData)
	await avanzar(2)
	_ok("11.4 el agua la moja", v2.estado_actual == "mojada" and not s2.activo, "(%s)" % v2.estado_actual)
	await avanzar_s(Respiradero3D.T_AGUA_S + 0.3)
	_ok("11.5 y se seca a los 8 s", s2.activo and v2.estado_actual != "mojada", "(%s)" % v2.estado_actual)
	s1.prender()
	await avanzar(3)
	_ok("11.6 el fuego la prende (llama de FuegoToy)", v1.estado_actual == "ardiendo" and int(v1.estado()["llamas"]) >= 1 and not s1._llama.visible, "(%s, llamas %d, conos de antes %s)" % [v1.estado_actual, int(v1.estado()["llamas"]), str(s1._llama.visible)])
	var ws: WeakRef = weakref(s1)
	var ida: bool = await _hasta(func() -> bool: return ws.get_ref() == null, 3.0)
	await avanzar(2)
	_ok("11.7 quemada se destruye: la seta se va y quedan sus restos un momento", ida and is_instance_valid(v1) and v1.estado_actual == "desmoronando", "(%s)" % (v1.estado_actual if is_instance_valid(v1) else "-"))
	dr.receive_damage(10000.0)
	await avanzar_s(Druida3D.T_MARCHITAR_MUERTE + 0.3)
	_ok("11.8 al morir él se marchitan", is_instance_valid(v2) and v2.estado_actual == "marchita" and get_nodes_in_group("respiradero").is_empty(), "(%s)" % (v2.estado_actual if is_instance_valid(v2) else "-"))
	await avanzar_s(4.5)
	_ok("11.9 y no queda ningún dibujo de seta", _nodos(func(n: Node) -> bool: return n is SetaVenenoVfx).is_empty())
	var mapa := Respiradero3D.new()
	mapa.preparar(Vector2i(4, 4), 8.0, 5.0, 1.0, "", 0.0, maqueta)
	maqueta.add_child(mapa)
	_ok("11.10 la seta de mapa no cambia", mapa.vfx == null and mapa._seta.visible)

	print("--- llama del orbe apagada")
	Druida3D.LLAMA_ORBE_NUEVA = false
	var d2: Druida3D = Druida3D.invocar_druida(maqueta as Node3D, _pos(Vector2i(10, 2)), _j, lanzador)
	d2._empezar_lanzar("bola")
	_ok("12.1 con el interruptor apagado vuelve la llama del chamán", d2.llama_baston != null and not (d2.llama_baston is LlamaOrbeDruida))
	d2.retirar()
