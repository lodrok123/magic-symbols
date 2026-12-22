extends "res://herramientas/escenario_base.gd"
## PRUEBA de «reforzar la identidad del dibujo» (22/12/2026): el nombre de cada página en el HUD, las runas de la jugadora sobre el libro al lanzar, la runa nueva del cofre dibujada por ella,
## las recetas que recuerda el libro y las runas gastadas del mundo.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_dibujo_identidad.gd
## Con ventana y una carpeta detrás de `--` deja además capturas de la runa del cofre.

const TintaViva = preload("res://presentacion/ui/tinta_viva.gd")
const PageHud = preload("res://presentacion/ui/page_hud.gd")
const ESCENA: String = "res://escenas/PruebaBosque01Prototipo01.tscn"
var _dir: String = ""
var _sitio: Vector3 = Vector3.INF


func foto(nombre: String) -> void:
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("CAPTURA ", nombre)


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
		DirAccess.make_dir_recursive_absolute(_dir)
		root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	await cargar(ESCENA, false)
	await avanzar(20)
	Repertoire.max_sigils_per_page = 4
	Repertoire.unlock_sigil("flecha")
	await _nombres()
	await _runas_del_conjuro()
	await _recuerda()
	_mundo()
	await _cofre("suya", false)
	await _cofre("al reves", true)
	await _cofre_sola()


func _nombres() -> void:
	for i in range(3):
		lanzador.select_page(i)
		lanzador.clear_sequence()
		lanzador.place_element("fuego")
		if i > 0:
			lanzador.add_sigil(Grimorio.dir_corona(0), "flecha")
	lanzador.renombrar_pagina(1, "La de siempre")
	lanzador.select_page(0)
	var hud: Control = lanzador._page_hud
	var fuente: Font = TemaInterfaz.fuente()
	var partido: PackedStringArray = PageHud.partir_nombre("Flecha de fuego larga que rebota", fuente, 14, 126.0)
	_ok("1 un nombre largo va en dos líneas y no pierde palabras", partido.size() == 2 and " ".join(partido) == "Flecha de fuego larga que rebota", str(partido))
	_ok("1 un nombre corto, en una", PageHud.partir_nombre("La mía", fuente, 14, 126.0).size() == 1)
	MenuPausa.hud[2] = 0
	hud.queue_redraw()
	await avanzar(3)
	if DisplayServer.get_name() != "headless":
		var ns: Array = hud.nombres_pintados
		_ok("1 el HUD pinta el nombre de las tres páginas, y el de la jugadora es el suyo", ns.size() == 3 and ns.all(func(n: String) -> bool: return n != "") and ns[1] == "La de siempre", str(ns))
		MenuPausa.hud[2] = 1
		await avanzar(3)
		_ok("1 «Solo la elegida» deja solo el de la activa", hud.nombres_pintados[0] != "" and hud.nombres_pintados[1] == "", str(hud.nombres_pintados))
		MenuPausa.hud[2] = 0


func _runas_del_conjuro() -> void:
	lanzador.select_page(1)
	var mia: Array = [PackedVector2Array([Vector2(-0.4, 0.5), Vector2(0.1, -0.5), Vector2(0.4, 0.2)])]
	lanzador.poner_letra(Grimorio.clave_letra(Grimorio.dir_corona(0)), "flecha", TintaViva.a_numeros(mia))
	var runas: Array = RunasTinta3D.de_pagina(lanzador, 1)
	_ok("2 la página da su sello y su glifo", runas.size() == 2 and runas[0]["sello"] and runas[1]["s"] == "flecha", str(runas.map(func(r: Dictionary) -> String: return r["s"])))
	_ok("2 el glifo lleva la letra de la jugadora", (runas[1]["t"][0] as PackedVector2Array).size() == 3 and (runas[1]["t"][0][1] as Vector2).is_equal_approx(Vector2(0.1, -0.5)))
	_ok("2 el sello sin letra, la runa de imprenta", not (runas[0]["t"] as Array).is_empty())
	_ok("2 caben en el círculo", RunasTinta3D.componer(runas).all(func(p: PackedVector2Array) -> bool: return Array(p).all(func(v: Vector2) -> bool: return v.length() <= 1.05)))
	_ok("2 una página vacía no da runas", RunasTinta3D.de_pagina(lanzador, 7).is_empty())
	var tinta := maqueta.find_child("TintaConjuro3D", true, false) as TintaConjuro3D
	lanzador.cast_page(1)
	await avanzar(12)
	_ok("2 al apuntar con fuego se ven las runas y no el círculo", tinta.runas_visibles() and not tinta.glifos_visibles())
	lanzador._cancelar_modo()
	await avanzar(20)
	_ok("2 al cancelar se van y no dejan nada colgado", not tinta.runas_visibles() and tinta._runas == null)


