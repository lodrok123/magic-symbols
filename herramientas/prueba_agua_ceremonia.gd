extends "res://herramientas/prueba_sumicio_agua.gd"
## 31/12/2026: LA CEREMONIA DEL AGUA Y LA CUARTA PÁGINA.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_agua_ceremonia.gd
## Por partes, a la vez: -- solo=entera|cortada|llenas|escape|pagina
## A. El cofre de Marimanta: sello y flag ANTES del espectáculo; lo dibuja ella (ratón) en la primera página libre, con su letra; la frase de Marimanta al acabar; no se repite.
##    Cortada a medias (guardar y cargar) no deja el cofre abierto sin agua. Con las páginas llenas no pisa ninguna.
## B. La cuarta página: solo con el encargo entregado (en el acto, al volver a otro nivel, al cargar y en partidas de antes); sin él, 3 en Gondemunde.

func _correr() -> void:
	Partida.carpeta = "user://partidas_prueba_agua_ceremonia/"
	Partida.AUTOGUARDADO = false
	var solo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=")
			Partida.carpeta = "user://partidas_prueba_agua_ceremonia_%s/" % solo
	var partes := {"entera": _a_entera, "cortada": _a_cortada, "llenas": _a_llenas, "escape": _a_escape, "pagina": _b_pagina}
	if solo != "" and not partes.has(solo):
		_ok("la parte «%s» existe" % solo, false)
	for p in partes:
		if solo == "" or solo == p:
			await (partes[p] as Callable).call()
	# El juego carga por adelantado los niveles vecinos: cerrar a mitad de esa carga saca errores de script que no son de la prueba.
	for ruta: String in Niveles.ESCENAS.values():
		while ResourceLoader.load_threaded_get_status(ruta) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await process_frame
	Partida.borrar(Partida.RANURA_AUTO)
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## Deja a Mid en el despacho, junto al cofre del agua y con él listo.
func _ante_el_cofre() -> Node:
	await _nuevo_y_montar()
	var v: Node = _visita()
	v._entrar(_maq().torre, true)
	v._sala_torre.ir_a_planta(4)
	for i in range(v.AUDIENCIA.size()):
		v._hablar_con_marimanta()
	v._mid.position = _maq().cofre.global_position + Vector3(0, 0, 1.0)
	v._entregar_uniforme()
	await _esperar_cofre_listo()
	_junto_al_cofre_agua()
	for i in 10:
		await process_frame
	return v


func _lanz() -> Lanzador3D:
	return get_first_node_in_group("spellcaster") as Lanzador3D


func _sellos_de_paginas() -> Array:
	var l := _lanz()
	return range(4).map(func(i: int) -> int: return int(l.pages[i]["element"]))


## El ratón repasa la guía de la ceremonia trazo a trazo.
func _dibujar(c: CeremoniaCofre3D) -> void:
	for n in 400:
		if c.dibujo != "dibujando":
			return
		var i: int = c._trazo_i
		c._repasar(c._punto_guia(i, c._trazo_s + 0.03 if not (c._mios[i] as PackedVector2Array).is_empty() else 0.0))
		await process_frame


