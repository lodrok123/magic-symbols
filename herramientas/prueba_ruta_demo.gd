extends SceneTree
## 11/12/2026 · LA RUTA DE LA DEMO DE PRINCIPIO A FIN (Niveles.RUTA_DEMO). Empieza en el nivel inicial y, tramo a tramo, busca la salida de la tabla, comprueba
## su destino, la usa (el viaje de verdad: Niveles.ir_a, fundido, cargar, colocar) y mira que se llega al nivel siguiente, a la entrada con ese nombre.
## 16/12 (ruta nueva de Pablo: cueva de Terra Fina → bosques → Sumicio → Guardabosques → Cueva del Canouro): en cada nivel mira además que los hechizos
## son los de la ruta y que no se pierde ninguno de un nivel a otro.
## 21/12 (la ruta sigue: Canouro → Ruinas 01 → tránsito al pantano): la salida de la Cueva del Canouro (portón del norte) solo se puede usar tras vencer al jefe; el
## «Fin de la demo» ya no sale al caer el jefe sino al llegar al borde de la ciénaga (TransitoPantano). Después, la vuelta con el jefe ya vencido (sin jefe ni
## presentación, portón abierto) y el guardado: guardar y cargar («Continuar») en el tránsito, en Ruinas 01 y en la cueva dejan a la jugadora donde toca.
##   godot --headless --path . --script res://herramientas/prueba_ruta_demo.gd

const ESPERA_MS: int = 120000
const VUELTA: Array = []
const CARPETA: String = "user://partidas_prueba_ruta/"
const CELDA_ANTES_DEL_BORDE: Vector2i = Vector2i(9, 12)       ## en el tránsito: aún lejos del borde de la ciénaga
const CELDA_BORDE: Vector2i = Vector2i(9, 5)                  ## y en la península del final (CELDAS_FINAL de escenas/transito_pantano.gd)
const CELDA_EN_LA_CUEVA: Vector2i = Vector2i(5, 5)            ## donde se deja a la jugadora para guardar dentro de la cueva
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
	var antes: Dictionary = {"sellos": [], "glifos": []}
	var escena: Node = (load(Niveles.escena_de(Niveles.NIVEL_INICIAL)) as PackedScene).instantiate()
	root.add_child(escena)
	current_scene = escena
	await _esperar_lista(escena)
	var tramos: Array = Niveles.RUTA_DEMO.duplicate()
	tramos.append_array(VUELTA)
	for i in range(tramos.size()):
		var t: Array = tramos[i]
		var nivel: String = t[0]
		var id: String = t[1]
		var destino: String = t[2]
		var n: String = "%d %s" % [i + 1, nivel]
		_ok(n + " es el nivel en pantalla", String(current_scene.get("nivel")) == nivel, String(current_scene.get("nivel")))
		antes = _hechizos(n, nivel, antes)
		var sa: Node = null
		for s in get_nodes_in_group("salida_nivel"):
			if is_instance_valid(s) and String(s.name) == id:
				sa = s
		_ok(n + " tiene la salida «%s»" % id, sa != null)
		if sa == null and nivel != "Ruinas_01":
			break
		# Si falta la salida de Ruinas 01 (la pone el mapa de ese nivel) ya ha salido el FALLO de arriba: se viaja directo para seguir comprobando el resto.
		if sa != null:
			_ok(n + " su salida lleva a %s" % destino, String(sa.get("destino")) == destino, String(sa.get("destino")))
		if nivel == "PtCanouroJefe":
			await _vencer_al_canouro(n, sa)
		Niveles.ultimo_aviso = ""
		var partes: PackedStringArray = Niveles.partir(destino)
		var empezo: bool = bool(sa.call("usar")) if sa != null else Niveles.ir_a(current_scene, destino)
		_ok(n + " el viaje empieza", empezo, Niveles.ultimo_aviso)
		if not empezo:
			break
		var t0: int = Time.get_ticks_msec()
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
	var ultimo: String = String(Niveles.RUTA_DEMO[-1][2]).get_slice(":", 0)
	_ok("F el último nivel es el tránsito al pantano", current_scene != null and String(current_scene.get("nivel")) == ultimo and ultimo == "TransitoPantano", ultimo)
	if current_scene != null and String(current_scene.get("nivel")) == ultimo:
		_hechizos("F " + ultimo, ultimo, antes)
		await _final()
		await _vuelta_y_guardado()
	_limpiar()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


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


