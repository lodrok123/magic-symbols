extends "res://herramientas/prueba_puzles_fisica.gd"
## 22/12/2026 (Pablo: «Prepara puzzles que aprovechen sistemas de pesos y rampas… los sistemas y el terreno… caídas por desnivel y un sistema de físicas a varios niveles»).
## El nivel de prueba PtCuestas: el terreno se anda como debe, lo redondo y lo pesado hacen lo suyo en las cuestas, se cae de un nivel a otro, y cada puzle se resuelve por sus
## soluciones y no por los atajos tontos. Las casillas van en coordenadas de la sala (como en su plantilla `cu_*`).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cuestas.gd [-- terreno calzo vallecito caida no_sube contrapeso hondonada caidas magia]

const Cuestas = preload("res://mundo/cuestas_3d.gd")
const Choques = preload("res://nucleo/choques_3d.gd")
var o := Vector2i.ZERO          ## la esquina de la sala en el mapa
var id: String = ""             ## el prefijo de sus piezas


func _escenario() -> void:
	var cuales: PackedStringArray = OS.get_cmdline_user_args()
	for t in ["terreno", "calzo", "vallecito", "caida", "no_sube", "contrapeso", "hondonada", "caidas", "magia"]:
		if cuales.is_empty() or cuales.has(t):
			await call("_t_" + t)


func _nivel(escena: String = "res://escenas/PruebaPtCuestas.tscn") -> void:
	Flags.nuevo()
	Estado.nuevo()
	if maqueta != null and is_instance_valid(maqueta):
		var vieja: Node = maqueta
		while vieja.get_parent() != null and vieja.get_parent() != root:
			vieja = vieja.get_parent()
		vieja.free()
		maqueta = null
		await avanzar(5)
	await cargar(escena, true)
	z = maqueta.get_node("Puzles") as Puzle3D
	await avanzar_s(1.0)


## Carga el nivel y se pone en la sala `n` (la plantilla `cu_<nombre>`).
func _sala(n: int, nombre: String) -> void:
	await _nivel()
	id = "cats%d_" % n
	var re: RegEx = RegEx.create_from_string("; zona (\\d+),(\\d+)\\.\\..*nombre=pt_cu_%s " % nombre)
	var m: RegExMatch = re.search(FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/PtCuestas.txt"))
	o = Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int()) + Vector2i.ONE
	var malos: Array = z.avisos.filter(func(a: String) -> bool: return a.contains(id))
	_ok("%s · monta sin avisos" % nombre, malos.is_empty(), str(malos))


func _p(x: int, y: int) -> Vector2i:
	return o + Vector2i(x, y)


func _l(c: Vector2i) -> Vector2i:
	return c - o


func colocar_jugador(c: Vector2i) -> void:
	super.colocar_jugador(c)
	var y: float = Cuestas.y_centro(c)
	jugador.position.y = y
	jugador.set("_y_apoyo", y)
	jugador.set("vy", 0.0)
	jugador.set("en_suelo", true)
	(jugador.get("pj") as Node3D).position.y = y


func _roca(que: String) -> BloqueEmpujable3D:
	return z.nodo(id + que) as BloqueEmpujable3D


func _quieta(r: BloqueEmpujable3D, max_s: float = 9.0) -> void:
	var n: int = 0
	while r.moviendo and n < int(max_s * 30.0):
		n += 1
		await process_frame
	await avanzar(3)


## La empuja andando de verdad (aprieta hacia ella y sigue) `casillas` casillas.
func _arrastra(r: BloqueEmpujable3D, d: Vector2i, casillas: int, max_s: float = 14.0) -> bool:
	if Terreno3D.bloqueada(r.celda - d):
		return false
	var fin: Vector2i = r.celda + d * casillas
	colocar_jugador(r.celda - d)
	await avanzar(3)
	var t0: float = reloj.t
	while r.celda != fin and reloj.t - t0 < max_s:
		if not r.moviendo:
			if not r.empujar(d, true):
				break
		if r.celda + d != fin or float(r.get("_s")) < Terreno3D.casilla * 0.3:
			r.set("_sost_frame", Engine.get_process_frames())
			r.set("_sost_dir", d)
		if not Cuestas.es_rampa(r.celda) or Cuestas.subida(r.celda) == d:
			var c: Vector2i = r.celda - d
			if celda_jugador() != c:
				colocar_jugador(c)
		await process_frame
	await _quieta(r)
	return r.celda == fin