func _a_entera() -> void:
	var v: Node = await _ante_el_cofre()
	var mid0: Vector3 = v._mid.position
	var luz0: float = (v._sala_torre.camara as Camera3D).environment.ambient_light_energy
	_ok("A0 antes: sin agua y 3 páginas", not EncargoMarimanta.tiene_agua() and Repertoire.pages_available(Grimorio.PAGES) == 3)
	v._interactuar()
	var c: CeremoniaCofre3D = v._ceremonia
	_ok("A1 la E monta la ceremonia del cofre", c != null and c.activa and c.sello == "agua")
	_ok("A2 el sello y la flag están ANTES del espectáculo", EncargoMarimanta.tiene_agua() and Flags.i().tiene(EncargoMarimanta.COFRE_AGUA) and Repertoire.element_active("agua"))
	c.dibujo_en_prueba = true
	var fases: Array = []
	var antes: Array = _sellos_de_paginas()
	for i in 1500:
		if not fases.has(c.fase):
			fases.append(c.fase)
		if c.dibujo == "dibujando" or c.esperando_input:
			break
		await process_frame
	_ok("A3 anticipación, apertura, runa, libro y dibujo", ["apertura", "runa", "dibujo"].all(func(f: String) -> bool: return fases.has(f)) and c.dibujo == "dibujando", str(fases))
	print("   empujón: %.2f u · Mid %s → %s · suelo y=%.2f" % [c.empuje_dist, mid0, v._mid.position, v._mid.position.y])
	_ok("A3b Mid no sale del despacho ni se hunde", absf(v._mid.position.y - mid0.y) < 0.3 and v._mid.position.distance_to(mid0) < 2.0, str(v._mid.position))
	_ok("A3c la cámara de la ceremonia conserva el fondo en penumbra de la torre", get_root().get_camera_3d().environment == v._sala_torre.camara.environment)
	await _dibujar(c)
	_ok("A4 el sello lo acaba ella", c.dibujo == "suyo", c.dibujo)
	for i in 600:
		if c.esperando_input:
			break
		await process_frame
	_ok("A5 sale la lámina del agua con Continuar", c.esperando_input and c._lamina != null and c._lamina.id == "agua")
	var pag: int = c.pagina_equipada
	_ok("A6 queda en una página que estaba libre, seleccionada", pag >= 0 and pag < 3 and antes[pag] == Runes.Type.NONE and _lanz().page == pag
		and int(_lanz().pages[pag]["element"]) == int(Grimorio.GESTURE_TO_RUNE["agua"]), "página %d · %s" % [pag, str(antes)])
	_ok("A6b con SU letra", not _lanz().letra("sello", "agua", pag).is_empty())
	_ok("A6c sin tocar las demás", range(3).all(func(i: int) -> bool: return i == pag or int(_lanz().pages[i]["element"]) == antes[i]))
	await _terminar_ceremonia()
	for i in 90:
		await process_frame
	_ok("A7 al acabar, la frase de Marimanta", String(v._dialogo.text).contains("El sello del agua") and String(v._dialogo.text).contains("fuera te enseño"), v._dialogo.text)
	_ok("A8 se restaura todo: cámara de la torre, luz, Mid suelta y cofre abierto", get_root().get_camera_3d() == v._sala_torre.camara
		and is_equal_approx((v._sala_torre.camara as Camera3D).environment.ambient_light_energy, luz0) and not bool(v._mid.get("animacion_externa"))
		and String(v._cofre_agua.estado_nombre()) == "abierto" and v._sala_torre.planta == 4, "planta %d, cofre %s" % [v._sala_torre.planta, v._cofre_agua.estado_nombre()])
	_ok("A9 el aviso dice la página", String(v._pista.text).contains("página %d" % (pag + 1)), v._pista.text)
	_ok("A10 camino de Gondemunde abierto y 3 páginas", _maq().salida_gondemunde != null and Repertoire.pages_available(Grimorio.PAGES) == 3)
	await _remontar()
	v = _visita()
	_ok("A11 al volver a entrar no se repite", v._ceremonia == null and not v._ante_cofre_agua() and String(v._cofre_agua.estado_nombre()) == "abierto")


## Cortada: se cambia de nivel a media anticipación, y aparte se guarda y carga a media ceremonia.
func _a_cortada() -> void:
	var v: Node = await _ante_el_cofre()
	v._interactuar()
	for i in 20:
		await process_frame
	_ok("A12 (a media ceremonia)", v._en_ceremonia())
	await _guardar_y_cargar(_maq().porton.global_position + Vector3(0, 0, -3.0))
	v = _visita()
	_ok("A12b guardar y cargar a medias: cofre abierto, con agua y camino", EncargoMarimanta.tiene_agua() and Repertoire.element_active("agua")
		and String(v._cofre_agua.estado_nombre()) == "abierto" and _maq().salida_gondemunde != null and get_nodes_in_group("ceremonia_cofre_activa").is_empty())


func _a_llenas() -> void:
	var v: Node = await _ante_el_cofre()
	var l := _lanz()
	for i in 3:
		l.select_page(i)
		l.clear_sequence()
		l.place_element("fuego")
		l.place_sigil("flecha")
	l.select_page(1)
	var foto: String = var_to_str(Repertoire.paginas)
	v._interactuar()
	var c: CeremoniaCofre3D = v._ceremonia
	await _terminar_ceremonia()
	_ok("A13 con las páginas llenas no escribe nada ni cambia de página", var_to_str(Repertoire.paginas) == foto and l.page == 1 and v._pagina_del_agua == -1)
	_ok("A13b y sigue la pista de dibujarlo", String(v._pista.text).contains(v.TXT_PROBAR_AGUA), v._pista.text)
	_ok("A13c con agua igualmente", Repertoire.element_active("agua") and c != null)


## Ya vista una ceremonia, Esc la salta: llega a ella y no al menú de pausa.
func _a_escape() -> void:
	var v: Node = await _ante_el_cofre()
	Flags.i().poner(CeremoniaCofre3D.FLAG_VISTA)
	v._interactuar()
	var c: CeremoniaCofre3D = v._ceremonia
	for i in 20:
		await process_frame
	_ok("A14 (a media ceremonia, y se puede saltar)", v._en_ceremonia() and c.saltable and not c.esperando_input)
	var k := InputEventKey.new()
	k.keycode = KEY_ESCAPE
	k.physical_keycode = KEY_ESCAPE
	k.pressed = true
	get_root().push_input(k)
	await process_frame
	_ok("A14b Esc salta la ceremonia y no abre la pausa", not v._en_ceremonia() and not bool(_lanz().pausa.abierta) and not paused, "pausa %s" % _lanz().pausa.abierta)
	paused = false
	await _terminar_ceremonia()

