extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · LA VUELTA A LA MURALLA, A PIE Y CON TECLAS (hito 6). `prueba_muralla_vuelta.gd` mira los estados; esta la juega: se carga la partida del viaje desde el puesto
## (con la Raposa del vado rezada y ninguna sala resuelta), se para un golpe del guerrero con la guardia, se cae y se reaparece, se anda hasta los guardias esquivándolo, se enseña
## el grimorio con E, se carga el autoguardado y se cruza el portón hasta Monte Sumicio.
##   python turno.py muralla_a_pie 900 -- --fixed-fps 30 --script res://herramientas/prueba_muralla_a_pie.gd
##   con imágenes: turno.py muralla_fotos 900 --ventana -- --fixed-fps 30 --script res://herramientas/prueba_muralla_a_pie.gd -- fotos=<carpeta>
const NIVEL: String = HiloDemo.N_BOSQUE2
const ENTRADA: Vector2i = Vector2i(71, 14)
const GUARDIAS: Vector2i = Vector2i(82, 7)
const PASO_PUESTO: Vector2i = preload("res://escenas/fraga_cailiag.gd").PASO
const RADIO_ESQUIVA: float = 2.5          ## casillas que el camino deja libres alrededor del sitio del guerrero

var fotos: String = ""
var f: Node = null
var pz: Node = null
var _al_final: bool = false               ## 27/12/2026: solo se pone al llegar al paso 7


func _escenario() -> void:
	# 27/12/2026: un error de script cortaba los pasos a media prueba y salía «FALLOS: 0».
	await _pasos()
	_ok("la prueba llega al último paso (7)", _al_final)


