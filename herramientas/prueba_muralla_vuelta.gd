extends SceneTree
## 22/12/2026 · Prueba de la VUELTA A LA MURALLA (hito 6, primera mitad): BosqueProto02 al volver del puesto de Leonardo.
##   python turno.py muralla_vuelta 600 -- --fixed-fps 30 --script res://herramientas/prueba_muralla_vuelta.gd
##   python turno.py muralla_ritual 600 -- --fixed-fps 30 --script res://herramientas/prueba_muralla_vuelta.gd -- ritual
## Sin argumento: la partida del Canouro vencido, con grimorio y brazalete (la vuelta de verdad). Con `ritual`: solo el ritual hecho
## (se acaba de abrir el puesto, aún sin grimorio): la muralla sigue cerrada como hoy y no hay enemigo ni mañana.
## «Camino libre» es un recorrido por casillas con la forma de las cosas (`Jugador3D._puede_estar`); la caminata con teclas es `prueba_muralla_a_pie.gd`.

var fallos: int = 0
var _j: Jugador3D = null
const SALIDA_ESPERADA: String = "PuestoLeonardo:desde_fraga"
const ENTRADA: Vector2i = Vector2i(71, 14)       ## desde_puesto
const GUARDIAS: Vector2i = Vector2i(82, 6)
const PORTON: Vector2i = Vector2i(82, 3)
const ANCHO: int = 96
const ALTO: int = 84


func _initialize() -> void:
	Engine.set_meta("lab_sin_raton", true)
	call_deferred("_prueba")


func comprobar(bien: bool, nombre: String) -> void:
	print("MURALLA ", "OK " if bien else "FALLO ", nombre)
	if not bien:
		fallos += 1


## ¿Se llega andando de `a` a `b`? 4 vecinos; el cuerpo de la jugadora cabe en la casilla y en el paso entre las dos (la empalizada no bloquea su casilla: solo con `bloqueada` se atravesaba).
func _alcanzable(a: Vector2i, b: Vector2i) -> bool:
	var visto: Dictionary = {a: true}
	var cola: Array = [a]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		if c == b:
			return true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= ANCHO or n.y >= ALTO or visto.has(n):
				continue
			var pa: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
			var pn: Vector3 = Terreno3D.centro_de(n, Terreno3D.y_pies(n))
			if Terreno3D.bloqueada(n) or not _j._puede_estar(pa.lerp(pn, 0.5)) or not _j._puede_estar(pn):
				continue
			visto[n] = true
			cola.append(n)
	return false


func _esperar(frames: int) -> void:
	for i in frames:
		await process_frame


