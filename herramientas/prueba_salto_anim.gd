extends "res://herramientas/escenario_base.gd"
## ANIMACIÓN DEL SALTO (18/12/2026, Pablo: «busca una animación para saltar, intégrala en el bucle»). Sin ventana, sobre el Bosque 02 real, a 30 fps fijos:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_salto_anim.gd
##   1 CLIPS     la jugadora tiene los tres clips de UAL (salto_inicio, salto_aire, salto_caer)
##   2 QUIETA    Espacio: despegue → (aire si dura) → aterrizaje → idle; anota el orden de clips y cuánto dura cada uno
##   3 ANDANDO   saltando mientras anda, al tocar suelo vuelve a andar en ≤ T_ATERRIZAR_ANDANDO + un fotograma

const RUTA_B02: String = "res://escenas/PruebaBosque02.tscn"
const DT: float = 1.0 / 30.0


func _escenario() -> void:
	Misiones.nuevo()
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_B02, true)
	if maqueta == null or jugador == null:
		return
	jugador.set_process(false)
	var pj: Pj3D = jugador.get("pj") as Pj3D
	for rol in ["salto_inicio", "salto_aire", "salto_caer"]:
		_ok("1 la jugadora (%s) tiene el clip «%s»" % [pj.id, rol], pj.duracion(rol) > 0.0, "%.2f s" % pj.duracion(rol))
	await _saltar(false)
	await _saltar(true)
	_teclas(false)
	Input.action_release("saltar")


func _teclas(adel: bool) -> void:
	if adel:
		Input.action_press("mover_adelante")
	else:
		Input.action_release("mover_adelante")


func _saltar(andando: bool) -> void:
	var pj: Pj3D = jugador.get("pj") as Pj3D
	_teclas(false)
	colocar_jugador(Vector2i(21, 16))
	jugador.en_suelo = true
	jugador.vy = 0.0
	for i in 20:
		jugador._process(DT)
		await process_frame
	_teclas(andando)
	for i in 15:
		jugador._process(DT)
		await process_frame
	var tramos: Array = []          # [clip, fotogramas]
	var aire: int = 0
	var tocar: int = -1
	Input.action_press("saltar")
	for f in 60:
		if f == 2:
			Input.action_release("saltar")
		jugador._process(DT)
		await process_frame
		var a: String = pj.animacion_actual
		if tramos.is_empty() or tramos[-1][0] != a:
			tramos.append([a, 1])
		else:
			tramos[-1][1] += 1
		if not jugador.en_suelo:
			aire += 1
		elif aire > 0 and tocar < 0:
			tocar = f
	var orden: PackedStringArray = []
	for t in tramos:
		orden.append("%s×%d" % [t[0], t[1]])
	var nombre: String = "3 andando" if andando else "2 quieta"
	print("  %s: %d fotogramas en el aire; clips: %s" % [nombre, aire, " → ".join(orden)])
	var clips: Array = tramos.map(func(t): return t[0])
	_ok("%s: despega con salto_inicio" % nombre, clips.size() > 0 and clips[0] == "salto_inicio", str(clips))
	_ok("%s: aterriza con salto_caer" % nombre, clips.has("salto_caer"), str(clips))
	var fin: String = "walk" if andando else "idle"
	_ok("%s: acaba en %s" % [nombre, fin], clips[-1] == fin or (andando and String(clips[-1]).begins_with("run")), str(clips))
	if andando:
		var n_caer: int = 0
		for t in tramos:
			if t[0] == "salto_caer":
				n_caer = t[1]
		_ok("3 andando: el aterrizaje dura ≤ %d fotogramas" % (ceili(Jugador3D.T_ATERRIZAR_ANDANDO / DT) + 1), n_caer <= ceili(Jugador3D.T_ATERRIZAR_ANDANDO / DT) + 1, "%d" % n_caer)
