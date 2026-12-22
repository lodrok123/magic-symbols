extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · PRUEBA DEL PUESTO DE LEONARDO (hito 4). Recorre el nivel ANDANDO (teclas WASD, `mover_hacia`):
##   1. de `desde_fraga` hasta la salida `a_hogar` (por la casa: puerta, hogar cerrado, hojas, vigas, hogar abierto);
##   2. de `desde_cueva` (dentro de la casa) hasta la salida `a_bosque`;
##   3. guarda y carga dentro de la casa y del piso, y mira que sin leer la última hoja el hogar no se abre;
##   4. los cofres de Suelo y Carga, las seis hojas y que el puesto viejo (PruebaCabanaGuardabosques) sigue montando sus dos salas.
## Las partidas van a una carpeta de prueba (`user://partidas_prueba_puesto/`): no toca las ranuras de Pablo ni las de la Raposa.
##   godot --headless --path . --script res://herramientas/prueba_puesto_leonardo.gd

const ESCENA: String = "res://escenas/PuestoLeonardo.tscn"
const ESCENA_VIEJA: String = "res://escenas/PruebaCabanaGuardabosques.tscn"
const ESCENA_STUB: String = "res://escenas/PruebaCabanaGuardabosques.tscn"     ## destino de los viajes: no hace falta que carguen los niveles vecinos
const CARPETA: String = "user://partidas_prueba_puesto/"
const RANURA: int = 7
const ESPERA_MS: int = 120000
const CELDA_DESDE_CUEVA: Vector2i = Vector2i(3, 39)
const CELDA_DESDE_FRAGA: Vector2i = Vector2i(18, 33)
const CELDA_A_BOSQUE: Vector2i = Vector2i(18, 35)
const CELDA_A_HOGAR: Vector2i = Vector2i(3, 38)
const RUTA_NORTE: Array = [Vector2i(18, 28), Vector2i(18, 24), Vector2i(18, 19), Vector2i(18, 14)]
const TOL_ESCALERA_U: float = 1.4

var _puesto: Node = null
var _pl: Node = null


func _escenario() -> void:
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"
	Niveles.registrar("PuestoLeonardo", ESCENA)
	Niveles.registrar("CuevaCanouro", ESCENA_STUB)
	Niveles.registrar("BosqueProto02", ESCENA_STUB)
	await _recorrido_desde_fraga()
	await _recorrido_desde_cueva()
	await _guardar_y_cargar()
	await _puesto_viejo()
	_limpiar()


# ---------------------------------------------------------------------------------------------------------------------- carga

func _cargar_nivel(entrada: String) -> void:
	Flags.i().desde_dic({"estados": {}, "flags": {}})
	Niveles.entrada_pendiente = entrada
	await cargar(ESCENA)
	current_scene = maqueta
	await _lista()
	_resolver()


func _lista() -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_MS and not Niveles._lista(self, maqueta):
		await process_frame
	var t1: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 20000 and not (maqueta.get_node_or_null("PuestoGuardabosques") != null and maqueta.get_node("PuestoGuardabosques").call("listo")):
		await process_frame
	await avanzar(30)


func _resolver() -> void:
	_puesto = maqueta.get_node_or_null("PuestoGuardabosques")
	_pl = maqueta.get_node_or_null("PuestoLeonardo")
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador if lanzador != null else null


func _salida(id: String) -> Node:
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and String(s.name) == id:
			return s
	return null


# ---------------------------------------------------------------------------------------------------------------------- 1. desde_fraga → a_hogar

