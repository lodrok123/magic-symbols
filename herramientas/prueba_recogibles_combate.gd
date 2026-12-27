extends SceneTree
## 6/12/2026 · RECOGIBLES DE COMBATE (tinta y savia al morir), tras el playtest de PtCombate3 (11 muertes, 3 gotas, ninguna vida). Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_recogibles_combate.gd
## Monta SU PROPIO mundo (14×14, borde de muro, jugadora de mentira); no carga ningún nivel.
## Lo que fija:
##   1. Los valores (TINTA_MATAR 8, TINTA_MATAR_GRANDE 14) y la CURVA de vida en 1,0 / 0,95 / 0,7 / 0,35 / 0,1 (y dos puntos intermedios de la interpolación lineal).
##   2. Cada tipo de enemigo suelta la tinta que toca al morir (goblin guerrero, arquero, asesino, loberno, canouro, gatopedro, elemental, limo y sus trozos, gólem, chamán,
##      ánima, mouro suelto o con la mámoa tapada), repartida en 2 gotas de la mitad que saltan a 0,5–1 casilla del cuerpo.
##   3. Excepciones: muñeco/diana (`premia_tinta` false), ahogado, `suelta_recogibles` false, el mouro que se deshace con la mámoa abierta (y el que ya ha reaparecido), el interruptor GOTAS_TINTA.
##   4. La compaña: la ánima de la procesión suelta entera; la de REPOSICIÓN, a media cuota (no se puede cultivar).
##   5. La red de seguridad de la vida: 3 muertes seguidas con probabilidad > 0 sin vida → la 4.ª la suelta; con vida llena no cuenta; con el interruptor apagado no actúa;
##      las reposiciones ni cuentan ni la reciben; la curación pendiente sigue contando.
##   6. Lectura: savia (#A3242E con vetas doradas y brote verde, no un corazón) frente a la gota azul; las dos parpadean al final de su vida.

const DT: float = 1.0 / 60.0
const S: float = 2.3
const LADO: int = 14

## El mundo de mentira: sabe montar el modelo de un personaje por id (lo que piden invocar_asesino / invocar_golem / invocar_chaman).
class MundoPrueba extends Mundo3D:
	func _personaje(ids: Array, pos: Vector3) -> Pj3D:
		var m := Pj3D.new()
		m.id = String(ids[0])
		m.position = pos
		add_child(m)
		return m

## La jugadora de mentira (como en prueba_mouro_compana): no toca nada del resto de `Jugador3D`.
class JugadoraFalsa extends Jugador3D:
	func recibir_dano(cantidad: float, _desde: Vector3 = Vector3.ZERO, _atraviesa_guardia: bool = false) -> void:
		vida -= cantidad

var _mundo: Mundo3D = null
var _jug: JugadoraFalsa = null
var _fallos: int = 0
var _procs: Array = []
var _mouros: Array = []
var _creados: Array = []
var _sens_antes: bool = true


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	preload("res://herramientas/modelo_asesino_prueba.gd").poner()
	Estado.nuevo()
	_sens_antes = Sensacion3D.ACTIVA
	Sensacion3D.ACTIVA = false                      # la cámara lenta de la última baja pide la posición de la jugadora, que aquí no está en el árbol
	await process_frame
	_montar()
	_valores_y_curva()
	await _tipos()
	await _excepciones()
	await _mouro()
	await _compana()
	await _red_seguridad()
	await _lectura()
	await _jefes()
	Sensacion3D.ACTIVA = _sens_antes
	Combate3D.tirada_recogible_forzada = -1.0
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _montar() -> void:
	var filas: PackedStringArray = []
	var bloq: Dictionary = {}
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			if x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1:
				f += "#"
				bloq[Vector2i(x, y)] = true
			else:
				f += "."
		filas.append(f)
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.cargar_datos(filas, bloq)
	Terreno3D.activar_fuente_casillas()
	_mundo = MundoPrueba.new()
	root.add_child(_mundo)
	_jug = JugadoraFalsa.new()
	_jug.pj = Pj3D.new()
	_mundo.add_child(_jug.pj)
	_mundo.add_child(_jug)                           # en el árbol: la curación pendiente mide distancias con su posición global
	_jug.position = _pos(Vector2i(12, 12))
	_jug.vida = 1000.0


func _pos(c: Vector2i) -> Vector3:
	return Vector3((float(c.x) + 0.5) * S, Terreno3D.y_pies(c), (float(c.y) + 0.5) * S)


func _vida_a(h: float) -> void:
	_jug.vida = Estado.i().vida_max * h


