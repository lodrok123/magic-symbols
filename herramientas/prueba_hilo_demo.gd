extends SceneTree
## 22/12/2026 · Prueba corta de `HiloDemo` (flags y misiones) y de `PanelLectura` (pausa, páginas, señales, teclas). Sin cargar niveles.
##   python turno.py hilo_demo 300 -- --fixed-fps 30 --script res://herramientas/prueba_hilo_demo.gd
## Con --ventana y `-- captura`, además guarda user://panel_lectura.png (lo mira quien revisa).

var _fallos: int = 0


class Rival extends Node:
	var n: int = 0
	func _input(event: InputEvent) -> void:
		if event is InputEventKey:
			n += 1


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	_flags_validas()
	_misiones()
	await _panel()
	if "captura" in OS.get_cmdline_user_args():
		await _captura()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _flags_validas() -> void:
	var consts: Dictionary = (load("res://nucleo/hilo_demo.gd") as GDScript).get_script_constant_map()
	var n: int = 0
	for k in consts:
		if String(k).begins_with("F_"):
			n += 1
			_ok("flag válida " + String(k), Flags.nombre_valido(String(consts[k])), String(consts[k]))
	_ok("las diez flags del contrato y las dos de Sumicio", n == 12, "n=%d" % n)


func _unica(mi: Misiones, id: String) -> Dictionary:
	return mi.get_mision(id)


func _misiones() -> void:
	# 1) fraga_refugio con un objetivo (como la define fraga_cailiag.gd) pasa a dos y no se duplica.
	Flags.nuevo()
	var mi: Misiones = Misiones.nuevo()
	mi.definir({"id": HiloDemo.M_REFUGIO, "titulo": "El puesto abandonado", "tipo": "principal", "objetivos": [HiloDemo.TXT_REFUGIO]})
	mi.activar(HiloDemo.M_REFUGIO)
	Flags.i().poner(HiloDemo.F_PUESTO)
	HiloDemo.sincronizar(HiloDemo.N_PUESTO)
	var m: Dictionary = _unica(mi, HiloDemo.M_REFUGIO)
	_ok("refugio: dos objetivos", (m["objetivos"] as Array).size() == 2 and m["estado"] == "activa")
	_ok("refugio: el primer pendiente sigue siendo «busca refugio»", mi.objetivo_actual(HiloDemo.M_REFUGIO) == HiloDemo.TXT_REFUGIO)
	HiloDemo.sincronizar(HiloDemo.N_PUESTO)
	_ok("refugio: idempotente", _unica(mi, HiloDemo.M_REFUGIO) == m)
	Flags.i().poner(HiloDemo.F_VIGAS)
	HiloDemo.sincronizar(HiloDemo.N_PUESTO)
	_ok("vigas: objetivo 0 hecho y «Baja por el hogar»", mi.objetivo_actual(HiloDemo.M_REFUGIO) == HiloDemo.TXT_HOGAR)
	# 2) grimorio: nace una vez, se sigue, cierra fraga_refugio.
	Flags.i().poner(HiloDemo.F_GRIMORIO)
	HiloDemo.sincronizar(HiloDemo.N_CUEVA)
	_ok("grimorio: misión activa con dos objetivos", mi.estado(HiloDemo.M_GRIMORIO) == "activa" and mi.progreso(HiloDemo.M_GRIMORIO).y == 2)
	_ok("grimorio: refugio completa y se sigue el grimorio", mi.estado(HiloDemo.M_REFUGIO) == "completa" and mi.seguida_id() == HiloDemo.M_GRIMORIO)
	mi.seguir("")
	HiloDemo.sincronizar(HiloDemo.N_CUEVA)
	_ok("grimorio: no se vuelve a seguir solo", mi.seguida_id() == "")
	Flags.i().poner(HiloDemo.F_PERMISO)
	HiloDemo.sincronizar(HiloDemo.N_BOSQUE2)
	_ok("permiso marca el objetivo 0", mi.progreso(HiloDemo.M_GRIMORIO).x == 1)
	Flags.i().poner(HiloDemo.F_ADMITIDA)
	HiloDemo.sincronizar(HiloDemo.N_SUMICIO)
	_ok("admitida completa el grimorio", mi.estado(HiloDemo.M_GRIMORIO) == "completa")
	# 3) camino de Gondemunde: solo con el encargo; se cierra fuera de la ronda.
	_ok("camino: aún no existe", not mi.existe(HiloDemo.M_CAMINO))
	Flags.i().poner(HiloDemo.F_ENCARGO)
	HiloDemo.sincronizar(HiloDemo.N_SUMICIO)
	_ok("camino: activa", mi.estado(HiloDemo.M_CAMINO) == "activa")
	HiloDemo.sincronizar("Ruinas_01")
	_ok("camino: completa al pisar Gondemunde", mi.estado(HiloDemo.M_CAMINO) == "completa")
	# 4) fraga_refugio ya completa y aún sin grimorio (carrera con refugio3): se reabre con el segundo objetivo.
	Flags.nuevo()
	mi = Misiones.nuevo()
	mi.definir({"id": HiloDemo.M_REFUGIO, "titulo": "x", "tipo": "principal", "objetivos": [HiloDemo.TXT_REFUGIO]})
	mi.activar(HiloDemo.M_REFUGIO)
	mi.objetivo_hecho(HiloDemo.M_REFUGIO, 0)
	_ok("carrera: la de un objetivo se cierra sola", mi.estado(HiloDemo.M_REFUGIO) == "completa")
	HiloDemo.sincronizar(HiloDemo.N_PUESTO)
	_ok("carrera: se reabre con el objetivo 0 hecho", mi.estado(HiloDemo.M_REFUGIO) == "activa" and mi.progreso(HiloDemo.M_REFUGIO) == Vector2i(1, 2))
	_ok("carrera: vuelve a seguirse", mi.seguida_id() == HiloDemo.M_REFUGIO)
	# 5) sin misión previa: no se crea fuera del puesto ni sin el ritual.
	Flags.nuevo()
	mi = Misiones.nuevo()
	HiloDemo.sincronizar(HiloDemo.N_BOSQUE2)
	Flags.i().poner(HiloDemo.F_PUESTO)
	HiloDemo.sincronizar(HiloDemo.N_BOSQUE2)
	_ok("sin puesto no se crea refugio", not mi.existe(HiloDemo.M_REFUGIO))
	HiloDemo.sincronizar(HiloDemo.N_PUESTO)
	_ok("dentro del puesto con el ritual hecho sí", mi.existe(HiloDemo.M_REFUGIO) and mi.progreso(HiloDemo.M_REFUGIO).y == 2)
	# 6) admitida sin grimorio (partida vieja): no se inventa la misión.
	Flags.nuevo()
	mi = Misiones.nuevo()
	Flags.i().poner(HiloDemo.F_ADMITIDA)
	HiloDemo.sincronizar(HiloDemo.N_SUMICIO)
	_ok("admitida sin grimorio: no hay misión del grimorio", not mi.existe(HiloDemo.M_GRIMORIO))
	Flags.nuevo()
	Misiones.nuevo()


