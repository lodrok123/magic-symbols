extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · PRUEBA DEL PUESTO DE LEONARDO (hito 4). Recorre el nivel ANDANDO (teclas WASD, `mover_hacia`):
##   1. de `desde_fraga` hasta la salida `a_hogar` (por la casa: puerta, hogar cerrado, hojas, vigas, hogar abierto);
##   2. de `desde_cueva` (dentro de la casa) hasta la salida `a_bosque`;
##   3. guarda y carga dentro de la casa y del piso, y mira que sin leer la última hoja el hogar no se abre;
##   4. los cofres de Suelo y Carga, las seis hojas y que el puesto viejo (PruebaCabanaGuardabosques) sigue montando sus dos salas.
##   5. 24/12: las tres salas traídas al este, las hojas I-III junto a ellas, la tensión (una vez; ninguna con el Canouro vencido) y el tronco de la vuelta corta.
## Las partidas van a una carpeta de prueba (`user://partidas_prueba_puesto/`): no toca las ranuras de Pablo ni las de la Raposa.
##   godot --headless --path . --script res://herramientas/prueba_puesto_leonardo.gd

const ESCENA: String = "res://escenas/PuestoLeonardo.tscn"
const ESCENA_VIEJA: String = "res://escenas/PruebaCabanaGuardabosques.tscn"
const ESCENA_STUB: String = "res://escenas/PruebaCabanaGuardabosques.tscn"     ## destino de los viajes: no hace falta que carguen los niveles vecinos
var CARPETA: String = "user://partidas_prueba_puesto_%d/" % OS.get_process_id()      ## una por proceso: varias partes a la vez no se pisan
const RANURA: int = 7
const ESPERA_MS: int = 120000
const CELDA_DESDE_CUEVA: Vector2i = Vector2i(3, 39)
const CELDA_DESDE_FRAGA: Vector2i = Vector2i(72, 38)
const CELDA_A_BOSQUE_ESTE: Vector2i = Vector2i(72, 40)
const CELDA_PIE: Vector2i = Vector2i(18, 33)            ## el pie del recinto, sobre la vuelta corta
## De la llegada a la casa por delante de las tres salas (franja baja de cada una).
const RUTA_ESTE: Array = [Vector2i(72, 35), Vector2i(71, 33), Vector2i(68, 33), Vector2i(63, 33), Vector2i(58, 33), Vector2i(55, 33), Vector2i(53, 31), Vector2i(49, 31), Vector2i(44, 30), Vector2i(41, 30), Vector2i(38, 31), Vector2i(36, 32), Vector2i(31, 33), Vector2i(27, 33), Vector2i(23, 33), Vector2i(20, 33), Vector2i(18, 32)]
const CELDA_A_BOSQUE: Vector2i = Vector2i(18, 35)
const CELDA_A_HOGAR: Vector2i = Vector2i(3, 38)
const RUTA_NORTE: Array = [Vector2i(18, 28), Vector2i(18, 24), Vector2i(18, 19), Vector2i(18, 14), Vector2i(18, 12)]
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
	var partes: PackedStringArray = OS.get_cmdline_user_args()             # 24/12: sin argumentos, todas; con ellos, solo esas (se pueden lanzar a la vez: cada una con su carpeta)
	for parte in ["recorrido_desde_fraga", "omitir_vigas", "hojas_y_tension", "sin_tension_vencido", "recorrido_desde_cueva", "guardar_y_cargar", "puesto_viejo"]:
		if partes.is_empty() or partes.has(parte):
			await call("_" + parte)
	_limpiar()


# ---------------------------------------------------------------------------------------------------------------------- carga

## Fuera cualquier nivel que quede (los viajes de la prueba dejan montado el de destino, con su propio lanzador y su jugadora).
func _quitar_niveles() -> void:
	for n in root.get_children():
		if n != reloj and n is Node3D and n.get("nivel") != null:
			root.remove_child(n)
			n.queue_free()
	maqueta = null
	await avanzar(5)