## Los recogibles vivos de `tipo` ("tinta" o "vida") que hay ahora en el mundo.
func _recogibles(tipo: String) -> Array:
	var r: Array = []
	for n in _mundo.get_children():
		if n is Combate3D.Botin3D and (n as Combate3D.Botin3D).tipo == tipo and (n as Combate3D.Botin3D)._vivo and not n.is_queued_for_deletion():
			r.append(n)
	return r


func _suma(lista: Array) -> float:
	var s: float = 0.0
	for b in lista:
		s += (b as Combate3D.Botin3D).valor
	return s


func _quitar_recogibles() -> void:
	for n in _mundo.get_children():
		if n is Combate3D.Botin3D and (n as Combate3D.Botin3D).tipo != Combate3D.Botin3D.TIPO_ORO:
			(n as Node).free()
		elif n is Combate3D.Botin3D:
			(n as Node).free()


func _mata(e: Combate3D) -> void:
	if e is Gatopedro3D:                      # 27/12: el Gatipedro no muere, se captura (y da el mismo premio)
		(e as Gatopedro3D).arbitro.cancelar_todo()
		(e as Gatopedro3D).tocar_sal()        # un segundo vulnerable
		(e as Gatopedro3D).capturar()
		return
	e.receive_damage(100000.0)


func _limpiar() -> void:
	for n in _creados:
		if is_instance_valid(n):
			if n is Combate3D and is_instance_valid((n as Combate3D).pj):
				(n as Combate3D).pj.queue_free()
			if n is SantaCompana3D:
				for a in (n as SantaCompana3D).animas:
					if is_instance_valid(a):
						if is_instance_valid((a as Combate3D).pj):
							(a as Combate3D).pj.queue_free()
						(a as Node).queue_free()
			(n as Node).queue_free()
	_creados.clear()
	_mouros.clear()
	_procs.clear()
	for a in get_nodes_in_group(AvisoAtaque3D.GRUPO):
		(a as AvisoAtaque3D).cancelar()
	_quitar_recogibles()
	await process_frame
	await process_frame


# ---------------------------------------------------------------------------------------------------------------------
#  1 · Valores y curva
# ---------------------------------------------------------------------------------------------------------------------

func _valores_y_curva() -> void:
	_ok("1 TINTA_MATAR 8 y TINTA_MATAR_GRANDE 14 (antes 6 y 10)", is_equal_approx(Combate3D.TINTA_MATAR, 8.0) and is_equal_approx(Combate3D.TINTA_MATAR_GRANDE, 14.0))
	_ok("1 RECOGIBLE_DURA 10 s (7/12, antes 8)", is_equal_approx(Combate3D.RECOGIBLE_DURA, 10.0))
	var casos: Array = [[1.0, 0.0], [0.95, 0.0], [0.825, 0.15], [0.7, 0.30], [0.525, 0.45], [0.35, 0.60], [0.1, 0.60], [0.0, 0.60]]
	var mal: Array = []
	for c in casos:
		var p: float = Combate3D.prob_vida(float(c[0]))
		if absf(p - float(c[1])) > 0.001:
			mal.append("%.3f → %.4f (esperado %.4f)" % [float(c[0]), p, float(c[1])])
	_ok("1 curva de vida: 100 %% 0 · 95 %% 0 · 82,5 %% 15 · 70 %% 30 · 52,5 %% 45 · 35 %% 60 · 10 %% 60", mal.is_empty(), str(mal))
	var sube: bool = true
	var h: float = 1.0
	var anterior: float = 0.0
	while h >= 0.0:
		var p2: float = Combate3D.prob_vida(h)
		if p2 < anterior - 1.0e-9:
			sube = false
		anterior = p2
		h -= 0.01
	_ok("1 la curva es continua y no baja nunca al bajar la vida", sube)


# ---------------------------------------------------------------------------------------------------------------------
#  2 · Cada tipo suelta lo que debe
# ---------------------------------------------------------------------------------------------------------------------

func _modelo(id: String, p: Vector3) -> Pj3D:
	var m := Pj3D.new()
	m.id = id
	m.position = p
	_mundo.add_child(m)
	return m


## Un Combate3D de `id` de modelo en la casilla `c`, sin IA propia y quieto.
func _combate(id: String, c: Vector2i) -> Combate3D:
	var p: Vector3 = _pos(c)
	var g: Combate3D
	if id == "lince":
		g = Gatopedro3D.equipar_gatopedro(_modelo(id, p), _mundo, _jug, null)
	else:
		g = Combate3D.equipar(_modelo(id, p), _mundo, _jug, null)
	if g == null:
		return null
	g.set_physics_process(false)
	g.quieto = true
	g.position = p
	g.casa = p
	_creados.append(g)
	return g