## Lo mismo con las teclas del juego: se pone detrás y aprieta hacia ella hasta que llega a `fin`.
func _empuja_con_teclas(r: BloqueEmpujable3D, d: Vector2i, fin: Vector2i, max_s: float = 30.0) -> bool:
	colocar_jugador(r.celda - d)
	await avanzar(5)
	var k: int = {N: KEY_W, S: KEY_S, E: KEY_D, O: KEY_A}[d]
	var t0: float = reloj.t
	_tecla(k, true)
	while reloj.t - t0 < max_s and not (r.celda == fin and not r.moviendo):
		if r.celda + d == fin and r.moviendo and float(r.get("_s")) > Terreno3D.casilla * 0.55:
			_tecla(k, false)                      # suelta al final de la última casilla
		await process_frame
	_tecla(k, false)
	await avanzar(3)
	print("   empujada con teclas en %.1f s: roca %s, ella %s" % [reloj.t - t0, str(_l(r.celda)), str(_l(celda_jugador()))])
	return r.celda == fin


func _y() -> float:
	return snappedf(jugador.position.y - Terreno3D.alto_suelo, 0.01)


func _golpe_enemigo(e: Combate3D, d: Vector2i) -> void:
	e.recibir_golpe_cuerpo(Vector3(d.x, 0.0, d.y), 0.0, 40.0)


# --- terreno -------------------------------------------------------------------------------------------------------------

func _t_terreno() -> void:
	print("--- EL TERRENO")
	await _sala(1, "calzo")
	colocar_jugador(_p(6, 5))
	var sube: bool = await mover_hacia(_p(1, 5), 16.0, 0.3)
	_ok("t1 se sube por la rampa andando", sube and absf(_y() - Terreno3D.ALTO_NIVEL) < 0.05, "%s y %.2f" % [_l(celda_jugador()), _y()])
	var baja: bool = await mover_hacia(_p(6, 5), 16.0, 0.3)
	_ok("t2 y se baja", baja and absf(_y()) < 0.05, "%s y %.2f" % [_l(celda_jugador()), _y()])
	colocar_jugador(_p(1, 7))
	await mover_hacia(_p(1, 5), 4.0, 0.3)
	_ok("t3 al corte de la terraza no se sube", absf(_y()) < 0.05 and _l(celda_jugador()).y == 6, "%s y %.2f" % [_l(celda_jugador()), _y()])
	colocar_jugador(_p(3, 7))
	await mover_hacia(_p(3, 5), 4.0, 0.3)
	_ok("t4 ni al costado alto de la rampa", _l(celda_jugador()).y == 6, "%s y %.2f" % [_l(celda_jugador()), _y()])
	colocar_jugador(_p(1, 7))
	_tecla(KEY_W, true)
	await avanzar_s(1.2)
	for i in 4:
		_tecla(KEY_SPACE, true)
		await avanzar(3)
		_tecla(KEY_SPACE, false)
		await avanzar_s(0.9)
	_tecla(KEY_W, false)
	_ok("t5 ni saltando", absf(_y()) < 0.05 and _l(celda_jugador()).y == 6, "%s y %.2f" % [_l(celda_jugador()), _y()])
	jugador.set("vida", 100.0)
	colocar_jugador(_p(1, 5))
	await mover_hacia(_p(1, 7), 5.0, 0.3)
	_ok("t6 por el borde se cae un nivel sin daño", absf(_y()) < 0.05 and _l(celda_jugador()).y >= 6 and float(jugador.get("vida")) >= 99.9, "vida %s" % str(jugador.get("vida")))
	await _sala(5, "contrapeso")
	jugador.set("vida", 100.0)
	colocar_jugador(_p(9, 2))
	await avanzar(5)
	var y2: float = _y()
	await mover_hacia(_p(9, 4), 5.0, 0.3)
	_ok("t7 de dos niveles cae y le duele un poco", y2 > 2.0 and absf(_y()) < 0.05 and float(jugador.get("vida")) < 100.0 and float(jugador.get("vida")) > 85.0, "de y %.2f a %.2f, vida %s" % [y2, _y(), str(jugador.get("vida"))])
	jugador.set("vida", 5.0)
	colocar_jugador(_p(9, 2))
	await avanzar_s(1.0)
	await mover_hacia(_p(9, 4), 5.0, 0.3)
	_ok("t8 y no la mata", float(jugador.get("vida")) >= 1.0, "vida %s" % str(jugador.get("vida")))
	jugador.set("vida", 100.0)