func _cargar_nivel(entrada: String) -> void:
	await _quitar_niveles()
	Flags.i().desde_dic({"estados": {}, "flags": {}})
	Niveles.entrada_pendiente = entrada
	await cargar(ESCENA)
	current_scene = maqueta
	await _lista()
	_resolver()
	# Una carga suelta no pasa por `Niveles.ir_a`: se la coloca en la entrada como hace el viaje.
	Niveles.colocar(maqueta, Niveles._entrada(self, entrada))
	Niveles.entrada_pendiente = ""
	await avanzar(10)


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
	_ok("1 existe la salida a_bosque_este → BosqueProto02:desde_puesto", _salida("a_bosque_este") != null and String(_salida("a_bosque_este").get("destino")) == "BosqueProto02:desde_puesto" and Terreno3D.celda_de((_salida("a_bosque_este") as Node3D).global_position) == CELDA_A_BOSQUE_ESTE)
	_salas_del_este()
	# a pie desde la llegada, cruzando las tres salas
	for c in RUTA_ESTE:
		var llego_e: bool = await mover_hacia(c, s_andando(20.0), 0.8)
		_ok("1 andando llega a %s" % str(c), llego_e, "está en %s" % str(celda_jugador()))
	_ok("1 al cruzar la unión suenan los pasos de detrás (una vez)", (_pl.get("sucesos") as Array).count("pasos") == 1, str(_pl.get("sucesos")))
	_ok("1 pasar andando no mueve las rocas", _celda_de_pieza("cat3_roca") == Vector2i(58, 30) and _celda_de_pieza("cat14_rg") == Vector2i(48, 30) and _celda_de_pieza("cat14_rp") == Vector2i(45, 29) and _celda_de_pieza("cat15_rg") == Vector2i(26, 30) and _celda_de_pieza("cat15_rp") == Vector2i(34, 30))
	# y hacia el norte, hasta la casa
	for c in RUTA_NORTE:
		var llego: bool = await mover_hacia(c, s_andando(25.0), 0.8)
		_ok("1 andando llega a %s" % str(c), llego, "está en %s" % str(celda_jugador()))
	var puerta: Variant = _puesto.call("_puerta", "cabana")
	_ok("1 la casa tiene puerta", puerta != null)
	if puerta == null:
		return
	var celda_puerta: Vector2i = Terreno3D.celda_de(puerta as Vector3)
	print("INFO puerta de la casa en el mundo %s · casilla %s · jugadora en %s" % [str(puerta), str(celda_puerta), str(celda_jugador())])
	var en_puerta: bool = await mover_hacia(celda_puerta, s_andando(20.0), 0.6)
	if not en_puerta:
		_que_estorba()
	_ok("1 andando llega a la puerta de la casa", en_puerta, "está en %s" % str(jugador.global_position))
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
	await avanzar_s(4.0)
	_ok("1 la escena de las vigas corre, con su cámara y sin control", _pl.get("_cabana") != null and bool(_puesto.get("camara_libre")) and bool(jugador.get("bloqueado")))
	var pos_antes: Vector3 = (_pl.get("_cabana") as Node).get("_antes")["jug"]
	await avanzar_s(22.0)
	_ok("1 la escena deja todo como estaba (sitio, animación, luces suyas fuera)", _pl.get("_cabana") == null and jugador.global_position.distance_to(pos_antes) < 0.3 and ((jugador.get("pj") as Pj3D).arbol() as AnimationTree).active, str(jugador.global_position))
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


