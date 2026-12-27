extends SceneTree
## 11/12/2026 · LA RUTA DE LA DEMO DE PRINCIPIO A FIN (Niveles.RUTA_DEMO). Empieza en el nivel inicial y, tramo a tramo, busca la salida de la tabla, comprueba
## su destino, la usa (el viaje de verdad: Niveles.ir_a, fundido, cargar, colocar) y mira que se llega al nivel siguiente, a la entrada con ese nombre.
## En cada nivel mira además que los hechizos son los de la ruta y que no se pierde ninguno de un nivel a otro.
## 24/12 (el hilo de la demo, `HiloDemo`): Terra Fina → Bosque 01 → Bosque 02 → puesto → cueva del Canouro → puesto → Bosque 02 → Monte Sumicio → Gondemunde → tránsito.
## No registra niveles (tiene que fallar si falta una fila de `Niveles.ESCENAS`). Las salidas con llave se miran cerradas o ausentes antes y presentes después, abriéndolas con
## lo que usa el juego: el ritual del saco, el hogar, el jefe y la carta, los guardias y el cofre del agua. Solo se ponen a mano las flags que piden demasiado camino
## (las vigas, la admisión en la torre). Después, el final, la vuelta a la cueva ya vencida y el guardado («Continuar») en el tránsito, en Ruinas 01 y en la cueva.
##   godot --headless --path . --script res://herramientas/prueba_ruta_demo.gd

