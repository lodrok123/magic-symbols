extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · EL TERCER HUECO DE GLIFO (Pablo: «es la recompensa del elemental; un cofre legendario con una animación acorde de que aparezca el tercer glifo en el
## grimorio»). 28/12: en la ruta el hueco lo da el propio Xigantón al caer (lo mide prueba_xiganton_cueva_ruta), así que la ceremonia del cofre se mide en la cueva prototipo,
## que es donde queda un cofre de jefe con engarce. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_tercer_hueco.gd
## Comprueba: el cuerpo del Elemental da UN engarce por derrota; se llega al cofre con 2 huecos; la ceremonia saca el grimorio, dibuja el hueco y encaja el engarce ANTES de la
## pausa; al acabar hay 3 huecos justos y el resto del botín; y el libro hace latir el hueco una sola vez.

const NIVEL: String = "CuevaTerrafinaPrototipo01"          ## fuera de la ruta, con el kit de la cueva de la ruta (`Niveles.KIT_COMO_RUTA`)


func _escenario() -> void:
	var cuerpo: Array = []
	for _i in 20:
		for r in Botin.tirar("elemental"):
			cuerpo.append(String(r["que"]))
	_ok("1 el Elemental da un engarce por derrota, ni más ni menos (y lo demás)", cuerpo.count("engarce_glifo") == 20 and cuerpo.has("oro") and cuerpo.has("savia_elemental"), str(cuerpo.count("engarce_glifo")))
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	await cargar(Niveles.escena_de(NIVEL), false)
	if maqueta == null:
		return
	_ok("2 se empieza solo con fuego y con la flecha", Array(Repertoire.active_elements()) == ["fuego"] and Repertoire.sigil_active("flecha"),
		"%s %s" % [str(Repertoire.active_elements()), str(Repertoire.active_sigils())])
	_ok("2 y con 2 huecos", Grimorio.huecos_abiertos() == 2, str(Grimorio.huecos_abiertos()))
	var c: Puzle3D.CofrePuzle = (maqueta.get_node("Puzles") as Puzle3D).nodo("jefe1_cofre") as Puzle3D.CofrePuzle
	_ok("2 está el cofre del jefe, escondido", c != null and c.es_oculto)
	if c == null:
		return
	colocar_jugador(c.celda + Vector2i(0, 1))
	c.aparecer()
	for _i in 200:
		if StringName(c.ctrl.call("estado_nombre")) == &"cerrado":
			break
		await avanzar(3)
	await avanzar(10)
	_ok("3 el cofre se abre", c.abrir())
	var s: CeremoniaCofre3D = c.secuencia
	_ok("3 la ceremonia enseña el hueco 3", s != null and s.hueco == 3, str(s.hueco) if s != null else "sin secuencia")
	if s == null:
		return
	var orden: Array = []
	var huecos_en: Dictionary = {}
	for _i in 900:
		if orden.is_empty() or orden[-1] != s.fase:
			orden.append(s.fase)
			huecos_en[s.fase] = Grimorio.huecos_abiertos()
		if s.esperando_input:
			break
		await avanzar(1)
	print("      fases: ", orden)
	_ok("3 orden: sale el engarce, se dibuja el hueco, vuela, encaja y espera", orden.slice(-5) == ["runa", "escritura", "vuelo", "inscripcion", "presentacion"], str(orden))
	_ok("3 el hueco no llega antes que el engarce", int(huecos_en.get("vuelo", 0)) == 2 and Grimorio.huecos_abiertos() == 3, str(huecos_en))
	_ok("3 el grimorio está a la vista, abierto y con el engarce puesto", s._libro != null and s._libro.visible and s._libro.apertura > 0.95 and s._libro._laminas.has("engarce"))
	_ok("3 la ficha dice «Tercer hueco»", s._lamina != null and s._lamina.hueco == 3 and _texto(s._lamina, "Nombre") == "Tercer hueco", _texto(s._lamina, "Nombre"))
	s._pulsar_continuar()
	s._pulsar_continuar()
	for _i in 300:
		if s.hecha:
			break
		await avanzar(1)
	_ok("4 la ceremonia acaba y el cofre queda abierto", s.hecha and c.es_abierto)
	_ok("4 la savia se anuncia al acabar", s.tras_hueco.begins_with("Fragmento de savia") and s.tras_hueco.contains("150 de oro"), s.tras_hueco)
	_ok("4 y está en la bolsa", Estado.i().cuenta("fragmento_savia") == 1)
	_ok("4 se sale de la cueva con 3 huecos justos", Grimorio.huecos_abiertos() == 3 and int(Estado.i().mejoras.get("huecos_glifo", 0)) == 1, str(Grimorio.huecos_abiertos()))
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "Bosque01Prototipo01")
	_ok("4 y se conservan en el Bosque 01", Grimorio.huecos_abiertos() == 3, str(Grimorio.huecos_abiertos()))
	# El latido
	var libro: LibroRojo = null
	for n in root.find_children("*", "", true, false):
		if n is LibroRojo and (n as LibroRojo).en_juego():
			libro = n
	_ok("5 está el libro", libro != null)
	if libro != null:
		libro.abrir()
		_ok("5 la primera vez que se abre, el hueco nuevo late", libro.abierto and libro._t_hueco_nuevo >= 0.0)
		libro.cerrar()
		libro._t_hueco_nuevo = -1.0
		libro.abrir()
		_ok("5 y la segunda ya no", libro.abierto and libro._t_hueco_nuevo < 0.0)
		libro.cerrar()
	_ok("6 al tope o con un libro mayor no se promete un hueco que no hay", _sin_hueco())


func _sin_hueco() -> bool:
	Lanzador3D.aplicar_progresion("demo")
	return Mejoras.hueco_del_siguiente_engarce() == 0


func _texto(l: Node, nombre: String) -> String:
	var n: Label = l.find_child(nombre, true, false) as Label if l != null else null
	return n.text if n != null else ""