# --- 1 el calzo ----------------------------------------------------------------------------------------------------------

func _t_calzo() -> void:
	print("--- 1. EL CALZO")
	await _sala(1, "calzo")
	var ro: BloqueEmpujable3D = _roca("ro")
	var rj: Node = z.nodo(id + "rj")
	await avanzar_s(5.0)
	_ok("1.0 el seto sujeta la roca en mitad de la cuesta", _l(ro.celda) == Vector2i(3, 4) and not bool(rj.get("abierta")), str(_l(ro.celda)))
	lanzar_a_celda("fuego", ["flecha"], _p(4, 4), _p(7, 4))
	await avanzar_s(9.0)
	_ok("1.1 solución A: se quema el seto, la roca baja a la placa y abre", _l(ro.celda) == Vector2i(5, 4) and bool(rj.get("abierta")), str(_l(ro.celda)))
	_ok("1.2 y se llega andando al cofre", await _llega(_p(7, 4), _p(7, 2)) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))
	await _sala(1, "calzo")
	ro = _roca("ro")
	rj = z.nodo(id + "rj")
	colocar_jugador(_p(3, 3))
	await avanzar(3)
	var e: bool = ro.empujar(S, true)
	await avanzar_s(5.0)
	var c1: Vector2i = _l(ro.celda)
	_ok("1.3 empujada de lado en la cuesta, se va abajo sola", e and c1 == Vector2i(5, 5), str(c1))
	var s: bool = await _arrastra(ro, N, 1)
	await avanzar_s(1.5)
	_ok("1.4 solución B: y de ahí a la placa", s and bool(rj.get("abierta")), str(_l(ro.celda)))


# --- 2 el vallecito ------------------------------------------------------------------------------------------------------

func _t_vallecito() -> void:
	print("--- 2. EL VALLECITO")
	await _sala(2, "vallecito")
	var b: Barril3D = _b(id + "ba")
	var mu: Node = z.nodo(id + "mu")
	await _golpe(b, E)
	await _hasta_parar(b, 14.0)
	_ok("2.1 un golpe cruza el valle y se queda junto al muro", _l(b.celda) == Vector2i(8, 3) and not bool(mu.get("roto_ya")), str(_l(b.celda)))
	lanzar_a_celda("fuego", ["flecha"], b.celda, _p(5, 3))
	await _hasta_explotar(b)
	_ok("2.2 solución B: y una flecha desde el fondo del valle lo revienta", bool(mu.get("roto_ya")))
	_ok("2.3 se llega andando al cofre", await _llega(_p(5, 3), _p(8, 3)) and await _llega_desde_aqui(_p(8, 2)) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))
	for espera in [0.1, 0.4, 0.7]:
		await _sala(2, "vallecito")
		b = _b(id + "ba")
		mu = z.nodo(id + "mu")
		colocar_jugador(_p(1, 3))
		await avanzar(3)
		lanzar_a_celda("fuego", [], b.celda, _p(1, 3))
		await _hasta_encender(b)
		await avanzar_s(float(espera))
		await _golpe(b, E, false)
		await _hasta_explotar(b, 14.0)
		_ok("2.4 solución A: toque de fuego y golpe a los %.1f s" % espera, bool(mu.get("roto_ya")), "explota en %s" % str(_l(Terreno3D.celda_de(b.global_position))))
	await _sala(2, "vallecito")
	b = _b(id + "ba")
	mu = z.nodo(id + "mu")
	Terreno3D.liberar_celda(b.celda)
	b.celda = _p(5, 3)
	b.global_position = Terreno3D.centro_de(b.celda, Cuestas.y_centro(b.celda))
	Terreno3D.bloquear_celda(b.celda)
	await _golpe(b, E)
	await _hasta_parar(b, 14.0)
	_ok("2.5 nada: desde el fondo, un golpe no lo sube", Cuestas.y_centro(b.celda) < Terreno3D.alto_suelo + 0.3, "%s vueltas %d" % [str(_l(b.celda)), Rodar.de(b).vueltas])