const Guion = preload("res://escenas/canouro_encuentro.gd")
const ESPERA_MS: int = 120000
const CARPETA: String = "user://partidas_prueba_ruta/"
const CELDA_ANTES_DEL_BORDE: Vector2i = Vector2i(9, 12)       ## en el tránsito: aún lejos del borde de la ciénaga
const CELDA_BORDE: Vector2i = Vector2i(9, 5)                  ## y en la península del final (CELDAS_FINAL de escenas/transito_pantano.gd)
const CELDA_CARTA: Vector2i = Vector2i(9, 12)                 ## en la cueva del Canouro: donde se deja la carta (CELDAS_CARTA del desenlace)
const CELDA_EN_LA_CUEVA: Vector2i = Vector2i(7, 8)            ## donde se deja a la jugadora para guardar dentro de la cueva (lejos de la entrada)
const CELDA_EN_RUINAS: Vector2i = Vector2i(9, 20)             ## en Ruinas 01: el barrio
const CELDA_EN_TRANSITO: Vector2i = Vector2i(9, 25)           ## en el tránsito, a medio camino
const TOLERANCIA_U: float = 1.2                               ## u de diferencia que se admite entre lo guardado y donde aparece al cargar

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	HiloDemo.fin_de_prueba = HiloDemo.FIN_PANTANO            # 22/12/2026: esta prueba recorre la ruta ENTERA, hasta la ciénaga; con el final en Ruinas_01 la última reja no viaja (eso, prueba_final_gondemunde.gd)
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"
	_ok("0 Nueva partida empieza en la cueva de Terra Fina", Niveles.NIVEL_INICIAL == "Cueva_Terrafina" and Niveles.existe("Cueva_Terrafina"), Niveles.NIVEL_INICIAL)
	var sin_escena: Array = []
	for t in Niveles.RUTA_DEMO:
		for n in [String(t[0]), Niveles.partir(String(t[2]))[0]]:
			if not Niveles.existe(n) and not sin_escena.has(n):
				sin_escena.append(n)
	_ok("0 todos los niveles de la ruta tienen fila en Niveles.ESCENAS", sin_escena.is_empty(), str(sin_escena))
	var antes: Dictionary = {"sellos": [], "glifos": []}
	var escena: Node = (load(Niveles.escena_de(Niveles.NIVEL_INICIAL)) as PackedScene).instantiate()
	root.add_child(escena)
	current_scene = escena
	await _esperar_lista(escena)
	var tramos: Array = Niveles.RUTA_DEMO
	var llegado: int = 0
	for i in range(tramos.size()):
		var t: Array = tramos[i]
		var nivel: String = t[0]
		var id: String = t[1]
		var destino: String = t[2]
		var n: String = "%d %s" % [i + 1, nivel]
		_ok(n + " es el nivel en pantalla", String(current_scene.get("nivel")) == nivel, String(current_scene.get("nivel")))
		antes = _hechizos(n, nivel, antes)
		await _sin_laboratorio(n, nivel)
		await _abrir_llave(n, nivel, id)
		var sa: Node = _salida(id)
		_ok(n + " tiene la salida «%s»" % id, sa != null)
		if sa == null:
			break
		_ok(n + " su salida lleva a %s" % destino, String(sa.get("destino")) == destino, String(sa.get("destino")))
		Niveles.ultimo_aviso = ""
		var partes: PackedStringArray = Niveles.partir(destino)
		var hechos: int = Niveles.viajes.size()
		if id == HiloDemo.SALIDA_HOGAR:
			current_scene.get_node("PuestoGuardabosques").call("bajar_hogar")       # la E ante el hogar (funde a negro y usa la salida)
		else:
			sa.call("usar")
		var t0: int = Time.get_ticks_msec()
		while Niveles.viajes.size() == hechos and Time.get_ticks_msec() - t0 < 10000:
			await process_frame
		var empezo: bool = Niveles.viajes.size() > hechos
		_ok(n + " el viaje empieza", empezo, Niveles.ultimo_aviso)
		if not empezo:
			break
		while Niveles.en_curso and Time.get_ticks_msec() - t0 < ESPERA_MS:
			await process_frame
		var llego: bool = not Niveles.en_curso and current_scene != null and current_scene.scene_file_path == Niveles.escena_de(partes[0])
		_ok(n + " → llega a %s" % partes[0], llego, "%s en %.1f s" % [current_scene.scene_file_path.get_file() if current_scene != null else "nada", (Time.get_ticks_msec() - t0) / 1000.0])
		if not llego:
			break
		var e: Node = Niveles._entrada(self, partes[1])
		var j: Node3D = Niveles._jugador(self) as Node3D
		var junto: bool = e != null and j != null and Terreno3D.celda_de(j.global_position).distance_to(e.get("celda")) <= 1.5
		_ok(n + " → aparece en la entrada «%s»" % partes[1], junto and not Niveles.ultimo_aviso.contains("no tiene la entrada"),
			"%s · %s" % [str(Terreno3D.celda_de(j.global_position)) if j != null else "sin jugadora", Niveles.ultimo_aviso])
		for _k in range(20):
			await process_frame
		llegado = i + 1
	var ultimo: String = Niveles.partir(String(Niveles.RUTA_DEMO[-1][2]))[0]
	_ok("F se recorren los %d tramos y el último nivel es el tránsito al pantano" % tramos.size(),
		llegado == tramos.size() and String(current_scene.get("nivel")) == ultimo and ultimo == "TransitoPantano", "%d tramos · %s" % [llegado, str(current_scene.get("nivel"))])
	if llegado == tramos.size() and String(current_scene.get("nivel")) == ultimo:
		_hechizos("F " + ultimo, ultimo, antes)
		await _final()
		await _vuelta_y_guardado()
	_limpiar()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## 26/12: lo que la jugadora no debe leer nunca. (1) Ningún texto de laboratorio en pantalla; (2) ningún rótulo con el nombre de un archivo, «prototipo» o parecido, ni
## en lo que se ha enseñado ni en el resto de zonas del mapa; (3) los huecos de glifo son los de la ruta (2 en la cueva; desde el Bosque 01, 3 como poco aunque no se abra el cofre: `Mejoras.minimo_huecos_ruta`).
const DE_LABORATORIO: Array = ["fov ", "MODO A", "MODO B", "ORTO ·", "Ctrl+", "Alt+", "PILOTO", "PRUEBA ", "LUZ 1", "con velo", "SIN VELO", "Mayús+", "Fase 1 ·"]
const DE_ARCHIVO: Array = ["proto", "Proto", "Prueba", "Pt", "_"]

