extends SceneTree
## 11/12/2026 · LA RUTA DE LA DEMO DE PRINCIPIO A FIN (Niveles.RUTA_DEMO). Empieza en el nivel inicial y, tramo a tramo, busca la salida de la tabla, comprueba
## su destino, la usa (el viaje de verdad: Niveles.ir_a, fundido, cargar, colocar) y mira que se llega al nivel siguiente, a la entrada con ese nombre.
## 16/12 (ruta nueva de Pablo: cueva de Terra Fina → bosques → Sumicio → Guardabosques → Cueva del Canouro): en cada nivel mira además que los hechizos
## son los de la ruta y que no se pierde ninguno de un nivel a otro; al final, que al caer el Canouro sale el «Fin de la demo» (FinDemo).
##   godot --headless --path . --script res://herramientas/prueba_ruta_demo.gd

const ESPERA_MS: int = 120000
const VUELTA: Array = []

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	_ok("0 Nueva partida empieza en la cueva de Terra Fina", Niveles.NIVEL_INICIAL == "CuevaTerrafinaPrototipo01" and Niveles.existe(Niveles.NIVEL_INICIAL) and String(Niveles.RUTA_DEMO[0][0]) == Niveles.NIVEL_INICIAL, Niveles.NIVEL_INICIAL)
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
		await _sin_laboratorio(n)
		var sa: Node = null
		for s in get_nodes_in_group("salida_nivel"):
			if is_instance_valid(s) and String(s.name) == id:
				sa = s
		_ok(n + " tiene la salida «%s»" % id, sa != null)
		if sa == null:
			break
		_ok(n + " su salida lleva a %s" % destino, String(sa.get("destino")) == destino, String(sa.get("destino")))
		Niveles.ultimo_aviso = ""
		var partes: PackedStringArray = Niveles.partir(destino)
		var empezo: bool = sa.call("usar")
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
	_ok("F el último nivel es la Cueva del Canouro", current_scene != null and String(current_scene.get("nivel")) == ultimo and ultimo == "PtCanouroJefe", ultimo)
	if current_scene != null and String(current_scene.get("nivel")) == ultimo:
		_hechizos("F " + ultimo, ultimo, antes)
		await _sin_laboratorio("F " + ultimo)
		await _final()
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


## 26/12: lo que la jugadora no debe leer nunca. (1) Ningún texto de laboratorio en pantalla; (2) ningún rótulo con el nombre de un archivo, «prototipo» o parecido, ni
## en lo que se ha enseñado ni en el resto de zonas del mapa; (3) los huecos de glifo son los de la ruta (viajando sin abrir cofres, los del principio).
const DE_LABORATORIO: Array = ["fov ", "MODO A", "MODO B", "ORTO ·", "Ctrl+", "Alt+", "PILOTO", "PRUEBA ", "LUZ 1", "con velo", "SIN VELO", "Mayús+", "Fase 1 ·"]
const DE_ARCHIVO: Array = ["proto", "Proto", "Prueba", "Pt", "_"]

func _sin_laboratorio(n: String) -> void:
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
	_ok(n + " tiene los huecos de glifo de la ruta", Repertoire.max_sigils_per_page == Lanzador3D.HUECOS_RUTA_DEMO, str(Repertoire.max_sigils_per_page))


## El Canouro cae: sale el rótulo del final y la flag de la demo terminada (sin ventana no vuelve al menú).
func _final() -> void:
	var guion: Node = current_scene.get_node_or_null("CanouroJefe")
	_ok("F la sala tiene el guion del jefe", guion != null)
	if guion == null:
		return
	var t0: int = Time.get_ticks_msec()
	while guion.get("jefe") == null and Time.get_ticks_msec() - t0 < ESPERA_MS:
		await process_frame
	var jefe: Node = guion.get("jefe")
	_ok("F el Canouro está en la sala", jefe != null)
	if jefe == null:
		return
	_ok("F la demo no ha acabado antes de vencerlo", not FinDemo.terminada())
	jefe.set("muerto", true)
	for _k in range(10):
		await physics_frame
	_ok("F al caer el Canouro, «Fin de la demo»", FinDemo.terminada() and FinDemo.rotulo != null and FinDemo.rotulo.text == FinDemo.TITULO,
		FinDemo.rotulo.text if FinDemo.rotulo != null else "sin rótulo")


func _esperar_lista(escena: Node) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_MS and not Niveles._lista(self, escena):
		await process_frame
	for _k in range(30):
		await process_frame