# --- 3 desde arriba ------------------------------------------------------------------------------------------------------

func _t_caida() -> void:
	print("--- 3. DESDE ARRIBA")
	await _sala(3, "caida")
	var b: Barril3D = _b(id + "ba")
	var mu: Node = z.nodo(id + "mu")
	await _golpe(b, E)
	await _hasta_parar(b, 14.0)
	_ok("3.1 apagado cae por el borde y sigue rodando", Rodar.de(b).caidas == 1 and not b.explotado and b.celda.x > _p(6, 3).x and not bool(mu.get("roto_ya")), "%s, caídas %d" % [str(_l(b.celda)), Rodar.de(b).caidas])
	var g: bool = await _golpe(b, O)
	await _hasta_parar(b, 14.0)
	_ok("3.2 de vuelta, el pie de la terraza lo para junto al muro", g and _l(b.celda) == Vector2i(5, 3), str(_l(b.celda)))
	# 01/01/2027: si falla, que diga por qué: dónde acabó la flecha y cómo quedó el barril (antes el fallo salía sin una palabra).
	var fin_flecha: Array = []
	var al_crear: Callable = func(v: HechizoVivo) -> void:
		v.terminado.connect(func(causa: String, pos: Vector3, _n: Vector3, material: String) -> void:
			var quien: Array = []
			for i in v.golpeados:
				var o_: Object = instance_from_id(int(i))
				if o_ is Node:
					quien.append(str((o_ as Node).get_path()))
			fin_flecha.append("«%s» en %s%s, golpea a %s" % [causa, str(_l(Terreno3D.celda_de(pos))), (" contra «%s»" % material) if material != "" else "", str(quien)]))
	lanzador.hechizo_vivo_creado.connect(al_crear)
	var salio: bool = lanzar_a_celda("fuego", ["flecha"], b.celda, _p(8, 3))
	await _hasta_explotar(b)
	lanzador.hechizo_vivo_creado.disconnect(al_crear)
	_ok("3.3 solución B: y una flecha tira el muro", bool(mu.get("roto_ya")), "la flecha %s y acaba %s; barril en %s, encendido %s, explotado %s" % ["sale" if salio else "NO sale", str(fin_flecha), str(_l(b.celda)), str(b.encendido), str(b.explotado)])
	_ok("3.4 se llega andando al cofre", await _llega(_p(6, 4), _p(5, 2)) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))
	for espera in [0.1, 0.8]:
		await _sala(3, "caida")
		b = _b(id + "ba")
		mu = z.nodo(id + "mu")
		colocar_jugador(_p(1, 3))
		await avanzar(3)
		lanzar_a_celda("fuego", [], b.celda, _p(1, 3))
		await _hasta_encender(b)
		await avanzar_s(float(espera))
		await _golpe(b, E, false)
		var t0: float = reloj.t
		await _hasta_explotar(b, 14.0)
		_ok("3.5 solución A: encendido, explota al dar abajo (golpe a los %.1f s)" % espera, bool(mu.get("roto_ya")) and reloj.t - t0 < 2.0, "en %s a los %.1f s" % [str(_l(Terreno3D.celda_de(b.global_position))), reloj.t - t0])
	await _sala(3, "caida")
	b = _b(id + "ba")
	mu = z.nodo(id + "mu")
	lanzar_a_celda("fuego", ["flecha"], b.celda, _p(0, 3))
	await _hasta_explotar(b)
	_ok("3.6 nada: explotar arriba no llega al muro", b.explotado and not bool(mu.get("roto_ya")), "explotado %s, muro roto %s" % [b.explotado, mu.get("roto_ya")])


# --- 4 lo que pesa no sube -----------------------------------------------------------------------------------------------