func _sin_laboratorio(n: String, nivel: String) -> void:
	for _k in range(60):
		await process_frame
	var malos: Array = []
	for l in root.find_children("*", "Label", true, false):
		var lb: Label = l as Label
		if not lb.is_visible_in_tree():
			continue
		for x in DE_LABORATORIO:
			if lb.text.contains(x):
				malos.append(lb.text.replace("\n", " / ").left(80))
				break
	_ok(n + " sin textos de laboratorio en pantalla", malos.is_empty(), str(malos) if not malos.is_empty() else "")
	var feos: Array = []
	for z in current_scene.find_children("*", "", true, false):
		if z.get("rotulos_mostrados") == null:
			continue
		var textos: Array = (z.get("rotulos_mostrados") as Array).duplicate()
		for zona in z.get("zonas"):
			textos.append(String((zona as Dictionary).get("rotulo", "")))
		for tx in textos:
			for x in DE_ARCHIVO:
				if String(tx).contains(x) and not feos.has(tx):
					feos.append(tx)
	_ok(n + " sin nombres de archivo en los rótulos", feos.is_empty(), str(feos) if not feos.is_empty() else "")
	_ok(n + " tiene los huecos de glifo de la ruta", Repertoire.max_sigils_per_page == (Lanzador3D.HUECOS_RUTA_DEMO if nivel == Niveles.NIVEL_INICIAL else 3), str(Repertoire.max_sigils_per_page))


## La salida montada con ese nombre, o null.
func _salida(id: String) -> Node:
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and String(s.name) == id and not s.is_queued_for_deletion():
			return s
	return null


## Las salidas con llave: se miran cerradas o ausentes y se abren con lo que usa el juego. En el resto de tramos no hace nada.
func _abrir_llave(n: String, nivel: String, id: String) -> void:
	if nivel == HiloDemo.N_BOSQUE2 and id == HiloDemo.SALIDA_PUESTO:
		await _ritual_del_saco(n)
	elif nivel == HiloDemo.N_PUESTO and id == HiloDemo.SALIDA_HOGAR:
		await _abrir_hogar(n)
	elif nivel == HiloDemo.N_CUEVA:
		await _vencer_al_canouro(n)
	elif nivel == HiloDemo.N_BOSQUE2 and id == "a_salida_2":
		await _guardias(n)
	elif nivel == HiloDemo.N_SUMICIO:
		await _agua(n)


func _puerta_muralla() -> Node:
	var puzles: Node = _puzles()
	return puzles.call("nodo", "cat1_porton") if puzles != null else null


## Bosque 02: la valla del puesto solo se abre con el ritual del saco (los guardias dan el saco).
func _ritual_del_saco(n: String) -> void:
	var fraga: Node = current_scene.get_node("Fraga")
	await _esperar(func() -> bool: return bool(fraga.get("listo")))
	var porton: Node = _puerta_muralla()
	_ok(n + " antes del ritual no hay salida al puesto", _salida(HiloDemo.SALIDA_PUESTO) == null and not Flags.i().tiene(HiloDemo.F_PUESTO))
	_ok(n + " …y el portón de la muralla está cerrado", porton != null and not bool(porton.get("abierta")))
	fraga.call("_usar", "guardias")
	fraga.call("_cerrar")
	await fraga.call("_ritual")
	for _k in range(5):
		await process_frame
	_ok(n + " el ritual abre la valla: hay salida al puesto", _salida(HiloDemo.SALIDA_PUESTO) != null and Flags.i().tiene(HiloDemo.F_PUESTO))


