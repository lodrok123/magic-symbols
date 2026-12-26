extends SceneTree
## Prueba sin ventana de la sala de Posición (laboratorios/posicion_controlada). Menos de 30 s de prueba; cargar `Hechizo` añade ~24 s.
##   godot --headless --path . --script res://herramientas/prueba_posicion_controlada.gd

const Plan = preload("res://laboratorios/posicion_controlada/plan.gd")
const Mundo = preload("res://laboratorios/posicion_controlada/mundo.gd")
const Busqueda = preload("res://laboratorios/posicion_controlada/busqueda.gd")
const Dibujo = preload("res://laboratorios/posicion_controlada/dibujo.gd")
const RUTA: String = "user://pruebas_posicion/prueba.jsonl"

var fallos: int = 0
var sala: Node3D
var _limpio: Dictionary = {}


func _initialize() -> void:
	_correr.call_deferred()


func _ok(cierto: bool, que: String) -> void:
	if cierto:
		return
	fallos += 1
	if fallos <= 30:
		print("  FALLA: ", que)


func _plan(glifos: Dictionary, elemento: String, casilla: Vector2i, yo: Vector2i = Vector2i.ZERO, letra: String = "D", dir: Vector2i = Vector2i.RIGHT, mundo: Dictionary = {}) -> Dictionary:
	if _limpio.is_empty():
		_limpio = Mundo.nuevo_estado()
	var m: Dictionary = _limpio if mundo.is_empty() else mundo
	m["jugadora"] = yo
	return Plan.calcular(glifos, elemento, casilla, yo, dir, m, Plan.VARIANTES[letra])


