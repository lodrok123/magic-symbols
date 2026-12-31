extends "res://herramientas/base_prueba.gd"
## MEDIDA Y PRUEBA (MS-1140): ¿cuánto se tarda en coger a un Gatipedro despierto y tranquilo yendo hacia él? Sala abierta 9×7, pasillo de 2 y de 1,
## sin sal (no se le coge en 40 s) y con sal en la boca contraria a la de Mid (sí). Tres entradas, andando y corriendo. Mid es cinemática (choca con
## las paredes) y pulsa E en cuanto se ofrece «Atrapar».
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_gatipedro_captura.gd

const DT: float = 1.0 / 60.0
const ANDAR: float = 1.6
const CORRER: float = 3.0
const TOPE: float = 40.0
const PISADO: float = 0.6                 ## u: Mid está encima de él

var _pisado: float = 0.0                  ## s que ha pasado encima en la última persecución

var _mundo: Mundo3D = null
var _jugador: Jugador3D = null
var _ancho: int = 0
var _alto: int = 0


func _initialize() -> void:
	await process_frame
	Combate3D.DORMIR_LEJANOS = false
	var abierta: Array = ["###########", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "###########"]
	var dos: Array = ["###############", "#...#######...#", "#...#######...#", "#.............#", "#.............#", "#...#######...#", "###############"]
	var uno: Array = ["###############", "#...#######...#", "#...#######...#", "#.............#", "#...#######...#", "#...#######...#", "###############"]
	print("| sala | sal | entrada | andando | corriendo | Mid encima (andando) |")
	await _caso("abierta 9x7", abierta, [], Vector2i(5, 4), [Vector2i(1, 4), Vector2i(9, 4), Vector2i(5, 7)], false)
	await _caso("pasillo de 2", dos, [], Vector2i(7, 3), [Vector2i(1, 1), Vector2i(13, 1), Vector2i(1, 5)], false)
	await _caso("pasillo de 1", uno, [], Vector2i(7, 3), [Vector2i(1, 1), Vector2i(13, 3), Vector2i(1, 5)], false)
	await _caso("pasillo de 2", dos, [Vector2i(10, 3), Vector2i(10, 4)], Vector2i(8, 3), [Vector2i(1, 1), Vector2i(2, 3), Vector2i(1, 5)], true)
	await _caso("pasillo de 1", uno, [Vector2i(10, 3)], Vector2i(8, 3), [Vector2i(1, 1), Vector2i(2, 3), Vector2i(1, 5)], true)
	_cerrar_prueba()


func _caso(nombre: String, filas: Array, sal: Array, gato: Vector2i, entradas: Array, se_coge: bool) -> void:
	for e: Vector2i in entradas:
		var r: Array = []
		var encima: Array = []
		for vel in [ANDAR, CORRER]:
			r.append(await _persecucion(filas, sal, gato, e, vel))
			encima.append(_pisado)
		var etq: String = "%s %s desde %d,%d" % [nombre, "con sal" if se_coge else "sin sal", e.x, e.y]
		print("| %s | %s | %d,%d | %s | %s | %.1f s |" % [nombre, "sí" if se_coge else "no", e.x, e.y, _texto(r[0]), _texto(r[1]), float(encima[0])])
		for i in 2:
			var como: String = "andando" if i == 0 else "corriendo"
			if se_coge:
				# Con sal basta con que se le pueda coger andando o corriendo: es la trampa, no una carrera.
				if i == 1:
					_ok("%s: se le coge" % etq, float(r[0]) >= 0.0 or float(r[1]) >= 0.0, "andando %s, corriendo %s" % [_texto(r[0]), _texto(r[1])])
			else:
				_ok("%s %s: no se le coge en %d s" % [etq, como, int(TOPE)], float(r[i]) < 0.0, _texto(r[i]))


func _texto(t: float) -> String:
	return "no" if t < 0.0 else "%.1f s" % t