## Puesto: el hogar no lleva a ningún sitio hasta la escena de las vigas.
func _abrir_hogar(n: String) -> void:
	var puesto: Node = current_scene.get_node("PuestoGuardabosques")
	var hechos: int = Niveles.viajes.size()
	puesto.call("bajar_hogar")
	await _segundos(1.5)
	_ok(n + " antes de las vigas el hogar está cerrado y no baja", not bool(puesto.get("hogar_abierto")) and Niveles.viajes.size() == hechos)
	Flags.i().poner(HiloDemo.F_VIGAS)                    # las hojas de Leonardo y las vigas enteras las juega prueba_puesto_leonardo.gd
	await _esperar(func() -> bool: return bool(puesto.get("hogar_abierto")), 10000)
	_ok(n + " con las vigas, el hogar se abre", bool(puesto.get("hogar_abierto")))


## La cueva del Canouro: sin salida hasta vencer al jefe, coger el grimorio y el brazalete y dejar la carta.
func _vencer_al_canouro(n: String) -> void:
	var guion: Node = current_scene.get_node_or_null("CanouroJefe")
	_ok(n + " la sala tiene el guion del jefe", guion != null)
	if guion == null:
		return
	await _esperar(func() -> bool: return guion.get("jefe") != null and not bool(guion.get("guarida").get("entrada")))
	var jefe: Node = guion.get("jefe")
	_ok(n + " el Canouro está en la sala", jefe != null)
	if jefe == null:
		return
	_ok(n + " sin vencer: no hay salida ni flag de victoria", _salida(HiloDemo.SALIDA_PUESTO) == null and not Flags.i().tiene(HiloDemo.F_VENCIDO))
	Niveles._jugador(self).set("vida", 9999.0)
	jefe.set("minimo", 0.0)
	guion.call("_exponer", 6.0)
	guion.call("_estado", Guion.Paso.CAIDO, 6.0)
	jefe.call("receive_damage", 9999.0)
	await _esperar(func() -> bool: return guion.get("desenlace") != null, 30000)
	var des: Node = guion.get("desenlace")
	_ok(n + " al caer el Canouro se guarda la victoria y empieza el desenlace", Flags.i().tiene(HiloDemo.F_VENCIDO) and des != null)
	_ok(n + " …la demo NO se acaba aquí", not FinDemo.terminada() and FinDemo.rotulo == null)
	_ok(n + " …y aún no hay salida (falta la carta)", _salida(HiloDemo.SALIDA_PUESTO) == null)
	if des == null:
		return
	des.call("_leer_grimorio")
	await _leer_paneles()
	des.call("_leer_brazalete")
	await _leer_paneles()
	_ok(n + " grimorio y brazalete cogidos", Flags.i().tiene(HiloDemo.F_GRIMORIO) and Flags.i().tiene(HiloDemo.F_BRAZALETE))
	await _poner(CELDA_CARTA)
	await _esperar(func() -> bool: return paused, 10000)
	await _leer_paneles()
	await _esperar(func() -> bool: return _salida(HiloDemo.SALIDA_PUESTO) != null, 10000)
	_ok(n + " al dejar la carta aparece la salida", Flags.i().tiene(HiloDemo.F_NOTA) and _salida(HiloDemo.SALIDA_PUESTO) != null)


## Pasa todas las páginas de los paneles de lectura abiertos (lo que hace la E).
func _leer_paneles() -> void:
	for _k in range(10):
		var p: Array = current_scene.find_children("*", "CanvasLayer", true, false).filter(func(x: Node) -> bool: return x is PanelLectura and (x as PanelLectura).esta_abierto)
		if p.is_empty():
			break
		(p[0] as PanelLectura).siguiente()
		await process_frame
	for _k in range(5):
		await process_frame


