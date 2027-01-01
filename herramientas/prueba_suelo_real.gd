extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · EL SUELO DE VERDAD (magia/glifo_suelo.gd, `GlifoSuelo.SUELO_REAL`): la casilla viva es su elemento, quieto en la casilla. La de agua deja la casilla MOJADA (sin agua en la simulación)
## y conduce el Pulso (`Pulso3D.charcos`) hasta que se seca; la de fuego prende SU casilla de hierba sin contagiar y el agua la apaga. Se mira en PtPosicion y, la hierba, en el Bosque (PtPosicion no tiene).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_suelo_real.gd
## Con ventana (fuera de la pantalla) mira además la hierba dibujada (con --headless se salta con un aviso):
##   godot --fixed-fps 30 --resolution 640x360 --position -4000,-4000 --path . --script res://herramientas/prueba_suelo_real.gd

const ESCENA: String = "res://escenas/PruebaPtPosicion.tscn"
const MOJADA := EstadosSuelo3D.MOJADA
const NORTE := Vector3(0, 0, -1)
const ESTE := Vector3(1, 0, 0)
const YO := Vector2i(8, 26)          ## en medio del claro de abajo


func _h(archivo: String, glifos: Dictionary) -> Hechizo:
	return Hechizo.construir(load("res://nucleo/%s_rune.tres" % archivo) as RuneData, glifos)


## Planta una casilla viva suelta en `c` (con Posición). Null si no salió.
func _plantar(archivo: String, c: Vector2i) -> GlifoSuelo:
	var h: Hechizo = _h(archivo, {"suelo": 1, "posicion": 1})
	if lanzador.lanzar_hechizo(h, Terreno3D.centro_de(c, Terreno3D.y_pies(c)), ESTE) != 1:
		return null
	return lanzador.suelos_vivos().back() as GlifoSuelo


func _reguero(archivo: String, desde: Vector2i, dir: Vector3, rayas: int = 1) -> int:
	colocar_jugador(desde)
	var glifos: Dictionary = {"suelo": 1, "flecha": 1}
	if rayas > 0:
		glifos["linea_x"] = rayas
	return lanzador.lanzar_hechizo(_h(archivo, glifos), jugador.position, dir)


func _en(c: Vector2i) -> GlifoSuelo:
	for s in lanzador.suelos_vivos():
		if (s as GlifoSuelo).celda == c:
			return s as GlifoSuelo
	return null


func _mojada(c: Vector2i) -> bool:
	return Terreno3D.estados.tiene(c, MOJADA)


## Sin trampas, sin estados y sin pulsos: cada comprobación empieza con el suelo limpio.
func _limpiar() -> void:
	for s in lanzador.suelos_vivos():
		(s as GlifoSuelo).retirar("prueba")
	await avanzar_s(1.5)
	Terreno3D.estados.limpiar()


func _escenario() -> void:
	# Aquí se mira la regla ANTIGUA (el reguero y el tramo quietos): sin el suelo que avanza, de serie desde el 31/12/2026. Se restaura al acabar.
	var avanza_antes: bool = GlifoSuelo.SUELO_AVANZA
	GlifoSuelo.SUELO_AVANZA = false
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	await cargar(ESCENA)
	if lanzador == null:
		return
	await avanzar(20)
	colocar_jugador(YO)
	await avanzar(5)
	GlifoSuelo.SUELO_REAL = true
	await _agua_en_firme()
	await _reguero_de_agua()
	await _pulso()
	await _el_fuego_seca()
	await _el_agua_apaga()
	await _cruce()
	await _fuera_de_charcos()
	await _apagado_en_firme()
	await _otros()
	await _panel()
	await _cambio_de_nivel_y_hierba()
	GlifoSuelo.SUELO_REAL = true
	GlifoSuelo.SUELO_AVANZA = avanza_antes


func _agua_en_firme() -> void:
	var c: Vector2i = YO + Vector2i(0, -2)
	colocar_jugador(YO)
	var s: GlifoSuelo = _plantar("water", c)
	await avanzar(2)
	var queda: float = Terreno3D.estados.queda(c, MOJADA)
	_ok("S1 agua + suelo + posición en firme: la casilla queda mojada", s != null and _mojada(c))
	_ok("S1 …y lo mojado dura casi toda la vida de la trampa (%.1f de %.1f s)" % [queda, s.vida if s != null else 0.0], s != null and queda > s.vida - 1.0 and queda <= s.vida + 0.01)
	_ok("S1 …y es un charco que conduce el Pulso", int(Pulso3D.charcos.get(c, 0)) == 1 and Pulso3D.conduce_pulso(c) and not Terreno3D.conduce(c), str(Pulso3D.charcos))
	await _limpiar()


