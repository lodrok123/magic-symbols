extends "res://herramientas/prueba_cuestas.gd"
## 22/12/2026 (Pablo: «mete el resto de salas»): las salas de cuestas en SU SITIO de la ruta. Son las mismas comprobaciones de `prueba_cuestas.gd` (cada puzle por sus
## soluciones), pero cargando el nivel de la ruta. El calzo y la cornisa van en `prueba_cuestas_bosques.gd`.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cuestas_ruta.gd [-- vallecito caida contrapeso no_sube hondonada persiste]

## sala: [escena, prefijo de sus piezas, esquina en el mapa, de dónde se llega andando, casilla de la sala a la que se llega]
const RUTA: Dictionary = {
	"vallecito": ["res://escenas/Bosque01C.tscn", "cats21_", Vector2i(25, 33), Vector2i(21, 40), Vector2i(2, 6)],
	"caida": ["res://escenas/PruebaBosqueProto02.tscn", "cat20_", Vector2i(78, 60), Vector2i(74, 67), Vector2i(3, 8)],
	"contrapeso": ["res://escenas/PruebaBosqueProto02.tscn", "cat21_", Vector2i(59, 32), Vector2i(65, 41), Vector2i(5, 5)],
	"no_sube": ["res://escenas/PuestoLeonardo.tscn", "cat14_", Vector2i(39, 22), Vector2i(53, 31), Vector2i(10, 7)],
	"hondonada": ["res://escenas/PuestoLeonardo.tscn", "cat15_", Vector2i(24, 26), Vector2i(38, 33), Vector2i(8, 7)]}
var escena: String = ""
var vistas: Dictionary = {}
var guardar: bool = false          ## true = no se borran las flags al recargar


func _escenario() -> void:
	var cuales: PackedStringArray = OS.get_cmdline_user_args()
	for t in ["vallecito", "caida", "contrapeso", "no_sube", "hondonada", "persiste"]:
		if cuales.is_empty() or cuales.has(t):
			await call("_t_" + t)


func _nivel(_escena: String = "") -> void:
	if not guardar:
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
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()                            # los goblins del nivel no pintan nada en estas comprobaciones
	await avanzar_s(1.0)


func _sala(_n: int, nombre: String) -> void:
	var k: Array = RUTA[nombre]
	escena = k[0]
	id = k[1]
	o = k[2]
	await _nivel()
	var malos: Array = z.avisos.filter(func(a: String) -> bool: return a.contains(id))
	_ok("%s · monta sin avisos" % nombre, malos.is_empty(), str(malos))
	if not vistas.has(nombre):
		vistas[nombre] = true
		_ok("%s · se llega andando desde el camino" % nombre, await _llega(k[3], _p(k[4].x, k[4].y)), str(celda_jugador()))


## Bosque 03: lo que se abre se queda abierto.
func _t_persiste() -> void:
	print("--- 7. AL VOLVER AL BOSQUE 03")
	for nombre in ["no_sube", "hondonada"]:
		await _sala(0, nombre)
		z.nodo(id + "rj").call("abrir")
		await avanzar_s(2.0)
		guardar = true
		await _sala(0, nombre)
		guardar = false
		_ok("7 %s · la reja sigue abierta" % nombre, bool(z.nodo(id + "rj").get("abierta")))

## 24/12/2026 (Pablo no entendió estas dos salas): en el Bosque 03 van sin barril y con menos pesos, así que aquí tienen sus propias comprobaciones (las de `prueba_cuestas.gd` siguen
## valiendo para PtCuestas). Una roca pequeña ya está en la placa al llegar: falta otra igual, y la grande no sube.
func _t_no_sube() -> void:
	print("--- 4. LO QUE PESA NO SUBE (Bosque 03)")
	await _sala(4, "no_sube")
	var pl: Pulsador3D = z.nodo(id + "pl")
	var rj: Node = z.nodo(id + "rj")
	_ok("4.0 al llegar hay un peso de dos y la reja está cerrada", pl.peso_en_casilla() == 1 and pl.peso_min == 2 and not bool(rj.get("abierta")), "peso %d" % pl.peso_en_casilla())
	_ok("4.0 no queda ningún barril en la sala", z.nodo(id + "ba") == null)
	var rg: BloqueEmpujable3D = _roca("rg")
	await _arrastra(rg, O, 4)
	await _arrastra(rg, N, 1)
	await _arrastra(rg, N, 2, 6.0)
	_ok("4.1 la roca grande no sube la rampa", _l(rg.celda) == Vector2i(5, 7), str(_l(rg.celda)))
	await _sala(4, "no_sube")
	rj = z.nodo(id + "rj")
	pl = z.nodo(id + "pl")
	var rb: BloqueEmpujable3D = _roca("rb")
	_ok("4.2 la roca de la placa no se puede sacar", not rb.empujar(E, true) and not rb.empujar(N, true) and _l(rb.celda) == Vector2i(11, 3), str(_l(rb.celda)))
	var rp: BloqueEmpujable3D = _roca("rp")
	var s1: bool = await _empuja_con_teclas(rp, N, _p(6, 3))
	_ok("4.3 la pequeña sube empujada con las teclas", s1, str(_l(rp.celda)))
	var s2: bool = await _empuja_con_teclas(rp, E, _p(10, 3))
	await avanzar_s(1.5)
	_ok("4.4 junto a la otra, abre", s2 and pl.peso_en_casilla() == 2 and bool(rj.get("abierta")), "peso %d, roca %s" % [pl.peso_en_casilla(), str(_l(rp.celda))])
	_ok("4.5 se llega andando al cofre", await _llega(_p(4, 4), _p(2, 2)) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))


## Dos rocas, una a cada lado. En los dos órdenes, y la grande sola no basta.
func _t_hondonada() -> void:
	print("--- 6. LA HONDONADA (Bosque 03)")
	for orden in [["rg", "rp"], ["rp", "rg"]]:
		await _sala(6, "hondonada")
		var pl: Pulsador3D = z.nodo(id + "pl")
		var rj: Node = z.nodo(id + "rj")
		if orden[0] == "rg":
			_ok("6.0 vacía al llegar, pide 3 y no queda barril", pl.peso_en_casilla() == 0 and pl.peso_min == 3 and z.nodo(id + "ba") == null, "peso %d" % pl.peso_en_casilla())
		for que in orden:
			var r: BloqueEmpujable3D = _roca(que)
			await _arrastra(r, E if que == "rg" else O, 1)
			await avanzar_s(5.0)
			print("   %s suelta en la cuesta: %s, peso %d" % [que, str(_l(r.celda)), pl.peso_en_casilla()])
			if que == orden[0]:
				_ok("6.1 con %s sola no basta, pero ya cuenta" % que, pl.peso_en_casilla() > 0 and not bool(rj.get("abierta")), "peso %d" % pl.peso_en_casilla())
		await avanzar_s(1.0)
		_ok("6.2 primero %s y luego %s: abre" % orden, bool(rj.get("abierta")), "grande %s pequeña %s" % [str(_l(_roca("rg").celda)), str(_l(_roca("rp").celda))])
		_ok("6.3 se llega andando al cofre", await _llega(_p(4, 6), _p(4, 3)) and await mover_hacia(_p(6, 3), 8.0, 0.3) and await mover_hacia(_p(6, 2), 8.0, 0.12) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))