## Bosque 02 a la vuelta: el portón solo se abre al enseñar el grimorio a los guardias.
func _guardias(n: String) -> void:
	var fraga: Node = current_scene.get_node("Fraga")
	await _esperar(func() -> bool: return bool(fraga.get("listo")))
	var porton: Node = _puerta_muralla()
	_ok(n + " a la vuelta el portón sigue cerrado", porton != null and not bool(porton.get("abierta")) and not Flags.i().tiene(HiloDemo.F_PERMISO))
	fraga.call("_usar", "guardias")
	var charla: Object = fraga.get("conversacion")
	_ok(n + " los guardias hablan", charla != null)
	if charla == null:
		return
	charla.emit_signal("salir")
	await _segundos(1.0)
	_ok(n + " con el grimorio enseñado, permiso y portón abierto", porton != null and bool(porton.get("abierta")) and Flags.i().tiene(HiloDemo.F_PERMISO))


## Monte Sumicio: el camino de Gondemunde solo existe con el sello del agua (el cofre legendario de Marimanta).
func _agua(n: String) -> void:
	var visita: Node = current_scene.get_node("Visita")
	await _esperar(func() -> bool: return visita.get("_mid") != null and visita.is_physics_processing())
	_ok(n + " sin agua no hay camino de Gondemunde", _salida("a_gondemunde") == null and not Repertoire.element_active("agua"))
	_ok(n + " no hay salida al bosque viejo del guardabosques", _salida("a_guardabosques") == null)
	Flags.i().poner(String(visita.get("ADMISION")))       # la audiencia y el despacho los juega prueba_sumicio_agua.gd
	visita.call("_entregar_uniforme")
	var cofre: Object = visita.get("_cofre_agua")
	await _esperar(func() -> bool: return String(cofre.call("estado_nombre")) != "apareciendo", 30000)
	visita.call("_abrir_cofre_agua")
	await _segundos(1.0)
	_ok(n + " con el sello del agua se abre el camino", Repertoire.element_active("agua") and _salida("a_gondemunde") != null)


## Lo que hay en el libro al llegar a `nivel`: lo de la ruta (Niveles.hechizos_ruta) y nada menos que en el nivel anterior.
func _hechizos(n: String, nivel: String, antes: Dictionary) -> Dictionary:
	var ahora: Dictionary = {"sellos": Array(Repertoire.active_elements()), "glifos": Array(Repertoire.active_sigils())}
	var esperado: Dictionary = Niveles.hechizos_ruta(nivel)
	var faltan: Array = []
	for clave in ["sellos", "glifos"]:
		for x in (esperado.get(clave, []) as Array) + (antes[clave] as Array):
			if not (ahora[clave] as Array).has(x) and not faltan.has(x):
				faltan.append(x)
	_ok(n + " tiene los hechizos de la ruta y no ha perdido ninguno", faltan.is_empty() and Repertoire.kit_de_demo,
		"sellos %s · glifos %s%s" % [str(ahora["sellos"]), str(ahora["glifos"]), (" · faltan %s" % str(faltan)) if not faltan.is_empty() else ""])
	var barrera: bool = (ahora["glifos"] as Array).has("barrera") or (ahora["glifos"] as Array).has("altura")
	_ok(n + " sin barrera ni altura", not barrera)
	return ahora


## El borde de la ciénaga: lejos no pasa nada; en la península del final sale el «Fin de la demo».
func _final() -> void:
	var tr: Node = current_scene.get_node_or_null("Transito")
	_ok("F el tránsito tiene su guion", tr != null)
	_ok("F la demo no ha acabado antes del borde", not FinDemo.terminada())
	Flags.i().poner("demo.ruta.fin")                  # una partida vieja (vencido el Canouro cuando él era el final) trae la flag antigua: no debe impedir el final
	_ok("F con la flag antigua demo.ruta.fin de antes, la demo sigue sin darse por acabada", not FinDemo.terminada())
	await _poner(CELDA_ANTES_DEL_BORDE)
	for _k in range(30):
		await process_frame
	_ok("F lejos del borde, no sale el final", not FinDemo.terminada() and tr != null and not bool(tr.get("llegada")))
	await _poner(CELDA_BORDE)
	for _k in range(40):
		await process_frame
	_ok("F al llegar al borde de la ciénaga, «Fin de la demo»", FinDemo.terminada() and FinDemo.rotulo != null and FinDemo.rotulo.text == FinDemo.TITULO,
		FinDemo.rotulo.text if FinDemo.rotulo != null else "sin rótulo")
	_ok("F …con el texto del tránsito (no el del Canouro)", FinDemo.TEXTO.find("Canouro") == -1, FinDemo.TEXTO)


