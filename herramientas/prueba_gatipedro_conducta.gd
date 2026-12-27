extends SceneTree
## Gatipedro (27/12/2026): la conducta de la ficha (docs/conceptos/gatipedro/FICHA.md). Sin ventana, sobre una sala vacía de 14×14.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_gatipedro_conducta.gd
## Lo que comprueba: bandas de miedo -> conducta; cada suma una sola vez; bajada 5/s y 12/s; orden de interrupción y limpieza; el salto aplaza;
## ronroneo -> dormido; despertar por ruido intenso y no por leve; captura dormido, y no despierto con salida; fotograma de cada pose (±1).

const DT: float = 1.0 / 60.0
const S: float = 2.3
const LADO: int = 14
const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")

var _mundo: Mundo3D = null
var _jugador: Jugador3D = null
var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	await process_frame
	Combate3D.DORMIR_LEJANOS = false     # el ahorro de «lejos y fuera de cámara» congela al gato: aquí se prueba su conducta, no el ahorro
	_bandas()
	_sumas()
	_decaimiento()
	_interrupciones()
	_salto()
	_sueno()
	_ruido()
	_captura()
	_fotogramas()
	_marcha()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## Un gato en la casilla `c` y Mid en `cj` (por defecto, en la otra punta: no la ve).
func _escena(c: Vector2i = Vector2i(3, 3), cj: Vector2i = Vector2i(12, 12)) -> Gatopedro3D:
	if _mundo != null:
		_mundo.free()
	if _jugador != null:
		_jugador.free()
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
	Terreno3D.estados = EstadosSuelo3D.new()
	Terreno3D.cargar_datos(filas, bloq)
	Terreno3D.activar_fuente_casillas()
	Combate3D.olvidar_fuego()            # la lista de fuegos es común a todos: que no arrastre la de la escena anterior
	_mundo = Mundo3D.new()
	root.add_child(_mundo)
	_jugador = Jugador3D.new()
	_jugador.pj = Pj3D.new()
	_mundo.add_child(_jugador.pj)
	_jugador.position = _suelo(cj)
	var modelo := Pj3D.new()
	modelo.position = _suelo(c)
	_mundo.add_child(modelo)
	var g: Gatopedro3D = Gatopedro3D.equipar_gatopedro(modelo, _mundo, _jugador, null)
	g.set_physics_process(false)
	return g


