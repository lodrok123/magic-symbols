extends "res://herramientas/escenario_base.gd"
## Carga cada escena real. Pruebas de acciones e impactos; no marca resuelto por script.
## -- --solo=8 permite repetir una sala. -- --estructura no instancia los niveles.
const MANIFIESTO: String = "res://laboratorios/puzles_concepto/conceptos.json"
var numero_actual: int = 0
var control: Node
var comprobaciones: int = 0
var resultados: Array = []


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	comprobaciones += 1
	super._ok(nombre, bien, info)


func _escenario() -> void:
	kit_de_pruebas = false
	var documento: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFIESTO))
	_ok("20 conceptos", documento["conceptos"].size() == 20)
	var solo: int = 0
	var estructura: bool = OS.get_cmdline_user_args().has("--estructura")
	var seleccion: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--solo="): solo = int(a.trim_prefix("--solo="))
		if a.begins_with("--salas="): seleccion = a.trim_prefix("--salas=").split(",")
	for d in documento["conceptos"]:
		var numero: int = int(d["n"])
		if solo > 0 and numero != solo: continue
		if not seleccion.is_empty() and not seleccion.has(str(numero)): continue
		var previos: int = _fallos
		numero_actual = numero
		var nombre: String = String(d["nombre"])
		var texto: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/" + nombre + ".txt")
		var parsed: Dictionary = Puzle3D.parsear(texto)
		_ok(nombre + " formato nativo", (parsed["avisos"] as Array).is_empty(), str(parsed["avisos"]))
		for p in d["extras"]:
			var c: Vector2i = Vector2i(int(p["celda"][0]), int(p["celda"][1]))
			_ok(nombre + " interacción sobre suelo " + String(p["id"]), String(d["filas"][c.y])[c.x] not in ["#", " "])
		var paquete: PackedScene = load("res://escenas/Prueba" + nombre + ".tscn") as PackedScene
		_ok(nombre + " escena cargable", paquete != null)
		if estructura: continue
		await cargar("res://escenas/Prueba" + nombre + ".tscn", false)
		control = maqueta.get_node("Concepto")
		var n: int = 0
		while not bool(control.get("listo")) and n < 180:
			await avanzar(1)
			n += 1
		_ok(nombre + " prototipo listo", bool(control.get("listo")))
		var puzles: Puzle3D = maqueta.get_node("Puzles") as Puzle3D
		_ok(nombre + " montaje sin avisos", puzles.avisos.is_empty(), str(puzles.avisos))
		_ok(nombre + " kit efectivo", Repertoire.kit_de_demo and Lanzador3D.glifos_del_kit("demo") == ["flecha", "haz", "muro", "raido", "suelo"])
		await avanzar_s(1.0)
		_ok(nombre + " no se resuelve sola", not bool(control.get("resuelto")))
		if bool(control.get("listo")): await _funcional(numero)
		resultados.append({"concepto":numero,"fallos":_fallos-previos,"resuelto_en_banco":bool(control.get("resuelto"))})
		maqueta.get_parent().remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
		await avanzar(6)
	var nombre_informe: String = "paso_real7.json" if OS.get_cmdline_user_args().has("--caminar") else "ultimo_resultado.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/puzles_concepto"))    # 27/12/2026: `output/` está fuera de git; en un árbol limpio no existe
	var salida: FileAccess = FileAccess.open("res://output/puzles_concepto/" + nombre_informe, FileAccess.WRITE)
	salida.store_string(JSON.stringify({"comprobaciones":comprobaciones,"fallos":_fallos,"salas":resultados,"limite":"Posiciones de preparación por teletransporte; no certifica el recorrido completo ni la dificultad."}, "\t"))
	print("COMPROBACIONES: ", comprobaciones)
	print("TOTAL DE FALLOS: ", _fallos)