func _t_no_sube() -> void:
	print("--- 4. LO QUE PESA NO SUBE")
	await _sala(4, "no_sube")
	var rg: BloqueEmpujable3D = _roca("rg")
	var rp: BloqueEmpujable3D = _roca("rp")
	var b: Barril3D = _b(id + "ba")
	var rj: Node = z.nodo(id + "rj")
	await _arrastra(rg, O, 4)
	await _arrastra(rg, N, 1)
	await _arrastra(rg, N, 2, 6.0)
	_ok("4.1 nada: la roca grande no sube la rampa", _l(rg.celda) == Vector2i(5, 7), str(_l(rg.celda)))
	await _sala(4, "no_sube")
	rp = _roca("rp")
	b = _b(id + "ba")
	rj = z.nodo(id + "rj")
	var s1: bool = await _arrastra(rp, N, 4)
	_ok("4.2 la pequeña sube empujada", s1 and _l(rp.celda) == Vector2i(6, 3), str(_l(rp.celda)))
	var s2: bool = await _arrastra(rp, E, 5)
	await avanzar_s(1.0)
	_ok("4.3 con ella sola no basta", s2 and not bool(rj.get("abierta")), str(_l(rp.celda)))
	await _golpe(b, E)
	await _hasta_parar(b)
	await avanzar_s(1.5)
	_ok("4.4 solución A: el barril llega contra ella y abre", bool(rj.get("abierta")), "barril %s" % str(_l(b.celda)))
	_ok("4.5 se llega andando al cofre", await _llega(_p(4, 4), _p(2, 2)) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))
	await _sala(4, "no_sube")
	rp = _roca("rp")
	b = _b(id + "ba")
	rj = z.nodo(id + "rj")
	await _golpe(b, E)
	await _hasta_parar(b)
	var c1: Vector2i = _l(b.celda)
	s1 = await _arrastra(rp, N, 4)
	s2 = await _arrastra(rp, E, 4)
	await avanzar_s(1.5)
	_ok("4.6 solución B: el barril primero y la roca detrás", s1 and s2 and bool(rj.get("abierta")), "barril %s roca %s" % [str(c1), str(_l(rp.celda))])


# --- 5 el contrapeso -----------------------------------------------------------------------------------------------------

func _t_contrapeso() -> void:
	print("--- 5. EL CONTRAPESO")
	await _sala(5, "contrapeso")
	var ro: BloqueEmpujable3D = _roca("ro")
	var el: Node3D = z.nodo(id + "el")
	_ok("5.0 la plataforma empieza abajo, un nivel por debajo de la terraza", absf(Terreno3D.y_pies(_p(6, 2)) - Terreno3D.alto_suelo) < 0.3, "plataforma %.2f terraza %.2f" % [Terreno3D.y_pies(_p(6, 2)), Terreno3D.y_pies(_p(5, 2))])
	var e1: bool = await _empuja_con_teclas(ro, O, _p(3, 3))
	_ok("5.1 la roca pequeña pasa el plato y sube empujada hasta lo alto de la rampa", e1 and _l(ro.celda) == Vector2i(3, 3), str(_l(ro.celda)))
	await avanzar_s(6.0)
	_ok("5.2 con ella detrás no se le va, y la plataforma ha vuelto abajo", _l(ro.celda) == Vector2i(3, 3) and absf(Terreno3D.y_pies(_p(6, 2)) - Terreno3D.alto_suelo) < 0.3, "roca %s plataforma %.2f" % [str(_l(ro.celda)), Terreno3D.y_pies(_p(6, 2))])
	var e3: bool = await _empuja_con_teclas(ro, O, _p(2, 3))
	var sube: bool = await mover_hacia(_p(3, 2), 5.0, 0.3) and await mover_hacia(_p(1, 2), 5.0, 0.3) and await mover_hacia(_p(1, 3), 5.0, 0.2)
	_ok("5.2b hasta la terraza, y la rodea andando", e3 and sube, "roca %s, ella %s" % [str(_l(ro.celda)), str(_l(celda_jugador()))])
	await _empuja_y_corre(ro)
	_ok("5.3 solución A: se aparta, corre y la plataforma la sube con la roca en el plato", _l(ro.celda) == Vector2i(6, 3) and absf(_y() - 2.0 * Terreno3D.ALTO_NIVEL) < 0.3, "roca %s, ella %s y %.2f" % [str(_l(ro.celda)), str(_l(celda_jugador())), _y()])
	_ok("5.4 y llega al cofre", await _llega_desde_aqui(_p(9, 2)) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))
	await _sala(5, "contrapeso")
	ro = _roca("ro")
	await _arrastra(ro, O, 2)
	await avanzar_s(4.0)
	_ok("5.5 nada: la roca al plato sin más sube la plataforma vacía", _l(ro.celda) == Vector2i(6, 3) and Terreno3D.y_pies(_p(6, 2)) > Terreno3D.alto_suelo + 1.8 and not Terreno3D.bloqueada(_p(6, 2)))
	# B: la roca calzada con un jarrón, y una flecha
	await _sala(5, "contrapeso")
	ro = _roca("ro")
	await _arrastra(ro, O, 6)
	var arriba: Vector2i = _l(ro.celda)
	var ja: Rompible3D = z.nodo(id + "ja") as Rompible3D
	Terreno3D.liberar_celda(ja.celda)
	ja.en_brazos = true
	ja.al_soltar(Terreno3D.centro_de(_p(4, 3), Cuestas.y_centro(_p(4, 3))))
	colocar_jugador(_p(1, 3))
	await avanzar(3)
	var e2: bool = ro.empujar(E, true)
	await avanzar_s(4.0)
	_ok("5.6 en lo alto de la terraza no se va, y un jarrón en la rampa la calza", arriba == Vector2i(2, 3) and e2 and _l(ro.celda) == Vector2i(3, 3), "%s -> %s jarrón %s" % [str(arriba), str(_l(ro.celda)), str(_l(ja.celda))])
	colocar_jugador(_p(6, 2))
	await avanzar(10)
	lanzar("fuego", ["flecha"], Terreno3D.centro_de(_p(4, 3)) - Terreno3D.centro_de(_p(6, 2)))
	await avanzar_s(8.0)
	_ok("5.7 solución B: desde la plataforma, una flecha al jarrón", _l(ro.celda) == Vector2i(6, 3) and absf(_y() - 2.0 * Terreno3D.ALTO_NIVEL) < 0.3, "roca %s, ella %s y %.2f, jarrón roto %s" % [str(_l(ro.celda)), str(_l(celda_jugador())), _y(), ja.roto_ya])