func _mundo() -> void:
	var t: Array = RunasGastadas3D.dibujo("fuego", RunasGastadas3D.COLOR_CAL)
	var im: Image = (t[0] as Texture2D).get_image()
	var pintado: int = 0
	for y in range(im.get_height()):
		for x in range(im.get_width()):
			if im.get_pixel(x, y).a > 0.3:
				pintado += 1
	var parte: float = float(pintado) / float(im.get_width() * im.get_height())
	_ok("6 la runa del muro es el trazo del libro, fino y gastado", parte > 0.02 and parte < 0.25, "%.3f" % parte)
	for r in RunasGastadas3D.RUNAS:
		_ok("6 «%s» tiene trazo en el libro" % r, not LibroRojo.polilineas(r).is_empty())
	var b: Basis = RunasGastadas3D._mirando(Vector3(0, 0, 1))
	_ok("6 en el muro, de pie y sin espejo", b.is_equal_approx(Basis(Vector3.RIGHT, Vector3(0, 0, 1), Vector3.DOWN)) and b.determinant() > 0.0)


func _recuerda() -> void:
	Repertoire.recordados = []
	var lr: LibroRojo = lanzador.libro_rojo
	_ok("5 sin haber lanzado nada, el libro no tiene la hoja", not lr.hojas_notas().any(func(h: Array) -> bool: return h[0] == "tuyos"))
	var tinta := maqueta.find_child("TintaConjuro3D", true, false) as TintaConjuro3D
	lanzador.cast_page(1)
	await avanzar(12)
	var datos: Dictionary = lanzador._preparado
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	lanzador.lanzar_ahora(datos, jugador.position, Vector3.FORWARD, true)
	await avanzar(1)
	_ok("2 al soltar, las runas siguen hasta que sale el hechizo", tinta.runas_visibles())
	var tope: int = 200
	while lanzador.conjurando and tope > 0:
		tope -= 1
		await process_frame
	await avanzar(20)
	_ok("2 y con el disparo se van", tinta._runas == null)
	_ok("5 al lanzarla, la receta queda en el libro", Repertoire.recordados.size() == 1 and Repertoire.recordados[0]["nombre"] == "La de siempre", str(Repertoire.recordados.size()))
	Repertoire.recordar(Repertoire.paginas[0], "Toque")
	Repertoire.recordar(Repertoire.paginas[1], lanzador.nombre_pagina(1))
	_ok("5 cada receta una vez, y la última delante", Repertoire.recordados.size() == 2 and Repertoire.recordados[0]["nombre"] == "La de siempre", str(Repertoire.recordados.map(func(r: Dictionary) -> String: return r["nombre"])))
	var ida: Dictionary = JSON.parse_string(JSON.stringify(Repertoire.a_dic()))
	Repertoire.recordados = []
	Repertoire.desde_dic(ida)
	_ok("5 va y vuelve con la partida, con su letra", Repertoire.recordados.size() == 2 and ((RunasTinta3D.de_receta(Repertoire.recordados[0])[1]["t"] as Array)[0] as PackedVector2Array).size() == 3)
	lanzador.select_page(2)
	lanzador.clear_sequence()
	lr.abrir()
	lr.abrir_cuaderno("", "tuyos")
	await avanzar(3)
	await foto("libro_1_tus_hechizos")
	lr._pulsar("receta:0")
	lr._pulsar("guia_receta")
	await avanzar(3)
	_ok("5 de guía: cierra el cuaderno y NO escribe nada en la página", not lr.catalogo_abierto and lanzador.pages[2]["element"] == Runes.Type.NONE and lr.destino == "nucleo" and lr.simbolo_de_guia("nucleo") == "fuego" and lr.simbolo_de_guia("hueco:0") == "flecha")
	await foto("libro_2_guia")
	lanzador.place_element("fuego")
	_ok("5 lo ya escrito deja de estar de guía", lr.simbolo_de_guia("nucleo") == "" and lr.simbolo_de_guia("hueco:0") == "flecha")
	lr.cerrar()
	_ok("5 al cerrar el libro la guía se quita", lr.guia_receta.is_empty())
	await avanzar(3)


## Un cofre legendario junto a la jugadora, en el nivel de verdad.
func _abrir(glifo: String) -> CeremoniaCofre3D:
	Repertoire._sigils.erase(glifo)
	if _sitio == Vector3.INF:
		_sitio = jugador.global_position
	jugador.global_position = _sitio                 # cada estallido la empuja; a la tercera se salía del nivel por la entrada
	var pz := (load("res://arte/piezas/cofre_legendario.tscn") as PackedScene).instantiate() as Node3D
	maqueta.add_child(pz)
	pz.global_position = jugador.global_position + Vector3(0.0, 0.0, -1.2)
	var an := CeremoniaCofre3D.new()
	an.dibujo_en_prueba = true
	maqueta.add_child(an)
	_ok("3 la ceremonia arranca", an.iniciar(pz, Cofre3D.en(pz), maqueta, glifo))
	var tope: int = 1200
	while an.dibujo == "" and not an.esperando_input and tope > 0:
		tope -= 1
		await process_frame
	return an