func _prueba() -> void:
	var vuelta: bool = not ("ritual" in OS.get_cmdline_user_args())
	Partida.carpeta = "user://prueba_muralla_%d" % Time.get_ticks_usec()
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	Partida.nueva()
	var fl: Flags = Flags.i()
	fl.poner("fraga.muralla.peaje")
	fl.poner("fraga.muralla.regreso")
	fl.poner(HiloDemo.F_PUESTO)
	if vuelta:
		fl.poner(HiloDemo.F_VENCIDO)
		fl.poner(HiloDemo.F_GRIMORIO)
		fl.poner(HiloDemo.F_BRAZALETE)
	# Se arranca de noche y con el reloj parado: la vuelta tiene que amanecerla sola; el ritual, no.
	CicloDia3D.DURACION_DIA_S = 0.0
	CicloDia3D.HORA = 22.5
	var m: Node = load(Niveles.escena_de("BosqueProto02")).instantiate()
	root.add_child(m)
	current_scene = m
	var f: Node = m.get_node("Fraga")
	var t: int = Time.get_ticks_msec()
	while not f.get("listo") and Time.get_ticks_msec() - t < 150000:
		await process_frame
	if not f.get("listo"):
		comprobar(false, "No arranca BosqueProto02")
		print("FALLOS: %d" % fallos)
		quit(1)
		return
	await _esperar(30)
	_j = f.j
	var puz: Node = m.get_node("Puzles")
	var puerta: Node = puz.nodo("cat1_porton")
	print("MURALLA modo: ", "vuelta" if vuelta else "ritual")

	# 1. La mano roja lleva al puesto nuevo (BosqueCabana sigue existiendo en Niveles, pero ya no es el destino).
	comprobar(f.salida_puesto != null and String(f.salida_puesto.destino) == SALIDA_ESPERADA, "La mano roja lleva a " + SALIDA_ESPERADA + " (hay «%s»)" % [String(f.salida_puesto.destino) if f.salida_puesto != null else "nada"])
	comprobar(Niveles.ESCENAS.has("BosqueCabana"), "BosqueCabana no se borra")
	comprobar(puerta != null and not puerta.abierta and puerta.llave == HiloDemo.F_PERMISO, "El portón nace cerrado y pide el permiso")

	# 5. El nodo del hilo está montado en este nivel.
	comprobar(m.get_node_or_null("HiloDemoNivel") != null, "HiloDemoNivel montado en BosqueProto02")

	# 2. De mañana y sin lluvia (solo en la vuelta); el camino hasta los guardias está libre sin haber resuelto ninguna sala.
	if vuelta:
		comprobar(not CicloDia3D.es_noche(), "Se vuelve de mañana (hora %.1f)" % CicloDia3D.HORA)
		comprobar(f.lluvia == null, "Sin lluvia")
		comprobar(not f.j.has_meta("fraga_frio"), "Sin frío de lluvia")
	else:
		comprobar(CicloDia3D.es_noche(), "Tras el ritual sigue siendo de noche")
		comprobar(f.lluvia != null, "Tras el ritual sigue la lluvia")
	# La partida solo lleva las flags de arriba: ninguna sala resuelta (ningún `*.hecho`, ninguna reja abierta por puzle).
	comprobar(not Terreno3D.bloqueada(ENTRADA), "La entrada desde_puesto está libre")
	comprobar(_alcanzable(ENTRADA, Vector2i(82, 7)), "Se llega andando de desde_puesto a los guardias")
	comprobar(_alcanzable(ENTRADA, Vector2i(82, 4)), "Se llega andando hasta delante del portón")

	# 4. El enemigo de la vuelta: solo con el brazalete, lejos de los guardias y fuera del camino estrecho.
	var gob: Node = puz.nodo("fr_vuelta_goblin")
	if vuelta:
		comprobar(gob != null and is_instance_valid(gob) and gob is Combate3D and not (gob as Combate3D).muerto, "Hay un guerrero goblin en la vuelta")
		if gob != null and is_instance_valid(gob):
			var c: Vector2i = Terreno3D.celda_de((gob as Node3D).global_position)
			comprobar(Vector2(c).distance_to(Vector2(GUARDIAS)) >= 6.0, "Lejos de los guardias (%s)" % str(c))
			comprobar(Vector2(c).distance_to(Vector2(ENTRADA)) >= 5.0, "Lejos de la entrada (%s)" % str(c))
			comprobar(not Terreno3D.bloqueada(c), "No cierra el paso: se puede rodear")
			# Con la casilla del goblin ocupada se sigue llegando (lo evita o lo quema; no es una puerta).
			comprobar(_alcanzable(ENTRADA, Vector2i(82, 7)), "Con él delante se sigue pudiendo llegar")
	else:
		await _esperar(3)
		comprobar(gob == null or not is_instance_valid(gob) or not (gob as Node).is_inside_tree() or (gob as Combate3D).muerto, "Sin brazalete no hay enemigo")

	# 3. Hablar con Tipi y Collo.
	if vuelta:
		f._usar("guardias")
		var cv: Node = f.conversacion
		comprobar(cv != null and paused, "Con el grimorio se abre la conversación")
		if cv != null:
			comprobar(cv.turnos.size() == 3 and cv.manual, "Tres turnos y sin avance por sonido")
			comprobar(not fl.tiene(HiloDemo.F_PERMISO), "Aún no hay permiso al empezar")
			# El sonido de un turno dura como mucho 4 s: pasados 6 s el texto sigue en el primero.
			await _esperar(200)
			comprobar(cv.indice == 0, "El texto no avanza solo (turno %d)" % cv.indice)
			comprobar(not cv.cerrar.visible, "No hay botón de «volver»")
			for i in 3:
				comprobar(String(cv.avanzar.text) == ("Cruzar la muralla" if i == 2 else "Siguiente"), "Botón del turno %d: «%s»" % [i, cv.avanzar.text])
				cv.avanzar.pressed.emit()
				await _esperar(2)
		await _esperar(10)
		comprobar(fl.tiene(HiloDemo.F_PERMISO), "Tras mostrarlo se pone fraga.muralla.permiso")
		comprobar(puerta.abierta, "El portón se abre")
		comprobar(fl.tiene("bosqueproto02.cat1.lugar.porton"), "El portón recuerda que se abrió")
		comprobar(f.conversacion == null and not paused, "La conversación se cierra y el juego sigue")
		comprobar(not Terreno3D.bloqueada(PORTON), "El paso del portón queda libre")
		# Un segundo habla: ya no hay conversación, solo una frase.
		f._usar("guardias")
		comprobar(f.conversacion == null and String(f.aviso.text).find("Torre Verde") >= 0, "Con el permiso, una frase corta")
		# Misión del hilo con el permiso puesto: el primer objetivo hecho.
		HiloDemo.sincronizar("BosqueProto02")
		var mi: Misiones = Misiones.i()
		comprobar(mi.existe(HiloDemo.M_GRIMORIO), "Existe la misión del grimorio")
		var obj: Array = mi.get_mision(HiloDemo.M_GRIMORIO)["objetivos"]
		comprobar(obj.size() == 2 and bool(obj[0]["hecho"]) and not bool(obj[1]["hecho"]), "Hecho «enseña el grimorio», falta la audiencia")
	else:
		# Sin grimorio: la conversación de siempre («¿qué ha sido ese estruendo?») y el portón cerrado.
		f._usar("guardias")
		var cr: Node = f.conversacion
		comprobar(not puerta.is_processing(), "Sin permiso el portón no pide una llave")
		comprobar(cr != null and cr.turnos.size() == 1 and not cr.manual, "Sin grimorio, la conversación de siempre")
		f._cerrar()
		comprobar(not fl.tiene(HiloDemo.F_PERMISO) and not puerta.abierta, "Sin grimorio no hay permiso y el portón sigue cerrado")

	for i in 30:
		await process_frame
	current_scene.queue_free()
	for i in 12:
		await process_frame
	print("MURALLA FIN ", fallos)
	print("FALLOS: %d" % fallos)      # la línea que lee el corredor: sin ella la daba por SIN RESULTADO aunque pasara
	quit(fallos)
