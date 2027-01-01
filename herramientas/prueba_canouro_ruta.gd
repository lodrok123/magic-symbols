extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · LA CUEVA DEL CANOURO DE LA RUTA (hito 5): entrada, fases con el libro de quien juega, morir y reintentar desde la fase, muerte a la vez, victoria guardada en el instante,
## volver con el jefe vencido y el desenlace A PIE (grimorio, brazalete, carta, salida), sin teletransportes dentro del desenlace.
##   python turno.py prueba_canouro_ruta 1500 -- --fixed-fps 30 --script res://herramientas/prueba_canouro_ruta.gd
## La recarga por muerte es la de verdad (`Niveles.entrar`): la maqueta se pone como `current_scene` para que el cambio de escena la libere.

const Guion = preload("res://escenas/canouro_encuentro.gd")
const Ruta = preload("res://escenas/canouro_ruta.gd")
const ESCENA: String = "res://escenas/CuevaCanouro.tscn"
const P = Guion.Paso

var g: Node = null
var c: Combate3D = null


func _escenario() -> void:
	kit_de_pruebas = false
	seed(22)
	Partida.carpeta = "user://fraga_canouro_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	if OS.get_cmdline_user_args().has("legado"):
		await _caso_parcial()
		await _caso_desenlace_a_pie()
		return
	await _caso_entrada()
	await _caso_reintentos()
	await _caso_a_la_vez()
	await _caso_victoria()
	await _caso_desenlace_a_pie()
	await _caso_bajar_otra_vez()


# ---------------------------------------------------------------------------------------------------------------- utilidades
func _nueva(flags: Dictionary = {}, bulbos: int = 0) -> void:
	Flags.nuevo()
	Estado.nuevo()
	for k in flags:
		Flags.i().poner(String(k), flags[k])
	if bulbos > 0:
		Estado.i().agregar("bulbo_luz", bulbos)
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.free()
		maqueta = null
		await avanzar(3)
	await cargar(ESCENA, false)
	current_scene = maqueta
	_enganchar()


func _enganchar() -> void:
	g = maqueta.get_node("CanouroJefe")
	c = g.get("jefe") as Combate3D
	jugador.set("vida", 9999.0)


## Espera a que haya jefe con la entrada acabada (o, en modo vencido, el desenlace).
func _esperar_jefe(max_fotogramas: int = 900) -> bool:
	var n: int = 0
	while n < max_fotogramas and (g.get("jefe") == null or g.guarida.entrada):
		await avanzar(1)
		n += 1
	c = g.get("jefe") as Combate3D
	return c != null and not g.guarida.entrada


## Tras `Niveles.entrar`: espera a que la escena sea otra y esté lista, y vuelve a coger los nodos.
func _esperar_recarga(vieja: Node, max_fotogramas: int = 1500) -> bool:
	var n: int = 0
	while n < max_fotogramas and (current_scene == null or current_scene == vieja):
		await process_frame
		n += 1
	while n < max_fotogramas and (current_scene == null or current_scene.get("_velo") != null or get_first_node_in_group("spellcaster") == null):
		await process_frame
		n += 1
	if current_scene == null or current_scene == vieja:
		return false
	maqueta = current_scene
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador
	var pared: int = Time.get_ticks_msec()
	while not jugador.puede_lanzar() and Time.get_ticks_msec() - pared < 30000:
		await process_frame
	await avanzar(20)
	_enganchar()
	return true


func _matar_a_ella() -> void:
	jugador.set("vida", 5.0)
	(jugador as Jugador3D).recibir_dano(9999.0, jugador.position + Vector3.RIGHT)


## Espera a que la jugadora esté muerta y, si no reaparece sola, la hace reaparecer (la pantalla de muerte no existe en la prueba).
func _reaparecer() -> void:
	var n: int = 0
	while n < 120 and not bool(jugador.get("muerto")):
		await process_frame
		n += 1
	await avanzar(10)
	if bool(jugador.get("muerto")):
		(jugador as Jugador3D).reaparecer()


func _pulsar(tecla: Key) -> void:
	_tecla(tecla, true)
	await avanzar(2)
	_tecla(tecla, false)
	await avanzar(2)


## Cierra un panel de lectura (E hasta que no quede ninguno). Devuelve cuántas pulsaciones hicieron falta.
func _cerrar_paneles(max_pulsaciones: int = 6) -> int:
	var k: int = 0
	while k < max_pulsaciones and _panel() != null:
		await avanzar(10)                       # la guarda de entrada del panel (8 fotogramas)
		await _pulsar(KEY_E)
		k += 1
	await avanzar(3)
	return k


func _panel() -> PanelLectura:
	for n in maqueta.get_children():
		for h in n.get_children():
			if h is PanelLectura:
				return h as PanelLectura
	return null