func _tiro(elemento: String, glifos: Array, objetivo: Vector2i, desde: Vector2i, espera: float = 1.0) -> void:
	var salio: bool = false
	if elemento == "tierra" and not glifos.has("flecha"):
		colocar_jugador(desde)
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element(elemento)
		for g in glifos: lanzador.place_sigil(String(g))
		lanzador.cooldown_left[0] = 0.0
		var meta: Vector3 = Terreno3D.centro_de(objetivo, 0.0)
		var hacia: Vector3 = (meta - Terreno3D.centro_de(desde, 0.0)).normalized()
		salio = lanzador.lanzar_pagina_ya(0, meta, hacia)
	else:
		salio = await lanzar_a_celda(elemento, glifos, objetivo, desde)
	_ok("C%d lanzamiento %s %s" % [numero_actual, elemento, str(glifos)], salio)
	await avanzar_s(espera)


func _e(celda: Vector2i) -> void:
	colocar_jugador(celda)
	await avanzar(2)
	var e := InputEventKey.new()
	e.keycode = KEY_E
	e.pressed = true
	Input.parse_input_event(e)
	await avanzar(2)
	e = InputEventKey.new()
	e.keycode = KEY_E
	e.pressed = false
	Input.parse_input_event(e)
	await avanzar(2)


