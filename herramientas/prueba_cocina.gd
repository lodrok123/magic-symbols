extends "res://herramientas/escenario_base.gd"
## godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cocina.gd
## Con ventana guarda una imagen de la bolsa abierta en el directorio de usuario.
const Cocina = preload("res://jugador/cocina.gd")


func tecla(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = true
	root.push_input(ev, true)
	ev.pressed = false
	root.push_input(ev, true)


func recoger(id: String) -> bool:
	for n in maqueta.find_children("*", "", true, false):
		if n is BotinObjeto3D and n.objeto == id and not n.recogido:
			return n.recoger()
	return false


func _escenario() -> void:
	Partida.carpeta = "user://prueba_cocina_%d" % Time.get_ticks_usec()
	Partida.nueva()
	kit_de_pruebas = false
	await cargar(Niveles.escena_de("BosqueProto02"))
	if lanzador == null:
		return
	var f := maqueta.get_node("Fraga")
	var p := maqueta.get_node("Puzles")
	var j := jugador as Jugador3D
	var e := Estado.i()
	var m := lanzador.menu
	var v := p.nodo("fr_caza") as Verraco3D
	_ok("Fraga, menú y vakamulo de la demo", f.get("listo") and m != null and v != null)
	if v == null or m == null:
		return
	for par in [["jarron_3","patata"],["jarron_2","zanahoria"]]:
		var jarra := p.nodo(par[0]) as Rompible3D
		_ok("Existe " + par[0], jarra != null)
		if jarra == null:
			return
		jarra.romper()
		_ok("Botín del jarrón: " + par[1], recoger(par[1]) and e.cuenta(par[1]) >= 1)
	j.vida = 35
	var antigua := v.fase
	v.fase = Verraco3D.Fase.EMBISTE
	_ok("La embestida bloquea la cocina", Cocina.preparar(j,"patata_asada",true) != "" and j.vida == 35)
	e.agregar("carne_asada")
	_ok("Tampoco se puede comer durante una embestida", Cocina.comer(j,"carne_asada") != "" and j.vida == 35 and e.cuenta("carne_asada") == 1)
	e.quitar("carne_asada")
	v.fase = antigua
	var hortalizas := e.items.duplicate()
	_ok("Sin carne, el guiso conserva la verdura", Cocina.preparar(j,"guiso_jabali",true) != "" and e.items == hortalizas and j.vida == 35)
	var reserva: int = f._n("carne")
	v._golpe_debilidad(v.golpes_que_aguanta())
	v.recibir(v.vida)
	_ok("Carne recogible de jabalí", recoger("carne_jabali") and e.cuenta("carne_jabali") >= 1)
	_ok("Se conserva la reserva del horno", f._n("carne") == reserva+1)
	var carne := e.cuenta("carne_jabali")
	var verduras := e.cuenta("patata")+e.cuenta("zanahoria")
	tecla(KEY_I)
	tecla(KEY_K)
	_ok("Bolsa abierta y cinco recetas", m.abierta and m.cocina.activa and m.cocina.recetas.size() == 5)
	tecla(KEY_UP)
	_ok("Selección del guiso", m.cocina.indice == 4)
	if DisplayServer.get_name() != "headless":
		for i in 45:
			await process_frame
		await RenderingServer.frame_post_draw
		var ruta := OS.get_environment("TEMP").path_join("ms_cocina_bosque.png")
		print("CAPTURA ",ruta," ",root.get_texture().get_image().save_png(ruta))
	tecla(KEY_ENTER)
	_ok("Cocinar guarda y descuenta una carne y una verdura", e.cuenta("guiso_jabali") == 1 and e.cuenta("carne_jabali") == carne-1 and e.cuenta("patata")+e.cuenta("zanahoria") == verduras-1 and j.vida == 35, m.cocina.aviso)
	tecla(KEY_ESCAPE)
	for i in m._pilas.size():
		if m._pilas[i][0] == "guiso_jabali":
			m._elegir(i)
			tecla(KEY_ENTER)
			break
	_ok("Comer desde el zurrón, 35 a 55 sin hebilla", j.vida == 55 and e.cuenta("guiso_jabali") == 0 and not e.bolsillo.has("guiso_jabali"))
	e.agregar("carne_jabali")
	tecla(KEY_K)
	tecla(KEY_UP)
	tecla(KEY_E)
	_ok("Cocinar y comer con la otra verdura", j.vida == 75 and e.cuenta("guiso_jabali") == 0, m.cocina.aviso)
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.position = m.cocina.get_global_transform_with_canvas() * m.cocina.ABRIR.get_center()
	root.push_input(clic,true)
	_ok("El botón vuelve a la bolsa", m.abierta and not m.cocina.activa)
	m.cerrar()
	e.agregar("seta", 2)
	e.guardar_en_almacen("seta", e.cuenta("seta"))
	_ok("No cocina desde el cofre", Cocina.preparar(j,"sopa_setas",true) != "" and e.en_almacen("seta") >= 2)
	e.agregar("seta", 2)
	j.vida = e.vida_max-3
	_ok("La sopa respeta el máximo", Cocina.preparar(j,"sopa_setas",true) == "" and j.vida == e.vida_max)
	e.agregar("zanahoria",2)
	_ok("Vida llena conserva ingredientes", Cocina.preparar(j,"caldo_verduras",true) != "" and e.cuenta("zanahoria") >= 2)
	_ok("Se puede guardar el caldo con vida llena", Cocina.preparar(j,"caldo_verduras",false) == "")
	_ok("Vida llena conserva el plato", Cocina.comer(j,"caldo_verduras") != "" and e.cuenta("caldo_verduras") == 1)
	j.vida -= 10
	e.agregar("baya")
	_ok("Bayas desde la bolsa", Cocina.comer(j,"baya") == "" and j.vida == e.vida_max-7)
	e.agregar("patata", 2)
	var capacidad := e.capacidad
	e.capacidad = e.huecos_usados()
	var antes := e.items.duplicate()
	_ok("Sin huecos, guardar devuelve los ingredientes", Cocina.preparar(j,"patata_asada",false) != "" and e.items == antes)
	_ok("Sin huecos, cocinar y comer cura 5", Cocina.preparar(j,"patata_asada",true) == "" and j.vida == e.vida_max-2)
	e.capacidad = capacidad
	e.agregar("carne_jabali")
	j.vida = 45
	_ok("La carne asada cura 10", Cocina.preparar(j,"carne_asada",true) == "" and j.vida == 55)
	_ok("El caldo cura 15", Cocina.comer(j,"caldo_verduras") == "" and j.vida == 70)
	e.agregar("caldo_verduras")
	_ok("Guardar en ranura aislada", Partida.guardar(8))
	e.quitar("caldo_verduras")
	e.quitar("patata")
	Partida.cargar(8)
	_ok("Recargar conserva comida e ingredientes", Estado.i().cuenta("caldo_verduras") == 1 and Estado.i().cuenta("patata") >= 1)