## Anda sin teletransportarse antes.
func _llega_desde_aqui(a: Vector2i) -> bool:
	return await mover_hacia(a, 12.0, 0.15)


## Desde (1,3) empuja la roca cuesta abajo, la suelta y corre por la terraza hasta la plataforma (teclas de verdad).
func _empuja_y_corre(r: BloqueEmpujable3D) -> void:
	_tecla(KEY_D, true)
	var t0: float = reloj.t
	while not r.moviendo and reloj.t - t0 < 3.0:
		await process_frame
	while r.celda == _p(2, 3) and reloj.t - t0 < 6.0:
		await process_frame
	_tecla(KEY_SHIFT, true)
	var t1: float = reloj.t
	for meta in [_p(2, 2), _p(6, 2)]:
		while reloj.t - t1 < 9.0:
			var a: Vector3 = Terreno3D.centro_de(meta) - jugador.position
			a.y = 0.0
			if a.length() < 0.35 or (meta == _p(2, 2) and celda_jugador().y == meta.y):
				break
			_tecla(KEY_W, a.z < -0.15)
			_tecla(KEY_S, a.z > 0.15)
			_tecla(KEY_D, a.x > 0.15)
			_tecla(KEY_A, a.x < -0.15)
			await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		_tecla(k, false)
	print("   corre en %.1f s; ella %s, plataforma a %.2f, roca %s" % [reloj.t - t1, str(_l(celda_jugador())), Terreno3D.y_pies(_p(6, 2)) - Terreno3D.alto_suelo, str(_l(r.celda))])
	await avanzar_s(5.0)


# --- 6 la hondonada ------------------------------------------------------------------------------------------------------

