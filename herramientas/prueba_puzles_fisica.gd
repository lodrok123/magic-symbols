extends "res://herramientas/escenario_base.gd"
## 22/12/2026 (Pablo: «Monta puzzles integrando la fisica, si tienes que modificar terreno para que sean naturales puedes hacerlo»).
## Los tres puzles de física del Bosque 02, EN EL NIVEL DE LA RUTA: cada solución resuelve, cada atajo tonto no, y se llega andando al cofre.
##   1 La corredoira de la pólvora (cat10)   · barril a cuatro casillas de un muro agrietado
##   2 El claro de los tocones (cat13)       · placa que hay que dejar pisada; el barril solo se para contra algo
##   3 La poza (cat5)                        · el muro está al lado del camino y al final hay agua
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_puzles_fisica.gd

const Rodar = preload("res://objetos/rodar_3d.gd")
const N := Vector2i(0, -1)
const S := Vector2i(0, 1)
const E := Vector2i(1, 0)
const O := Vector2i(-1, 0)
var z: Puzle3D = null


func _escenario() -> void:
	await _nivel()
	await _sin_resolver()
	await _corredoira()
	await _tocones()
	await _poza()


func _nivel() -> void:
	Flags.nuevo()
	Estado.nuevo()
	if maqueta != null and is_instance_valid(maqueta):      # `cargar` no suelta el nivel anterior y sus barriles seguirian en el grupo
		var vieja: Node = maqueta
		while vieja.get_parent() != null and vieja.get_parent() != root:
			vieja = vieja.get_parent()
		vieja.free()
		maqueta = null
		await avanzar(5)
	await cargar("res://escenas/PruebaBosqueProto02.tscn", true)
	z = maqueta.get_node("Puzles") as Puzle3D
	await avanzar_s(1.5)


func _b(id: String) -> Barril3D:
	return z.nodo(id) as Barril3D


## Golpe F de verdad, desde la casilla de detrás (que tiene que poder pisarse).
func _golpe(b: Barril3D, d: Vector2i, colocar: bool = true) -> bool:
	if colocar:
		if Terreno3D.bloqueada(b.celda - d) or Terreno3D.es_agua(b.celda - d):
			return false
		colocar_jugador(b.celda - d)
		await avanzar(3)
	var ok: bool = int(GolpeCuerpo.impactar(jugador, Vector3(d.x, 0.0, d.y))["barriles"]) == 1
	if not ok:
		print("  golpe fallido: jugadora en ", celda_jugador(), " ", jugador.global_position, " vida ", jugador.get("vida"), " · barril ", b.celda, " ", b.global_position, " explotado ", b.explotado, " rodando ", Rodar.de(b).rodando if Rodar.de(b) != null else null, " · delante ", Rodar._crear(b)._que_hay(b.celda + d, b.celda))
	return ok


## El hechizo tarda en salir y en llegar: se espera a ver la mecha encendida, como hace quien juega.
func _hasta_encender(b: Barril3D) -> void:
	var n: int = 0
	while not b.encendido and not b.explotado and n < 90:
		n += 1
		await process_frame


func _hasta_parar(b: Barril3D, max_s: float = 9.0) -> void:
	var n: int = 0
	while n < int(max_s * 30.0) and Rodar.de(b) != null and Rodar.de(b).rodando:
		n += 1
		await process_frame
	await avanzar(3)


func _hasta_explotar(b: Barril3D, max_s: float = 9.0) -> void:
	var n: int = 0
	while n < int(max_s * 30.0) and not b.explotado:
		n += 1
		await process_frame
	await avanzar(5)


func _reponer(b: Barril3D) -> void:
	colocar_jugador(b.celda_mapa + S * 2 if b.get("celda_mapa") != null else Rodar.de(b).origen + S * 2)
	await avanzar(3)
	if not b._sin_celda:
		Terreno3D.liberar_celda(b.celda)
		b._sin_celda = true
	Rodar.de(b)._volver()
	await avanzar(5)


func _empuja(id: String, d: Vector2i, veces: int = 1) -> bool:
	var r: BloqueEmpujable3D = z.nodo(id)
	for i in veces:
		if Terreno3D.bloqueada(r.celda - d) or Terreno3D.es_agua(r.celda - d):
			return false
		colocar_jugador(r.celda - d)
		await avanzar(3)
		if not r.empujar(d, true):
			return false
		var n: int = 0
		while r.moviendo and n < 300:
			n += 1
			await process_frame
		await avanzar(3)
	return true