func _reguero_de_agua() -> void:
	var celdas: Array = [YO + Vector2i(0, -1), YO + Vector2i(0, -2), YO + Vector2i(0, -3)]
	# control: la medida del agua de la simulación es sensible (un impacto de agua de los de siempre la sube)
	var control := Vector2i(3, 23)
	var v0: float = Terreno3D.agua_sim.volumen_total()
	lanzador.marcar_celda("agua", control)
	await avanzar(2)
	var subio: float = Terreno3D.agua_sim.volumen_total() - v0
	_ok("S3 control: un impacto de agua de siempre SÍ echa agua a la simulación (+%.3f u³)" % subio, subio > 0.1)
	await _limpiar()
	var antes: float = Terreno3D.agua_sim.volumen_total()
	var puestas: int = _reguero("water", YO, NORTE)
	var nacidas: Dictionary = {}          # casilla -> estaba mojada y en charcos en el primer fotograma en que se la vio
	var t0: float = reloj.t
	while reloj.t - t0 < 0.8:
		for c in celdas:
			if not nacidas.has(c) and _en(c) != null:
				nacidas[c] = _mojada(c) and Pulso3D.charcos.has(c)
		await process_frame
	_ok("S2 reguero de agua de 3: las tres mojadas y en charcos, cada una al nacer", puestas == 3 and nacidas.size() == 3 and nacidas.values().all(func(v: bool) -> bool: return v),
		"%d puestas, %s" % [puestas, nacidas])
	var despues: float = Terreno3D.agua_sim.volumen_total()
	_ok("S3 el reguero no echa agua a la simulación (%.4f → %.4f u³)" % [antes, despues], despues - antes < 0.01)
	await _limpiar()


## Los pulsos que han nacido desde la última vez, con todo lo que alcanzan.
func _alcanzadas_por_pulso() -> Dictionary:
	var h: Hechizo = _h("water", {"raido": 1})
	colocar_jugador(YO)
	var vistos: Dictionary = {}
	var todas: Dictionary = {}
	for n in root.find_children("*", "Node3D", true, false):
		if n is Pulso3D:
			vistos[n.get_instance_id()] = true
	lanzador.lanzar_hechizo(h, jugador.position, NORTE)
	var t0: float = reloj.t
	while reloj.t - t0 < 2.0:
		for n in root.find_children("*", "Node3D", true, false):
			if n is Pulso3D and not vistos.has(n.get_instance_id()):
				vistos[n.get_instance_id()] = true
				todas["pulsos"] = int(todas.get("pulsos", 0)) + 1
				todas.merge((n as Pulso3D).alcanzadas)
		await process_frame
	return todas


func _pulso() -> void:
	var celdas: Array = [YO + Vector2i(0, -1), YO + Vector2i(0, -2), YO + Vector2i(0, -3)]
	_reguero("water", YO, NORTE)
	await avanzar_s(0.8)
	var con: Dictionary = await _alcanzadas_por_pulso()
	_ok("S4 agua + Pulso desde la jugadora: el pulso alcanza las tres casillas del reguero", int(con.get("pulsos", 0)) > 0 and celdas.all(func(c: Vector2i) -> bool: return con.has(c)), str(con))
	await _limpiar()
	GlifoSuelo.SUELO_REAL = false
	_reguero("water", YO, NORTE)
	await avanzar_s(0.8)
	var sin: Dictionary = await _alcanzadas_por_pulso()
	_ok("S4 con SUELO_REAL apagado, un reguero nuevo no lo alcanza (y el pulso sí ha nacido)", int(sin.get("pulsos", 0)) > 0 and not celdas.any(func(c: Vector2i) -> bool: return sin.has(c)), str(sin))
	GlifoSuelo.SUELO_REAL = true
	await _limpiar()