## La vuelta con el jefe ya vencido y el guardado en cada tramo nuevo.
func _vuelta_y_guardado() -> void:
	# 1. Guardar y cargar en el tránsito.
	await _poner(CELDA_EN_TRANSITO)
	await _guardar_y_cargar("G1 tránsito", "TransitoPantano", CELDA_EN_TRANSITO)
	# 2. Ruinas 01 (viaje de verdad a su entrada y guardado dentro).
	if not await _viajar("Ruinas_01:desde_sumicio"):
		return
	await _poner(CELDA_EN_RUINAS)
	await _guardar_y_cargar("G2 Ruinas 01", "Ruinas_01", CELDA_EN_RUINAS)
	# 3. La cueva con el jefe ya vencido: sin jefe, con la salida puesta, y se aparece en su entrada.
	if not await _viajar("CuevaCanouro:inicio"):
		return
	await _cueva_ya_vencida("V1 vuelta a la cueva")
	var e: Node = Niveles._entrada(self, HiloDemo.ENTRADA_CUEVA)
	var j: Node3D = Niveles._jugador(self) as Node3D
	_ok("V1 aparece en la entrada «inicio»", e != null and j != null and Terreno3D.celda_de(j.global_position).distance_to(e.get("celda")) <= 1.5,
		str(Terreno3D.celda_de(j.global_position)) if j != null else "sin jugadora")
	# 4. Guardar y cargar dentro de la cueva ya vencida: aparece donde estaba y sigue sin jefe.
	await _poner(CELDA_EN_LA_CUEVA)
	await _guardar_y_cargar("G3 cueva vencida", "CuevaCanouro", CELDA_EN_LA_CUEVA)
	await _cueva_ya_vencida("G3 cueva vencida, tras cargar")
	# 5. Desde la vuelta, la salida lleva otra vez al puesto.
	var sa: Node = _salida(HiloDemo.SALIDA_PUESTO)
	_ok("V2 la salida de la cueva sigue ahí", sa != null)
	if sa != null:
		var t0: int = Time.get_ticks_msec()
		var fue: bool = sa.call("usar")
		while Niveles.en_curso and Time.get_ticks_msec() - t0 < ESPERA_MS:
			await process_frame
		_ok("V2 …y lleva al puesto con el jefe vencido", fue and current_scene != null and String(current_scene.get("nivel")) == HiloDemo.N_PUESTO)


## La sala sin jefe: lo que debe verse al volver con la victoria guardada.
func _cueva_ya_vencida(n: String) -> void:
	_ok(n + ": es la Cueva del Canouro", current_scene != null and String(current_scene.get("nivel")) == "CuevaCanouro")
	for _k in range(60):
		await physics_frame
	var guion: Node = current_scene.get_node_or_null("CanouroJefe")
	_ok(n + ": no hay jefe", guion != null and guion.get("jefe") == null)
	_ok(n + ": está el desenlace", guion != null and guion.get("desenlace") != null)
	_ok(n + ": la salida al puesto está desde el principio", _salida(HiloDemo.SALIDA_PUESTO) != null)
	_ok(n + ": la luz del amanecer entra por la boca", current_scene.get_node_or_null("LuzAmanecer") != null)