func _llega(desde: Vector2i, a: Vector2i) -> bool:
	colocar_jugador(desde)
	await avanzar(5)
	await mover_hacia(a, 20.0, 0.4)
	return celda_jugador() == a and await mover_hacia(a, 4.0, 0.15)


## Pulsa E de verdad donde está y dice si el cofre se abre.
func _abre(id: String, max_s: float = 2.0) -> bool:
	var c: Variant = z.nodo(id)
	var t0: float = reloj.t
	while reloj.t - t0 < max_s and not bool(c.get("es_abierto")):
		_tecla(KEY_E, true)
		await avanzar(2)
		_tecla(KEY_E, false)
		await avanzar_s(0.3)
	return bool(c.get("es_abierto"))


func _distancia(c: Node3D) -> float:
	var d: Vector3 = jugador.global_position - c.global_position
	return Vector2(d.x, d.z).length()


## Camina en línea recta hacia un punto, sin buscar camino, durante un segundo y medio.
func _anda_a(p: Vector3) -> void:
	await mover_hacia(Terreno3D.celda_de(p), 1.5, 0.05)


## Pegada al muro o a la reja, con E, sin haber resuelto: no puede abrir.
func _sin_resolver() -> void:
	print("--- 0. Sin resolver no se abre ningún cofre")
	for k in [["cat10_cofre", Vector2i(60, 10), Vector2i(60, 7)], ["cat13_cofre", Vector2i(35, 73), Vector2i(35, 69)], ["cat5_cofre", Vector2i(17, 75), Vector2i(16, 73)]]:
		await _llega(k[1], k[2])
		var c: Node3D = z.nodo(k[0])
		var cerca: float = _distancia(c)
		var abre: bool = await _abre(k[0])
		# por las esquinas del paso, por si el hueco entre el muro y la pieza dejara colarse
		for lado in [Vector2(-0.6, 1.0), Vector2(0.6, 1.0)]:
			colocar_jugador(k[1])
			await avanzar(3)
			await _anda_a(c.global_position + Vector3(lado.x, 0.0, lado.y) * Terreno3D.casilla)
			await _anda_a(c.global_position)
			cerca = minf(cerca, _distancia(c))
			abre = abre or await _abre(k[0])
		_ok("0 %s cerrado: pegada a él, por el centro y por las esquinas, con E" % k[0], not abre, "se acerca a %.2f u; la E alcanza 2,70" % cerca)


# --- 1 -------------------------------------------------------------------------------------------------------------------

func _corredoira() -> void:
	print("--- 1. La corredoira de la pólvora")
	_ok("1.0 solo están los barriles de este nivel", get_nodes_in_group("barriles_polvora").size() == 7, str(get_nodes_in_group("barriles_polvora").size()))
	var b: Barril3D = _b("cat10_barril")
	var m: Node = z.nodo("cat10_muro")
	_ok("1.0 el barril y el muro están en su sitio, a cuatro casillas", b != null and m != null and b.celda == Vector2i(60, 13))
	colocar_jugador(Vector2i(60, 14))
	await avanzar(3)
	lanzar_a_celda("fuego", ["flecha"], b.celda, Vector2i(60, 14))
	await _hasta_encender(b)
	await avanzar_s(0.2)
	await _golpe(b, N, false)
	await _hasta_explotar(b)
	_ok("1.1 nada: con una flecha antes del golpe explota a medio camino y el muro sigue", b.explotado and not bool(m.get("roto_ya")), "en %s" % str(Terreno3D.celda_de(b.global_position)))
	await _reponer(b)
	_ok("1.2 y vuelve a su sitio", b.celda == Vector2i(60, 13) and not b.explotado)
	# solución A: toque y golpe. Vale tardar medio segundo largo en golpear: no es un puzle de reflejos.
	var tiradas: Array = []
	for espera in [0.1, 0.4, 0.7]:
		colocar_jugador(Vector2i(60, 14))
		await avanzar(3)
		lanzar_a_celda("fuego", [], b.celda, Vector2i(60, 14))
		await _hasta_encender(b)
		await avanzar_s(float(espera))
		await _golpe(b, N, false)
		await _hasta_explotar(b)
		tiradas.append(bool(m.get("roto_ya")))
		if espera < 0.7:
			await _nivel()
			b = _b("cat10_barril")
			m = z.nodo("cat10_muro")
	_ok("1.3 solución A: toque de fuego y golpe F a los 0,1, 0,4 y 0,7 s, tira el muro", not tiradas.has(false), str(tiradas))
	await avanzar_s(1.0)
	_ok("1.4 y se llega andando al cofre y se abre", await _llega(Vector2i(60, 12), Vector2i(60, 8)) and await _abre("cat10_cofre", 6.0), str(celda_jugador()))
	await _nivel()
	b = _b("cat10_barril")
	m = z.nodo("cat10_muro")
	await _golpe(b, N)
	await _hasta_parar(b)
	_ok("1.5 sin fuego se queda pegado al muro", b.celda == Vector2i(60, 9) and not bool(m.get("roto_ya")), str(b.celda))
	lanzar_a_celda("fuego", ["flecha"], b.celda, Vector2i(60, 12))
	await _hasta_explotar(b)
	_ok("1.6 solución B: flecha cuando ya está parado", bool(m.get("roto_ya")))
	await _nivel()
	b = _b("cat10_barril")
	m = z.nodo("cat10_muro")
	await _golpe(b, N)
	while Rodar.de(b).rodando and b.celda.y > 11:
		await process_frame
	lanzar_a_celda("fuego", ["flecha"], b.celda, Vector2i(60, 13))
	await _hasta_explotar(b)
	_ok("1.7 solución C: flecha al vuelo, al final del camino", bool(m.get("roto_ya")), "explota en %s" % str(Terreno3D.celda_de(b.global_position)))