func _raton(an: CeremoniaCofre3D, p: Vector2, tipo: String) -> void:
	var px: Vector2 = an._cam.unproject_position(an._libro.pagina.to_global(an._libro._pto(p)))
	var ev: InputEventMouse
	if tipo == "mueve":
		ev = InputEventMouseMotion.new()
		(ev as InputEventMouseMotion).relative = Vector2(6, 0)
	else:
		ev = InputEventMouseButton.new()
		(ev as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
		(ev as InputEventMouseButton).pressed = tipo == "pulsa"
	ev.position = px
	an._input(ev)


func _cofre(caso: String, al_reves: bool) -> void:
	var glifo: String = "rebote" if al_reves else "repeticion"
	var an: CeremoniaCofre3D = await _abrir(glifo)
	_ok("3 %s: con el libro abierto le toca dibujar" % caso, an.dibujo == "dibujando" and an.fase == "dibujo", "%s · %s" % [an.dibujo, an.fase])
	if an.dibujo != "dibujando":
		return
	_ok("3 %s: el modo de cámara A suelta el ratón" % caso, get_nodes_in_group(CeremoniaCofre3D.GRUPO_DIBUJO).size() == 1)
	await avanzar(40)
	await foto("cofre_%s_1_punteada" % glifo)
	var t0: float = an.t
	_raton(an, Vector2(1.6, 1.6), "pulsa")
	for k in range(5):
		_raton(an, Vector2(1.6 - 0.1 * k, 1.7), "mueve")
	_raton(an, Vector2(1.6, 1.6), "suelta")
	await avanzar(5)
	_ok("3 %s: lejos de los puntos no pasa nada, ni avanza el reloj" % caso, an.escritura == 0.0 and is_equal_approx(an.t, t0) and an.dibujo == "dibujando")
	var guia: Array = an._guia.duplicate(true)
	for i in range(guia.size()):
		var l: PackedVector2Array = TintaViva.remuestrear(guia[i], 16)
		if al_reves:
			l.reverse()
		_raton(an, l[0], "pulsa")
		for k in range(1, l.size()):
			if i == 0 and k == 8:
				_raton(an, l[k], "suelta")           # soltar a medias y seguir
				await avanzar(3)
				await foto("cofre_%s_2_a_medias" % glifo)
				_ok("3 %s: a medias, y soltar no borra lo hecho" % caso, an.escritura > 0.05 and an.escritura < 0.95 and an.dibujo == "dibujando", "%.2f" % an.escritura)
				_raton(an, l[k], "pulsa")
			_raton(an, l[k] + Vector2(sin(k * 1.7), cos(k * 2.3)) * 0.05, "mueve")
			await process_frame
		_raton(an, l[l.size() - 1], "suelta")
	await avanzar(2)
	_ok("3 %s: al acabar los trazos queda escrita con su tinta" % caso, an.dibujo == "suyo" and an.escritura >= 0.999, "%s %.2f" % [an.dibujo, an.escritura])
	_ok("3 %s: y se suelta el grupo del ratón" % caso, get_nodes_in_group(CeremoniaCofre3D.GRUPO_DIBUJO).is_empty())
	await foto("cofre_%s_3_acabada" % glifo)
	var tope: int = 300
	while not an.esperando_input and tope > 0:
		tope -= 1
		await process_frame
	await avanzar(30)
	await foto("cofre_%s_4_lamina" % glifo)
	_ok("3 %s: llega la lámina y el glifo es suyo" % caso, an.esperando_input and Repertoire._sigils.has(glifo))
	_ok("3 %s: la cámara ha vuelto a su sitio" % caso, an._acerca <= 0.001, "%.3f" % an._acerca)
	var con_letra: bool = false
	if an.pagina_equipada >= 0:
		for r in RunasTinta3D.de_pagina(lanzador, an.pagina_equipada):
			con_letra = con_letra or (r["s"] == glifo and not lanzador.letra(Grimorio.clave_letra(r["dir"]), glifo, an.pagina_equipada).is_empty())
	_ok("3 %s: la página donde se equipa lleva la letra que ha dibujado" % caso, con_letra, "página %d" % an.pagina_equipada)
	an.continuar()
	tope = 300
	while not an.hecha and tope > 0:
		tope -= 1
		await process_frame
	_ok("3 %s: la ceremonia acaba" % caso, an.hecha)
	await avanzar(10)


func _cofre_sola() -> void:
	var an: CeremoniaCofre3D = await _abrir("muro")
	var ev := InputEventKey.new()
	ev.keycode = KEY_E
	ev.pressed = true
	an._input(ev)
	_ok("4 con la tecla de interactuar se escribe sola", an.dibujo == "sola")
	var tope: int = 400
	while not an.esperando_input and tope > 0:
		tope -= 1
		await process_frame
	_ok("4 y llega igual a la lámina", an.esperando_input and an.escritura >= 0.999 and Repertoire._sigils.has("muro"))
	an.continuar()
	await avanzar(80)