func _b_pagina() -> void:
	# Sin encargo: 3 páginas en Gondemunde.
	_nuevo()
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "Ruinas_01")
	_ok("B1 sin encargo, 3 páginas en Gondemunde", Repertoire.pages_available(Grimorio.PAGES) == 3)
	var v: Node = await _ante_el_cofre()
	v._interactuar()
	await _terminar_ceremonia()
	_ok("B2 el encargo dice antes de aceptar qué se gana", v.ENCARGO[2].contains("opcional") and v.ENCARGO[2].contains("tintero") and v.ENCARGO[2].contains("hoja más"))
	for i in range(v.ENCARGO.size()):
		v._marimanta_despues()
	_ok("B3 aceptado y aún 3 páginas", EncargoMarimanta.recibido() and Repertoire.pages_available(Grimorio.PAGES) == 3)
	for f in EncargoMarimanta.PASOS:
		Flags.i().poner(String(f))
	EncargoMarimanta.sincronizar()
	v._marimanta_despues()
	for i in 900:                         # la hoja se cose delante de ella (01/01/2027); el aviso sale al acabar
		if not v._en_ceremonia():
			break
		await process_frame
	_ok("B4 al entregar, en el acto: 4 páginas, tintero y aviso con la tecla", Repertoire.pages_available(Grimorio.PAGES) == 4 and Flags.i().tiene(EncargoMarimanta.TINTERO)
		and Flags.i().tiene(EncargoMarimanta.CUARTA_PAGINA) and String(v._dialogo.text).contains("página más: tecla 4"), v._dialogo.text)
	_ok("B4b una sola vez", not EncargoMarimanta.dar_pagina())
	_ok("B5 queda el latido pendiente de la pestaña", Flags.i().tiene(EncargoMarimanta.PAGINA_NUEVA))
	for nivel in ["BosqueProto02", "Ruinas_01", "GondTorre"]:
		Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + nivel)
		_ok("B6 4 páginas en " + nivel, Repertoire.pages_available(Grimorio.PAGES) == 4)
	_lanz().select_page(3)
	_lanz().clear_sequence()
	_lanz().place_element("agua")
	await _guardar_y_cargar(_maq().porton.global_position + Vector3(0, 0, -3.0))
	_ok("B7 al cargar partida, 4, con lo escrito en la cuarta", Repertoire.pages_available(Grimorio.PAGES) == 4 and int(_lanz().pages[3]["element"]) == int(Grimorio.GESTURE_TO_RUNE["agua"]),
		"%d páginas" % Repertoire.pages_available(Grimorio.PAGES))
	# Partida de antes del 31/12 con la cuarta escrita y sin encargo: no la pierde al cargar.
	Flags.i().quitar(EncargoMarimanta.CUARTA_PAGINA)
	Flags.i().quitar(EncargoMarimanta.ENTREGADO)
	Repertoire.max_pages = 4
	await _guardar_y_cargar(_maq().porton.global_position + Vector3(0, 0, -3.0))
	_ok("B7b sin encargo pero con la cuarta escrita, al cargar sigue", Repertoire.pages_available(Grimorio.PAGES) == 4 and int(_lanz().pages[3]["element"]) == int(Grimorio.GESTURE_TO_RUNE["agua"]))
	Flags.i().poner(EncargoMarimanta.CUARTA_PAGINA)
	_lanz().select_page(0)
	change_scene_to_file(String(Niveles.ESCENAS["BosqueProto02"]))
	for i in 240:
		await process_frame
	_ok("B8 volviendo al Bosque 02 (montado de verdad), 4", Repertoire.pages_available(Grimorio.PAGES) == 4 and _lanz() != null, str(Repertoire.pages_available(Grimorio.PAGES)))
	# Partida de antes: entregó el encargo cuando aún no había flag propia.
	_nuevo()
	Repertoire.paginas.clear()             # sin página escrita que la sostenga
	Flags.i().poner(EncargoMarimanta.ENTREGADO)
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "Ruinas_01")
	_ok("B9 partida vieja con el encargo entregado: 4", Repertoire.pages_available(Grimorio.PAGES) == 4)
	_nuevo()
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "Ruinas_01")
	_ok("B10 control: sin nada, 3", Repertoire.pages_available(Grimorio.PAGES) == 3)
