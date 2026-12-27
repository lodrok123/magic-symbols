extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · La puerta de Las terrazas secas (GondTerrazas) en el murete del oeste de Gondemunde: ¿a quién responde la E, se entra, se sale y se vuelve al mismo sitio?
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_puerta_terrazas.gd
const PUERTA := Vector2i(3, 22)          # delante del portillo; la salida está detrás (3,23)
const CARBONERA := Vector2i(3, 21)
const RELLANO := Vector2i(4, 21)


func _escenario() -> void:
	await cargar("res://escenas/PruebaRuinas01.tscn", false)
	await avanzar(60)
	_ok("Las terrazas es subnivel de Gondemunde y tiene nombre", String(Niveles.SUBNIVELES.get("GondTerrazas", "")) == "Ruinas_01" and Niveles.nombre_visible("GondTerrazas") == "Las terrazas secas", Niveles.nombre_visible("GondTerrazas"))
	_ok("la casilla de la puerta se pisa", not Terreno3D.bloqueada(PUERTA))
	# Andando de verdad desde el rellano de la carbonera hasta el portillo.
	colocar_jugador(RELLANO)
	await avanzar(10)
	_ok("en el rellano la E es de la carbonera, no de las terrazas", _a_tiro() == ["GondCasas:en_carbonera"] or _a_tiro().is_empty(), str(_a_tiro()))
	await mover_hacia(CARBONERA, 8.0, 0.4)          # primero delante de la puerta de la carbonera: al portillo se va de frente
	await mover_hacia(Vector2i(3, 23), 4.0, 0.4)
	print("  en el portillo ", _en_barrio())
	var d: float = _lejos(PUERTA)
	_ok("andando se llega al portillo", d < 0.9, "a %.2f u" % d)
	_ok("en el portillo la E es solo de las terrazas", _a_tiro() == ["GondTerrazas:desde_gondemunde"], str(_a_tiro()))
	# Delante de la puerta de la carbonera.
	var m: Vector3 = Terreno3D.centro_de(PUERTA, 0.0)
	var cuantos: Dictionary = {"carbonera": 0, "terrazas": 0}
	var solape: Array = []
	for i in range(-12, 13):
		for k in range(-18, 13):
			var p := Vector3(m.x + i * 0.2, jugador.global_position.y, m.z + k * 0.2)
			if not bool(jugador.call("_puede_estar", p)):
				continue
			_a(p)
			var t: Array = _a_tiro()
			cuantos["carbonera"] += int(t.has("GondCasas:en_carbonera"))
			cuantos["terrazas"] += int(t.has("GondTerrazas:desde_gondemunde"))
			if t.size() > 1:
				solape.append(Vector2(p.x - m.x, p.z - m.z))
	_ok("en ningún sitio que se pise responden las dos, y cada una tiene su sitio", solape.is_empty() and cuantos["carbonera"] > 5 and cuantos["terrazas"] > 5, "%d a la vez; %s" % [solape.size(), str(cuantos)])
	colocar_jugador(PUERTA)
	await avanzar(6)
	await _viajar_con_e("GondTerrazas")
	if jugador == null:
		return
	_ok("se aparece en la entrada de Las terrazas", _lejos(Vector2i(9, 29)) < 1.5, str(celda_jugador()))
	await avanzar_s(1.0)
	_tecla(KEY_S, true)          # hacia el sur, la salida se pisa
	var t0: int = Time.get_ticks_msec()
	while not Niveles.en_curso and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	_tecla(KEY_S, false)
	await _esperar("Ruinas_01")
	if jugador == null:
		return
	_ok("al salir se vuelve al portillo", _lejos(PUERTA) < 1.5, str(celda_jugador()))
	await avanzar_s(1.0)
	_ok("y no se vuelve a entrar sin querer", not Niveles.en_curso and String(maqueta.get("nivel")) == "Ruinas_01", String(maqueta.get("nivel")))
	print("  llegada ", _en_barrio())
	await mover_hacia(CARBONERA, 8.0, 0.4)
	print("  luego ", _en_barrio())
	await mover_hacia(RELLANO, 8.0, 0.4)
	_ok("se sale andando del portillo al rellano", _lejos(RELLANO) < 1.2, "a %.2f u" % _lejos(RELLANO))


func _a(p: Vector3) -> void:
	jugador.position = p
	var pj: Node3D = jugador.get("pj") as Node3D
	if pj != null:
		pj.position = p


func _lejos(c: Vector2i) -> float:
	var m: Vector3 = Terreno3D.centro_de(c, jugador.global_position.y)
	return Vector2(jugador.global_position.x - m.x, jugador.global_position.z - m.z).length()


## Dónde está en las cotas del barrio (escenas/gondemunde.gd).
func _en_barrio() -> Vector3:
	return (maqueta.get("estudio") as Node3D).to_local(jugador.global_position)


func _a_tiro() -> Array:
	var r: Array = []
	for s in maqueta.find_children("*", "", true, false):
		if s.has_method("cerca") and s.has_method("usar") and s.get("destino") != null and String(s.get("modo")) == "usar" and bool(s.call("cerca")):
			r.append(String(s.get("destino")))
	return r


func _viajar_con_e(nivel: String) -> void:
	var tecla := InputEventKey.new()
	for e in InputMap.action_get_events("interactuar"):
		if e is InputEventKey:
			tecla = e.duplicate()
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await avanzar(3)
	var suelta: InputEventKey = tecla.duplicate()
	suelta.pressed = false
	Input.parse_input_event(suelta)
	_ok("con la tecla E empieza el viaje", Niveles.en_curso)
	await _esperar(nivel)


func _esperar(nivel: String) -> void:
	var t0: int = Time.get_ticks_msec()
	while Niveles.en_curso and Time.get_ticks_msec() - t0 < 180000:
		await process_frame
	maqueta = current_scene
	jugador = Niveles._jugador(self) as Node3D
	_ok("se llega a %s" % nivel, maqueta != null and String(maqueta.get("nivel")) == nivel and jugador != null, str(maqueta.get("nivel")) if maqueta != null else "sin escena")
	await avanzar(20)