## 25/12: la escena de las vigas se omite con Espacio y deja lo mismo que vista entera.
func _omitir_vigas() -> void:
	await _cargar_nivel("desde_cueva")
	Flags.i().poner("fraga.leonardo.jornada5")
	Flags.i().poner("fraga.leonardo.ultima")
	for i in 80:
		if _pl.get("_cabana") != null:
			break
		if i == 10 and String(_puesto.get("dentro")) == "cabana":
			_pl.call("_al_entrar", "cabana")                 # cargada con la última hoja leída
		await avanzar_s(0.25)
	_ok("6 con la última hoja leída, la escena empieza sola", _pl.get("_cabana") != null)
	await avanzar_s(1.0)
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.pressed = true
	Input.parse_input_event(ev)
	await avanzar_s(0.8)
	_ok("6 Espacio la omite", _pl.get("_cabana") == null and not bool(_puesto.get("camara_libre")))
	_ok("6 y queda igual que vista: flag, hogar, control y cámara", Flags.i().tiene(HiloDemo.F_VIGAS) and bool(_puesto.get("hogar_abierto")) and not bool(jugador.get("bloqueado")) and is_equal_approx((_puesto.call("camara_salas") as Camera3D).fov, 42.0))
	_ok("6 la última hoja sigue en su sitio", ((_pl.get("_hojas") as Dictionary)["ultima"] as Node3D).visible)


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
	var ok_in: bool = await mover_hacia(llega, s_andando(20.0), 0.3)          # arrimada a la puerta: a 0,6 casillas aún mandaba la E del hogar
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
	_ok("2 andando llega al pie del recinto", celda_jugador().distance_to(Vector2(CELDA_PIE)) <= 2.5, str(celda_jugador()))
	# la vuelta corta, cerrada con el tronco hasta vencer al Canouro
	var antes_t: int = Niveles.viajes.size()
	_ok("2 sin vencer al Canouro el tronco tapa a_bosque", Terreno3D.bloqueada(CELDA_A_BOSQUE) and Terreno3D.bloqueada(CELDA_A_BOSQUE + Vector2i(1, 0)) and maqueta.get_node_or_null("TroncoVuelta") != null)
	var entro: bool = await mover_hacia(CELDA_A_BOSQUE, s_andando(6.0), 0.4)
	await avanzar_s(1.0)
	_ok("2 y no se viaja", not entro and Niveles.viajes.size() == antes_t and not Niveles.en_curso, str(celda_jugador()))
	await mover_hacia(CELDA_PIE, s_andando(6.0), 0.6)
	Flags.i().poner(HiloDemo.F_VENCIDO)
	await avanzar_s(0.6)
	_ok("2 vencido el Canouro, el paso queda libre", not Terreno3D.bloqueada(CELDA_A_BOSQUE) and not Terreno3D.bloqueada(CELDA_A_BOSQUE + Vector2i(1, 0)) and maqueta.get_node_or_null("TroncoVuelta") == null)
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
	# Se baja a una casilla (2,3 u) de la escalera y la E vale a 1,4 u: se la arrima a 1,1 u (andando, la calibración de `mover_hacia` choca con los muebles).
	var junto: Vector3 = Terreno3D.centro_de(Vector2i(5, 39), jugador.global_position.y) + Vector3(-1.1, 0.0, 0.0)
	jugador.global_position = junto
	(jugador.get("pj") as Node3D).global_position = junto
	await avanzar(10)
	var te: Array = _puesto.call("a_tiro")
	_ok("3 junto a la escalera la E dice «subir»", te == ["entrar", "piso"], "%s en %s" % [str(te), str(jugador.global_position)])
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


# ---------------------------------------------------------------------------------------------------------------------- 5. el Bosque 03 en uno

func _celda_de_pieza(id: String) -> Vector2i:
	var n: Node = (maqueta.get_node("Puzles") as Puzle3D).nodo(id)
	return n.get("celda") if n != null else Vector2i(-1, -1)


func _salas_del_este() -> void:
	var z: Puzle3D = maqueta.get_node("Puzles") as Puzle3D
	var malos: Array = z.avisos.filter(func(a: String) -> bool: return a.contains("cat3_") or a.contains("cat14_") or a.contains("cat15_"))
	_ok("5 las tres salas montan sin avisos", malos.is_empty(), str(malos))
	var faltan: Array = ["cat3_roca", "cat3_reja", "cat3_cofre", "cat14_rg", "cat14_rp", "cat14_rb", "cat14_rj", "cat14_cofre", "cat15_rg", "cat15_rj", "cat15_cofre"].filter(func(i: String) -> bool: return z.nodo(i) == null)
	_ok("5 están sus piezas", faltan.is_empty(), str(faltan))
	var c15: Node = z.nodo("cat15_cofre")
	_ok("5 el cofre de La hondonada es épico y lleva solo el fragmento de savia", c15 != null and String(c15.get("calidad")) == "epico" and (c15.get("da") as Array).size() == 1 and String((c15.get("da") as Array)[0]["que"]) == "fragmento_savia" and int((c15.get("da") as Array)[0]["n"]) == 1, str(c15.get("da")) if c15 != null else "falta")
	var cs: Node = z.nodo("b3_cofre_suelo")
	_ok("5 el cofre de Suelo está en la llegada y el de Carga donde estaba", cs != null and Vector2(cs.get("celda")).distance_to(Vector2(CELDA_DESDE_FRAGA)) <= 5.0 and _celda_de_pieza("b3_cofre_carga") == Vector2i(20, 11))