## Mata a `g` y mira lo que soltó: [gotas de tinta, valor total]. `esperado` = tinta total que debe dar.
func _comprobar_tinta(nombre: String, g: Combate3D, esperado: float, gotas_esperadas: int = 2) -> void:
	if g == null:
		_ok("2 %s: se pudo montar" % nombre, false)
		return
	_vida_a(1.0)                                   # sin vida: aquí solo se mira la tinta
	var pos: Vector3 = g.position
	_mata(g)
	var gotas: Array = _recogibles(Combate3D.Botin3D.TIPO_TINTA)
	var total: float = _suma(gotas)
	_ok("2 %s suelta %.0f de tinta en %d gotas (%d gotas, %.2f)" % [nombre, esperado, gotas_esperadas, gotas.size(), total],
		gotas.size() == gotas_esperadas and is_equal_approx(total, esperado), "masa %.2f" % g.masa)
	if gotas_esperadas == 2 and gotas.size() == 2:
		var buenas: bool = true
		var info: String = ""
		for b in gotas:
			var d: float = Vector2((b as Combate3D.Botin3D)._hasta.x - pos.x, (b as Combate3D.Botin3D)._hasta.z - pos.z).length() / Terreno3D.casilla
			info += "%.2f " % d
			if d < Combate3D.GOTA_SALTO_MIN - 0.02 or d > Combate3D.GOTA_SALTO_MAX + 0.02:
				buenas = false
		_ok("2 %s: las dos gotas caen a %.1f–%.1f casillas del cuerpo (%scasillas)" % [nombre, Combate3D.GOTA_SALTO_MIN, Combate3D.GOTA_SALTO_MAX, info], buenas)
		# 7/12 (Pablo: «sepáralas»): plantada sobre el cuerpo, el imán no alcanza ninguna gota
		var lejos_iman: bool = true
		for b in gotas:
			var dd: float = Vector2((b as Combate3D.Botin3D)._hasta.x - pos.x, (b as Combate3D.Botin3D)._hasta.z - pos.z).length()
			if dd <= Combate3D.Botin3D.RADIO_IMAN:
				lejos_iman = false
		_ok("2 %s: ninguna gota al alcance del imán desde el cuerpo" % nombre, lejos_iman)
		var a: Vector3 = (gotas[0] as Combate3D.Botin3D)._hasta
		var b2: Vector3 = (gotas[1] as Combate3D.Botin3D)._hasta
		_ok("2 %s: y no caen una sobre otra" % nombre, Vector2(a.x - b2.x, a.z - b2.z).length() > 0.5)
	_quitar_recogibles()