func _recorrido_desde_fraga() -> void:
	await _cargar_nivel("desde_fraga")
	_ok("1 el nivel es PuestoLeonardo", String(maqueta.get("nivel")) == "PuestoLeonardo")
	_ok("1 están el puesto (salas) y el nodo de Leonardo", _puesto != null and _pl != null)
	_ok("1 aparece en desde_fraga (%s)" % str(CELDA_DESDE_FRAGA), celda_jugador().distance_to(Vector2(CELDA_DESDE_FRAGA)) <= 1.5, str(celda_jugador()))
	_ok("1 sin enemigos", get_nodes_in_group("goblin").is_empty() and get_nodes_in_group("enemigo").is_empty())
	_ok("1 es de noche y la hora está parada", CicloDia3D.es_noche() and CicloDia3D.DURACION_DIA_S == 0.0, "hora %.1f" % CicloDia3D.HORA)
	var a_h: Node = _salida("a_hogar")
	var a_b: Node = _salida("a_bosque")
	_ok("1 existe la salida a_hogar → CuevaCanouro:inicio", a_h != null and String(a_h.get("destino")) == "CuevaCanouro:inicio", str(a_h.get("destino")) if a_h != null else "falta")
	_ok("1 existe la salida a_bosque → BosqueProto02:desde_puesto", a_b != null and String(a_b.get("destino")) == "BosqueProto02:desde_puesto", str(a_b.get("destino")) if a_b != null else "falta")
	_ok("1 existen las entradas desde_fraga y desde_cueva", Niveles._entrada(self, "desde_fraga") != null and Niveles._entrada(self, "desde_cueva") != null)
	# a pie hacia el norte, hasta la casa
	for c in RUTA_NORTE:
		var llego: bool = await mover_hacia(c, s_andando(25.0), 0.8)
		_ok("1 andando llega a %s" % str(c), llego, "está en %s" % str(celda_jugador()))
	var puerta: Variant = _puesto.call("_puerta", "cabana")
	_ok("1 la casa tiene puerta", puerta != null)
	if puerta == null:
		return
	var celda_puerta: Vector2i = Terreno3D.celda_de(puerta as Vector3)
	print("INFO puerta de la casa en el mundo %s · casilla %s · jugadora en %s" % [str(puerta), str(celda_puerta), str(celda_jugador())])
	await mover_hacia(celda_puerta, s_andando(20.0), 0.6)
	var t: Array = _puesto.call("a_tiro")
	_ok("1 junto a la puerta la E dice «entrar en la casa»", t == ["entrar", "cabana"], str(t))
	_puesto.call("usar", t)
	await avanzar_s(2.0)
	_ok("1 dentro de la casa", String(_puesto.get("dentro")) == "cabana", str(_puesto.get("dentro")))
	_ok("1 la cámara de las salas es la activa", get_root().get_viewport().get_camera_3d() == _puesto.call("camara_salas"))
	_ok("1 dentro de la casa no llueve (meta fraga_bajo_techo)", jugador.has_meta("fraga_bajo_techo"))
	_ok("1 la flag del refugio queda puesta", Flags.i().tiene("fraga.puesto.refugio"))
	# el hogar está cerrado hasta las vigas
	colocar_jugador(Vector2i(3, 39))
	await avanzar(10)
	_ok("1 sin vigas el hogar no está abierto", not bool(_puesto.get("hogar_abierto")))
	var tt: Array = _puesto.call("a_tiro")
	_ok("1 sin vigas, junto al hogar la E NO baja", String(tt[0] if not tt.is_empty() else "") != "hogar", str(tt))
	var h_ult: HojaLeonardo = _pl.get("_hojas")["ultima"] as HojaLeonardo
	_ok("1 la última hoja no se ve ni se lee antes de la V", not h_ult.activa and not h_ult.visible)
	# la última hoja: tras leer la V
	var hv: HojaLeonardo = _pl.get("_hojas")["jornada5"] as HojaLeonardo
	_ok("1 la hoja V está en el piso", Terreno3D.celda_de(hv.global_position).y == 38)
	Flags.i().poner("fraga.leonardo.jornada5")
	await avanzar_s(0.5)
	_ok("1 con la hoja V leída aparece la última", h_ult.activa and h_ult.visible)
	colocar_jugador(Terreno3D.celda_de(h_ult.global_position) + Vector2i(0, 1))
	await avanzar(10)
	var vida_antes: float = float(jugador.get("vida"))
	_ok("1 junto a la última hoja se puede leer", h_ult.cerca())
	h_ult.usar()
	await avanzar(10)
	_ok("1 la última hoja abre su panel y pone su flag", h_ult.leyendo() and Flags.i().tiene("fraga.leonardo.ultima"))
	for i in 6:
		for p in h_ult.get_children():
			if p is PanelLectura and (p as PanelLectura).esta_abierto:
				(p as PanelLectura).siguiente()
		await avanzar(3)
	_ok("1 se cierra el panel y el juego no queda en pausa", not paused)
	await avanzar_s(11.0)
	_ok("1 tras la escena de las vigas la flag está puesta", Flags.i().tiene(HiloDemo.F_VIGAS))
	_ok("1 el hogar queda abierto", bool(_puesto.get("hogar_abierto")))
	_ok("1 la jugadora tiene el control y la misma vida", not bool(jugador.get("bloqueado")) and is_equal_approx(float(jugador.get("vida")), vida_antes), "vida %s" % str(jugador.get("vida")))
	_ok("1 la cámara vuelve a seguirla", not bool(_puesto.get("camara_libre")) and not bool(_puesto.get("ocupada")))
	colocar_jugador(Vector2i(3, 39))
	await avanzar(10)
	var th: Array = _puesto.call("a_tiro")
	_ok("1 con las vigas hechas, junto al hogar la E baja", th == ["hogar", ""], str(th))
	Niveles.ultimo_aviso = ""
	var antes_viajes: int = Niveles.viajes.size()
	_puesto.call("usar", th)
	await avanzar_s(1.0)
	var t0: int = Time.get_ticks_msec()
	while Niveles.en_curso and Time.get_ticks_msec() - t0 < ESPERA_MS:
		await process_frame
	_ok("1 bajar por el hogar viaja a CuevaCanouro:inicio", Niveles.viajes.size() > antes_viajes and String(Niveles.viajes[-1].get("a", "")).begins_with("CuevaCanouro"), str(Niveles.viajes[-1] if not Niveles.viajes.is_empty() else "sin viajes"))
	await _soltar_precargas()