func _igual(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	return a.all(func(c: Variant) -> bool: return b.has(c))


func _correr() -> void:
	var t0: int = Time.get_ticks_msec()
	DirAccess.remove_absolute(RUTA)
	sala = (load("res://laboratorios/LabPosicionControlada.tscn") as PackedScene).instantiate()
	root.add_child(sala)
	sala.manual = true
	sala.registro.intento = {}
	sala.registro.ruta = RUTA
	sala.registro.lineas.clear()
	sala.reiniciar()
	await process_frame
	_todas_las_recetas()
	_reglas()
	_toys()
	await process_frame
	_no_se_cobra()
	_carga_que_no_cabe()
	_cuenta_por_reto()
	_retos()
	await _controles()
	sala.registro.cerrar()
	sala.registro.cargar()
	_ok(sala.registro.lineas.size() > 0 and not sala.registro.ultimo("B", "caja").is_empty(), "el registro JSONL no guarda o no se relee")
	sala.alternar_tabla()
	_ok(sala.panel.tabla_visible(), "Tab no enseña la tabla")
	DirAccess.remove_absolute(RUTA)
	sala.queue_free()
	await process_frame
	print("segundos: %.1f de prueba + %.1f de cargar el juego" % [(Time.get_ticks_msec() - t0) / 1000.0, t0 / 1000.0])
	print("FALLOS: %d" % fallos)
	quit(0 if fallos == 0 else 1)


func _recetas(desde: int, quedan: int, hasta_aqui: Dictionary, salida: Array) -> void:
	if desde >= Plan.GLIFOS.size():
		salida.append(hasta_aqui.duplicate())
		return
	for n in quedan + 1:
		if n > 0:
			hasta_aqui[Plan.GLIFOS[desde]] = n
		_recetas(desde + 1, quedan - n, hasta_aqui, salida)
		hasta_aqui.erase(Plan.GLIFOS[desde])


func _todas_las_recetas() -> void:
	var recetas: Array = []
	_recetas(0, Hechizo.MAX_GLIFOS, {}, recetas)
	var marcos: Dictionary = {}
	var buenas: int = 0
	for glifos: Dictionary in recetas:
		var formas: Dictionary = {}
		for g: String in glifos:
			if Sigils.forma_de(g) != "":
				formas[Sigils.forma_de(g)] = true
		for elemento: String in ["agua", "fuego", "tierra"]:
			# Sin Posición la casilla pedida no cuenta: basta una.
			for destino: Vector2i in ([Vector2i(1, 1), Vector2i(0, 0)] if glifos.has("posicion") else [Vector2i(1, 1)]):
				var p: Dictionary = _plan(glifos, elemento, destino)
				var que: String = "%s %s en %s" % [elemento, glifos, destino]
				if formas.size() > 1:
					_ok(not p["vale"] and String(p["motivo"]).begins_with("Una sola forma"), "dos formas sin chocar: " + que)
				if not p["vale"]:
					_ok(String(p["motivo"]) != "" and Dibujo.ordenes(p).is_empty() and Plan.pisables(p).is_empty(), "rechazo que aún dibuja o pisa: " + que)
					continue
				buenas += 1
				var cs: Array = p["casillas"]
				_ok(not cs.is_empty(), "plan sin casillas: " + que)
				_ok(_igual(cs, Dibujo.casillas_dibujadas(p)), "dibujo %s ≠ plan %s: %s" % [Dibujo.casillas_dibujadas(p), cs, que])
				var clave: String = str(cs)
				if not marcos.has(clave):
					marcos[clave] = true
					sala.vista.marcar(p, sala.estado, 0)
					_ok(_igual(cs, sala.vista.marcadas()), "marco %s ≠ plan %s: %s" % [sala.vista.marcadas(), cs, que])
				if p["solido"]:
					_ok(_igual(cs, _cambiadas(p)), "lo que cambia el suelo ≠ plan: " + que)
					_ok(_igual(cs, Plan.pisables(p)) != bool(p["bloquea"]), "pisables ≠ plan: " + que)
				else:
					_ok(Plan.pisables(p).is_empty() and _cambiadas(p).is_empty(), "algo no sólido cambia el suelo: " + que)
				if not glifos.has("posicion") and not glifos.has("suelo"):
					continue
				var en_a: Dictionary = _plan(glifos, elemento, destino, Vector2i.ZERO, "A")
				_ok(not (en_a["vale"] and float(en_a["sube"]) > Mundo.PASO_MAX and Plan.pisables(en_a).has(Vector2i.ZERO)), "en A se puede elevar: " + que)
	print("recetas: %d · planes válidos: %d" % [recetas.size(), buenas])


## Las casillas cuyo suelo o paso cambia al aplicar el plan.
func _cambiadas(p: Dictionary) -> Array:
	if _limpio.is_empty():
		_limpio = Mundo.nuevo_estado()
	var despues: Dictionary = _limpio.duplicate()
	despues["solidos"] = {}
	Mundo.aplicar(despues, p)
	return (despues["solidos"] as Dictionary).keys().filter(func(c: Vector2i) -> bool:
		return Mundo.altura(despues, c) != Mundo.altura(_limpio, c) or Mundo.libre(despues, c) != Mundo.libre(_limpio, c))


func _reglas() -> void:
	for n in [1, 2, 3]:
		for elemento: String in ["agua", "fuego", "tierra"]:
			var p: Dictionary = _plan({"linea_z": n}, elemento, Vector2i.ZERO, Vector2i(0, 2), "A", Vector2i.RIGHT)
			_ok(p["vale"] and (p["casillas"] as Array).size() == n, "muro %d de %s mide %d (%s)" % [n, elemento, (p["casillas"] as Array).size(), p["motivo"]])
	var pilar: Dictionary = {"altura": 1, "posicion": 1}
	for letra: String in ["A", "B", "C", "D"]:
		var v: bool = letra != "A"
		_ok(_plan(pilar, "tierra", Vector2i.ZERO, Vector2i.ZERO, letra)["vale"] == v, "bajo los pies en " + letra)
		_ok(_plan(pilar, "tierra", Vector2i(0, 2), Vector2i.ZERO, letra)["vale"] == (letra != "C"), "radio de un glifo en " + letra)
		_ok(_plan({"altura": 2, "posicion": 1}, "tierra", Vector2i(1, 0), Vector2i.ZERO, letra)["vale"] == (letra == "D"), "Altura 2 en " + letra)
	_ok(_plan({"altura": 1, "posicion": 3}, "tierra", Vector2i(0, 3), Vector2i.ZERO, "C")["vale"], "C: tres Posición dan radio 3")
	_ok(_plan({"altura": 1, "posicion": 2}, "tierra", Vector2i(0, 3), Vector2i.ZERO, "C")["motivo"] == "Fuera del radio", "C: dos Posición no llegan a 3")
	_ok(_plan(pilar, "tierra", Vector2i(-3, -1), Vector2i(-1, -1))["motivo"] == "Sin línea de visión", "el muro no tapa la vista")
	_ok(_plan(pilar, "tierra", Mundo.TECHO, Vector2i(-1, 1))["motivo"] == "Techo bajo", "techo bajo")
	_ok(_plan({"altura": 1, "linea_x": 1}, "tierra", Vector2i(1, 0))["motivo"].begins_with("Una sola forma"), "altura + haz debe chocar")
	_ok((_plan({"rebote": 1}, "fuego", Vector2i(1, 0))["avisos"] as Array).size() > 0, "Rebote sin Flecha sin aviso")
	var m: Dictionary = Mundo.nuevo_estado()
	Mundo.aplicar(m, _plan(pilar, "tierra", Mundo.CAJA_INICIO, Vector2i.ZERO, "A", Vector2i.RIGHT, m))
	_ok(is_equal_approx(Mundo.altura(m, Mundo.CAJA_INICIO), 1.0), "la caja no sube")
	_ok(_plan(pilar, "tierra", Mundo.CAJA_INICIO, Vector2i.ZERO, "A", Vector2i.RIGHT, m)["motivo"] == "No se puede apilar", "se apila")
	var fuego: Dictionary = _plan({"altura": 1, "posicion": 1}, "fuego", Mundo.BRASERO, Vector2i(-3, 0), "A")
	_ok(fuego["vale"] and fuego["enciende"], "la columna de fuego no enciende (%s)" % fuego["motivo"])
	_ok(not _plan({"posicion": 1}, "fuego", Mundo.BRASERO, Vector2i(-3, 0), "A")["enciende"], "una bola baja enciende")


func _toys() -> void:
	var casos: Array = [{}, {"linea_z": 3}, {"linea_x": 1}, {"flecha": 1}, {"altura": 1, "posicion": 1}, {"suelo": 1, "posicion": 1}, {"suelo": 1, "flecha": 1}]
	for elemento: String in ["agua", "fuego", "tierra"]:
		for glifos: Dictionary in casos:
			var p: Dictionary = _plan(glifos, elemento, Vector2i(1, 1), Vector2i(0, 2))
			var padre := Node3D.new()
			root.add_child(padre)
			var nodos: Array = Dibujo.crear(p, padre)
			var pedidas: Array = Dibujo.ordenes(p)
			_ok(p["vale"] and nodos.size() == pedidas.size() and not nodos.is_empty(), "sin toy: %s %s (%s)" % [elemento, glifos, p["motivo"]])
			for i in nodos.size():
				var s: Vector3 = nodos[i].call("semiejes")
				_ok(is_equal_approx(s.x, maxf(pedidas[i]["x"], 0.05)) and is_equal_approx(s.z, maxf(pedidas[i]["z"], 0.05)), "el toy no toma la medida: %s %s" % [elemento, glifos])
			padre.queue_free()


func _no_se_cobra() -> void:
	sala.elegir_variante("A")
	sala.glifos = {"altura": 1, "posicion": 1}
	sala.elemento = "tierra"
	_ok(not sala.lanzar(Vector2i.ZERO) and is_equal_approx(sala.tinta, 100.0) and sala.efectos.is_empty(), "se cobra un lanzamiento rechazado")
	_ok(int(sala.registro.intento["rechazos"].get("Aquí no vale bajo tus pies", 0)) == 1, "el rechazo no se anota")
	_ok(sala.lanzar(Vector2i(1, 0)) and sala.tinta < 100.0, "no cobra al lanzar")


## Durante la carga alguien se pone donde iba el muro: no sale, no cuenta y devuelve la tinta.
func _carga_que_no_cabe() -> void:
	sala.elegir_variante("B")
	sala.glifos = {"linea_z": 1, "retardo": 1}
	sala.elemento = "tierra"
	_ok(sala.lanzar(Vector2i(1, 0)) and sala.tinta < 100.0, "el muro con carga no se lanza")
	_ok(sala.andar(Vector2i.RIGHT), "no puede andar durante la carga")
	_tiempo(1.3)
	_ok(sala.efectos.is_empty() and (sala.estado["solidos"] as Dictionary).is_empty(), "el muro sale encima de la jugadora")
	_ok(sala.tinta > 99.9 and int(sala.registro.intento["lanzamientos"]) == 0, "no devuelve la tinta del muro que no cupo")


## Cada reto se anota con lo suyo, no con lo acumulado; el reloj no corre antes de la primera acción.
func _cuenta_por_reto() -> void:
	var r: Variant = load("res://laboratorios/posicion_controlada/registro.gd").new()
	r.ruta = RUTA
	r.abrir("B")
	r.pasa(9.0)
	r.empezar()
	r.pasa(10.0)
	r.lanzamiento(20.0)
	r.rechazo("x")
	r.resuelto("caja", "uno")
	r.pasa(5.0)
	r.lanzamiento(7.0)
	r.resuelto("subir", "dos")
	var a: Dictionary = r.ultimo("B", "caja")
	var b: Dictionary = r.ultimo("B", "subir")
	_ok(is_equal_approx(a["segundos"], 10.0) and a["lanzamientos"] == 1 and a["rechazos"] == {"x": 1}, "primer reto mal contado: %s" % a)
	_ok(is_equal_approx(b["segundos"], 5.0) and b["lanzamientos"] == 1 and is_equal_approx(b["tinta"], 7.0) and (b["rechazos"] as Dictionary).is_empty(), "segundo reto mal contado: %s" % b)


func _tecla(k: Key, baja: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = baja
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await process_frame


## Teclas de verdad, por el mismo camino que al jugar: variante, mantener, mover el marco, cancelar, soltar, andar y tabla.
func _controles() -> void:
	await _tecla(KEY_F1, true)
	await _tecla(KEY_F2, true)
	_ok(sala.variante == "B", "F2 no elige la variante B")
	sala.glifos = {"altura": 1, "posicion": 1}
	await _tecla(KEY_3, true)
	await _tecla(KEY_SPACE, true)
	await _tecla(KEY_UP, true)
	_ok(sala.apuntando == "tecla" and sala.cursor == Vector2i(0, -1) and sala.efectos.is_empty(), "mantener Espacio y flecha no mueve el marco")
	await _tecla(KEY_ESCAPE, true)
	await _tecla(KEY_SPACE, false)
	_ok(sala.efectos.is_empty() and is_equal_approx(sala.tinta, 100.0), "Esc no cancela")
	await _tecla(KEY_SPACE, true)
	await _tecla(KEY_SPACE, false)
	_ok(sala.efectos.size() == 1 and is_equal_approx(Mundo.altura(sala.estado, Vector2i.ZERO), 1.0), "soltar Espacio no levanta el pilar bajo los pies")
	await _tecla(KEY_R, true)
	await _tecla(KEY_D, true)
	await _tecla(KEY_D, false)
	_ok(sala.estado["jugadora"] == Vector2i(1, 0), "D no anda")
	await _tecla(KEY_TAB, true)
	_ok(sala.panel.tabla_visible(), "Tab no abre la tabla")
	await _tecla(KEY_TAB, true)
	_ok(not sala.panel.tabla_visible(), "Tab no cierra la tabla")


## Los recorridos de la búsqueda se repiten en la sala de verdad, con su tiempo y su tinta.
func _retos() -> void:
	for letra: String in ["A", "B", "C", "D"]:
		var retos: Dictionary = Busqueda.retos(letra)
		var resumen: PackedStringArray = []
		for reto: String in ["subir", "caja", "brasero"]:
			resumen.append("%s=%s" % [reto, "sí" if retos[reto]["se_puede"] else "no"])
			_ok(retos[reto]["se_puede"] == (letra != "A" or reto == "brasero"), "reto %s en %s no es lo documentado" % [reto, letra])
			if not retos[reto]["se_puede"]:
				continue
			sala.elegir_variante(letra)
			for paso: Dictionary in retos[reto]["pasos"]:
				_paso(paso)
			_ok(sala.hechos.has(reto), "%s: el recorrido de %s no lo resuelve en la sala (%s)" % [letra, reto, retos[reto]["pasos"]])
		print("%s: %s" % [letra, " ".join(resumen)])


func _tiempo(s: float) -> void:
	for i in int(ceil(s / 0.05)):
		sala.avanzar(0.05)


func _paso(paso: Dictionary) -> void:
	if paso.has("andar"):
		_ok(sala.andar(paso["andar"]), "no puede andar en el recorrido")
		_tiempo(0.2)
	elif paso.has("esperar"):
		_tiempo(15.0)
	else:
		sala.glifos = (paso["lanzar"] as Dictionary).duplicate()
		sala.elemento = paso["elemento"]
		sala.mirada = Mundo.DIRS.find(paso["dir"])
		_ok(sala.lanzar(paso["casilla"]), "lanzamiento rechazado en el recorrido: %s" % paso)
		_tiempo(0.4)