# --- 2 -------------------------------------------------------------------------------------------------------------------

func _tocones() -> void:
	print("--- 2. El claro de los tocones")
	var b: Barril3D = _b("cat13_barril")
	var placa: Node = z.nodo("cat13_placa")
	var verja: Node = z.nodo("cat13_verja")
	_ok("2.0 el puzle monta sin avisos", b != null and placa != null and verja != null and z.avisos.is_empty(), str(z.avisos))
	await _golpe(b, E)
	await _hasta_parar(b)
	await avanzar_s(3.0)
	_ok("2.1 nada: un golpe a lo loco pasa de largo y la reja no se queda abierta", not bool(verja.get("abierta")) and b.celda.x > 38, "barril en %s" % str(b.celda))
	await _reponer(b)
	colocar_jugador(Vector2i(37, 73))
	await avanzar_s(1.0)
	_ok("2.2 nada: pisarla ella no vale", not bool(verja.get("abierta")))
	# C: carambola de tres golpes entre los tocones
	var g1: bool = await _golpe(b, S)
	await _hasta_parar(b)
	var c1: Vector2i = b.celda
	var g2: bool = await _golpe(b, E)
	await _hasta_parar(b)
	var c2: Vector2i = b.celda
	var g3: bool = await _golpe(b, N)
	await _hasta_parar(b)
	await avanzar_s(2.0)
	_ok("2.3 solución C: carambola, sur, este y norte, sin roca", g1 and g2 and g3 and b.celda == Vector2i(37, 73) and bool(verja.get("abierta")), "%s %s %s" % [str(c1), str(c2), str(b.celda)])
	_ok("2.4 y se llega andando al cofre", await _llega(Vector2i(35, 72), Vector2i(35, 70)), str(celda_jugador()))
	await _reponer(b)
	await avanzar_s(2.0)
	_ok("2.5 si el barril se va, la reja se cierra", not bool(verja.get("abierta")))
	# A: roca de tope
	var e1: bool = await _empuja("cat13_roca", S, 2)
	await _golpe(b, E)
	await _hasta_parar(b)
	await avanzar_s(2.0)
	_ok("2.6 solución A: la roca detrás de la placa hace de tope", e1 and b.celda == Vector2i(37, 73) and bool(verja.get("abierta")), "roca %s · barril %s" % [str(z.nodo("cat13_roca").celda), str(b.celda)])
	await _nivel()
	# B: la roca encima, rodeando el tocón
	verja = z.nodo("cat13_verja")
	var e2: bool = await _empuja("cat13_roca", S, 3)
	e2 = e2 and await _empuja("cat13_roca", O, 1)
	e2 = e2 and await _empuja("cat13_roca", N, 1)
	await avanzar_s(2.0)
	_ok("2.7 solución B: la roca a la placa, rodeando el tocón", e2 and bool(verja.get("abierta")), str(z.nodo("cat13_roca").celda))
	_ok("2.8 y el cofre se abre", await _llega(Vector2i(35, 72), Vector2i(35, 70)) and await _abre("cat13_cofre", 6.0))


# --- 3 -------------------------------------------------------------------------------------------------------------------