## Espera a que `s` deje de estar activa; devuelve los segundos que tardó (o -1 si no en `tope`).
func _hasta_retirada(s: GlifoSuelo, tope: float = 2.0) -> float:
	var t0: float = reloj.t
	while reloj.t - t0 < tope:
		if not is_instance_valid(s) or not s.activo:
			return reloj.t - t0
		await process_frame
	return -1.0


func _el_fuego_seca() -> void:
	var c := Vector2i(5, 24)
	var s: GlifoSuelo = _plantar("water", c)
	await avanzar_s(0.5)
	_ok("S5 antes del fuego la casilla de agua sigue viva", s != null and s.activo and _mojada(c))
	lanzador.marcar_celda("fuego", c)
	var t: float = await _hasta_retirada(s)
	_ok("S5 el fuego seca: la trampa de agua se retira en menos de 1 s (%.2f)" % t, t >= 0.0 and t < 1.0)
	_ok("S5 …y la casilla sale de charcos y deja de estar mojada", not Pulso3D.charcos.has(c) and not _mojada(c) and not Pulso3D.conduce_pulso(c))
	await _limpiar()


func _el_agua_apaga() -> void:
	var c := Vector2i(11, 24)
	var s: GlifoSuelo = _plantar("fire", c)
	await avanzar_s(0.6)
	_ok("S6 antes del agua la casilla de fuego sigue viva", s != null and s.activo and s.caso == GlifoSuelo.Caso.TRAMPA)
	lanzador.marcar_celda("agua", c)
	var t: float = await _hasta_retirada(s)
	_ok("S6 el agua apaga: la de fuego se retira en menos de 1 s (%.2f)" % t, t >= 0.0 and t < 1.0)
	_ok("S6 …con vapor", Terreno3D.estados.tiene(c, EstadosSuelo3D.VAPOR))
	await _limpiar()
	# y al revés: fuego plantado sobre una casilla mojada la SECA (con vapor) y se queda
	var d := Vector2i(11, 23)
	lanzador.marcar_celda("agua", d)
	await avanzar(2)
	var mojada_antes: bool = _mojada(d)
	var f: GlifoSuelo = _plantar("fire", d)
	await avanzar_s(0.8)
	_ok("S6 fuego + suelo sobre una casilla mojada la seca y sigue viva", mojada_antes and f != null and f.activo and not _mojada(d))
	await _limpiar()


func _cruce() -> void:
	var cruce := Vector2i(8, 24)
	_reguero("water", Vector2i(6, 24), ESTE)
	await avanzar_s(0.8)
	var agua_antes: bool = _en(cruce) != null and Pulso3D.charcos.has(cruce)
	_reguero("fire", YO, NORTE)
	await avanzar_s(1.0)
	var en_cruce: Array = lanzador.suelos_vivos().filter(func(s: Variant) -> bool: return (s as GlifoSuelo).celda == cruce)
	_ok("S7 reguero de fuego cruzando uno de agua: en el cruce queda una sola trampa, la de fuego", agua_antes and en_cruce.size() == 1 and (en_cruce[0] as GlifoSuelo).elemento == "fuego",
		str(en_cruce.map(func(s: Variant) -> String: return (s as GlifoSuelo).elemento)))
	var dobles: Array = []
	var de_agua: int = 0
	for s in lanzador.suelos_vivos():
		var g: GlifoSuelo = s
		if g.elemento == "agua":
			de_agua += 1
		elif Pulso3D.charcos.has(g.celda):
			dobles.append(g.celda)
	_ok("S7 ninguna casilla está a la vez en charcos y con trampa de fuego activa (quedan %d de agua)" % de_agua, dobles.is_empty() and de_agua == 2, str(dobles))
	await _limpiar()


func _goblin(donde: Vector2i) -> Array:
	var p: Vector3 = Terreno3D.centro_de(donde, Terreno3D.y_pies(donde))
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], p)
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.quieto = true
	g.position = p
	g.casa = p
	g.health = 100000.0
	g.vida_max = 100000.0
	return [g, modelo]