func _t_hondonada() -> void:
	print("--- 6. LA HONDONADA")
	await _sala(6, "hondonada")
	var rg: BloqueEmpujable3D = _roca("rg")
	var rp: BloqueEmpujable3D = _roca("rp")
	var b: Barril3D = _b(id + "ba")
	var rj: Node = z.nodo(id + "rj")
	await _golpe(b, O)
	await _hasta_parar(b, 16.0)
	await avanzar_s(1.0)
	_ok("6.1 el barril solo no se queda en la báscula sin tope", not bool(rj.get("abierta")), "acaba en %s vueltas %d" % [str(_l(b.celda)), Rodar.de(b).vueltas])
	await _sala(6, "hondonada")
	rg = _roca("rg")
	rp = _roca("rp")
	b = _b(id + "ba")
	rj = z.nodo(id + "rj")
	var pl: Pulsador3D = z.nodo(id + "pl")
	await _arrastra(rg, E, 2)
	await avanzar_s(5.0)
	var c1: Vector2i = _l(rg.celda)
	print("   grande suelta en la cuesta: ", c1, " peso ", pl.peso_en_casilla())
	await _golpe(b, O)
	await _hasta_parar(b, 16.0)
	print("   barril: ", _l(b.celda), " peso ", pl.peso_en_casilla())
	await _arrastra(rp, O, 1)
	await avanzar_s(5.0)
	print("   pequeña abajo: ", _l(rp.celda))
	await _arrastra(rp, N, 1)
	await avanzar_s(1.5)
	print("   pequeña: ", _l(rp.celda), " peso ", pl.peso_en_casilla())
	_ok("6.2 solución A: grande, barril y pequeña", bool(rj.get("abierta")), "%s %s %s" % [str(_l(rg.celda)), str(_l(b.celda)), str(_l(rp.celda))])
	print("   abierta ", rj.get("abierta"), " cofre ", z.nodo(id + "cofre"), " cerrado ", z.nodo(id + "cofre").get("es_cerrado"))
	_ok("6.3 se llega andando al cofre", await _llega(_p(4, 6), _p(4, 3)) and await mover_hacia(_p(6, 3), 8.0, 0.3) and await mover_hacia(_p(6, 2), 8.0, 0.12) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))
	await _t_hondonada_b()


func _t_hondonada_b() -> void:
	await _sala(6, "hondonada")
	var rg: BloqueEmpujable3D = _roca("rg")
	var rp: BloqueEmpujable3D = _roca("rp")
	var b: Barril3D = _b(id + "ba")
	await _arrastra(rg, E, 2)
	await avanzar_s(5.0)
	await _arrastra(rp, O, 1)
	await avanzar_s(5.0)
	await _arrastra(rp, O, 1)
	await _arrastra(rp, N, 1)
	await avanzar_s(1.0)
	await _golpe(b, O)
	await _hasta_parar(b, 16.0)
	await avanzar_s(1.0)
	_ok("6.4 solución B: las dos rocas y el barril el último", bool(z.nodo(id + "rj").get("abierta")), "%s %s %s" % [str(_l(rg.celda)), str(_l(rp.celda)), str(_l(b.celda))])


# --- caídas de enemigos, rocas y barriles --------------------------------------------------------------------------------