func _leer_hoja(id: String) -> void:
	var h: HojaLeonardo = _pl.get("_hojas")[id] as HojaLeonardo
	colocar_jugador(Terreno3D.celda_de(h.global_position) + Vector2i(1, 0))
	await avanzar(10)
	_ok("5 la hoja %s está a la vista y se puede leer" % id, h.visible and h.cerca(), str(Terreno3D.celda_de(h.global_position)))
	h.usar()
	await avanzar(10)
	for i in 6:
		for p in h.get_children():
			if p is PanelLectura and (p as PanelLectura).esta_abierto:
				(p as PanelLectura).siguiente()
		await avanzar(3)
	_ok("5 la hoja %s se cierra y deja su flag" % id, not paused and Flags.i().tiene("fraga.leonardo." + id))


func _hojas_y_tension() -> void:
	if maqueta != null and is_instance_valid(maqueta):
		root.remove_child(maqueta)
		maqueta.queue_free()
		await avanzar(5)
	await _cargar_nivel("desde_fraga")
	var hojas: Dictionary = _pl.get("_hojas")
	for k in [["jornada1", Vector2i(62, 34)], ["jornada2", Vector2i(42, 31)], ["jornada3", Vector2i(33, 34)]]:
		_ok("5 la hoja %s está junto a su sala, en %s" % [k[0], str(k[1])], Terreno3D.celda_de((hojas[k[0]] as Node3D).global_position) == k[1])
	await _leer_hoja("jornada1")
	await _leer_hoja("jornada1")
	await _leer_hoja("jornada2")
	await _leer_hoja("jornada3")
	_ok("5 la hoja III trae los dos ojos", _pl.get("_ojos") != null and (_pl.get("_ojos") as Node).get_child_count() == 2)
	await avanzar_s(5.5)
	_ok("5 los ojos se apagan solos", _pl.get("_ojos") == null)
	for i in 2:
		colocar_jugador(Vector2i(53, 32))
		await avanzar_s(0.5)
		colocar_jugador(Vector2i(60, 33))
		await avanzar_s(0.5)
	var s: Array = _pl.get("sucesos")
	_ok("5 cada suceso de tensión ocurre una sola vez", s.count("golpes") == 1 and s.count("crujido") == 1 and s.count("ojos") == 1 and s.count("pasos") == 1 and s.size() == 4, str(s))
	_ok("5 y queda apuntado en la partida", ["golpes", "pasos", "crujido", "ojos"].all(func(n: String) -> bool: return Flags.i().tiene("fraga.tension." + n)))
	_ok("5 sin daño y sin quitar el control", not bool(jugador.get("bloqueado")) and float(jugador.get("vida")) >= Estado.i().vida_max - 0.1)


func _sin_tension_vencido() -> void:
	if maqueta != null and is_instance_valid(maqueta):
		root.remove_child(maqueta)
		maqueta.queue_free()
		await avanzar(5)
	await _cargar_nivel("desde_fraga")
	Flags.i().poner(HiloDemo.F_VENCIDO)
	await avanzar_s(0.5)
	for n in ["jornada1", "jornada2", "jornada3"]:
		await _leer_hoja(n)
	colocar_jugador(Vector2i(53, 32))
	await avanzar_s(0.8)
	_ok("5 con el Canouro vencido no hay tensión", (_pl.get("sucesos") as Array).is_empty() and _pl.get("_ojos") == null and not Flags.i().tiene("fraga.tension.pasos"), str(_pl.get("sucesos")))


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


## Con qué choca la jugadora donde se ha quedado parada.
func _que_estorba() -> void:
	var esf := SphereShape3D.new()
	esf.radius = 0.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = esf
	q.transform.origin = jugador.global_position + Vector3.UP * 0.8
	q.collision_mask = 0xFFFFFFFF
	for h in jugador.get_world_3d().direct_space_state.intersect_shape(q, 16):
		var n: Node3D = h["collider"] as Node3D
		print("INFO estorba %s en %s" % [n.get_path(), n.global_position])