func _suelo(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


## Segundos hasta cogerlo, o -1.
func _persecucion(filas: Array, sal: Array, gato: Vector2i, entrada: Vector2i, vel: float) -> float:
	if _mundo != null:
		_mundo.free()
		_jugador.free()
	seed(1140)
	filas = filas.duplicate()
	while filas.size() < String(filas[0]).length():      # el terreno de datos es cuadrado: sin rellenar, corta las columnas de la derecha
		filas.append("#".repeat(String(filas[0]).length()))
	var bloq: Dictionary = {}
	_alto = filas.size()
	_ancho = String(filas[0]).length()
	for y in _alto:
		for x in _ancho:
			if String(filas[y])[x] == "#":
				bloq[Vector2i(x, y)] = true
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.estados = EstadosSuelo3D.new()
	Terreno3D.cargar_datos(PackedStringArray(filas), bloq)
	Terreno3D.activar_fuente_casillas()
	Combate3D.olvidar_fuego()
	_mundo = Mundo3D.new()
	root.add_child(_mundo)
	_jugador = Jugador3D.new()
	_jugador.pj = Pj3D.new()
	_mundo.add_child(_jugador.pj)
	_jugador.position = _suelo(entrada)
	for c: Vector2i in sal:
		var s := SalNivel.new()
		s.celda = c
		s.forma = "ranura"
		s.dir_txt = "e"
		s.position = _suelo(c)
		_mundo.add_child(s)
	var modelo := Pj3D.new()
	modelo.position = _suelo(gato)
	_mundo.add_child(modelo)
	var g: Gatopedro3D = Gatopedro3D.equipar_gatopedro(modelo, _mundo, _jugador, null)
	g.set_physics_process(false)
	g.necesidades.hambre = 18.0
	g.necesidades.agua = 0.0
	await process_frame
	var t: float = 0.0
	_pisado = 0.0
	while t < TOPE:
		_andar(g, vel)
		g._physics_process(DT)
		t += DT
		if Vector2(g.position.x - _jugador.position.x, g.position.z - _jugador.position.z).length() < PISADO:
			_pisado += DT
		if OS.get_cmdline_user_args().has("--traza") and int(t * 60.0) % 30 == 0 and t < 12.0:
			print("   ~ %.1f gato %s Mid %s · %s anda %d a %.2f · Mid %.2f" % [t, str(g.position.snappedf(0.1)), str(_jugador.position.snappedf(0.1)), g.estado, g.moviendo, g._vel_real, g._vel_mid.length()])
		if g.puede_capturarse() and Vector2(g.position.x - _jugador.position.x, g.position.z - _jugador.position.z).length() <= Gatopedro3D.F.DIST_CAPTURA:
			_al_final(g, t)
			return t
		if int(t * 60.0) % 120 == 0:
			await process_frame
	_al_final(g, t)
	return -1.0


## Con «-- --detalle»: en qué estaba el gato al cogerlo o al acabarse el tiempo.
func _al_final(g: Gatopedro3D, t: float) -> void:
	if not OS.get_cmdline_user_args().has("--detalle"):
		return
	print("   · t=%.1f gato %s Mid %s · %s/%s banda %d miedo %.0f · acorralado %s dormido %s vulnerable %.1f" % [t, str(Terreno3D.celda_de(g.position)), str(Terreno3D.celda_de(_jugador.position)),
		g.estado, g.arbitro.actual, g.necesidades.banda(), g.miedo, g._acorralado, g.esta_dormido(), g._t_vulnerable])


## Un paso de Mid hacia el gato: derecha si lo ve, y si no por casillas.
func _andar(g: Gatopedro3D, vel: float) -> void:
	_jugador.corriendo = vel > ANDAR
	var meta: Vector3 = g.position
	if not Terreno3D.linea_libre(_jugador.position, g.position):
		var origen: Vector2i = Terreno3D.celda_de(_jugador.position)
		var destino: Vector2i = Terreno3D.celda_de(g.position)
		# Inundación desde el gato: el primer paso de Mid es la casilla desde la que se llegó a la suya.
		var desde: Dictionary = {destino: destino}
		var cola: Array = [destino]
		while not cola.is_empty() and not desde.has(origen):
			var c: Vector2i = cola.pop_front()
			for v in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = c + v
				if not desde.has(n) and Terreno3D.en_mapa(n) and not Terreno3D.bloqueada(n):
					desde[n] = c
					cola.append(n)
		if desde.has(origen):
			meta = _suelo(desde[origen])
	var a: Vector3 = meta - _jugador.position
	a.y = 0.0
	if a.length() < 0.05:
		return
	var paso: Vector3 = a.normalized() * minf(vel * DT, a.length())
	for eje in [Vector3(paso.x, 0.0, 0.0), Vector3(0.0, 0.0, paso.z)]:
		var p: Vector3 = _jugador.position + eje
		if _libre(p):
			_jugador.position = p
	_jugador.pj.position = _jugador.position


func _libre(p: Vector3) -> bool:
	for d in [Vector3(0.3, 0, 0), Vector3(-0.3, 0, 0), Vector3(0, 0, 0.3), Vector3(0, 0, -0.3)]:
		if Terreno3D.bloqueada(Terreno3D.celda_de(p + d)):
			return false
	return true