# ---------------------------------------------------------------------------------------------------------------- 1 · entrada
func _caso_entrada() -> void:
	await _nueva()
	_ok("1 el mapa trae la entrada «inicio»", Niveles._entrada(self, "inicio") != null)
	var libro_antes: Array = lanzador.pages.map(func(p) -> int: return p.components.size())
	var sali: bool = await _esperar_jefe()
	_ok("1 sale el Canouro con su presentación y acaba", sali and c != null, str(g.guarida.entrada))
	_ok("1 la jugadora nace en la entrada (9,10)", celda_jugador().distance_to(Vector2(9, 10)) <= 1.5, str(celda_jugador()))
	_ok("1 se pelea con el libro de quien juega (no se escribe nada en él)", lanzador.pages.map(func(p) -> int: return p.components.size()) == libro_antes, str(libro_antes))
	_ok("1 al acabar la presentación queda `visto`", Flags.i().tiene(HiloDemo.F_VISTO))
	_ok("1 no hay texto de ayuda en pantalla pasados 2 s", await _hud_vacio())
	# Con `visto` ya puesto la presentación se omite.
	await _nueva({HiloDemo.F_VISTO: true})
	var n: int = 0
	while n < 300 and g.get("jefe") == null:
		await avanzar(1)
		n += 1
	var t0: float = reloj.t
	while reloj.t - t0 < 6.0 and g.guarida.entrada:
		await avanzar(1)
	_ok("1 con `visto` la presentación se omite", not g.guarida.entrada and reloj.t - t0 < 4.0, "%.1f s" % (reloj.t - t0))


func _hud_vacio() -> bool:
	await avanzar_s(2.5)
	return String((g.get("_hud") as Label).text) == "" or String((g.get("_hud") as Label).text).begins_with("G ")


# ---------------------------------------------------------------------------------------------------------------- 2 · reintentos por fase
func _caso_reintentos() -> void:
	for fase in [1, 2, 3]:
		await _nueva({HiloDemo.F_VISTO: true} if fase == 1 else {HiloDemo.F_VISTO: true, HiloDemo.F_FASE: fase}, 2)
		_ok("2.%d entra con %d motas anotadas" % [fase, 2], Ruta._bulbos_entrada == 2, str(Ruta._bulbos_entrada))
		await _esperar_jefe()
		await avanzar_s(1.0)
		if fase == 2:
			_ok("2.2 una partida guardada en la fase 2 entra en la fase 2 sin salto a medias", g.fase >= 2 and c.health <= Guion.LIMITE + 0.01, str([g.fase, c.health, g.paso]))
		elif fase == 3:
			_ok("2.3 una partida guardada en la fase 3 entra en la fase 3", g.fase == 3 and c.health <= Guion.UMBRAL_3 + 0.01, str([g.fase, c.health, g.paso]))
		else:
			_ok("2.1 la fase 1 entra con la vida completa", g.fase == 1 and c.health == Guion.VIDA)
		# Gana una mota en la pelea, y muere.
		Estado.i().agregar("bulbo_luz", 3)
		var vieja: Node = maqueta
		_matar_a_ella()
		await _reaparecer()
		var recargo: bool = await _esperar_recarga(vieja)
		_ok("2.%d morir recarga la cueva" % fase, recargo)
		if not recargo:
			continue
		_ok("2.%d las motas vuelven a las de la entrada (no se heredan las de la pelea)" % fase, Estado.i().cuenta("bulbo_luz") == 2, str(Estado.i().cuenta("bulbo_luz")))
		_ok("2.%d la jugadora vuelve a la entrada (9,10)" % fase, celda_jugador().distance_to(Vector2(9, 10)) <= 1.5, str(celda_jugador()))
		await _esperar_jefe()
		await avanzar_s(0.5)
		var esperada: int = maxi(1, fase)
		_ok("2.%d reaparece en la fase %d, no en la 1" % [fase, esperada], g.fase >= esperada and not Flags.i().tiene(HiloDemo.F_VENCIDO), str([g.fase, c.health]))
		_ok("2.%d sin presentación y sin jefe repetido" % fase, not g.guarida.entrada and get_nodes_in_group("combate3d").size() <= 2, str(get_nodes_in_group("combate3d").size()))
	_ok("2 la fase guardada nunca baja", int(Flags.i().valor(HiloDemo.F_FASE, 1)) >= 3)