# ---------------------------------------------------------------------------------------------------------------------- 2. desde_cueva → a_bosque

func _recorrido_desde_cueva() -> void:
	if maqueta != null and is_instance_valid(maqueta):
		root.remove_child(maqueta)
		maqueta.queue_free()
		await avanzar(5)
	await _cargar_nivel("desde_cueva")
	Flags.i().poner(HiloDemo.F_VIGAS)                       # se vuelve de la cueva: las vigas ya pasaron
	await avanzar_s(1.0)
	_ok("2 aparece en desde_cueva (%s)" % str(CELDA_DESDE_CUEVA), celda_jugador().distance_to(Vector2(CELDA_DESDE_CUEVA)) <= 1.5, str(celda_jugador()))
	_ok("2 aparece DENTRO de la casa (la sala se reconcilia)", String(_puesto.get("dentro")) == "cabana", str(_puesto.get("dentro")))
	_ok("2 la cámara de las salas es la activa", get_root().get_viewport().get_camera_3d() == _puesto.call("camara_salas"))
	_ok("2 la jugadora se pinta en la capa de las salas", _jugadora_en_capa())
	_ok("2 el hogar está abierto (vigas hechas)", bool(_puesto.get("hogar_abierto")))
	# a pie hasta la puerta y fuera
	var puerta: Variant = _puesto.call("_puerta", "cabana")
	var celda_puerta: Vector2i = Terreno3D.celda_de(puerta as Vector3)
	# dentro: de la entrada hacia el oeste (la salida de la sala es la casilla `llega`)
	var llega: Vector2i = _puesto.get("salas_def")["cabana"]["llega"]
	var ok_in: bool = await mover_hacia(llega, s_andando(20.0), 0.6)
	_ok("2 andando llega a la puerta de dentro %s" % str(llega), ok_in, str(celda_jugador()))
	var t: Array = _puesto.call("a_tiro")
	_ok("2 la E dice «salir»", t == ["salir", "cabana"], str(t))
	_puesto.call("usar", t)
	await avanzar_s(2.0)
	_ok("2 fuera de la casa", String(_puesto.get("dentro")) == "", str(_puesto.get("dentro")))
	_ok("2 la cámara del juego vuelve", get_root().get_viewport().get_camera_3d() != _puesto.call("camara_salas"))
	_ok("2 fuera, la jugadora no está en la capa de las salas", not _jugadora_en_capa())
	_ok("2 fuera vuelve la lluvia (sin meta de refugio)", not jugador.has_meta("fraga_bajo_techo"))
	_ok("2 sigue siendo de noche (la luna vuelve con el ciclo)", CicloDia3D.es_noche() and maqueta.get_node_or_null("CicloDia3D") != null and maqueta.get_node("CicloDia3D").is_processing())
	# hacia el sur por el pasillo y a la salida
	var sur: Array = [Vector2i(18, 14), Vector2i(18, 19), Vector2i(18, 24), Vector2i(18, 29), Vector2i(18, 33)]
	await mover_hacia(celda_puerta + Vector2i(0, 1), s_andando(15.0), 0.8)
	for c in sur:
		await mover_hacia(c, s_andando(25.0), 0.8)
	_ok("2 andando llega al pie del recinto", celda_jugador().distance_to(Vector2(CELDA_DESDE_FRAGA)) <= 2.5, str(celda_jugador()))
	var antes: int = Niveles.viajes.size()
	await mover_hacia(CELDA_A_BOSQUE, s_andando(10.0), 0.4)
	await avanzar_s(1.0)
	_ok("2 pisar a_bosque inicia el viaje a BosqueProto02:desde_puesto", Niveles.viajes.size() > antes and String(Niveles.viajes[-1].get("a", "")).begins_with("BosqueProto02"),
		str(Niveles.viajes[-1] if not Niveles.viajes.is_empty() else "sin viajes"))
	var t0: int = Time.get_ticks_msec()
	while Niveles.en_curso and Time.get_ticks_msec() - t0 < ESPERA_MS:
		await process_frame
	await _soltar_precargas()