func _tipos() -> void:
	Combate3D.tirada_recogible_forzada = 0.99      # sin vida
	var t: float = Combate3D.TINTA_MATAR
	var tg: float = Combate3D.TINTA_MATAR_GRANDE
	_comprobar_tinta("goblin guerrero", _combate("goblin_warrior", Vector2i(4, 4)), t)
	_comprobar_tinta("goblin arquero", _combate("goblin_archer", Vector2i(4, 6)), t)
	_comprobar_tinta("gatopedro", _combate("lince", Vector2i(4, 8)), t)
	_comprobar_tinta("loberno", _combate("loberno", Vector2i(6, 4)), t)
	_comprobar_tinta("canouro", _combate("canouro", Vector2i(6, 6)), t)
	_comprobar_tinta("elemental (grande)", _combate("elemental_bosque", Vector2i(6, 8)), tg)
	var asesino: Combate3D = Combate3D.invocar_asesino(_mundo, _jug, null, _pos(Vector2i(8, 4)))
	if asesino != null:
		asesino.set_physics_process(false)
		asesino.quieto = true
		_creados.append(asesino)
	_comprobar_tinta("goblin asesino", asesino, t)
	var golem: Golem3D = Golem3D.invocar_golem(_mundo, _pos(Vector2i(8, 6)), _jug, null)
	if golem != null:
		golem.set_physics_process(false)
		golem.g_estado = "tumbado"                       # armado y de pie no recibe daño: tumbado (núcleo a la vista) sí
		_creados.append(golem)
	var t_golem: float = tg if (golem != null and (golem.masa >= Combate3D.MASA_GRANDE or golem.elemental)) else t
	_comprobar_tinta("gólem (masa %.1f)" % (golem.masa if golem != null else 0.0), golem, t_golem)
	var chaman: Chaman3D = Chaman3D.invocar_chaman(_mundo, _pos(Vector2i(8, 8)), _jug, null)
	if chaman != null:
		chaman.set_physics_process(false)
		_creados.append(chaman)
	_comprobar_tinta("chamán", chaman, tg if (chaman != null and chaman.masa >= Combate3D.MASA_GRANDE) else t)
	await _limpiar()
	# Limo entero (no se divide) y limo dividido: los trozos suman UNA recompensa (cuota 0,5 cada uno).
	var limo: Limo3D = Limo3D.crear(_mundo, _pos(Vector2i(4, 10)), "", false)
	if limo != null:
		limo.set_physics_process(false)
		limo.quieto = true
		_creados.append(limo)
	await process_frame
	_comprobar_tinta("limo", limo, t)
	await _limpiar()
	var madre: Limo3D = Limo3D.crear(_mundo, _pos(Vector2i(8, 10)), "", false)
	var hijos: Array = []
	if madre != null:
		madre.set_physics_process(false)
		madre.quieto = true
		_creados.append(madre)
		await process_frame
		madre.dividirse("prueba")
		await process_frame
		hijos = madre.hijos.duplicate()
	var suma_hijos: float = 0.0
	var gotas_hijos: int = 0
	for h in hijos:
		(h as Combate3D).set_physics_process(false)
		(h as Combate3D).quieto = true
		_creados.append(h)
	for h in hijos:
		_mata(h as Combate3D)
	var gh: Array = _recogibles(Combate3D.Botin3D.TIPO_TINTA)
	suma_hijos = _suma(gh)
	gotas_hijos = gh.size()
	_ok("2 limo dividido en %d: los trozos suman UNA recompensa de %.0f (%.2f en %d gotas)" % [hijos.size(), t, suma_hijos, gotas_hijos], hijos.size() >= 2 and is_equal_approx(suma_hijos, t))
	await _limpiar()
	# Tinta por debilidad: +TINTA_MATAR_EXTRA (contrato anterior, sigue valiendo).
	var gd: Combate3D = _combate("goblin_warrior", Vector2i(4, 4))
	if gd != null:
		gd.debil = "fuego"
		gd._num_golpe = true
		gd._num_elemento = "fuego"
		_vida_a(1.0)
		_mata(gd)
		_ok("2 muerto por su debilidad suma +%.0f (%.0f)" % [Combate3D.TINTA_MATAR_EXTRA, _suma(_recogibles(Combate3D.Botin3D.TIPO_TINTA))], is_equal_approx(_suma(_recogibles(Combate3D.Botin3D.TIPO_TINTA)), t + Combate3D.TINTA_MATAR_EXTRA))
	await _limpiar()
	# Contra el muro (esquina junto al borde): las dos gotas caen en casillas libres, nunca dentro del muro.
	var rincon: Combate3D = _combate("goblin_warrior", Vector2i(1, 1))
	var ok_muro: bool = true
	var info_muro: String = ""
	if rincon != null:
		for _rep in range(20):                          # el ángulo es al azar: se repite
			_vida_a(1.0)
			Combate3D._soltar_gotas(_mundo, _jug, rincon.position, 8.0)
		for b in _recogibles(Combate3D.Botin3D.TIPO_TINTA):
			var c: Vector2i = Terreno3D.celda_de((b as Combate3D.Botin3D)._hasta)
			if Terreno3D.bloqueada(c) or not Terreno3D.en_mapa(c):
				ok_muro = false
				info_muro = str(c)
	_ok("2 pegado al muro (casilla 1,1), 20 muertes seguidas: ninguna gota cae dentro del muro ni fuera del mapa", rincon != null and ok_muro, info_muro)
	await _limpiar()
	# Interruptor de las dos gotas: con GOTA_DIVIDIDA apagado, una sola.
	Combate3D.GOTA_DIVIDIDA = false
	_comprobar_tinta("goblin guerrero con GOTA_DIVIDIDA apagado", _combate("goblin_warrior", Vector2i(4, 4)), t, 1)
	Combate3D.GOTA_DIVIDIDA = true
	await _limpiar()
	Combate3D.tirada_recogible_forzada = -1.0


# ---------------------------------------------------------------------------------------------------------------------
#  3 · Excepciones
# ---------------------------------------------------------------------------------------------------------------------