# ---------------------------------------------------------------------------------------------------------------- 3 · mueren a la vez
func _caso_a_la_vez() -> void:
	await _nueva({HiloDemo.F_VISTO: true})
	await _esperar_jefe()
	c.muerto = true                              # el golpe de gracia y el de ella, en el mismo fotograma
	_matar_a_ella()
	await avanzar(6)
	_ok("3 la victoria queda escrita aunque ella caiga a la vez", Flags.i().tiene(HiloDemo.F_VENCIDO))
	var vieja: Node = maqueta
	await _reaparecer()
	var recargo: bool = await _esperar_recarga(vieja)
	_ok("3 al reaparecer no se queda encerrada: la cueva se recarga", recargo)
	await avanzar_s(1.0)
	_ok("3 la cueva recargada es la del jefe vencido (sin jefe y con desenlace)", recargo and g.get("jefe") == null and g.get("desenlace") != null)
	_ok("3 se puede andar (no hay combate que la confine)", bool(jugador.puede_lanzar()) and not bool(jugador.get("muerto")))


# ---------------------------------------------------------------------------------------------------------------- 4 · victoria
func _caso_victoria() -> void:
	await _nueva({HiloDemo.F_VISTO: true, HiloDemo.F_FASE: 3})
	await _esperar_jefe()
	await avanzar_s(0.5)
	var guardados: int = Partida.autoguardados
	(c as Guion.Bestia).minimo = 0.0
	g._exponer(6.0)
	g._estado(P.CAIDO, 6.0)
	c.receive_damage(9999.0)
	await avanzar(4)
	_ok("4 el jefe cae", c.muerto)
	_ok("4 la victoria se escribe en el instante (antes de la animación)", Flags.i().tiene(HiloDemo.F_VENCIDO) and int(g.cuenta.get("fin_derrota", 0)) == 0)
	_ok("4 queda guardada", Partida.autoguardados > guardados, "%d → %d" % [guardados, Partida.autoguardados])
	var t0: float = reloj.t
	while reloj.t - t0 < 8.0 and g.get("desenlace") == null:
		await avanzar(1)
	_ok("4 acabada la caída empieza el desenlace con animación", g.get("desenlace") != null, "%.1f s" % (reloj.t - t0))
	await avanzar_s(3.5)
	_ok("4 amanece: hora 7 y luz cálida en la boca del sur", is_equal_approx(CicloDia3D.HORA, 7.0) and maqueta.get_node_or_null("LuzAmanecer") != null and (maqueta.get_node("LuzAmanecer") as OmniLight3D).light_energy > 1.0)
	_ok("4 los cinco esqueletos están (sin colisión)", maqueta.get_node("Osario").get_child_count() == 5 and maqueta.get_node("Osario").find_children("*", "CollisionObject3D", true, false).is_empty())