## Guarda en la ranura 1 lo que hay en pantalla, tira el nivel, prepara «Continuar» y lo monta de nuevo: la jugadora tiene que quedar donde se guardó.
func _guardar_y_cargar(n: String, nivel: String, celda: Vector2i) -> void:
	var lanz: Node = get_first_node_in_group("spellcaster")
	var jug: Node = lanz.get("jugador") as Node
	var mundo: Node = current_scene
	var extra: Dictionary = Partida.extra_de(mundo, jug, celda)
	var pos_guardada: Vector3 = (jug as Node3D).global_position
	_ok(n + ": se guarda", Partida.guardar(1, extra))
	Flags.i().desde_dic({"estados": {}, "flags": {}})          # lo que vuelva a haber al cargar tiene que venir del archivo
	_ok(n + ": (sin la memoria, la victoria ya no está)", not Flags.i().tiene(HiloDemo.F_VENCIDO))
	var ruta: String = mundo.scene_file_path
	root.remove_child(mundo)
	mundo.queue_free()
	for _k in range(5):
		await process_frame
	Partida.preparar_carga(1)
	var nueva: Node = (load(ruta) as PackedScene).instantiate()
	root.add_child(nueva)
	current_scene = nueva
	await _esperar_lista(nueva)
	var j: Node3D = Niveles._jugador(self) as Node3D
	var d: float = Vector2(j.global_position.x - pos_guardada.x, j.global_position.z - pos_guardada.z).length() if j != null else INF
	_ok(n + ": al continuar es el mismo nivel", String(nueva.get("nivel")) == nivel, String(nueva.get("nivel")))
	_ok(n + ": al continuar vuelve la victoria sobre el Canouro (la flag va en el archivo)", Flags.i().tiene(HiloDemo.F_VENCIDO))
	_ok(n + ": al continuar la jugadora está donde se guardó", d <= TOLERANCIA_U, "a %.2f u de %s" % [d, str(pos_guardada)])


## Viaja de verdad a `destino` («Nivel:entrada») y espera a que se pueda jugar.
func _viajar(destino: String) -> bool:
	var empezo: bool = Niveles.ir_a(current_scene, destino)
	_ok("viaje a %s empieza" % destino, empezo, Niveles.ultimo_aviso)
	if not empezo:
		return false
	var t0: int = Time.get_ticks_msec()
	while Niveles.en_curso and Time.get_ticks_msec() - t0 < ESPERA_MS:
		await process_frame
	var llego: bool = not Niveles.en_curso and current_scene != null and current_scene.scene_file_path == Niveles.escena_de(Niveles.partir(destino)[0])
	_ok("viaje a %s llega" % destino, llego)
	for _k in range(20):
		await process_frame
	return llego


## Deja a la jugadora en esa casilla (como `captura_ruinas01.gd`).
func _poner(c: Vector2i) -> void:
	var j: Node3D = Niveles._jugador(self) as Node3D
	if j == null:
		return
	var pos: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	j.position = pos
	var pj: Node3D = j.get("pj") as Node3D
	if pj != null:
		pj.position = pos
	await process_frame


func _puzles() -> Node:
	for p in current_scene.find_children("*", "Puzle3D", true, false):
		return p
	return null


func _limpiar() -> void:
	for n in range(Partida.RANURAS_MAX + 2):
		Partida.borrar(n)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA))
	Partida.carpeta = Partida.CARPETA_DEFECTO
	Partida.ruta_flags_v1 = Partida.RUTA_FLAGS_V1
	Partida.ruta_misiones_v1 = Partida.RUTA_MISIONES_V1
	Partida.continuar = false
	Partida.ranura_a_cargar = -1


func _esperar_lista(escena: Node) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_MS and not Niveles._lista(self, escena):
		await process_frame
	for _k in range(30):
		await process_frame


## Espera (con tope de reloj de pared) a que se cumpla `cond`.
func _esperar(cond: Callable, tope_ms: int = ESPERA_MS) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < tope_ms and not bool(cond.call()):
		await process_frame


func _segundos(s: float) -> void:
	await create_timer(s).timeout
