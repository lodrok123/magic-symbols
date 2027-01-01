extends "res://herramientas/escenario_base.gd"
## godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cocina.gd
## La cocina de la olla en el Bosque 02: ingredientes del cofre, olla apagada y encendida, cinco recetas, combate, guardado.
## Con ventana y la variable de entorno MS_CAPTURAS=<carpeta> guarda olla_apagada.png, olla_encendida.png y olla_cocina_ui.png.
const Cocina = preload("res://jugador/cocina.gd")
const OllaCocina = preload("res://objetos/olla_cocina_3d.gd")
const OLLA := Vector2i(2, 25)
const JUNTO := Vector2i(3, 25)
const LEJOS := Vector2i(6, 28)
const COFRE := Vector2i(4, 27)
const AVISO_OLLA := "Necesitas una olla caliente."


func tecla(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = true
	root.push_input(ev, true)
	ev = ev.duplicate() as InputEventKey
	ev.pressed = false
	root.push_input(ev, true)


func botines() -> Array:
	var r: Array = []
	for n in maqueta.find_children("*", "", true, false):
		if n is BotinObjeto3D and not n.recogido:
			r.append(n.objeto)
	return r


func capturar(nombre: String) -> void:
	var carpeta := OS.get_environment("MS_CAPTURAS")
	if DisplayServer.get_name() == "headless" or carpeta == "":
		return
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	var ruta := carpeta.path_join(nombre)
	print("CAPTURA ", ruta, " ", root.get_texture().get_image().save_png(ruta))


func _escenario() -> void:
	Partida.carpeta = "user://prueba_cocina_%d" % Time.get_ticks_usec()
	Partida.nueva()
	await cargar(Niveles.escena_de("BosqueProto02"))
	if lanzador == null:
		return
	var p := maqueta.get_node("Puzles")
	var j := jugador as Jugador3D
	var e := Estado.i()
	var m := lanzador.menu
	var olla := p.nodo("cocina_olla") as Reactivo3D
	var v := p.nodo("fr_caza") as Verraco3D
	_ok("1 olla, menú y vakamulo", olla != null and m != null and v != null)
	if olla == null or v == null or m == null:
		return
	var fuego_olla := olla.get_node_or_null("OllaCocina")
	_ok("1 la olla nace apagada, con su componente", not olla.is_lit and fuego_olla != null)
	_ok("1 la olla no está entre los braseros que persigue Buscar", not olla.is_in_group(Reactivo3D.GRUPO_BRASERO))
	_ok("1 el farol de al lado sí sigue en ese grupo", (p.nodo("fr_farol") as Node).is_in_group(Reactivo3D.GRUPO_BRASERO))
	# El otro orden: el componente entra antes de que el brasero haya hecho su `_ready`.
	var suelto := Reactivo3D.new()
	suelto.preparar("brasero", Vector2i.ZERO, "", null, null)
	var comp := OllaCocina.new()
	comp.preparar(suelto)
	suelto.add_child(comp)
	maqueta.add_child(suelto)
	_ok("1 tampoco si el componente se monta antes que el brasero", not suelto.is_in_group(Reactivo3D.GRUPO_BRASERO))
	suelto.free()

	# 2 · Los jarrones ya no dan ingredientes; el vakamulo sí suelta carne.
	var antes_botin := botines()
	for nombre in ["jarron_1", "jarron_2", "jarron_3"]:
		var jarra := p.nodo(nombre) as Rompible3D
		_ok("2 existe " + nombre, jarra != null)
		if jarra == null:
			return
		jarra.romper()
	await avanzar_s(1.0)
	var caidos := botines()
	_ok("2 los jarrones no sueltan patata ni zanahoria", not caidos.has("patata") and not caidos.has("zanahoria") and e.cuenta("patata") == 0 and e.cuenta("zanahoria") == 0, str(antes_botin) + " → " + str(caidos))
	v._golpe_debilidad(v.golpes_que_aguanta())
	v.recibir(v.vida)
	await avanzar_s(1.0)
	# 1/1/2027 (Pablo): el vakamulo vuelve a soltar carne. Puede estar en el suelo o ya imantada a la bolsa.
	var carne_suelta: int = botines().count("carne_jabali") + e.cuenta("carne_jabali")
	_ok("2 el vakamulo muere y suelta una o dos carnes", v.fase == Verraco3D.Fase.MUERTO and carne_suelta >= 1 and carne_suelta <= 2, "%d · %s" % [carne_suelta, str(botines())])
	# Se retira para que las cuentas del cofre y de las recetas de abajo partan de cero.
	for n in maqueta.find_children("*", "", true, false):
		if n is BotinObjeto3D and n.objeto == "carne_jabali":
			n.queue_free()
	await avanzar(2)
	while e.cuenta("carne_jabali") > 0:
		e.quitar("carne_jabali")

	# 1 · El cofre.
	colocar_jugador(Vector2i(3, 27))
	await avanzar_s(1.0)
	_ok("1 existe el cofre de provisiones", p.nodo("cocina_cofre") != null)
	await capturar("olla_cofre.png")
	tecla(KEY_E)
	await avanzar_s(6.0)
	_ok("1 el cofre deja patata 2, zanahoria 2, carne 2 y seta 2", e.cuenta("patata") == 2 and e.cuenta("zanahoria") == 2 and e.cuenta("carne_jabali") == 2 and e.cuenta("seta") == 2,
		"%d %d %d %d" % [e.cuenta("patata"), e.cuenta("zanahoria"), e.cuenta("carne_jabali"), e.cuenta("seta")])
	if m.abierta:
		m.cerrar()
	paused = false

	# 3 · Olla apagada.
	colocar_jugador(JUNTO)
	await avanzar_s(1.0)
	j.vida = 35
	var items := e.items.duplicate()
	_ok("3 apagada: la pista no ofrece Cocinar", PistaProximidad.accion_actual() != "Cocinar", PistaProximidad.accion_actual())
	tecla(KEY_E)
	await avanzar(5)
	_ok("3 apagada: la E no abre nada", not m.abierta and not m.cocina.activa)
	var aviso := Cocina.preparar(j, "patata_asada", true)
	_ok("3 apagada: preparar avisa y no gasta", aviso == AVISO_OLLA and e.items == items and j.vida == 35, aviso)
	await capturar("olla_apagada.png")

	# 4 · Un hechizo de fuego la enciende.
	var salio := lanzar_a_celda("fuego", ["flecha"], OLLA, JUNTO)
	await avanzar_s(3.0)
	_ok("4 la flecha de fuego enciende la olla", salio and olla.is_lit)
	if not olla.is_lit:
		return
	_ok("4 con vapor saliendo del cazo", fuego_olla.vapor != null and fuego_olla.vapor.emitting)

	# 5 · Encendida y al lado.
	colocar_jugador(JUNTO)
	j.mirar_hacia(Terreno3D.centro_de(OLLA, 0.0) - Terreno3D.centro_de(JUNTO, 0.0))
	await avanzar_s(3.0)
	j.vida = 35
	_ok("5 la pista ofrece Cocinar", PistaProximidad.accion_actual() == "Cocinar", PistaProximidad.accion_actual())
	await capturar("olla_encendida.png")
	tecla(KEY_E)
	await avanzar(5)
	_ok("5 la E abre la Bolsa con la cocina y cinco recetas", m.abierta and m.pestana == MenuPestanas.INDICE_INVENTARIO and m.cocina.activa and m.cocina.recetas.size() == 5)
	await capturar("olla_cocina_ui.png")
	tecla(KEY_UP)
	_ok("5 selección del guiso", m.cocina.indice == 4)
	var carne := e.cuenta("carne_jabali")
	var verduras := e.cuenta("patata") + e.cuenta("zanahoria")
	tecla(KEY_ENTER)
	_ok("5 Enter guarda el guiso y descuenta carne y verdura", e.cuenta("guiso_jabali") == 1 and e.cuenta("carne_jabali") == carne - 1 and e.cuenta("patata") + e.cuenta("zanahoria") == verduras - 1 and j.vida == 35, m.cocina.aviso)

	# 8 · Esc cierra el menú entero.
	tecla(KEY_ESCAPE)
	await avanzar(5)
	_ok("8 Esc cierra el menú entero", not m.abierta and not m.cocina.activa and not paused)

	# Comer desde el zurrón, lejos de la olla.
	colocar_jugador(LEJOS)
	await avanzar(5)
	tecla(KEY_I)
	await avanzar(3)
	for i in m._pilas.size():
		if m._pilas[i][0] == "guiso_jabali":
			m._elegir(i)
			tecla(KEY_ENTER)
			break
	_ok("comer desde el zurrón lejos de la olla, 35 a 55 sin hebilla", j.vida == 55 and e.cuenta("guiso_jabali") == 0 and not e.bolsillo.has("guiso_jabali"), str(j.vida))

	# 7 · La K ya no abre la cocina.
	tecla(KEY_K)
	await avanzar(3)
	_ok("7 la K dentro de la Bolsa no abre la cocina", m.abierta and not m.cocina.activa)
	m.cerrar()

	# E cocina y come.
	colocar_jugador(JUNTO)
	await avanzar_s(0.5)
	tecla(KEY_E)
	await avanzar(5)
	tecla(KEY_UP)
	tecla(KEY_E)
	_ok("5 E cocina y come", m.cocina.activa and j.vida == 75 and e.cuenta("guiso_jabali") == 0, m.cocina.aviso)
	m.cerrar()

	# 6 · Encendida pero lejos.
	colocar_jugador(LEJOS)
	await avanzar_s(0.5)
	e.agregar("patata")
	items = e.items.duplicate()
	aviso = Cocina.preparar(j, "patata_asada", true)
	_ok("6 encendida pero lejos: preparar se niega", olla.is_lit and aviso == AVISO_OLLA and e.items == items, aviso)
	_ok("6 lejos: la pista no ofrece Cocinar", PistaProximidad.accion_actual() != "Cocinar", PistaProximidad.accion_actual())
	colocar_jugador(JUNTO)
	await avanzar_s(0.5)

	# Combate (un vakamulo vivo embistiendo).
	var fase_muerta := v.fase
	v.fase = Verraco3D.Fase.EMBISTE
	var vida := j.vida
	items = e.items.duplicate()
	_ok("la embestida bloquea la cocina", Cocina.preparar(j, "patata_asada", true) != "" and j.vida == vida and e.items == items)
	e.agregar("carne_asada")
	_ok("tampoco se come durante una embestida", Cocina.comer(j, "carne_asada") != "" and j.vida == vida and e.cuenta("carne_asada") == 1)
	e.quitar("carne_asada")
	v.fase = fase_muerta

	# 10 · Las cinco curas, y lo que conserva la lógica.
	for id in ["carne_jabali", "patata", "zanahoria", "seta"]:
		e.quitar(id, e.cuenta(id))
	e.agregar("zanahoria")
	items = e.items.duplicate()
	_ok("sin carne, el guiso conserva la verdura", Cocina.preparar(j, "guiso_jabali", true) != "" and e.items == items)
	e.quitar("zanahoria")
	var curas := {"patata_asada": [{"patata": 1}, 5], "carne_asada": [{"carne_jabali": 1}, 10], "sopa_setas": [{"seta": 2}, 12],
		"caldo_verduras": [{"zanahoria": 2}, 15], "guiso_jabali": [{"carne_jabali": 1, "patata": 1}, 20]}
	for id in curas:
		for ing in curas[id][0]:
			e.agregar(ing, curas[id][0][ing])
		j.vida = 30
		aviso = Cocina.preparar(j, id, true)
		_ok("10 %s cura %d" % [id, curas[id][1]], aviso == "" and j.vida == 30 + curas[id][1], "%s vida %s" % [aviso, j.vida])

	e.agregar("seta", 2)
	e.guardar_en_almacen("seta", e.cuenta("seta"))
	_ok("no cocina desde el cofre mágico", Cocina.preparar(j, "sopa_setas", true) != "" and e.en_almacen("seta") >= 2)
	e.agregar("seta", 2)
	j.vida = e.vida_max - 3
	_ok("la sopa respeta el máximo", Cocina.preparar(j, "sopa_setas", true) == "" and j.vida == e.vida_max)
	e.agregar("zanahoria", 2)
	_ok("vida llena conserva ingredientes", Cocina.preparar(j, "caldo_verduras", true) != "" and e.cuenta("zanahoria") == 2)
	_ok("se puede guardar el caldo con vida llena", Cocina.preparar(j, "caldo_verduras", false) == "")
	_ok("vida llena conserva el plato", Cocina.comer(j, "caldo_verduras") != "" and e.cuenta("caldo_verduras") == 1)
	j.vida -= 10
	e.agregar("baya")
	_ok("bayas desde la bolsa", Cocina.comer(j, "baya") == "" and j.vida == e.vida_max - 7)
	e.agregar("patata", 2)
	var capacidad := e.capacidad
	e.capacidad = e.huecos_usados()
	items = e.items.duplicate()
	_ok("sin huecos, guardar devuelve los ingredientes", Cocina.preparar(j, "patata_asada", false) != "" and e.items == items)
	_ok("sin huecos, cocinar y comer cura 5", Cocina.preparar(j, "patata_asada", true) == "" and j.vida == e.vida_max - 2)
	e.capacidad = capacidad
	# 9 · El agua la apaga.
	colocar_jugador(JUNTO)
	await avanzar_s(0.5)
	Repertoire.unlock_element("agua")          # el kit de este nivel no trae el agua; en la prueba hace falta para apagar
	salio = lanzar_a_celda("agua", ["flecha"], OLLA, JUNTO)
	await avanzar_s(3.0)
	_ok("9 la flecha de agua apaga la olla", salio and not olla.is_lit, "salió %s, encendida %s" % [salio, olla.is_lit])
	colocar_jugador(JUNTO)
	await avanzar_s(0.5)
	j.vida = 40
	e.agregar("patata")
	items = e.items.duplicate()
	aviso = Cocina.preparar(j, "patata_asada", true)
	_ok("9 apagada otra vez: no se cocina", aviso == AVISO_OLLA and e.items == items, aviso)
	_ok("9 sin pista ni vapor", PistaProximidad.accion_actual() != "Cocinar" and not fuego_olla.vapor.emitting)
	tecla(KEY_E)
	await avanzar(5)
	_ok("9 la E ya no abre la cocina", not m.abierta and not m.cocina.activa)

	# Guardar y recargar, al final: cargar cambia el repertorio de la partida.
	_ok("guardar en ranura aislada", Partida.guardar(8))
	e.quitar("caldo_verduras")
	e.quitar("patata")
	Partida.cargar(8)
	e = Estado.i()
	_ok("recargar conserva comida e ingredientes", e.cuenta("caldo_verduras") == 1 and e.cuenta("patata") >= 1)