# ---------------------------------------------------------------------------------------------------------------- 5 · desenlace a pie
func _caso_desenlace_a_pie() -> void:
	await _nueva({HiloDemo.F_VISTO: true, HiloDemo.F_FASE: 3, HiloDemo.F_VENCIDO: true})
	await avanzar_s(1.0)
	var d: Node = g.get("desenlace")
	_ok("5 sin jefe y con el desenlace en su estado final", g.get("jefe") == null and d != null)
	_ok("5 aún no hay salida", maqueta.get_node_or_null("a_puesto") == null)
	# La carta sin nada: avisa y no se abre.
	await mover_hacia(Vector2i(9, 12), 15.0)
	await avanzar_s(0.3)
	_ok("5 ante la carta sin grimorio ni brazalete, avisa y no abre", _panel() == null and float(d.get("_t_aviso")) > 0.0)
	var hallazgo := d.get("_grimorio") as Node3D
	_ok("5 un punto común ante los restos",hallazgo != null and hallazgo == d.get("_brazalete") and hallazgo.global_position.distance_to(g.call("posicion_restos")) < 1.0)
	if hallazgo == null:
		return
	await mover_hacia(Terreno3D.celda_de(hallazgo.global_position),20.0,.25)
	await _pulsar(KEY_E)
	await avanzar(4)
	_ok("5 una interacción abre el libro y conserva la inscripción",_panel() != null and _panel().paginas.size() == 4 and "Para mi hijo Leonardo" in String(_panel().paginas[3]))
	_ok("5 dos adquisiciones",Flags.i().tiene(HiloDemo.F_GRIMORIO) and Flags.i().tiene(HiloDemo.F_BRAZALETE))
	await _cerrar_paneles()
	_ok("5 ambos desaparecen",not hallazgo.visible)
	d.call("_recoger_legado")
	_ok("5 una sola recompensa",Estado.i().cuenta("brazal_resguardo")==1 and _panel()==null)
	_ok("5 sale el aviso de guardia",float(d.get("_t_guardia"))>0.0)
	Input.action_press("guardia")
	await avanzar(8)
	Input.action_release("guardia")
	_ok("5 levantar guardia apaga el aviso",float(d.get("_t_guardia"))<0.0)
	# La carta con las dos cosas.
	await mover_hacia(Vector2i(9, 11), 15.0)
	await mover_hacia(Vector2i(9, 12), 10.0)
	await avanzar(4)
	_ok("5 con las dos cosas, la carta se abre sola al pisar la zona", _panel() != null)
	var p: PanelLectura = _panel()
	await avanzar(10)
	await _pulsar(KEY_E)                         # página 1 → 2
	_ok("5 la carta tiene dos páginas y aún no vale la flag en la primera", p != null and p.paginas.size() == 2 and not Flags.i().tiene(HiloDemo.F_NOTA))
	await avanzar(10)
	await _pulsar(KEY_E)                         # cierra
	await avanzar(4)
	_ok("5 al cerrar la segunda página queda `nota`", Flags.i().tiene(HiloDemo.F_NOTA))
	var salida: Node = maqueta.get_node_or_null("a_puesto")
	_ok("5 aparece la salida a_puesto hacia PuestoLeonardo:desde_cueva", salida != null and String(salida.get("destino")) == "PuestoLeonardo:desde_cueva")
	# Salir a pie.
	await mover_hacia(Vector2i(9, 13), 10.0)
	await avanzar_s(0.5)
	await mover_hacia(Vector2i(9, 14), 10.0)
	await avanzar_s(0.5)
	# 24/12: el viaje puede haber terminado ya (y el nodo de la salida, liberado): se mira lo que Niveles ha viajado.
	_ok("5 salir a pie por la boca del sur dispara la salida", Niveles.viajes.any(func(v: Dictionary) -> bool: return String(v["de"]) == "CuevaCanouro" and String(v["a"]) == "PuestoLeonardo" and String(v["entrada"]) == "desde_cueva"),
		str([Niveles.viajes, Niveles.ultimo_aviso]))
	# 01/01/2027: el tope era de 1.800 fotogramas, pero el nivel de destino se lee en otro hilo y tarda tiempo de reloj, no fotogramas: sin ventana los fotogramas
	# pasan muy deprisa y, con la máquina ocupada, el tope vencía antes de que el Puesto de Leonardo acabara de montarse (llegaba después, en mitad del caso siguiente).
	# Se espera por reloj, hasta 3 minutos.
	var tope_ms: int = Time.get_ticks_msec() + 180000
	while (Niveles.en_curso or Niveles.entrando) and Time.get_ticks_msec() < tope_ms:
		await process_frame
	maqueta = current_scene
	_ok("viaje asentado",is_instance_valid(maqueta) and not Niveles.en_curso and not Niveles.entrando, "en curso %s, entrando %s, escena %s" % [str(Niveles.en_curso), str(Niveles.entrando), str(current_scene.name) if current_scene != null else "ninguna"])


# ---------------------------------------------------------------------------------------------------------------- 6 · volver a bajar
func _caso_bajar_otra_vez() -> void:
	await _nueva({HiloDemo.F_VISTO: true, HiloDemo.F_FASE: 3, HiloDemo.F_VENCIDO: true, HiloDemo.F_GRIMORIO: true, HiloDemo.F_BRAZALETE: true, HiloDemo.F_NOTA: true})
	await avanzar_s(1.0)
	var d: Node = g.get("desenlace")
	_ok("6 bajar otra vez con el jefe vencido: sin jefe, sin barra", g.get("jefe") == null and d != null)
	_ok("6 con todo cogido, el grimorio y el brazalete no vuelven", d.get("_grimorio") == null and d.get("_brazalete") == null)
	_ok("6 con la carta dejada, la salida está desde el principio", maqueta.get_node_or_null("a_puesto") != null)
	_ok("6 es de día", is_equal_approx(CicloDia3D.HORA, 7.0))
func _caso_parcial() -> void:
	for clave in [HiloDemo.F_GRIMORIO,HiloDemo.F_BRAZALETE]:
		var f := {HiloDemo.F_VISTO:true,HiloDemo.F_VENCIDO:true,HiloDemo.F_FASE:3}
		f[clave] = true
		await _nueva(f)
		if clave == HiloDemo.F_BRAZALETE:
			Estado.i().agregar("brazal_resguardo",1)
		await avanzar_s(.5)
		g.get("desenlace").call("_recoger_legado")
		await avanzar(4)
		_ok("solo se lee el pendiente", _panel()!=null and _panel().paginas.size()==2)
		_ok("recarga parcial", Flags.i().tiene(HiloDemo.F_GRIMORIO) and Flags.i().tiene(HiloDemo.F_BRAZALETE) and Estado.i().cuenta("brazal_resguardo")==1)
		await _cerrar_paneles()