func _poza() -> void:
	print("--- 3. La poza")
	var b: Barril3D = _b("cat5_barril")
	var m: Node = z.nodo("cat5_muro")
	_ok("3.0 el barril está en su sitio y hay agua al final", b != null and b.celda == Vector2i(20, 75) and Terreno3D.es_agua(Vector2i(13, 75)))
	await _golpe(b, O)
	await _hasta_parar(b)
	_ok("3.1 nada: sin más, se va a la poza", Rodar.de(b).paro == "agua" and not b.visible, Rodar.de(b).paro)
	await avanzar_s(Rodar.T_VUELVE + 1.5)
	_ok("3.2 y vuelve a su sitio", b.visible and b.celda == Vector2i(20, 75))
	# solución B: la mecha justa. Se mide la ventana: cuánto hay que esperar entre el toque y el golpe.
	var valen: Array = []
	for espera in [0.2, 0.5, 0.8, 1.1, 1.4, 1.7]:
		colocar_jugador(Vector2i(21, 75))
		await avanzar(5)
		lanzar_a_celda("fuego", [], b.celda, Vector2i(21, 75))
		await _hasta_encender(b)
		await avanzar_s(float(espera))
		await _golpe(b, O, false)
		await _hasta_explotar(b, 6.0)
		print("  espera %.1f s: explota en %s, muro roto %s" % [espera, str(Terreno3D.celda_de(b.global_position)), str(m.get("roto_ya"))])
		jugador.set("vida", 100.0)
		if bool(m.get("roto_ya")):
			valen.append(espera)
			await _nivel()
			b = _b("cat5_barril")
			m = z.nodo("cat5_muro")
		else:
			await _reponer(b)
	_ok("3.3 solución B: hay una ventana razonable para acertar con la mecha (0,5 s o más)", valen.size() >= 2 and not valen.has(0.2), str(valen))
	# solución A: roca de tope
	var e1: bool = await _empuja("cat5_roca", N, 2)
	await _golpe(b, O)
	await _hasta_parar(b)
	_ok("3.4 con la roca de tope se queda junto al muro", e1 and b.celda == Vector2i(16, 75), "roca %s · barril %s" % [str(z.nodo("cat5_roca").celda), str(b.celda)])
	lanzar_a_celda("fuego", ["flecha"], b.celda, Vector2i(19, 75))
	await _hasta_explotar(b)
	_ok("3.5 solución A: y una flecha tira el muro", bool(m.get("roto_ya")))
	await avanzar_s(1.0)
	_ok("3.6 y se llega andando al cofre y se abre", await _llega(Vector2i(18, 76), Vector2i(16, 74)) and await _abre("cat5_cofre", 6.0), str(celda_jugador()))
	await _nivel()
	b = _b("cat5_barril")
	m = z.nodo("cat5_muro")
	# andando de verdad: tira desde (21, 76), da un paso al norte y golpea
	var h: Node = z.nodo("cat5_zarza")
	lanzar_a_celda("fuego", ["flecha"], Vector2i(17, 76), Vector2i(21, 76))
	var n: int = 0
	while not bool(h.get("is_lit")) and n < 120:
		n += 1
		await process_frame
	var t0: float = reloj.t
	await mover_hacia(Vector2i(21, 75), 8.0)
	print("  de la zarza encendida al golpe: %.1f s" % (reloj.t - t0))
	_ok("3.7 la zarza arde y no prende el barril desde ahí", bool(h.get("is_lit")) and not b.encendido)
	await _golpe(b, O, false)
	await _hasta_explotar(b, 6.0)
	_ok("3.8 solución C: la zarza encendida lo prende al pasar y tira el muro", bool(m.get("roto_ya")), "explota en x %.1f" % (b.global_position.x / Terreno3D.casilla))
	# si se falla, la zarza ya no está, pero no hay bloqueo: el barril vuelve y quedan la roca y la mecha
	await _nivel()
	b = _b("cat5_barril")
	m = z.nodo("cat5_muro")
	lanzar_a_celda("fuego", ["flecha"], Vector2i(17, 76), Vector2i(21, 76))
	await avanzar_s(16.0)
	_ok("3.9 la zarza se consume y el barril sigue entero en su sitio", not Terreno3D.bloqueada(Vector2i(17, 76)) and b.celda == Vector2i(20, 75) and not b.explotado)
	# fuego sobre el muro: no lo rompe por sí solo (no hay atajo)
	lanzar_a_celda("fuego", ["flecha"], Vector2i(16, 74), Vector2i(16, 76))
	await avanzar_s(2.0)
	_ok("3.10 nada: el fuego contra el muro no lo rompe", not bool(m.get("roto_ya")))