func _excepciones() -> void:
	Combate3D.tirada_recogible_forzada = 0.0        # con la vida baja, saldría la savia si le tocara
	_vida_a(0.2)
	var m: Combate3D = _combate("goblin_warrior", Vector2i(4, 4))
	m.premia_tinta = false
	_mata(m)
	_ok("3 un muñeco/diana (premia_tinta false) no suelta ni tinta ni savia", _recogibles("tinta").is_empty() and _recogibles("vida").is_empty())
	await _limpiar()
	var m2: Combate3D = _combate("goblin_warrior", Vector2i(4, 4))
	m2.add_to_group("muneco")
	_mata(m2)
	_ok("3 un enemigo del grupo «muneco» no suelta nada", _recogibles("tinta").is_empty() and _recogibles("vida").is_empty())
	await _limpiar()
	var m3: Combate3D = _combate("goblin_warrior", Vector2i(4, 4))
	m3.suelta_recogibles = false
	_mata(m3)
	_ok("3 con suelta_recogibles false (apagado por encuentro) no suelta nada", _recogibles("tinta").is_empty() and _recogibles("vida").is_empty())
	await _limpiar()
	var m4: Combate3D = _combate("goblin_warrior", Vector2i(4, 4))
	m4._morir(true)
	_ok("3 un enemigo ahogado no suelta nada", _recogibles("tinta").is_empty() and _recogibles("vida").is_empty())
	await _limpiar()
	Combate3D.GOTAS_TINTA = false
	var m5: Combate3D = _combate("goblin_warrior", Vector2i(4, 4))
	_mata(m5)
	_ok("3 con GOTAS_TINTA apagado no hay tinta (la savia sigue su curva)", _recogibles("tinta").is_empty() and _recogibles("vida").size() == 1)
	Combate3D.GOTAS_TINTA = true
	await _limpiar()
	Combate3D.tirada_recogible_forzada = -1.0
	Combate3D.racha_sin_vida = 0


# ---------------------------------------------------------------------------------------------------------------------
#  Mouro y compaña
# ---------------------------------------------------------------------------------------------------------------------

func _mouro_en(c: Vector2i, mam: Mamoa3D) -> MouroEspectro3D:
	var mo: MouroEspectro3D = MouroEspectro3D.crear(_mundo, _pos(c), mam, _jug)
	mo.set_physics_process(false)
	mo.quieto = true
	_mouros.append(mo)
	_creados.append(mo)
	return mo


func _mamoa(c: Vector2i) -> Mamoa3D:
	var mam: Mamoa3D = Mamoa3D.crear(_mundo, c)
	mam.set_physics_process(false)
	_creados.append(mam)
	return mam


func _paso(segundos: float) -> void:
	var n: int = int(round(segundos / DT))
	for _i in range(n):
		for p in _procs:
			if is_instance_valid(p):
				(p as SantaCompana3D).avanzar(DT)
				for a in (p as SantaCompana3D).animas.duplicate():
					if is_instance_valid(a):
						(a as AnimaCompana3D)._physics_process(DT)
		for mo in _mouros:
			if is_instance_valid(mo):
				(mo as MouroEspectro3D)._physics_process(DT)
	for p in _procs:
		if is_instance_valid(p):
			_apagar_fisica(p as SantaCompana3D)


func _apagar_fisica(sc: SantaCompana3D) -> void:
	for a in sc.animas:
		if is_instance_valid(a):
			(a as Node).set_physics_process(false)


func _mouro() -> void:
	Combate3D.tirada_recogible_forzada = 0.99
	_vida_a(1.0)
	# Con la mámoa ABIERTA no muere: se deshace, vuelve, y mientras siga abierta nunca suelta nada (ni al reaparecer).
	var mam: Mamoa3D = _mamoa(Vector2i(10, 6))
	var mo: MouroEspectro3D = _mouro_en(Vector2i(4, 6), mam)
	_mata(mo)
	_ok("3 mouro con la mámoa abierta: se deshace (no muere) y no suelta nada", mo.latente and not mo.muerto and _recogibles("tinta").is_empty())
	_paso(MouroEspectro3D.T_REBROTE + 0.5)
	_ok("3 y reaparece", not mo.latente and not mo.muerto)
	_mata(mo)
	_ok("3 el mouro REAPARECIDO, muerto otra vez con la mámoa abierta, tampoco suelta nada (no se cultiva)", mo.latente and not mo.muerto and _recogibles("tinta").is_empty() and mo.rebrotes_gastados == 2, "rebrotes %d" % mo.rebrotes_gastados)
	mam.tapar_a_mano()
	_paso(MouroEspectro3D.T_REBROTE + 0.5)
	if mo.latente:
		_paso(2.0)
	if not mo.latente and not mo.muerto:
		_mata(mo)
	_ok("3 con la mámoa tapada muere de verdad y SÍ suelta su tinta (%.2f)" % _suma(_recogibles("tinta")), mo.muerto and is_equal_approx(_suma(_recogibles("tinta")), Combate3D.TINTA_MATAR), "muerto %s latente %s" % [mo.muerto, mo.latente])
	await _limpiar()
	var suelto: MouroEspectro3D = _mouro_en(Vector2i(4, 6), null)
	_mata(suelto)
	_ok("3 mouro sin mámoa (enemigo normal) suelta %.0f de tinta" % Combate3D.TINTA_MATAR, suelto.muerto and is_equal_approx(_suma(_recogibles("tinta")), Combate3D.TINTA_MATAR), "%.2f" % _suma(_recogibles("tinta")))
	await _limpiar()
	Combate3D.tirada_recogible_forzada = -1.0