## La Cueva del Canouro: la salida del norte está cerrada y no deja salir hasta vencer al jefe. Al caer el jefe se pone la flag de victoria, el portón se abre y la demo NO acaba
## aquí (el final es el del tránsito al pantano).
func _vencer_al_canouro(n: String, sa: Node) -> void:
	var guion: Node = current_scene.get_node_or_null("CanouroJefe")
	_ok(n + " la sala tiene el guion del jefe", guion != null)
	if guion == null:
		return
	var puzles: Node = _puzles()
	var portal: Node = puzles.call("nodo", "portal_norte") if puzles != null else null
	_ok(n + " el portón del norte está montado y CERRADO antes de vencer", portal != null and not bool(portal.get("abierta")), "abierta=%s" % str(portal.get("abierta") if portal != null else "sin portón"))
	_ok(n + " la salida está en la casilla del portón", sa != null and (sa.get("celdas") as Array).has(Vector2i(6, 1)), str(sa.get("celdas")))
	_ok(n + " sin vencer, la flag de victoria no está puesta", not Flags.i().tiene(String(guion.get("F_VENCIDO"))))
	var t0: int = Time.get_ticks_msec()
	while guion.get("jefe") == null and Time.get_ticks_msec() - t0 < ESPERA_MS:
		await process_frame
	var jefe: Node = guion.get("jefe")
	_ok(n + " el Canouro está en la sala", jefe != null)
	if jefe == null:
		return
	_ok(n + " la demo no ha acabado antes de vencerlo", not FinDemo.terminada())
	jefe.set("muerto", true)
	for _k in range(20):
		await physics_frame
	_ok(n + " al caer el Canouro se guarda la victoria", Flags.i().tiene(String(guion.get("F_VENCIDO"))))
	_ok(n + " …se abre el portón de la salida", portal != null and bool(portal.get("abierta")))
	_ok(n + " …y la demo NO se acaba aquí", not FinDemo.terminada() and FinDemo.rotulo == null)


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
	if not await _viajar("Ruinas_01:desde_canouro"):
		return
	await _poner(CELDA_EN_RUINAS)
	await _guardar_y_cargar("G2 Ruinas 01", "Ruinas_01", CELDA_EN_RUINAS)
	# 3. La cueva con el jefe ya vencido: sin jefe, sin presentación, portón abierto, la vuelta aparece junto a la salida.
	if not await _viajar("PtCanouroJefe:desde_ruinas01"):
		return
	await _cueva_ya_vencida("V1 vuelta a la cueva")
	var e: Node = Niveles._entrada(self, "desde_ruinas01")
	var j: Node3D = Niveles._jugador(self) as Node3D
	_ok("V1 aparece en la entrada «desde_ruinas01», junto al portón", e != null and j != null and Terreno3D.celda_de(j.global_position).distance_to(Vector2(6, 1)) <= 1.5,
		str(Terreno3D.celda_de(j.global_position)) if j != null else "sin jugadora")
	# 4. Guardar y cargar dentro de la cueva ya vencida: aparece donde estaba y sigue sin jefe.
	await _poner(CELDA_EN_LA_CUEVA)
	await _guardar_y_cargar("G3 cueva vencida", "PtCanouroJefe", CELDA_EN_LA_CUEVA)
	await _cueva_ya_vencida("G3 cueva vencida, tras cargar")
	# 5. Desde la vuelta, la salida lleva otra vez a Ruinas 01.
	var sa: Node = null
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and String(s.name) == "a_ruinas01":
			sa = s
	_ok("V2 la salida del portón sigue ahí", sa != null)
	if sa != null:
		var t0: int = Time.get_ticks_msec()
		var fue: bool = sa.call("usar")
		while Niveles.en_curso and Time.get_ticks_msec() - t0 < ESPERA_MS:
			await process_frame
		_ok("V2 …y lleva a Ruinas 01 con el jefe vencido", fue and current_scene != null and String(current_scene.get("nivel")) == "Ruinas_01")


## La sala sin jefe: lo que debe verse al volver con la victoria guardada.
func _cueva_ya_vencida(n: String) -> void:
	_ok(n + ": es la Cueva del Canouro", current_scene != null and String(current_scene.get("nivel")) == "PtCanouroJefe")
	for _k in range(60):
		await physics_frame
	var guion: Node = current_scene.get_node_or_null("CanouroJefe")
	var puzles: Node = _puzles()
	var portal: Node = puzles.call("nodo", "portal_norte") if puzles != null else null
	_ok(n + ": no hay jefe", guion != null and guion.get("jefe") == null and bool(guion.get("vencido_de_antes")))
	_ok(n + ": ni presentación de jefe", guion != null and guion.get("presentacion") == null)
	_ok(n + ": el portón nace abierto", portal != null and bool(portal.get("abierta")))
	_ok(n + ": enciende la luz del portón", guion != null and guion.get("luz_portal") != null and float((guion.get("luz_portal") as OmniLight3D).light_energy) > 0.0)


## Guarda en la ranura 1 lo que hay en pantalla, tira el nivel, prepara «Continuar» y lo monta de nuevo: la jugadora tiene que quedar donde se guardó.
func _guardar_y_cargar(n: String, nivel: String, celda: Vector2i) -> void:
	var lanz: Node = get_first_node_in_group("spellcaster")
	var jug: Node = lanz.get("jugador") as Node
	var mundo: Node = current_scene
	var extra: Dictionary = Partida.extra_de(mundo, jug, celda)
	var pos_guardada: Vector3 = (jug as Node3D).global_position
	_ok(n + ": se guarda", Partida.guardar(1, extra))
	Flags.i().desde_dic({"estados": {}, "flags": {}})          # lo que vuelva a haber al cargar tiene que venir del archivo
	_ok(n + ": (sin la memoria, la victoria ya no está)", not Flags.i().tiene("ptcanourojefe.jefe.hecho"))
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
	_ok(n + ": al continuar vuelve la victoria sobre el Canouro (la flag va en el archivo)", Flags.i().tiene("ptcanourojefe.jefe.hecho"))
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