func _fuera_de_charcos() -> void:
	colocar_jugador(YO)
	var c := Vector2i(6, 23)
	var s: GlifoSuelo = _plantar("water", c)
	var par: Array = _goblin(Vector2i(3, 26))
	var g: Combate3D = par[0]
	await avanzar(3)
	g.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	await avanzar(2)
	_ok("S9 un enemigo entra: explota y la casilla sale de charcos", s != null and s.disparada and not Pulso3D.charcos.has(c), str(Pulso3D.charcos))
	g.queue_free()
	(par[1] as Node).queue_free()
	await _limpiar()
	s = _plantar("water", c)
	lanzador._avanzar_caducidades(GlifoSuelo.TRAMPA_VIDA_S + 0.5)
	_ok("S9 caduca: sale de charcos", s != null and not s.activo and not s.disparada and not Pulso3D.charcos.has(c), str(Pulso3D.charcos))
	await _limpiar()
	s = _plantar("water", c)
	await avanzar(2)
	s.retirar("prueba")
	_ok("S9 retirada: sale de charcos en el acto", not Pulso3D.charcos.has(c) and Pulso3D.charcos.is_empty(), str(Pulso3D.charcos))
	await _limpiar()
	s = _plantar("water", c)
	await avanzar(2)
	s.free()
	_ok("S9 borrada de golpe (sin retirar): tampoco deja basura", Pulso3D.charcos.is_empty(), str(Pulso3D.charcos))
	await _limpiar()


func _apagado_en_firme() -> void:
	GlifoSuelo.SUELO_REAL = false
	var antes: Dictionary = Terreno3D.estados.a_dic()
	var f: GlifoSuelo = _plantar("fire", Vector2i(5, 24))
	var a: GlifoSuelo = _plantar("water", Vector2i(11, 24))
	await avanzar_s(1.0)
	_ok("S10 con SUELO_REAL apagado: plantar fuego y agua no cambia ningún estado ni apunta charcos", f != null and a != null and f.activo and a.activo and Terreno3D.estados.a_dic() == antes and Pulso3D.charcos.is_empty(),
		"%s / %s" % [antes, Terreno3D.estados.a_dic()])
	GlifoSuelo.SUELO_REAL = true
	await _limpiar()


func _otros() -> void:
	colocar_jugador(YO)
	var antes: Dictionary = Terreno3D.estados.a_dic()
	var hielo: GlifoSuelo = null
	if lanzador.lanzar_hechizo(_h("ice", {"suelo": 1, "posicion": 1}), Terreno3D.centro_de(Vector2i(5, 23), Terreno3D.y_pies(Vector2i(5, 23))), ESTE) == 1:
		hielo = lanzador.suelos_vivos().back() as GlifoSuelo
	await avanzar_s(0.6)
	_ok("S11 hielo + suelo: capa de escarcha, sin tocar estados ni charcos", hielo != null and hielo.caso == GlifoSuelo.Caso.CAPA_HIELO and not hielo._charco and not hielo._teme_agua
		and Terreno3D.estados.a_dic() == antes and Pulso3D.charcos.is_empty())
	# el tramo de tierra deja capas de suelo (GlifoSuelo) en firme: tampoco pasan por ahí
	var n: int = lanzador.lanzar_hechizo(_h("earth", {"suelo": 1, "flecha": 1}), jugador.position, NORTE)
	await avanzar_s(0.8)
	var capas: Array = lanzador.suelos_vivos().filter(func(s: Variant) -> bool: return (s as GlifoSuelo).caso == GlifoSuelo.Caso.CAPA_TIERRA)
	_ok("S11 tierra + suelo (tramo): capas sin mojada, sin charcos y sin vigilar", n == 2 and capas.size() == 2 and capas.all(func(s: Variant) -> bool: return not (s as GlifoSuelo)._charco and not (s as GlifoSuelo)._teme_agua)
		and Terreno3D.estados.a_dic() == antes and Pulso3D.charcos.is_empty(), "%d, %d capas" % [n, capas.size()])
	await _limpiar()


func _pulsar(tecla: Key) -> void:
	_tecla(tecla, true)
	_tecla(tecla, false)
	await avanzar(3)