func _procesion() -> SantaCompana3D:
	var sc: SantaCompana3D = SantaCompana3D.crear(_mundo, [Vector2i(2, 3), Vector2i(11, 3)], 3, Vector2i(2, 3), _jug)
	sc.set_physics_process(false)
	sc.quieto = true
	_procs.append(sc)
	_creados.append(sc)
	_apagar_fisica(sc)
	return sc


func _compana() -> void:
	Combate3D.tirada_recogible_forzada = 0.99
	_vida_a(1.0)
	var sc: SantaCompana3D = _procesion()
	var primera: AnimaCompana3D = sc.vivas()[0] as AnimaCompana3D
	_ok("4 las ánimas de la procesión nacen enteras (cuota 1, no son reposición)", is_equal_approx(primera.cuota_botin, 1.0) and not primera.es_reposicion)
	_mata(primera)
	var g1: Array = _recogibles("tinta")
	_ok("4 una ánima de la procesión suelta %.0f de tinta en 2 gotas (%.2f en %d)" % [Combate3D.TINTA_MATAR, _suma(g1), g1.size()], g1.size() == 2 and is_equal_approx(_suma(g1), Combate3D.TINTA_MATAR))
	_quitar_recogibles()
	_paso(SantaCompana3D.T_REPONER + 0.7)
	await process_frame
	var vivas: Array = sc.vivas()
	var repuesta: AnimaCompana3D = null
	for a in vivas:
		if (a as AnimaCompana3D).es_reposicion:
			repuesta = a as AnimaCompana3D
	_ok("4 la ánima repuesta lleva media cuota (%.2f) y es reposición" % (repuesta.cuota_botin if repuesta != null else -1.0), repuesta != null and is_equal_approx(repuesta.cuota_botin, AnimaCompana3D.REPOSICION_CUOTA) and is_equal_approx(AnimaCompana3D.REPOSICION_CUOTA, 0.5))
	if repuesta != null:
		_mata(repuesta)
		var g2: Array = _recogibles("tinta")
		_ok("4 la reposición muerta suelta la MITAD: %.0f de tinta (%.2f en %d gotas)" % [Combate3D.TINTA_MATAR * 0.5, _suma(g2), g2.size()], is_equal_approx(_suma(g2), Combate3D.TINTA_MATAR * 0.5))
		_quitar_recogibles()
		# La reposición de la reposición también sale a media cuota (no se encadena a más).
		_paso(SantaCompana3D.T_REPONER + 0.7)
		await process_frame
		var otra: AnimaCompana3D = null
		for a in sc.vivas():
			if (a as AnimaCompana3D).es_reposicion:
				otra = a as AnimaCompana3D
		_ok("4 la siguiente reposición sigue a media cuota", otra != null and is_equal_approx(otra.cuota_botin, 0.5))
	# La procesión rota (todas dentro de la ventana): cada ánima suelta lo suyo y además la tabla `anima`.
	await _limpiar()
	var sc2: SantaCompana3D = _procesion()
	var antes_oro: int = 0
	for a in sc2.vivas().duplicate():
		_mata(a as Combate3D)
	_ok("4 las tres a la vez: la procesión se acaba y hay tinta de las tres (%.2f)" % _suma(_recogibles("tinta")), sc2.rota and is_equal_approx(_suma(_recogibles("tinta")), 3.0 * Combate3D.TINTA_MATAR) and antes_oro == 0)
	await _limpiar()
	Combate3D.tirada_recogible_forzada = -1.0


# ---------------------------------------------------------------------------------------------------------------------
#  5 · La red de seguridad de la vida
# ---------------------------------------------------------------------------------------------------------------------

func _matar_uno() -> void:
	var g: Combate3D = _combate("goblin_warrior", Vector2i(4, 4))
	_mata(g)