func _tecla(codigo: Key, pulsada: bool) -> InputEventKey:
	var e: InputEventKey = InputEventKey.new()
	e.keycode = codigo
	e.physical_keycode = codigo
	e.pressed = pulsada
	return e


## Las teclas entran por el camino real (Input → bucle principal → ventana), que push_input directo no hacía llegar a _input.
func _pulsar(e: InputEventKey) -> void:
	Input.parse_input_event(e)
	await process_frame
	await process_frame


func _panel() -> void:
	await process_frame
	var rival: Rival = Rival.new()
	rival.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(rival)                 # añadido ANTES que el panel: recibe `_input` después (como el nodo de la Fraga)
	var abiertos: Array = [0, 0]
	var panel: PanelLectura = PanelLectura.leer(root, "Hoja V", ["Primera página.", "Segunda página.", "Tercera."],
		func() -> void: abiertos[0] += 1, func() -> void: abiertos[1] += 1)
	_ok("panel: señal abierto al abrir", abiertos[0] == 1)
	_ok("panel: pausa el juego", paused and panel.esta_abierto)
	await _pulsar(_tecla(KEY_E, true))
	_ok("panel: la E dentro de la guarda no pasa de página", panel.pagina == 0)
	await _pulsar(_tecla(KEY_A, true))
	_ok("una tecla ajena sí llega al rival (el canal de pruebas funciona)", rival.n == 1, "n=%d" % rival.n)
	await create_timer(0.4, true, false, true).timeout
	await _pulsar(_tecla(KEY_E, true))
	await _pulsar(_tecla(KEY_E, false))
	_ok("panel: E pasa a la página 2", panel.pagina == 1)
	_ok("panel: sin límite de tiempo (sigue abierto)", panel.esta_abierto)
	panel._boton.pressed.emit()
	_ok("panel: el botón pasa a la página 3", panel.pagina == 2)
	_ok("panel: última página dice Cerrar", panel._boton.text == PanelLectura.TXT_CERRAR)
	await _pulsar(_tecla(KEY_ENTER, true))
	_ok("panel: Intro en la última cierra (señal cerrado)", abiertos[1] == 1)
	_ok("panel: devuelve el juego", not paused)
	_ok("el rival no recibió E, Intro ni Escape (solo la A)", rival.n == 1, "n=%d" % rival.n)
	_ok("panel: se libera al cerrar", not is_instance_valid(panel))
	# Escape cierra y respeta una pausa anterior.
	paused = true
	var cerro2: Array = [0]
	PanelLectura.leer(root, "Carta", ["Una sola página."], Callable(), func() -> void: cerro2[0] += 1)
	await create_timer(0.4, true, false, true).timeout
	await _pulsar(_tecla(KEY_ESCAPE, true))
	_ok("panel: Escape cierra", cerro2[0] == 1)
	_ok("panel: no quita una pausa que ya estaba", paused)
	paused = false
	rival.queue_free()


func _captura() -> void:
	var texto: String = "Mid: hoy he vuelto a oír la madera. Alguien ha cortado las vigas del hogar desde dentro, y no fue para huir. " \
		+ "Si lees esto, baja con cuidado: el Canouro no duerme, solo espera a que la lumbre se apague. " \
		+ "Deja la carta donde la encontré y no cuentes en Sumicio lo que viste en la cueva."
	var p: PanelLectura = PanelLectura.leer(root, "Hoja V · Leonardo", [texto, "Segunda página de la hoja."])
	for i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("user://panel_lectura.png")
	print("CAPTURA ", ProjectSettings.globalize_path("user://panel_lectura.png"), " ", img.get_size())
	p.cerrar()