func _funcional(numero: int) -> void:
	match numero:
		1:
			await _tiro("agua", ["flecha"], Vector2i(9,11), Vector2i(9,13))
			await _tiro("fuego", ["linea_x"], Vector2i(11,9), Vector2i(12,9))
			await _tiro("fuego", ["flecha"], Vector2i(4,11), Vector2i(4,13), 4)
			_ok("C1 circuito editado lleva solo el pulso bueno", bool(control.get("resuelto")) and not bool(control.get("fallo")), str(control.get("estado")))
		2:
			await _e(Vector2i(10,11))
			await avanzar_s(8)
			_ok("C2 válvula retira y entrega agua", float(control.get("volumen_trasvasado")) > 20.0)
			colocar_jugador(Vector2i(5,10))
			await avanzar_s(1)
			await _e(Vector2i(10,11))
			await avanzar_s(8)
			colocar_jugador(Vector2i(15,10))
			await avanzar_s(1)
			_ok("C2 ambos fondos secos visitados", bool(control.get("resuelto")), str(control.get("estado")))
		3:
			await _tiro("agua", ["flecha"], Vector2i(6,11), Vector2i(6,13), 5)
			_ok("C3 la cuba puede llenarse por encima de la banda", float(control.nativo("marca").get("profundidad")) > 0.48)
			var intentos: int = 0
			while not bool(control.get("resuelto")) and intentos < 30:
				await _tiro("fuego", ["linea_x"], Vector2i(10,9), Vector2i(7,9), 1.6)
				intentos += 1
			_ok("C3 evaporar permite entrar en la banda", bool(control.get("resuelto")), str(control.nativo("marca").get("profundidad")))
		4:
			await _tiro("fuego", ["flecha"], Vector2i(8,14), Vector2i(8,16))
			_ok("C4 fuego no abre la fuente", not (control.get("estado") as Dictionary).has("llenando"))
			await _tiro("agua", ["flecha"], Vector2i(8,14), Vector2i(8,16), 5)
			_ok("C4 profundidad ahoga el dragón", not bool(control.nativo("dragon_a").get("activa")))
			await _e(Vector2i(14,7))
			await avanzar_s(5)
			colocar_jugador(Vector2i(10,14))
			await avanzar_s(1)
			_ok("C4 inundar, desaguar y volver", bool(control.get("resuelto")))
		5:
			await _tiro("agua", ["flecha"], Vector2i(12,13), Vector2i(12,15), 1.5)
			_ok("C5 agua crea un paso pisable", Terreno3D.plataformas_tierra.has(Vector2i(15,10)))
			await _tiro("fuego", ["linea_x"], Vector2i(12,13), Vector2i(13,13), 1.5)
			_ok("C5 fuego quita el puente y despeja sendero", not Terreno3D.plataformas_tierra.has(Vector2i(15,10)) and bool(control.nativo("zarza").get("abierta")))
			colocar_jugador(Vector2i(5,8))
			await avanzar_s(0.3)
			_ok("C5 sendero abierto lleva al jardín", bool(control.get("resuelto")))
		6:
			await _tiro("tierra", ["linea_z"], Vector2i(7,10), Vector2i(7,13))
			_ok("C6 el muro se materializa", Terreno3D.altura_en(Vector2i(7,10)) >= 1)
			await _tiro("fuego", ["flecha"], Vector2i(15,8), Vector2i(15,7))
			_ok("C6 queda una posición de tiro al otro lado", bool(control.get("resuelto")))
		7:
			await _tiro("tierra", ["suelo", "flecha", "linea_x"], Vector2i(10,9), Vector2i(10,12), 2)
			_ok("C7 suelo crea el acceso al saliente", Terreno3D.plataformas_tierra.has(Vector2i(10,11)))
			await _tiro("agua", ["linea_x","linea_x","linea_x"], Vector2i(12,10), Vector2i(10,10), 1)
			_ok("C7 desde el saliente se activa el puente definitivo", (control.get("plataformas") as Dictionary).has(Vector2i(5,10)), str(control.nativo("riego").get("veces")))
			if OS.get_cmdline_user_args().has("--caminar"):
				await avanzar_s(2.0) # terminar el gesto de lanzamiento antes de medir WASD
				colocar_jugador(Vector2i(5,15))
				_ok("C7 cruce real por el puente nativo de prueba", await mover_hacia(Vector2i(5,8), 12.0, 0.3))
			else: colocar_jugador(Vector2i(5,8))
			await avanzar_s(0.5)
			_ok("C7 salida tras el puente", bool(control.get("resuelto")))
		8:
			await _tiro("agua", ["flecha"], Vector2i(7,10), Vector2i(5,10))
			_ok("C8 una pila no basta", not bool(control.get("resuelto")))
			# 27/12/2026: fuera «C8 una línea demasiado larga desarma el circuito»: el haz mide siempre 4 casillas (Pablo, 18/12), no hay línea demasiado larga.
			await _tiro("agua", ["linea_x", "linea_x"], Vector2i(9,10), Vector2i(6,10), 1.3)
			_ok("C8 línea alcanza las dos sin el desagüe", bool(control.get("resuelto")), str(control.get("estado")))
		9:
			colocar_jugador(Vector2i(6,7))
			await avanzar_s(0.3)
			_ok("C9 primer descansillo no basta", not bool(control.get("resuelto")))
			colocar_jugador(Vector2i(16,12))
			await avanzar_s(0.4)
			_ok("C9 dos descansillos activan salida", bool(control.get("resuelto")))
		10:
			await _tiro("fuego", ["linea_x","linea_x"], Vector2i(17,7), Vector2i(17,9))
			_ok("C10 mecanismo con perseguidor alejado", bool(control.get("resuelto")))
		11:
			colocar_jugador(Vector2i(5,15))
			_ok("C11 se recoge pólvora real", jugador.carga.coger(control.nativo("barril") as Node3D))
			await avanzar_s(1.3)
			colocar_jugador(Vector2i(10,10))
			jugador.mirar_hacia(Vector3.FORWARD)
			(jugador.pj as Pj3D).mirar(Vector3.FORWARD, 1.0)
			await avanzar(2)
			_ok("C11 se deposita la pólvora", jugador.carga.soltar())
			await avanzar_s(1)
			var barril: Node3D = control.nativo("barril") as Node3D
			if barril != null:
				var celda: Vector2i = Terreno3D.celda_de(barril.global_position)
				await _tiro("fuego", ["flecha"], celda, celda + Vector2i(0,2), 4)
			_ok("C11 voladura tras transporte", bool(control.get("resuelto")), str(control.get("estado")))
		12:
			await _empujar("roca", Vector2i.UP, 3)
			colocar_jugador(Vector2i(4,7))
			await avanzar_s(0.4)
			# Retirar hacia el sur antes de llevarla al peso: el chorro vuelve.
			await _empujar("roca", Vector2i.DOWN, 2)
			await _empujar("roca", Vector2i.RIGHT, 10)
			_ok("C12 roca reutilizada después de visitar cámara", bool(control.get("resuelto")))
		13:
			await _empujar("roca", Vector2i.UP, 1)
			# 27/12/2026: tierra sin glifos es una piedra que levita y no pesa (Pablo, 7/12); la tierra que pesa es la de ᛃ suelo.
			# Tierra + suelo crea el suelo en la casilla de DELANTE (misma decisión): se lanza desde la casilla contigua a la placa.
			await _tiro("tierra", ["suelo"], Vector2i(10,12), Vector2i(10,13))
			_ok("C13 tierra pesa y abre la primera reja", bool(control.nativo("pa").get("activo")), str(control.nativo("pa").peso_en_casilla()))
			await _empujar("roca", Vector2i.UP, 4)
			_ok("C13 tierra sustituye y roca abre peso 2", bool(control.get("resuelto")))
		14:
			await _e(Vector2i(5,9))
			await _empujar("roca", Vector2i.RIGHT, 10)
			await _empujar("roca", Vector2i.UP, 3)
			_ok("C14 desagüe permite recuperar el tapón", bool(control.get("resuelto")))
		15:
			await _tiro("agua", ["linea_x"], Vector2i(10,12), Vector2i(9,12))
			await _tiro("fuego", ["linea_x"], Vector2i(10,13), Vector2i(9,13), 1)
			colocar_jugador(Vector2i(4,7))
			await avanzar_s(18)
			_ok("C15 el recorrido largo llega al descansillo preparado", bool(control.get("resuelto")), str(control.get("estado")))
		16:
			await _e(Vector2i(10,7))
			await avanzar_s(2)
			_ok("C16 reliquia cierra regreso y libera agua", bool((control.get("estado") as Dictionary).get("reliquia",false)) and not bool(control.nativo("retorno").get("abierta")))
			await _e(Vector2i(5,13))
			await avanzar_s(2)
			colocar_jugador(Vector2i(10,16))
			await avanzar_s(0.3)
			_ok("C16 desagüe y regreso resuelven", bool(control.get("resuelto")))
		17:
			var baldosa: Node = control.get("piezas")["barro_10_9"]
			_ok("C17 pista oculta de inicio", not bool(baldosa.get("revelada")))
			await _tiro("agua", ["linea_x","linea_x"], Vector2i(10,9), Vector2i(10,11))
			_ok("C17 agua revela la huella", bool(baldosa.get("revelada")))
			var vida_inicial: float = jugador.vida
			for a in control.get("datos")["datos"]["camino"]:
				colocar_jugador(Vector2i(int(a[0]),int(a[1])))
				await avanzar_s(0.12)
			_ok("C17 huellas conducen a salida sin daño", bool(control.get("resuelto")) and jugador.vida >= vida_inicial)
		18:
			await _tiro("fuego", ["raido"], Vector2i(15,9), Vector2i(15,10), 1)
			_ok("C18 pulso produce eco legible", bool(control.get("piezas")["eco_15"].get("revelada")))
			await _e(Vector2i(15,9))
			_ok("C18 E abre la galería correcta", bool(control.get("resuelto")))
		19:
			await _e(Vector2i(6,14))
			await avanzar_s(1)
			_ok("C19 boca equivocada no abre", not bool(control.get("resuelto")))
			await _e(Vector2i(14,14))
			await avanzar_s(1)
			_ok("C19 canal del receptor abre", bool(control.get("resuelto")))
		20:
			colocar_jugador(Vector2i(15,9))
			await avanzar_s(0.5)
			_ok("C20 la jugadora no pesa como el gólem", not (control.get("estado") as Dictionary).has("plazo"))
			var golem: Node3D = control.nativo("guardian") as Node3D
			_ok("C20 guardián montado", golem != null)
			colocar_jugador(Vector2i(15,11))
			var inicio: float = reloj.t
			while not (control.get("estado") as Dictionary).has("plazo") and reloj.t - inicio < 14.0: await avanzar(1)
			_ok("C20 el gólem llega por su IA y abre la reja", (control.get("estado") as Dictionary).has("plazo"))
			colocar_jugador(Vector2i(10,4))
			await avanzar_s(0.3)
			_ok("C20 cruzar dentro de la ventana resuelve", bool(control.get("resuelto")))


func _empujar(id: String, dir: Vector2i, veces: int) -> void:
	var roca: Node = control.nativo(id)
	for i in veces:
		if roca == null: break
		colocar_jugador((roca.get("celda") as Vector2i) - dir)
		await avanzar(2)
		_ok("C%d empujón %s %d" % [numero_actual, str(dir), i + 1], roca.empujar(dir))
		var inicio: float = reloj.t
		while bool(roca.get("moviendo")) and reloj.t - inicio < 3.0: await avanzar(1)
		await avanzar(3)