func _t_caidas() -> void:
	print("--- 7. LA CORNISA Y LAS CAÍDAS")
	await _sala(7, "cornisa")
	var gente: Array = []
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and _en_sala(n as Combate3D):
			gente.append(n)
	_ok("7.0 hay tres goblins", gente.size() == 3, str(gente.map(func(g: Combate3D) -> Vector2i: return _l(Terreno3D.celda_de(g.position)))))
	var arriba: Combate3D = null
	var abajo: Combate3D = null
	for g: Combate3D in gente:
		if g.position.y > Terreno3D.alto_suelo + 0.5:
			arriba = g if arriba == null else arriba
		else:
			abajo = g
	_ok("7.1 los de arriba están a la altura de la cornisa", arriba != null and abajo != null)
	# a uno lo tiran por el borde
	colocar_jugador(_p(11, 8))
	arriba.position = Terreno3D.centro_de(_p(6, 3), Cuestas.y_centro(_p(6, 3))) + Vector3(0.0, 0.0, 0.7)
	await avanzar(2)
	var v0: float = arriba.health
	_golpe_enemigo(arriba, S)
	await avanzar_s(1.5)
	_ok("7.2 empujado por el borde cae y se hace daño", arriba.caidas_nivel == 1 and absf(arriba.position.y - Terreno3D.alto_suelo) < 0.1 and arriba.health <= v0 - Choques.DANO_CAIDA + 0.1, "vida %.0f -> %.0f, y %.2f en %s" % [v0, arriba.health, arriba.position.y - Terreno3D.alto_suelo, str(_l(Terreno3D.celda_de(arriba.position)))])
	Choques.CAIDAS = false
	arriba.position = Terreno3D.centro_de(_p(6, 3), Cuestas.y_centro(_p(6, 3))) + Vector3(0.0, 0.0, 0.7)
	await avanzar(2)
	_golpe_enemigo(arriba, S)
	await avanzar_s(1.0)
	_ok("7.3 con CAIDAS apagado, el borde lo para como antes", arriba.caidas_nivel == 1 and arriba.position.y > Terreno3D.alto_suelo + 0.5)
	Choques.CAIDAS = true
	# la roca del borde encima del de abajo
	var rg: BloqueEmpujable3D = _roca("rg")
	abajo.position = Terreno3D.centro_de(_p(3, 4), Cuestas.y_centro(_p(3, 4)))
	abajo.stun_timer = 5.0
	await avanzar(2)
	v0 = abajo.health
	colocar_jugador(_p(3, 2))
	await avanzar(2)
	var e: bool = rg.empujar(S, true)
	await _quieta(rg)
	_ok("7.4 la roca del borde aplasta al de abajo", e and _l(rg.celda) == Vector2i(3, 4) and abajo.health < v0 - 5.0, "vida %.0f -> %.0f, roca %s" % [v0, abajo.health, str(_l(rg.celda))])
	# la roca vuelve si ella se va
	colocar_jugador(Vector2i(14, 97))
	await avanzar_s(6.0)
	_ok("7.5 si ella se va, la roca caída vuelve arriba", _l(rg.celda) == Vector2i(3, 3), str(_l(rg.celda)))
	# un goblin sube por la rampa y no por el corte
	await _sala(7, "cornisa")
	var g1: Combate3D = null
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and _en_sala(n as Combate3D):
			if (n as Combate3D).position.y < Terreno3D.alto_suelo + 0.5:
				g1 = n
			else:
				(n as Combate3D).stun_timer = 99.0
	jugador.set("vida", 9999.0)
	colocar_jugador(_p(6, 2))
	g1.objetivo = jugador
	var t0: float = reloj.t
	var salto: bool = false
	var antes: float = g1.position.y
	while reloj.t - t0 < 18.0 and g1.position.y < Terreno3D.alto_suelo + 0.95:
		await process_frame
		if absf(g1.position.y - antes) > 0.35:
			salto = true
		antes = g1.position.y
	_ok("7.6 un goblin de abajo sube a por ella por la rampa", g1.position.y > Terreno3D.alto_suelo + 0.9 and not salto, "en %.1f s, en %s y %.2f, salto de golpe %s" % [reloj.t - t0, str(_l(Terreno3D.celda_de(g1.position))), g1.position.y - Terreno3D.alto_suelo, salto])


func _en_sala(n: Node3D) -> bool:
	return Rect2i(o, Vector2i(13, 9)).has_point(Terreno3D.celda_de(n.global_position))


# --- la magia entre niveles ----------------------------------------------------------------------------------------------

func _t_magia() -> void:
	print("--- 8. LA MAGIA ENTRE NIVELES")
	for caso in [["8.1 de abajo a la terraza de un nivel", Vector2i(2, 3), Vector2i(6, 3)], ["8.2 de la terraza al suelo", Vector2i(7, 4), Vector2i(3, 4)], ["8.3 a lo largo de la terraza", Vector2i(4, 5), Vector2i(1, 5)], ["8.4 rampa arriba", Vector2i(1, 4), Vector2i(1, 8)]]:
		await _sala(3, "caida")
		var b: Barril3D = _b(id + "ba")
		_mueve_barril(b, _p(caso[1].x, caso[1].y))
		lanzar_a_celda("fuego", ["flecha"], b.celda, _p(caso[2].x, caso[2].y))
		await avanzar_s(3.0)
		_ok("%s: la flecha llega" % caso[0], b.encendido or b.explotado)
	await _sala(5, "contrapeso")
	var ja: Rompible3D = z.nodo(id + "ja") as Rompible3D
	Terreno3D.liberar_celda(ja.celda)
	ja.en_brazos = true
	ja.al_soltar(Terreno3D.centro_de(_p(8, 2), Terreno3D.y_pies(_p(8, 2))))
	lanzar_a_celda("fuego", ["flecha"], _p(8, 2), _p(8, 5))
	await avanzar_s(2.5)
	_ok("8.5 dos niveles de golpe la paran", not ja.roto_ya and Terreno3D.altura_en(_p(8, 2)) == 2)


func _mueve_barril(b: Barril3D, c: Vector2i) -> void:
	Terreno3D.liberar_celda(b.celda)
	b.celda = c
	b.global_position = Terreno3D.centro_de(c, Cuestas.y_centro(c))
	Terreno3D.bloquear_celda(c)