func _panel() -> void:
	var vistas: Array = []
	for i in 6:
		await _pulsar(KEY_X)
		vistas.append(lanzador.fichas_combate.map(func(f: Dictionary) -> Array: return f["components"][0]["sigils"]))
	_ok("S12 X: trampas → regueros → suelo real → escalera → cornisa → Posición", vistas[0] == [["suelo"], ["suelo"], ["suelo"]] and vistas[1] == [["suelo", "flecha"], ["suelo", "flecha"], ["suelo", "flecha"]]
		and vistas[2] == [["suelo", "flecha"], ["raido"], ["suelo", "flecha"]] and vistas[3] == [["suelo", "flecha", "altura"], ["suelo", "flecha", "altura", "altura"], ["suelo", "flecha", "altura", "altura", "linea_x"]] and vistas[4] == [["posicion"], ["linea_z", "posicion"], ["linea_z", "posicion"]] and vistas[5] == [["suelo"], ["suelo", "posicion"], ["posicion"]], str(vistas))
	await _pulsar(KEY_V)
	var apagado: bool = not GlifoSuelo.SUELO_REAL
	await _pulsar(KEY_V)
	_ok("S12 V apaga y enciende el suelo de verdad", apagado and GlifoSuelo.SUELO_REAL)


## Todas las transformaciones de la hierba dibujada (solo vale con ventana).
func _hierba() -> Array:
	var r: Array = []
	for h in root.find_children("*", "Node3D", true, false):
		if not h is Hierba3D:
			continue
		for n in (h as Node).find_children("*", "MultiMeshInstance3D", true, false):
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				r.append([mm, i, mm.get_instance_transform(i)])
	return r


func _fase_hierba(c: Vector2i) -> int:
	var hf: Dictionary = maqueta.get("_hf")
	return int((hf[c] as Dictionary)["fase"]) if hf.has(c) else 0


## Cuántas casillas arden o ardieron (prendiendo, ardiendo o ceniza) entre `celdas`.
func _quemadas(celdas: Array) -> Array:
	return celdas.filter(func(c: Vector2i) -> bool: return _fase_hierba(c) >= GlifoSuelo.FASE_PRENDIENDO)


func _vecinas_de_hierba(c: Vector2i) -> Array:
	var r: Array = []
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if Terreno3D.en_mapa(c + d) and bool(maqueta.call("_es_hierba", c + d)):
			r.append(c + d)
	return r


## Casillas de hierba con al menos 2 vecinas de hierba, lejos (> 4 casillas) unas de otras.
func _claros(cuantos: int) -> Array:
	var r: Array = []
	for y in range(1, 79):
		for x in range(1, 79):
			var c := Vector2i(x, y)
			if r.size() >= cuantos or not Terreno3D.en_mapa(c) or not bool(maqueta.call("_es_hierba", c)) or Terreno3D.altura_en(c) != 0 or _vecinas_de_hierba(c).size() < 2:
				continue
			if r.all(func(o: Vector2i) -> bool: return maxi(absi(o.x - c.x), absi(o.y - c.y)) > 4):
				r.append(c)
	return r