func _jugadora_en_capa() -> bool:
	var pj: Node3D = jugador.get("pj") as Node3D
	var nodo: Node3D = pj if pj != null else jugador
	for v in nodo.find_children("*", "VisualInstance3D", true, false):
		if not (v is Light3D) and (v as VisualInstance3D).get_layer_mask_value(20):
			return true
	return false


# ---------------------------------------------------------------------------------------------------------------------- 3. guardar y cargar

func _guardar_y_cargar() -> void:
	if maqueta != null and is_instance_valid(maqueta) and String(maqueta.get("nivel")) != "PuestoLeonardo":
		maqueta = null
	await _cargar_nivel("desde_fraga")
	# sin leer la última hoja: el hogar no se abre
	Flags.i().poner("fraga.leonardo.jornada5")
	_puesto.call("entrar", "cabana")
	await avanzar_s(2.0)
	colocar_jugador(CELDA_DESDE_CUEVA)
	await avanzar_s(1.0)
	_ok("3 sin leer la última hoja, el hogar NO está abierto", not bool(_puesto.get("hogar_abierto")) and not Flags.i().tiene(HiloDemo.F_VIGAS))
	_ok("3 y la E junto al hogar no baja", not (_puesto.call("a_tiro") as Array).has("hogar"))
	_puesto.call("bajar_hogar")
	await avanzar_s(1.0)
	_ok("3 aunque se llame a bajar_hogar sin vigas no se viaja", not Niveles.en_curso)
	# guardar dentro de la casa
	var extra: Dictionary = Partida.extra_de(maqueta, jugador, celda_jugador())
	var pos_guardada: Vector3 = jugador.global_position
	_ok("3 se guarda dentro de la casa", Partida.guardar(RANURA, extra))
	await _recargar("la casa", pos_guardada, "cabana")
	# guardar dentro del piso
	_puesto.call("entrar", "piso")
	await avanzar_s(2.0)
	_ok("3 en el piso", String(_puesto.get("dentro")) == "piso", str(_puesto.get("dentro")))
	var en_el_piso: Vector3 = jugador.global_position
	_ok("3 se guarda dentro del piso", Partida.guardar(RANURA, Partida.extra_de(maqueta, jugador, celda_jugador())))
	await _recargar("el piso", en_el_piso, "piso")
	# bajar del piso a la casa por la escalera
	var tb: Array = _puesto.call("a_tiro")
	_ok("3 en el piso, junto a la boca la E dice «bajar»", tb == ["salir", "piso"], str(tb))
	_puesto.call("usar", tb)
	await avanzar_s(2.0)
	_ok("3 se baja a la casa (no al patio)", String(_puesto.get("dentro")) == "cabana", str(_puesto.get("dentro")))
	var te: Array = _puesto.call("a_tiro")
	_ok("3 junto a la escalera la E dice «subir»", te == ["entrar", "piso"], str(te))
	# la vigía
	_puesto.call("salir")
	await avanzar_s(2.0)
	var pv: Variant = _puesto.call("_puerta", "torre")
	colocar_jugador(Terreno3D.celda_de(pv as Vector3))
	await avanzar(10)
	var tv: Array = _puesto.call("a_tiro")
	_ok("3 en la puerta de la torre la E dice «subir a la vigía»", tv == ["entrar", "torre"], str(tv))
	_puesto.call("usar", tv)
	await avanzar_s(2.0)
	_ok("3 en la vigía es de noche (sol de la sala = luna)", String(_puesto.get("dentro")) == "torre" and (_puesto.call("nodo_sala", "torre") as Node).get_node("SolVigia").visible)
	_puesto.call("salir")
	await avanzar_s(2.0)
	Partida.borrar(RANURA)