func _pasos() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fotos="):
			fotos = a.trim_prefix("fotos=")
	kit_de_pruebas = false
	Lanzador3D.sustituir_kit = {}
	Partida.carpeta = "user://prueba_muralla_pie_%d/" % Time.get_ticks_usec()
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	Partida.nueva()
	reloj = Reloj.new()
	root.add_child(reloj)
	var fl: Flags = Flags.i()
	for x in ["fraga.muralla.peaje", "fraga.muralla.regreso", "fraga.raposa.vado", HiloDemo.F_PUESTO, HiloDemo.F_VIGAS, HiloDemo.F_VISTO, HiloDemo.F_VENCIDO, HiloDemo.F_GRIMORIO, HiloDemo.F_BRAZALETE, HiloDemo.F_NOTA]:
		fl.poner(x)
	fl.poner("fraga.viaje.ultima", "vado")
	Estado.i().agregar(Guardia.ID_OBJETO_BRAZAL)
	CicloDia3D.HORA = 7.0
	# La partida que deja el viaje puesto → Bosque 02: apunta a la entrada, no a una posición.
	Partida.guardar(Partida.RANURA_AUTO, {"mapa_actual": NIVEL, "entrada": HiloDemo.ENTRADA_DESDE_PUESTO, "punto": Partida.PUNTO_VIAJE})
	if not await _continuar():
		return

	# 1 · Llegada
	_ok("1 se llega a la valla del puesto", Vector2(celda_jugador()).distance_to(Vector2(ENTRADA)) < 1.6, str(celda_jugador()))
	_ok("1 de mañana y sin lluvia", not CicloDia3D.es_noche() and f.lluvia == null, "hora %.1f" % CicloDia3D.HORA)
	await _foto("1_llegada")
	await avanzar_s(1.0)
	_ok("1 la misión sigue el grimorio hasta los guardias", Misiones.i().estado(HiloDemo.M_GRIMORIO) == "activa")

	# 2 · El guerrero: se le deja venir y se le para un golpe
	var g: Combate3D = pz.nodo("fr_vuelta_goblin") as Combate3D
	_ok("2 está el guerrero", g != null and not g.muerto)
	if g == null:
		return
	jugador.guardia.aguante = Guardia.AGUANTE_MAX
	await avanzar_s(3.0)
	_ok("2 parada en la valla, no la ataca nadie", jugador.vida >= Estado.i().vida_max and _dist(g) > 2.5, "a %.1f u" % _dist(g))
	await mover_hacia(Vector2i(75, 13), s_andando(10.0), 0.6)
	_ok("2 al acercarse se recuerda la tecla de la guardia", bool(f.guardia_dicha), "a %.1f u" % _dist(g))
	var t0: float = reloj.t
	while reloj.t - t0 < 12.0 and _dist(g) > 2.0:
		await process_frame
	jugador.mirar_hacia(g.pj.position - jugador.position)
	_tecla(KEY_C, true)
	var hecha: bool = false
	t0 = reloj.t
	while reloj.t - t0 < 8.0 and jugador.guardia.paradas + jugador.guardia.perfectas == 0:
		if not hecha and g.get("_aviso") != null and jugador.guardia.levantada:
			hecha = true
			await _foto("2_guardia")
		await process_frame
	_tecla(KEY_C, false)
	_ok("2 la guardia para su golpe y no quita vida", jugador.guardia.paradas + jugador.guardia.perfectas > 0 and jugador.vida >= Estado.i().vida_max, "paradas %d perfectas %d rotas %d vida %.0f" % [jugador.guardia.paradas, jugador.guardia.perfectas, jugador.guardia.rotas, jugador.vida])

	# 3 · Caer ante él: se reaparece en la valla, no en la Raposa del vado
	jugador.set("_t_inv", 0.0)
	jugador.set("vida", 1.0)
	jugador.recibir_dano(9999.0, jugador.position + Vector3.RIGHT, true)
	var n: int = 0
	while n < 900 and bool(jugador.muerto):
		await process_frame
		n += 1
		if n == 600 and bool(jugador.muerto):
			jugador.reaparecer()
	await avanzar(20)
	_ok("3 al caer se reaparece en la valla del puesto", Vector2(celda_jugador()).distance_to(Vector2(ENTRADA)) < 2.0, str(celda_jugador()))
	_ok("3 sigue teniendo el grimorio y el portón cerrado", Flags.i().tiene(HiloDemo.F_GRIMORIO) and not pz.nodo("cat1_porton").abierta)

	# 4 · Hasta los guardias, rodeándolo
	var llego: bool = await _andar(GUARDIAS, Terreno3D.celda_de(g.pj.position))
	_ok("4 se llega a los guardias andando sin derrotarlo", llego and not jugador.muerto and not g.muerto, "%s vida %.0f" % [str(celda_jugador()), jugador.vida])
	await avanzar_s(0.5)
	await _foto("4_guardias")
	# El portón, sin permiso: ni se cruza ni pide una llave que no existe.
	var puerta: Node = pz.nodo("cat1_porton")
	await mover_hacia(Vector2i(82, 4), s_andando(6.0), 0.4)
	await avanzar_s(1.0)
	_ok("4 el portón cerrado no habla de llaves", int(puerta.intentos_sin_llave) == 0 and not puerta.abierta, "intentos %d" % int(puerta.intentos_sin_llave))
	await mover_hacia(GUARDIAS, s_andando(6.0), 0.5)

	# 5 · E: el grimorio
	await avanzar_s(0.4)
	await _pulsar(KEY_E)
	_ok("5 con E se abre la conversación", f.conversacion != null and paused)
	if f.conversacion == null:
		return
	for i in 3:
		await avanzar(60)
		await _foto("5_turno_%d" % (i + 1))
		var caja: Rect2 = f.conversacion.texto.get_global_rect()
		_ok("5 el texto del turno %d cabe en la pantalla" % (i + 1), caja.end.y <= f.conversacion.texto.get_viewport_rect().size.y, "%.0f de %.0f" % [caja.end.y, f.conversacion.texto.get_viewport_rect().size.y])
		await avanzar(120)
		if i == 1:
			await _foto("5_turno_2_final")
		f.conversacion.avanzar.pressed.emit()
		await avanzar(2)
	_ok("5 portón abierto y permiso", puerta.abierta and Flags.i().tiene(HiloDemo.F_PERMISO) and not paused)
	await _foto("6_porton_abriendo")
	await avanzar_s(1.5)
	await _foto("6_porton_abierto")
	_ok("5 autoguardado al abrirse", Partida.ultimo_motivo_auto == "muralla_abierta", Partida.ultimo_motivo_auto)

	# 6 · Salir y cargar: el portón sigue abierto
	Partida.nueva()
	if not await _continuar():
		return
	_ok("6 al cargar, el portón sigue abierto y se está junto a los guardias", pz.nodo("cat1_porton").abierta and Vector2(celda_jugador()).distance_to(Vector2(GUARDIAS)) < 2.5, str(celda_jugador()))

	# 7 · A Monte Sumicio
	var antes: int = Niveles.viajes.size()
	await mover_hacia(Vector2i(82, 4), s_andando(12.0), 0.3)
	# El último paso, con la tecla y mirando el viaje: al pisar la salida la jugadora de este nivel deja de existir.
	var w: Vector2 = await _empuje(KEY_W)
	var d: Vector2 = await _empuje(KEY_D)
	t0 = reloj.t
	while reloj.t - t0 < 8.0 and not Niveles.en_curso:
		var v: Vector3 = Terreno3D.centro_de(Vector2i(82, 2), 0.0) - jugador.position
		var a: Vector2 = Vector2(v.x, v.z)
		_tecla(KEY_W, a.dot(w) > 0.2 * a.length())
		_tecla(KEY_S, a.dot(w) < -0.2 * a.length())
		_tecla(KEY_D, a.dot(d) > 0.2 * a.length())
		_tecla(KEY_A, a.dot(d) < -0.2 * a.length())
		await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	t0 = Time.get_ticks_msec()
	while Niveles.en_curso and Time.get_ticks_msec() - t0 < 180000:
		await process_frame
	_ok("7 cruzar el portón lleva a Monte Sumicio", Niveles.viajes.size() > antes and current_scene != null and String(current_scene.get("nivel")) == HiloDemo.N_SUMICIO, str(Niveles.viajes))
	await avanzar_s(1.0)
	await _foto("7_sumicio")
	_al_final = true