func _red_seguridad() -> void:
	_ok("5 VIDA_RACHA_MAX 3 y el interruptor está encendido", Combate3D.VIDA_RACHA_MAX == 3 and Combate3D.VIDA_RACHA_ACTIVA)
	Combate3D.tirada_recogible_forzada = 0.99       # la suerte nunca sale: solo la red puede dar savia
	Combate3D.racha_sin_vida = 0
	_vida_a(0.7)                                     # p = 30 %
	for i in range(3):
		_matar_uno()
		_ok("5 muerte %d con p = 30 %% y mala suerte: sin savia, racha %d" % [i + 1, Combate3D.racha_sin_vida], _recogibles("vida").is_empty() and Combate3D.racha_sin_vida == i + 1)
		_quitar_recogibles()
	_matar_uno()
	_ok("5 la 4.ª muerte la suelta SEGURO (savia, racha a 0)", _recogibles("vida").size() == 1 and Combate3D.racha_sin_vida == 0, "racha %d" % Combate3D.racha_sin_vida)
	_quitar_recogibles()
	await _limpiar()
	# Con la vida llena (p = 0) no cuenta y no se fuerza.
	Combate3D.racha_sin_vida = 3
	_vida_a(1.0)
	_matar_uno()
	_ok("5 con la vida llena (p = 0) ni se fuerza ni cuenta: racha sigue en 3, sin savia", _recogibles("vida").is_empty() and Combate3D.racha_sin_vida == 3)
	_quitar_recogibles()
	await _limpiar()
	# La curación pendiente cuenta: con 12 de savia en el suelo cerca, el 70 % + 12 → h 0,82 → p baja (y con 95 %+ sería 0).
	Combate3D.racha_sin_vida = 0
	_vida_a(0.9)
	var vmax: float = Estado.i().vida_max
	var cerca: Combate3D.Botin3D = Combate3D.Botin3D.soltar_recogible(_mundo, _jug, Combate3D.Botin3D.TIPO_VIDA, vmax * Combate3D.RECOGIBLE_VIDA_FRACCION, _pos(Vector2i(10, 12)))
	_ok("5 curación pendiente: 90 %% + una savia del suelo (%.0f) suma %.0f %% → p = %.1f %% (sin ella %.1f %%)" % [cerca.valor, (0.9 + cerca.valor / vmax) * 100.0, Combate3D.prob_vida(0.9 + cerca.valor / vmax) * 100.0, Combate3D.prob_vida(0.9) * 100.0],
		is_equal_approx(Combate3D.curacion_pendiente(self, _jug), cerca.valor) and Combate3D.prob_vida(0.9 + cerca.valor / vmax) == 0.0 and Combate3D.prob_vida(0.9) > 0.0)
	Combate3D.racha_sin_vida = 3
	_matar_uno()
	_ok("5 con la pendiente que lleva h ≥ 95 %%, p = 0: no se fuerza (sigue la racha en 3)", Combate3D.racha_sin_vida == 3 and _recogibles("vida").size() == 1)
	await _limpiar()
	# Interruptor apagado: la red no actúa.
	Combate3D.VIDA_RACHA_ACTIVA = false
	Combate3D.racha_sin_vida = 0
	_vida_a(0.7)
	for _i in range(6):
		_matar_uno()
	_ok("5 con el interruptor apagado, 6 muertes con mala suerte no dan savia (racha %d)" % Combate3D.racha_sin_vida, _recogibles("vida").is_empty())
	Combate3D.VIDA_RACHA_ACTIVA = true
	await _limpiar()
	# La reposición de la compaña ni cuenta para la racha ni recibe la red.
	Combate3D.racha_sin_vida = 3
	_vida_a(0.7)
	var sc: SantaCompana3D = _procesion()
	_mata(sc.vivas()[0] as Combate3D)                       # original: p 30 %, la red actúa (racha 3) → savia
	_ok("5 una ánima original con racha 3 suelta savia seguro", _recogibles("vida").size() == 1 and Combate3D.racha_sin_vida == 0)
	_quitar_recogibles()
	_paso(SantaCompana3D.T_REPONER + 0.7)
	await process_frame
	var rep: AnimaCompana3D = null
	for a in sc.vivas():
		if (a as AnimaCompana3D).es_reposicion:
			rep = a as AnimaCompana3D
	Combate3D.racha_sin_vida = 3
	if rep != null:
		_mata(rep)
	_ok("5 una REPOSICIÓN con racha 3: no se fuerza y no cuenta (racha %d)" % Combate3D.racha_sin_vida, rep != null and _recogibles("vida").is_empty() and Combate3D.racha_sin_vida == 3)
	await _limpiar()
	Combate3D.tirada_recogible_forzada = -1.0
	Combate3D.racha_sin_vida = 0


