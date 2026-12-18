extends SceneTree
## Pruebas de Flotador3D (11.6) y del enchufe de AguaSim3D al Lanzador (11.3), sin ventana. Lo escribe el Juego.
##   godot --headless --path . --script res://herramientas/prueba_flotador.gd
## Termina con «FALLOS: n».

class MundoFalso extends Node3D:
	const S: float = 2.3
	const ALTO: float = 2.3 * 0.45
	const ALTO_AGUA: float = 2.3 * 0.45 * 0.6
	var _lado: int = 6
	var _helada: Dictionary = {}
	var _bloqueadas: Dictionary = {}
	var mapa: PackedStringArray = ["######", "#....#", "~~~~~~", "~~~~~~", "#....#", "######"]
	func _letra(c: Vector2i) -> String:
		return String(mapa[c.y][c.x])

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _suelo_plano(raiz: Node, ancho: float, y: float) -> void:
	var cuerpo := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(ancho, 1.0, ancho)
	col.shape = f
	cuerpo.add_child(col)
	raiz.add_child(cuerpo)
	cuerpo.global_position = Vector3(ancho * 0.5, y - 0.5, ancho * 0.5)


func _esperar(seg: float) -> void:
	for _i in range(int(seg * 60.0)):
		await physics_frame


func _initialize() -> void:
	await process_frame
	await _flota_en_hoyo()
	await _corriente()
	await _en_seco()
	await _lanzador()
	await _densidades()
	await _ondas_lo_mecen()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## Un hoyo de 4 × 4 casillas con 0,6 u de agua: el tronco cae, se asienta y flota a ~0,08 por debajo de la superficie.
func _flota_en_hoyo() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var a := AguaSim3D.new()
	a.configurar(4, 4, 3, 2.3, func(_c): return 0.0, func(_c): return false)
	for y in range(4):
		for x in range(4):
			a.llenar_casilla(Vector2i(x, y), 0.6)
	_suelo_plano(raiz, 9.2, 0.0)
	var f := Flotador3D.new()
	f.agua = a
	raiz.add_child(f)
	f.global_position = Vector3(4.6, 1.8, 4.6)
	var t0: int = Time.get_ticks_usec()
	var n: int = 0
	var minimo: float = INF
	for _i in range(60 * 8):
		await physics_frame
		a.paso(1.0 / 60.0)
		n += 1
		if _i > 60 * 2:
			minimo = minf(minimo, f.global_position.y)
	var y_f: float = f.global_position.y
	var inclin: float = f.global_transform.basis.y.dot(Vector3.UP)
	_ok("1 flota (3-4 sondas en el agua)", f.flota(), "hundidas %d" % f.hundidas)
	_ok("1 la altura es la de la superficie menos ~0,08", absf(y_f - (0.6 - 0.082)) < 0.05, "y %.3f (esperado %.3f)" % [y_f, 0.6 - 0.082])
	_ok("1 no se hunde ni sale despedido", minimo > 0.3 and y_f < 0.7, "mínimo tras el rebote %.3f" % minimo)
	_ok("1 queda derecho", inclin > 0.99, "up·Y %.4f" % inclin)
	var v: float = f.linear_velocity.length()
	_ok("1 se calma", v < 0.05, "|v| %.3f" % v)
	# Sube el nivel del agua: el tronco sube con ella (no está clavado).
	for y in range(4):
		for x in range(4):
			a.llenar_casilla(Vector2i(x, y), 1.0)
	for _i in range(60 * 4):
		await physics_frame
		a.paso(1.0 / 60.0)
	_ok("2 sube con el agua", absf(f.global_position.y - (1.0 - 0.082)) < 0.07, "y %.3f (esperado %.3f)" % [f.global_position.y, 1.0 - 0.082])
	raiz.queue_free()


## Un canal de 6 casillas con manantial a la izquierda y salida a nivel fijo a la derecha: la corriente lo arrastra.
func _corriente() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var a := AguaSim3D.new()
	a.configurar(6, 1, 3, 2.3, func(_c): return 0.0, func(_c): return false)
	a.fuente_en(Vector2i(0, 0), 2.0)
	a.fijar_nivel(Vector2i(5, 0), 0.3)
	for _i in range(60 * 20):
		a.paso(1.0 / 60.0)
	_suelo_plano(raiz, 14.0, 0.0)
	var f := Flotador3D.new()
	f.agua = a
	raiz.add_child(f)
	f.global_position = Vector3(2.0 * 2.3 + 1.1, 1.0, 1.15)
	var x0: float = f.global_position.x
	for _i in range(60 * 5):
		await physics_frame
		a.paso(1.0 / 60.0)
	_ok("3 la corriente lo arrastra", f.global_position.x - x0 > 0.8, "x %.2f -> %.2f" % [x0, f.global_position.x])
	raiz.queue_free()