func _dist(g: Combate3D) -> float:
	return Vector2(g.pj.position.x - jugador.position.x, g.pj.position.z - jugador.position.z).length() if is_instance_valid(g) and is_instance_valid(g.pj) else INF


## «Continuar» del menú con la ranura del autoguardado, y vuelta a coger los nodos.
func _continuar() -> bool:
	Partida.preparar_carga(Partida.RANURA_AUTO)
	Niveles.entrar(self, Niveles.escena_de(NIVEL), true)
	var t0: int = Time.get_ticks_msec()
	await avanzar(30)
	while Time.get_ticks_msec() - t0 < 180000 and (Niveles.entrando or current_scene == null or current_scene.get_node_or_null("Fraga") == null or not current_scene.get_node("Fraga").get("listo")):
		await process_frame
	maqueta = current_scene
	f = maqueta.get_node_or_null("Fraga") if maqueta != null else null
	_ok("0 carga %s" % NIVEL, f != null and bool(f.get("listo")))
	if f == null or not f.get("listo"):
		return false
	pz = maqueta.get_node("Puzles")
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador
	t0 = Time.get_ticks_msec()
	while not jugador.puede_lanzar() and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	await avanzar(20)
	return true


## Anda por casillas libres hasta `meta`, corriendo y sin acercarse a `peligro` si hay otro camino.
func _andar(meta: Vector2i, peligro: Vector2i) -> bool:
	var ruta: Array = _camino(celda_jugador(), meta, peligro)
	if ruta.is_empty():
		ruta = _camino(celda_jugador(), meta, Vector2i(-99, -99))
	print("   camino: ", ruta)
	var w: Vector2 = await _empuje(KEY_W)
	var d: Vector2 = await _empuje(KEY_D)
	_tecla(KEY_SHIFT, true)
	for c in ruta:
		var fin: Vector3 = Terreno3D.centro_de(c, 0.0)
		var t0: float = reloj.t
		while reloj.t - t0 < 4.0 and not jugador.muerto:
			var a: Vector2 = Vector2(fin.x - jugador.position.x, fin.z - jugador.position.z)
			if a.length() < 0.5 * Terreno3D.casilla:
				break
			_tecla(KEY_W, a.dot(w) > 0.2 * a.length())
			_tecla(KEY_S, a.dot(w) < -0.2 * a.length())
			_tecla(KEY_D, a.dot(d) > 0.2 * a.length())
			_tecla(KEY_A, a.dot(d) < -0.2 * a.length())
			await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		_tecla(k, false)
	await avanzar(2)
	return Vector2(celda_jugador()).distance_to(Vector2(meta)) < 1.6


func _camino(a: Vector2i, b: Vector2i, peligro: Vector2i) -> Array:
	var prev: Dictionary = {a: a}
	var cola: Array = [a]
	while not cola.is_empty() and not prev.has(b):
		var c: Vector2i = cola.pop_front()
		for dd in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var x: Vector2i = c + dd
			# 27/12/2026: se excluye la salida al puesto (`PASO` de la fraga): al pisarla el nivel viaja y la jugadora deja de existir.
			if x != PASO_PUESTO and not prev.has(x) and Terreno3D.en_mapa(x) and _cabe(c, x) and Vector2(x).distance_to(Vector2(peligro)) > RADIO_ESQUIVA:
				prev[x] = c
				cola.append(x)
	if not prev.has(b):
		return []
	var r: Array = [b]
	while r[0] != a:
		r.push_front(prev[r[0]])
	return r


## Con la forma de las cosas, no con la casilla: la empalizada del puesto no bloquea su casilla y un camino por casillas la atravesaba.
func _cabe(c: Vector2i, x: Vector2i) -> bool:
	var a: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var b: Vector3 = Terreno3D.centro_de(x, Terreno3D.y_pies(x))
	return not Terreno3D.bloqueada(x) and jugador._puede_estar(a.lerp(b, 0.5)) and jugador._puede_estar(b)


func _pulsar(tecla: Key) -> void:
	_tecla(tecla, true)
	await avanzar(2)
	_tecla(tecla, false)
	await avanzar(2)


func _foto(nombre: String) -> void:
	if fotos == "" or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(fotos)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(fotos.path_join(nombre + ".png"))