## Tira el nivel, prepara «Continuar» desde la ranura y lo monta de nuevo: la sala, la cámara y la capa tienen que volver.
func _recargar(donde: String, pos: Vector3, sala: String) -> void:
	var ruta: String = maqueta.scene_file_path
	Flags.i().desde_dic({"estados": {}, "flags": {}})
	root.remove_child(maqueta)
	maqueta.queue_free()
	for _k in 5:
		await process_frame
	Partida.preparar_carga(RANURA)
	var nueva: Node = (load(ruta) as PackedScene).instantiate()
	root.add_child(nueva)
	current_scene = nueva
	maqueta = nueva
	await _lista()
	_resolver()
	await avanzar_s(1.0)
	var d: float = Vector2(jugador.global_position.x - pos.x, jugador.global_position.z - pos.z).length()
	_ok("3 al cargar en %s la jugadora está donde se guardó" % donde, d <= 1.2, "a %.2f u" % d)
	_ok("3 al cargar en %s la sala activa es «%s»" % [donde, sala], String(_puesto.get("dentro")) == sala, str(_puesto.get("dentro")))
	_ok("3 al cargar en %s la cámara de las salas es la activa" % donde, get_root().get_viewport().get_camera_3d() == _puesto.call("camara_salas"))
	_ok("3 al cargar en %s la jugadora se ve con la cámara de las salas" % donde, _jugadora_en_capa())
	_ok("3 al cargar en %s sigue de noche y la hora parada" % donde, CicloDia3D.es_noche() and CicloDia3D.DURACION_DIA_S == 0.0)


# ---------------------------------------------------------------------------------------------------------------------- 4. lo demás

func _puesto_viejo() -> void:
	if maqueta != null and is_instance_valid(maqueta):
		root.remove_child(maqueta)
		maqueta.queue_free()
		await avanzar(5)
	CicloDia3D.DURACION_DIA_S = 600.0
	await cargar(ESCENA_VIEJA)
	current_scene = maqueta
	await avanzar_s(3.0)
	var p: Node = maqueta.get_node_or_null("PuestoGuardabosques")
	_ok("4 el puesto viejo (cabaña del guardabosques) sigue montando sus dos salas", p != null and bool(p.call("listo")) and (p.get("_salas") as Dictionary).size() == 2,
		str((p.get("_salas") as Dictionary).keys()) if p != null else "sin nodo")
	_ok("4 y no es la variante de Leonardo", p != null and not bool(p.get("leonardo")))
	if p != null:
		var t: Array = p.call("a_tiro")
		_ok("4 su E sigue llevando a la trampilla del puesto viejo (sin hogar)", t.is_empty() or String(t[0]) != "hogar", str(t))


func _limpiar() -> void:
	for n in range(Partida.RANURAS_MAX + 2):
		Partida.borrar(n)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA))
	Partida.carpeta = Partida.CARPETA_DEFECTO
	Partida.ruta_flags_v1 = Partida.RUTA_FLAGS_V1
	Partida.ruta_misiones_v1 = Partida.RUTA_MISIONES_V1
	Partida.continuar = false
	Partida.ranura_a_cargar = -1