# ---------------------------------------------------------------------------------------------------------------------
#  6 · Lectura
# ---------------------------------------------------------------------------------------------------------------------

func _lectura() -> void:
	var sav: Combate3D.Botin3D = Combate3D.Botin3D.soltar_recogible(_mundo, _jug, Combate3D.Botin3D.TIPO_VIDA, 12.0, _pos(Vector2i(4, 4)))
	var tin: Combate3D.Botin3D = Combate3D.Botin3D.soltar_recogible(_mundo, _jug, Combate3D.Botin3D.TIPO_TINTA, 4.0, _pos(Vector2i(6, 4)))
	_ok("6 la savia es #A3242E", Combate3D.Botin3D.COLOR_VIDA.is_equal_approx(Color("A3242E")))
	var col_sav: Color = sav.get_meta("color") as Color
	var col_tin: Color = tin.get_meta("color") as Color
	var dif: float = absf(col_sav.h - col_tin.h)
	dif = minf(dif, 1.0 - dif)
	_ok("6 savia y tinta se distinguen de lejos: matices %.2f frente a %.2f (diferencia %.2f)" % [col_sav.h, col_tin.h, dif], dif > 0.2)
	_ok("6 la savia lleva vetas doradas #D9A55B y un brote verde (primitivas)", sav.get_node_or_null("Vetas") != null and sav.get_node_or_null("Brote") != null
		and ((sav.get_node("Vetas") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.is_equal_approx(Color("D9A55B")))
	var verde: Color = ((sav.get_node("Brote") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color
	_ok("6 el brote es verde (g > r y g > b)", verde.g > verde.r and verde.g > verde.b)
	_ok("6 la savia no es una esfera lisa de corazón: tiene al menos 3 piezas (cuerpo, vetas, brote)", sav.get_child_count() >= 2)
	# Parpadeo: en los T_PARPADEO s finales se apaga a ratos; antes, no.
	for b in [sav, tin]:
		var bb: Combate3D.Botin3D = b as Combate3D.Botin3D
		bb._t_salto = -1.0
		bb.dura = Combate3D.Botin3D.T_PARPADEO + 1.0
		var apagados_antes: int = 0
		var apagados_final: int = 0
		for _i in range(30):                         # 0,6 s con dura > T_PARPADEO
			bb._process(0.02)
			if not bb.visible:
				apagados_antes += 1
		bb.dura = Combate3D.Botin3D.T_PARPADEO - 0.01
		for _i in range(90):                         # ~1,8 s de parpadeo
			bb._process(0.02)
			if not bb.visible:
				apagados_final += 1
		_ok("6 %s: no parpadea con tiempo de sobra (%d apagados) y sí al final (%d apagados)" % [bb.tipo, apagados_antes, apagados_final], apagados_antes == 0 and apagados_final > 10)
		for _i in range(40):
			bb._process(0.02)
		_ok("6 %s: caduca y desaparece a los %.0f s" % [bb.tipo, Combate3D.RECOGIBLE_DURA], bb.is_queued_for_deletion() or not bb._vivo)
	await _limpiar()


# ---------------------------------------------------------------------------------------------------------------------
#  Jefes que no son Combate3D
# ---------------------------------------------------------------------------------------------------------------------

func _jefes() -> void:
	Combate3D.tirada_recogible_forzada = 0.99
	_vida_a(1.0)
	var ver: Verraco3D = Verraco3D.new()
	_mundo.add_child(ver)
	ver.position = _pos(Vector2i(6, 6))
	ver.preparar(Vector2i(6, 6), "este", 90.0, _mundo)
	_creados.append(ver)
	ver.recibir(100000.0)
	var g: Array = _recogibles("tinta")
	_ok("7 el verraco derrotado suelta tinta grande (%.0f en %d gotas)" % [_suma(g), g.size()], is_equal_approx(_suma(g), Combate3D.TINTA_MATAR_GRANDE))
	await _limpiar()
	Combate3D.JEFES_SUELTAN = false
	var ver2: Verraco3D = Verraco3D.new()
	_mundo.add_child(ver2)
	ver2.position = _pos(Vector2i(6, 6))
	ver2.preparar(Vector2i(6, 6), "este", 90.0, _mundo)
	_creados.append(ver2)
	ver2.recibir(100000.0)
	_ok("7 con JEFES_SUELTAN apagado no suelta nada", _recogibles("tinta").is_empty())
	Combate3D.JEFES_SUELTAN = true
	await _limpiar()
	Combate3D.tirada_recogible_forzada = -1.0