## En seco no flota: cae y se queda en el suelo con 0 sondas en el agua.
func _en_seco() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var a := AguaSim3D.new()
	a.configurar(4, 4, 3, 2.3, func(_c): return 0.0, func(_c): return false)
	_suelo_plano(raiz, 9.2, 0.0)
	var f := Flotador3D.new()
	f.agua = a
	raiz.add_child(f)
	f.global_position = Vector3(4.6, 1.5, 4.6)
	await _esperar(3.0)
	_ok("4 en seco no flota y apoya en el suelo", f.hundidas == 0 and f.global_position.y < 0.3, "y %.3f hundidas %d" % [f.global_position.y, f.hundidas])
	raiz.queue_free()


## 3/12/2026 (flotación IWS): la DENSIDAD manda lo que se hunde. Hoyo de 4 × 4 con 1,2 u de agua; caja, tronco y piedra sin vaivén.
## La caja (0,45) flota más alta que el tronco (0,7) y la piedra (2,6) baja hasta el fondo, sin contar como «flota».
func _densidades() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var a := AguaSim3D.new()
	a.configurar(4, 4, 3, 2.3, func(_c): return 0.0, func(_c): return false)
	for y in range(4):
		for x in range(4):
			a.llenar_casilla(Vector2i(x, y), 1.2)
	_suelo_plano(raiz, 9.2, 0.0)
	var cosas: Dictionary = {}
	var sitio: Dictionary = {"caja": Vector3(2.0, 2.2, 2.0), "tronco": Vector3(6.0, 2.2, 3.0), "piedra": Vector3(4.6, 2.2, 7.0)}
	for tipo in sitio:
		var f := Flotador3D.crear(tipo)
		f.vaiven = 0.0
		f.agua = a
		raiz.add_child(f)
		f.global_position = sitio[tipo]
		cosas[tipo] = f
	var piedra_min_v: float = 0.0
	for _i in range(60 * 8):
		await physics_frame
		a.paso(1.0 / 60.0)
		piedra_min_v = minf(piedra_min_v, (cosas["piedra"] as Flotador3D).linear_velocity.y)
	var caja: Flotador3D = cosas["caja"]
	var tronco: Flotador3D = cosas["tronco"]
	var piedra: Flotador3D = cosas["piedra"]
	_ok("6 la caja flota con ~0,45 de su alto bajo el agua", absf(caja.columna_media - 0.45) < 0.06 and caja.flota(), "columna %.3f" % caja.columna_media)
	_ok("6 el tronco con ~0,7 (como antes)", absf(tronco.columna_media - 0.7) < 0.06 and tronco.flota(), "columna %.3f" % tronco.columna_media)
	var asoma_caja: float = caja.global_position.y + caja.tamano.y * 0.5 - 1.2
	var asoma_tronco: float = tronco.global_position.y + tronco.tamano.y * 0.5 - 1.2
	_ok("6 la caja asoma más que el tronco", asoma_caja > asoma_tronco + 0.2, "asoma caja %.3f · tronco %.3f u" % [asoma_caja, asoma_tronco])
	_ok("7 la piedra se hunde hasta el fondo", piedra.global_position.y < piedra.tamano.y * 0.5 + 0.05 and not piedra.flota(), "y %.3f hundidas %d" % [piedra.global_position.y, piedra.hundidas])
	_ok("7 el agua la frena (baja más despacio que en caída libre a 1,2 u: 4,9 u/s)", piedra_min_v > -4.0, "vel. mín. %.2f u/s" % piedra_min_v)
	var agua_runa := preload("res://nucleo/water_rune.tres")
	var fuego_runa := preload("res://nucleo/fire_rune.tres")
	var masa_inicial := tronco.mass
	var calado_inicial := tronco.columna_media
	_ok("F01 previsión sin consumir agua", tronco.spell_reacts(agua_runa) and not tronco.spell_reacts(fuego_runa) and tronco.muestra.humedad == 0)
	for i in range(3):
		tronco.on_spell_hit(agua_runa)
	_ok("F02 límite de absorción", not tronco.spell_reacts(agua_runa) and is_equal_approx(tronco.mass, masa_inicial * 1.35) and is_equal_approx(tronco.densidad, 0.945))
	for i in range(240):
		await physics_frame
		a.paso(1.0 / 60.0)
	_ok("F03 aumenta el calado real", tronco.flota() and tronco.columna_media > calado_inicial + 0.12, str(tronco.columna_media))
	caja.on_spell_hit(agua_runa)
	_ok("F04 caja hueca independiente", is_equal_approx(caja.densidad, 0.45 * 1.175) and piedra.muestra.humedad == 0)
	tronco.on_spell_hit(fuego_runa)
	tronco.on_spell_hit(fuego_runa)
	_ok("F05 recuperar tara y densidad", is_equal_approx(tronco.mass, masa_inicial) and is_equal_approx(tronco.densidad, 0.7) and not tronco.spell_reacts(fuego_runa))
	raiz.queue_free()