func _suelo(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _avanzar(g: Gatopedro3D, segundos: float) -> void:
	for i in range(int(round(segundos / DT))):
		g._physics_process(DT)


## Mid a `u` unidades del gato, quieta (sin que cuente como carrera).
func _mid_a(g: Gatopedro3D, u: float) -> void:
	_jugador.position = g.position + Vector3(u, 0.0, 0.0)
	g._pos_mid_prev = Vector3(INF, 0.0, 0.0)


func _bandas() -> void:
	_ok("1 bandas: 0-20 curiosidad · 21-40 alerta · 41-65 defensa · 66-85 huida · 86-100 pánico",
		[F.banda_de(0), F.banda_de(20), F.banda_de(21), F.banda_de(40), F.banda_de(41), F.banda_de(65), F.banda_de(66), F.banda_de(85), F.banda_de(86), F.banda_de(100)] == [0, 0, 1, 1, 2, 2, 3, 3, 4, 4])
	for caso in [[0.0, "alerta", false], [30.0, "alerta", true], [55.0, "alerta", true], [75.0, "huye", true], [95.0, "huye", true]]:
		var g: Gatopedro3D = _escena(Vector2i(6, 6))
		_mid_a(g, 3.5)
		g.miedo = float(caso[0])
		var d0: float = g.position.distance_to(_jugador.position)
		_avanzar(g, 1.0)
		var se_aleja: bool = g.position.distance_to(_jugador.position) > d0 + 0.3
		_ok("1 miedo %d -> %s%s" % [int(caso[0]), caso[1], " y se aleja" if caso[2] else " sin apartarse"], g.estado == String(caso[1]) and se_aleja == bool(caso[2]), "%s, %.2f -> %.2f u" % [g.estado, d0, g.position.distance_to(_jugador.position)])


func _sumas() -> void:
	var g: Gatopedro3D = _escena(Vector2i(6, 6))
	_mid_a(g, 4.0)
	_avanzar(g, 1.0)
	_ok("2 detectar a Mid suma +10 una sola vez por encuentro", absf(g.miedo - 10.0) < 0.5, "%.1f" % g.miedo)
	_ok("2 la misma clave no vuelve a sumar", not g.necesidades.sumar_miedo("detectar_mid", "mid"))
	g.necesidades.miedo = 0.0
	g.necesidades.sumar_miedo("llama_pequena", "fuego:a")
	g.necesidades.sumar_miedo("llama_pequena", "fuego:a")
	_ok("2 un fuego suma +30 una vez", absf(g.miedo - 30.0) < 0.01, "%.1f" % g.miedo)
	g.necesidades.sumar_miedo("llama_pequena", "fuego:b")
	_ok("2 otro fuego vuelve a sumar", absf(g.miedo - 60.0) < 0.01, "%.1f" % g.miedo)
	g = _escena(Vector2i(6, 6))
	g.tocar_sal()
	g.tocar_sal()
	_ok("2 la sal suma +35 una vez", absf(g.miedo - 35.0) < 0.01, "%.1f" % g.miedo)
	g = _escena(Vector2i(6, 6))
	g._al_glifo(true)
	_ok("2 un glifo de Mid fuera de su vista no suma", g.miedo < 0.01)
	_mid_a(g, 4.0)
	g._al_glifo(true)
	g._al_glifo(true)
	_ok("2 un glifo a la vista suma +10 una vez", absf(g.miedo - 10.0) < 0.01, "%.1f" % g.miedo)
	g = _escena(Vector2i(6, 6))
	_mid_a(g, 5.0)
	for i in range(30):
		_jugador.position.x -= 3.0 * DT
		g._physics_process(DT)
	_ok("2 acercarse corriendo suma +15 (con el +10 de verla: 25)", absf(g.miedo - 25.0) < 1.0, "%.1f" % g.miedo)


func _decaimiento() -> void:
	# A salvo pero no escondido: se ve la sala entera, Mid a más de DIST_AMENAZA y menos de lo que ve.
	var g: Gatopedro3D = _escena(Vector2i(6, 6))
	g.necesidades.miedo = 60.0
	g.necesidades.tick(2.0, true, false)
	_ok("3 a salvo baja 5/s", absf(g.miedo - 50.0) < 0.01, "%.1f" % g.miedo)
	g.necesidades.tick(2.0, true, true)
	_ok("3 escondido baja 12/s (no se suman)", absf(g.miedo - 26.0) < 0.01, "%.1f" % g.miedo)
	g = _escena(Vector2i(3, 3), Vector2i(12, 12))
	for c in [Vector2i(7, 7), Vector2i(8, 7), Vector2i(7, 8), Vector2i(6, 8), Vector2i(8, 6)]:
		Terreno3D.bloquear_celda(c)          # un muro en medio: escondido
	g.miedo = 80.0
	_avanzar(g, 1.0)
	_ok("3 en juego, sin ver a Mid y lejos: 12/s", absf(g.miedo - 68.0) < 0.5, "%.1f" % g.miedo)
	g = _escena(Vector2i(3, 6), Vector2i(12, 12))
	_mid_a(g, 3.0)
	g.miedo = 30.0
	g.quieto = false
	var antes: float = g.miedo
	g._physics_process(DT)
	_ok("3 con Mid cerca y a la vista no baja", g.miedo >= antes, "%.1f -> %.1f" % [antes, g.miedo])


func _interrupciones() -> void:
	var a := GatipedroArbitro.new()
	var limpiadas: Array = []
	var limpiar := func(n: String) -> void: limpiadas.append(n)
	_ok("4 las prioridades van de 100 (captura) a 10 (sueño)", [F.prioridad("captura"), F.prioridad("fuego"), F.prioridad("sal"), F.prioridad("susto"), F.prioridad("pesadilla"), F.prioridad("huida"), F.prioridad("estornudo"), F.prioridad("lenguetazo"), F.prioridad("goteo"), F.prioridad("alimentacion"), F.prioridad("ronroneo"), F.prioridad("sueno")] == [100, 95, 90, 85, 80, 75, 65, 60, 50, 30, 20, 10])
	a.pedir("goteo", Callable(), limpiar.bind("goteo"))
	_ok("4 una de menor prioridad no corta", not a.pedir("ronroneo") and a.actual == "goteo" and limpiadas.is_empty())
	_ok("4 una de igual prioridad tampoco", not a.pedir("goteo") and limpiadas.is_empty())
	_ok("4 una mayor sí, y se llama a la limpieza de la anterior", a.pedir("huida") and a.actual == "huida" and limpiadas == ["goteo"], str(limpiadas))
	var g: Gatopedro3D = _escena(Vector2i(6, 6))
	g.hambre = 5.0
	_avanzar(g, 0.5)
	_ok("4 saciado y a salvo: ronronea", g.arbitro.actual == "ronroneo" and g.actuacion.secuencia == "ronroneo", g.arbitro.actual)
	g.tocar_sal()
	_ok("4 la sal corta el ronroneo (su clip y su sonido)", g.arbitro.actual == "sal" and g.actuacion.secuencia == "sal" and g._ronroneo == null)
	_ok("4 la sal entra en la pose 03 (fotograma 13)", g.actuacion.fotograma == 13 and int(g.actuacion.pose()["n"]) == 3, "f %d" % g.actuacion.fotograma)


func _salto() -> void:
	var g: Gatopedro3D = _escena(Vector2i(6, 6))
	g.arbitro.pedir("susto", g._iniciar_susto, g._limpiar.bind("susto"))
	_avanzar(g, 15.0 / 30.0)
	_ok("5 en el salto (fotograma 13-23) está en el aire", g.arbitro.en_salto, "f %d" % g.actuacion.fotograma)
	g.golpe(Hechizo.construir(load("res://nucleo/fire_rune.tres"), {}), Vector3.ZERO)
	_ok("5 un impacto de fuego (95) en el aire se aplaza", g.arbitro.actual == "susto" and g.arbitro.aplazada() == "fuego", "%s / %s" % [g.arbitro.actual, g.arbitro.aplazada()])
	_ok("5 y en el aire no se captura", not g.puede_capturarse())
	_avanzar(g, 1.0)           # el golpe para su reloj un momento (parada de impacto e interrupción): aterriza algo más tarde
	_ok("5 al aterrizar (fotograma 24) entra lo aplazado", g.arbitro.actual == "fuego" and not g.arbitro.en_salto and g.estado == "huye", "%s, %s" % [g.arbitro.actual, g.estado])
	# El susto de verdad: una llama pequeña que aparece cerca.
	g = _escena(Vector2i(6, 6))
	var zona: Array = [Vector2i(7, 6)]
	g.necesidades.miedo = 0.0
	Terreno3D.estados.mantener(zona[0], EstadosSuelo3D.QUEMADA)
	Combate3D.olvidar_fuego()
	_avanzar(g, 0.2)
	_ok("5 el suelo ya quemado no es una llama nueva: no asusta", g.arbitro.actual != "susto", g.arbitro.actual)
	var barril := Reactivo3D.new()
	_mundo.add_child(barril)
	barril.add_to_group(Reactivo3D.GRUPO_REACTIVO)
	barril.global_position = _suelo(Vector2i(7, 6))
	barril.estado = Reactivo3D.EstadoObj.ARDIENDO
	Combate3D.olvidar_fuego()
	g._physics_process(DT)
	_ok("5 llama pequeña y repentina cerca: susto con salto (+30)", g.arbitro.actual == "susto" and g.miedo > 25.0, "%s, miedo %.1f" % [g.arbitro.actual, g.miedo])


func _sueno() -> void:
	var g: Gatopedro3D = _escena(Vector2i(6, 6))
	g.hambre = 5.0
	g.somnolencia = 68.0
	_avanzar(g, 1.5)
	_ok("6 ronronea, le sube el sueño y acaba dormido de pie", g.arbitro.actual == "sueno" and g.estado == "duerme" and g.actuacion.secuencia == "dormido", "%s, somnolencia %.1f" % [g.arbitro.actual, g.somnolencia])
	_avanzar(g, 4.0)
	_ok("6 dormido repite el tramo 61-90", g.actuacion.fotograma >= 61 and g.actuacion.fotograma <= 90, "f %d" % g.actuacion.fotograma)


func _dormido() -> Gatopedro3D:
	var g: Gatopedro3D = _escena(Vector2i(6, 6))
	g.somnolencia = 80.0
	_avanzar(g, 0.1)
	return g


func _ruido() -> void:
	var g: Gatopedro3D = _dormido()
	_ok("7 con sueño y sin amenaza se duerme", g.esta_dormido())
	_mid_a(g, 2.8)
	for i in range(60):
		_jugador.position.z += (0.6 if i < 30 else -0.6) * DT       # andando
		g._physics_process(DT)
	_ok("7 Mid andando cerca: mueve una oreja y sigue dormido", g.esta_dormido() and g.orejas_movidas >= 1, "orejas %d" % g.orejas_movidas)
	g.oir(g.position + Vector3(8.0, 0.0, 0.0), 9.0)
	_ok("7 un ruido lejano (leve) no lo despierta", g.esta_dormido())
	g.oir(g.position + Vector3(2.0, 0.0, 0.0), 9.0)
	_ok("7 un ruido intenso lo despierta: clip Despertar y alerta", not g.esta_dormido() and g.arbitro.actual == "despertar" and g.miedo >= F.MIEDO_AL_DESPERTAR, "%s, miedo %.1f" % [g.arbitro.actual, g.miedo])
	g = _dormido()
	_mid_a(g, 4.0)
	g._physics_process(DT)
	_jugador.position.x -= 3.0 * DT
	g._physics_process(DT)
	_ok("7 Mid corriendo cerca lo despierta", not g.esta_dormido())


func _captura() -> void:
	var g: Gatopedro3D = _dormido()
	_mid_a(g, 1.6)
	g._physics_process(DT)
	_ok("8 dormido y a un paso: aviso «Atrapar»", g.puede_capturarse() and g.accion_pista() == "Atrapar")
	var oro: Array = []
	g.capturado.connect(func() -> void: oro.append(1))
	_ok("8 se captura", g.capturar() and g.muerto and oro.size() == 1 and not g.is_in_group("combate3d") and Flags.i().tiene(Gatopedro3D.FLAG_CAPTURADO))
	_ok("8 con el clip Capturado", g.actuacion.secuencia == "capturado")
	_ok("8 no se captura dos veces", not g.capturar())
	_avanzar(g, 1.1)
	_ok("8 y desaparece tras los 30 fotogramas", g.is_queued_for_deletion())
	g = _escena(Vector2i(6, 6))
	_mid_a(g, 1.6)
	g._physics_process(DT)
	_ok("8 despierto y con salida NO se puede capturar", not g.puede_capturarse() and not g.capturar() and g.accion_pista() == "")


## Cada pose entra en su fotograma de la ficha (±1), a 60 y a 30 pasos por segundo.
func _fotogramas() -> void:
	for paso in [1.0 / 60.0, 1.0 / 30.0]:
		for nombre in F.SECUENCIAS:
			var a := GatipedroActuacion.new(null)
			var entradas: Array = []
			var fin: Array = []
			var reloj: Array = [0]
			a.pose_iniciada.connect(func(_s: String, p: Dictionary) -> void: entradas.append([int(p["ini"]), int(floor(float(reloj[0]) * paso * 30.0 + 0.0001)) + 1]))
			a.secuencia_terminada.connect(func(_s: String) -> void: fin.append(float(reloj[0]) * paso * 30.0))
			a.reproducir(nombre, 1, false)
			var total: int = int(F.secuencia(nombre)["total"])
			for i in range(int(ceil(float(total) / 30.0 / paso)) + 4):
				reloj[0] += 1
				a.avanzar(paso)
			var bien: bool = entradas.size() == (F.secuencia(nombre)["poses"] as Array).size()
			for e in entradas:
				bien = bien and absi(int(e[0]) - int(e[1])) <= 1
			bien = bien and fin.size() == 1 and absf(float(fin[0]) - float(total)) <= 1.01
			_ok("9 %s (%d pasos/s): cada pose en su fotograma ±1 y dura %d" % [nombre, int(round(1.0 / paso)), total], bien, "" if bien else "%s fin %s" % [str(entradas), str(fin)])
	var b := GatipedroActuacion.new(null)
	b.reproducir("ronroneo")
	for i in range(200):
		b.avanzar(1.0 / 30.0)
	_ok("9 el bucle se repite hasta que se le pide salir", b.activa() and b.fotograma >= 37)
	b.salir()
	for i in range(80):
		b.avanzar(1.0 / 30.0)
	_ok("9 y al salir acaba", not b.activa())


func _marcha() -> void:
	var g: Gatopedro3D = _escena(Vector2i(6, 6))
	var x: Array = []
	for i in range(96):
		x.append(g.position.x)
		g._physics_process(1.0 / 30.0)
	var pasos: Array = []
	for i in range(2, 49):
		pasos.append(absf(float(x[i]) - float(x[i - 1])))
	_ok("10 paseo con la marcha de cinco apoyos: avanza a impulsos, no a velocidad constante", pasos.max() > pasos.min() * 2.0 + 0.001, "paso %.4f a %.4f u" % [pasos.min(), pasos.max()])