func _cambio_de_nivel_y_hierba() -> void:
	colocar_jugador(YO)
	_plantar("water", Vector2i(5, 24))
	await avanzar(3)
	var habia: bool = not Pulso3D.charcos.is_empty()
	maqueta.queue_free()
	await avanzar(10)
	_ok("S9 cambiar de nivel deja `charcos` vacío", habia and Pulso3D.charcos.is_empty(), str(Pulso3D.charcos))
	Terreno3D.agua_sim = null
	Terreno3D.estados.limpiar()
	await cargar(RUTA_BOSQUE)
	if lanzador == null:
		return
	var claros: Array = _claros(3)
	if claros.size() < 3:
		_aviso("S8 el Bosque no tiene tres claros de hierba separados (%d): no se mira la hierba" % claros.size())
		return
	var mojado: Vector2i = claros[0]
	var quemado: Vector2i = claros[1]
	var control: Vector2i = claros[2]
	colocar_jugador(quemado + Vector2i(0, 2))
	await avanzar_s(1.0)

	# S10 en hierba: apagado, ni prende ni moja
	GlifoSuelo.SUELO_REAL = false
	var f0: GlifoSuelo = _plantar("fire", quemado)
	var a0: GlifoSuelo = _plantar("water", mojado)
	await avanzar_s(1.0)
	_ok("S10 con SUELO_REAL apagado, en hierba: no prende, no moja y sin charcos", f0 != null and a0 != null and _fase_hierba(quemado) == 0 and _fase_hierba(mojado) == 0
		and not _mojada(mojado) and Pulso3D.charcos.is_empty(), "%d %d" % [_fase_hierba(quemado), _fase_hierba(mojado)])
	GlifoSuelo.SUELO_REAL = true
	await _limpiar()

	var w: GlifoSuelo = _plantar("water", mojado)
	await avanzar_s(0.5)
	var queda: float = Terreno3D.estados.queda(mojado, MOJADA)
	_ok("S8 agua + suelo en hierba: mojada con el reloj de la trampa (%.1f s, no los 8 de la hierba)" % queda, w != null and queda > w.vida - 1.5 and Pulso3D.charcos.has(mojado))
	await _limpiar()

	var ventana: bool = DisplayServer.get_name() != "headless"
	var antes: Array = _hierba() if ventana else []
	var vecinas: Array = _vecinas_de_hierba(quemado)
	var f: GlifoSuelo = _plantar("fire", quemado)
	await avanzar_s(0.5)
	_ok("S8 fuego + suelo en hierba: la casilla prende en el autómata", f != null and f.activo and not _quemadas([quemado]).is_empty(), "fase %d" % _fase_hierba(quemado))
	await avanzar_s(7.0)
	_ok("S8 pasados unos segundos las %d vecinas de hierba no han prendido" % vecinas.size(), _quemadas(vecinas).is_empty() and Terreno3D.estados.tiene(quemado, EstadosSuelo3D.QUEMADA), str(_quemadas(vecinas)))
	f.retirar("prueba")
	await avanzar_s(1.0)
	if not ventana:
		_aviso("S8 dibujo: sin ventana no hay transformaciones de hierba que mirar")
	else:
		var cambiadas: int = 0
		for e in antes:
			if is_instance_valid(e[0]) and not (e[0] as MultiMesh).get_instance_transform(int(e[1])).is_equal_approx(e[2]):
				cambiadas += 1
		var avance: float = Terreno3D.estados.avance(quemado, EstadosSuelo3D.QUEMADA)          # el suelo pinta quemado desde `UMBRAL_QUEMADA`
		_ok("S8 al irse la trampa las matas vuelven a su sitio (%d de %d cambiadas) y lo quemado sigue pintado (avance %.2f)" % [cambiadas, antes.size(), avance],
			not antes.is_empty() and cambiadas == 0 and avance >= ReaccionesSuelo3D.UMBRAL_QUEMADA and Terreno3D.estados.tiene(quemado, EstadosSuelo3D.QUEMADA))

	# control: un fuego corriente en hierba SÍ contagia (así «no han prendido» dice algo)
	var v_control: Array = _vecinas_de_hierba(control)
	lanzador.marcar_celda("fuego", control)
	await avanzar_s(7.0)
	_ok("S8 control: un fuego corriente en hierba sí contagia a alguna vecina", not _quemadas(v_control).is_empty(), str(v_control))
	await _limpiar()

	# S13 (27/12/2026) · en hierba, el fuego que acaba prendiendo debajo de una casilla viva de agua la seca. La hierba mojada no prende durante 8 s (regla de la maqueta): aquí se FUERZA
	# ese momento quitando su marca de mojada y prendiendo la casilla, que es lo que pasa en partida cuando un fuego vecino llega pasados esos 8 s.
	var w2: GlifoSuelo = _plantar("water", mojado)
	await avanzar_s(0.5)
	var viva: bool = w2 != null and w2.activo and Pulso3D.charcos.has(mojado)
	(maqueta.get("_mojada") as Dictionary).erase(mojado)
	maqueta.call("_poner_fase", mojado, GlifoSuelo.FASE_PRENDIENDO)
	var prendio: bool = _fase_hierba(mojado) == GlifoSuelo.FASE_PRENDIENDO
	await avanzar_s(0.8)
	_ok("S13 hierba que prende bajo una casilla viva de agua: se seca, deja de conducir y queda vapor", viva and prendio and w2 != null and not w2.activo and not Pulso3D.charcos.has(mojado)
		and not _mojada(mojado) and Terreno3D.estados.tiene(mojado, EstadosSuelo3D.VAPOR), "viva %s, prendió %s, activa %s, charco %s, mojada %s" % [viva, prendio, w2.activo if w2 != null else false, Pulso3D.charcos.has(mojado), _mojada(mojado)])
	await _limpiar()