## 3/12/2026: una onda que pasa (eco en CPU de AguaOndas3D) mece el tronco; sin onda se queda quieto (vaivén 0).
func _ondas_lo_mecen() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var ondas := AguaOndas3D.new()
	raiz.add_child(ondas)
	var a := AguaSim3D.new()
	a.configurar(6, 6, 3, 2.3, func(_c): return 0.0, func(_c): return false)
	for y in range(6):
		for x in range(6):
			a.llenar_casilla(Vector2i(x, y), 0.8)
	_suelo_plano(raiz, 13.8, 0.0)
	var f := Flotador3D.crear("tronco")
	f.vaiven = 0.0
	f.salpica = false
	f.agua = a
	raiz.add_child(f)
	f.global_position = Vector3(6.9, 1.2, 6.9)
	for _i in range(60 * 6):
		await physics_frame
		a.paso(1.0 / 60.0)
	var quieto: float = 0.0
	var y0: float = f.global_position.y
	for _i in range(60 * 2):
		await physics_frame
		a.paso(1.0 / 60.0)
		quieto = maxf(quieto, absf(f.global_position.y - y0))
	ondas.impulso(Vector3(6.9 - 3.0, 0.8, 6.9), 0.2, 0.9)
	var meneo: float = 0.0
	var eco_max: float = 0.0
	for _i in range(60 * 3):
		await physics_frame
		a.paso(1.0 / 60.0)
		meneo = maxf(meneo, absf(f.global_position.y - y0))
		eco_max = maxf(eco_max, absf(AguaOndas3D.altura_eco(f.global_position)))
	_ok("8 sin onda el tronco no se mueve", quieto < 0.005, "Δy máx %.4f" % quieto)
	_ok("8 la onda llega al tronco (eco)", eco_max > 0.02, "eco máx %.3f u" % eco_max)
	_ok("8 y lo mece", meneo > 0.015, "Δy máx %.4f u" % meneo)
	raiz.queue_free()


## Terreno3D.montar_agua_sim con una maqueta falsa: las casillas «~» son agua, el resto no; el borde del río mantiene el nivel.
func _lanzador() -> void:
	var m := MundoFalso.new()
	root.add_child(m)
	Lanzador3D.configurar(m)
	for y in range(6):
		for x in range(6):
			if m.mapa[y][x] == "#":
				m._bloqueadas[Vector2i(x, y)] = true
	var sim: AguaSim3D = Terreno3D.montar_agua_sim()
	_ok("5 se crea la simulación", sim != null and Terreno3D.agua_sim == sim)
	var bien: bool = true
	for y in range(6):
		for x in range(6):
			var c := Vector2i(x, y)
			bien = bien and (Terreno3D.es_agua(c) == (m.mapa[y][x] == "~"))
	_ok("5 es_agua coincide con las letras «~» al empezar", bien)
	var mal: Array = []
	for _i in range(60 * 10):
		sim.paso(1.0 / 60.0)
	for y in range(6):
		for x in range(6):
			var c := Vector2i(x, y)
			if Terreno3D.es_agua(c) != (m.mapa[y][x] == "~"):
				mal.append(c)
	_ok("5 tras 10 s el río sigue donde estaba (nivel fijo en el borde, paredes en la orilla)", mal.is_empty(), "distintas: %s" % [mal])
	_ok("5 se nada en el río", sim.se_nada_en(Vector2i(2, 2)), "prof %.2f" % sim.profundidad_casilla(Vector2i(2, 2)))
	Terreno3D.poner_helada(Vector2i(2, 2), true)
	_ok("5 una casilla helada del mundo no es agua", not Terreno3D.es_agua(Vector2i(2, 2)))
	Terreno3D.agua_sim = null
	_ok("5 sin simulación vuelve a la letra", Terreno3D.es_agua(Vector2i(0, 2)))
	m.queue_free()
