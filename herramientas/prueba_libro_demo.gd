extends "res://herramientas/escenario_base.gd"
## LIBRO NUEVO (VERDE) EN LOS NIVELES DE DEMO (30/11/2026, Pablo: «el libro rojo en los niveles demo debería ser el verde» + «chuleta inteligente»). Sin ventana:
##   godot --headless --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/prueba_libro_demo.gd
## Carga un nivel con kit de demo (`PruebaPtNuevos1`, kit proto_bosques, con su kit REAL) y comprueba: que el lanzador monta el `LibroRojo` en modo demo y verde; que la tecla
## del libro (T) abre el NUEVO y no el viejo, pausa, y cerrar (T o Escape) despausa; que I y T pasan de uno a otro entre la bolsa y el libro (tanda 3 de interfaz, 2/12);
## que lo escrito (fuego en el núcleo, flecha en un hueco) queda en la página del lanzador;
## que las notas siguen al destino (núcleo → Sellos, hueco → Glifos, también al pasar solo al hueco siguiente) y que cada hoja trae solo lo suyo; que la demo no tiene «Anidar»,
## ni segundo sello, ni la hoja «Unión»; que I no abre la mochila con el libro abierto; y que un nivel con kit de pruebas sigue con el libro de siempre.

const ESCENA_DEMO: String = "res://escenas/PruebaPtNuevos1.tscn"
const ESCENA_PRUEBAS: String = "res://escenas/PruebaPtHielo.tscn"
var _lr: LibroRojo = null


func _trazos(nombre: String, escala: float = 120.0) -> Array:
	var c: Vector2 = _lr.zona_trazado()["centro"]
	var salida: Array = []
	for poli in LibroRojo.polilineas(nombre):
		var pts := PackedVector2Array()
		for q in poli:
			pts.append(c + (q as Vector2) * escala)
		var denso := PackedVector2Array([pts[0]])
		for j in range(1, pts.size()):
			for k in range(1, 9):
				denso.append(pts[j - 1].lerp(pts[j], float(k) / 8.0))
		salida.append(denso)
	return salida


func _pulsar_tecla(k: Key) -> void:
	_tecla(k, true)
	await avanzar(2)
	_tecla(k, false)
	await avanzar(2)


## 7/12: para leer un fallo del caso 3 sin ventana.
func _estado_3() -> String:
	return "libro %s · mochila %s · pausa %s" % [str(_lr.abierto), str(lanzador.menu.get("abierta")), str(paused)]


func _ficha() -> Dictionary:
	return lanzador.pages[lanzador.page]


func _glifo_en(i: int) -> String:
	for g in _lr.glifos_en_huecos():
		if int(g["i"]) == i:
			return String(g["nombre"])
	return ""


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false                      # el kit REAL de la escena: de demo
	await cargar(ESCENA_DEMO, false)
	if lanzador == null:
		return
	# 1 · El lanzador monta el libro nuevo, verde y en modo demo; el viejo sigue ahí.
	_lr = lanzador.libro_rojo
	_ok("1 el kit es de demo", Repertoire.kit_de_demo, "kit %s" % str(maqueta.get("kit")))
	_ok("1 el lanzador monta un LibroRojo", _lr != null)
	if _lr == null:
		return
	_ok("1 es el VERDE", _lr.estilo == "verde" and _lr.lamina() != null and _lr.lamina().get_size() == LibroRojo.LAMINA_TAM, "estilo %s" % _lr.estilo)
	_ok("1 en MODO DEMO", _lr.modo_demo)
	# 8/12 (Pablo: «barrera va a dejar de usarse»): el catálogo de la demo no enseña barrera ni altura; con el interruptor apagado, o fuera de la demo, vuelven.
	var forma: Array = _lr.familia_catalogo(LibroRojo.FAMILIA_FORMA)
	var potencia: Array = _lr.familia_catalogo(LibroRojo.FAMILIA_POTENCIA)
	# 10/12: la línea se partió en Haz y Muro (commit 05b9d1af7); el catálogo enseña «haz» en vez de «linea».
	_ok("1 el catálogo de la demo no enseña barrera ni altura", not potencia.has("barrera") and not forma.has("altura") and potencia.has("raido") and forma.has("haz"), "%s · %s" % [str(forma), str(potencia)])
	Repertoire.DEMO_SIN_BARRERA_NI_ALTURA = false
	# 26/12/2026: la barrera ya no tiene trazo (el rombo es de Posición), así que no vuelve ni con el interruptor apagado ni en el lab; la altura, que sí se dibuja, sí vuelve.
	var con_interruptor_apagado: bool = _lr.familia_catalogo(LibroRojo.FAMILIA_FORMA).has("altura") and not _lr.familia_catalogo(LibroRojo.FAMILIA_POTENCIA).has("barrera")
	Repertoire.DEMO_SIN_BARRERA_NI_ALTURA = true
	_lr.modo_demo = false
	var fuera_de_demo: bool = _lr.familia_catalogo(LibroRojo.FAMILIA_FORMA).has("altura") and not _lr.familia_catalogo(LibroRojo.FAMILIA_POTENCIA).has("barrera")
	_lr.modo_demo = true
	_ok("1 con el interruptor apagado, o fuera de la demo (lab), la altura vuelve al catálogo y la barrera (sin trazo) no", con_interruptor_apagado and fuera_de_demo)
	_ok("1 se abre con la acción del libro", _lr.accion_abrir == "libro" and _lr.en_juego())
	_ok("1 el libro de siempre sigue montado (y cerrado)", lanzador.libro != null and not bool(lanzador.libro.get("is_open")))
	_ok("1 la hoja de las notas se carga", _lr.hoja_nota() != null)
	lanzador.select_page(0)
	lanzador.clear_sequence()

	# 2 · T abre el NUEVO, no el viejo; pausa; T cierra y despausa.
	await _pulsar_tecla(KEY_T)
	_ok("2 T abre el libro nuevo", _lr.abierto and _lr.visible)
	_ok("2 y no el viejo", not bool(lanzador.libro.get("is_open")) and not lanzador.libro_abierto())
	_ok("2 el juego queda en pausa", paused)
	await _pulsar_tecla(KEY_T)
	_ok("2 T lo cierra", not _lr.abierto and not _lr.visible)
	_ok("2 y despausa", not paused)
	_ok("2 el viejo sigue cerrado tras abrir y cerrar", not bool(lanzador.libro.get("is_open")))
	await _pulsar_tecla(KEY_T)
	await _pulsar_tecla(KEY_ESCAPE)
	_ok("2 Escape lo cierra y despausa", not _lr.abierto and not paused)
	# 2b · 6/12 (Pablo: «con el libro verde han dejado de funcionar las páginas 1/2/3»): con el libro ABIERTO, 1/2/3 pasan página; cerrado, no cambia nada aquí.
	var n_pag: int = mini(Repertoire.pages_available(Grimorio.PAGES), lanzador.pages.size())
	await _pulsar_tecla(KEY_T)
	if n_pag >= 2:
		await _pulsar_tecla(KEY_2)
		_ok("2b con el libro abierto, 2 lleva a la página 2", _lr.abierto and lanzador.page == 1, "página %d de %d" % [lanzador.page + 1, n_pag])
	if n_pag >= 3:
		await _pulsar_tecla(KEY_3)
		_ok("2b y 3 a la página 3", _lr.abierto and lanzador.page == 2, "página %d" % (lanzador.page + 1))
	await _pulsar_tecla(KEY_1)
	_ok("2b y 1 vuelve a la página 1, con el libro aún abierto", _lr.abierto and lanzador.page == 0, "página %d de %d" % [lanzador.page + 1, n_pag])
	await _pulsar_tecla(KEY_ESCAPE)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	_ok("2 Escape no abre además el menú de pausa", not paused and (lanzador.pausa == null or not lanzador.pausa.abierta))

	# 3 · 7/12: desde la tanda 3 de interfaz (2/12, aprobada por Pablo: «J/M/I/T saltan entre ellos», cintas del libro) la bolsa y el libro de hechizos
	#     se pasan el uno al otro: con el libro abierto, I lo cierra (sin lanzar) y abre la bolsa; con la bolsa abierta, T va al libro (la cinta «Glifos»).
	#     Nunca quedan los dos abiertos. Antes (30/11) esta prueba pedía que la otra tecla no hiciera nada.
	await _pulsar_tecla(KEY_T)
	_ok("3 T abre el libro (pausa)", _lr.abierto and paused, _estado_3())
	await _pulsar_tecla(KEY_I)
	_ok("3 con el libro abierto, I pasa a la bolsa (y el libro se cierra)", not _lr.abierto and bool(lanzador.menu.get("abierta")) and paused, _estado_3())
	await _pulsar_tecla(KEY_T)
	_ok("3 con la bolsa abierta, T pasa al libro (y la bolsa se cierra)", _lr.abierto and not bool(lanzador.menu.get("abierta")) and paused, _estado_3())
	await _pulsar_tecla(KEY_T)
	_ok("3 T otra vez cierra el libro y todo vuelve a correr", not _lr.abierto and not bool(lanzador.menu.get("abierta")) and not paused, _estado_3())
	await _pulsar_tecla(KEY_I)
	_ok("3 I abre la bolsa (pausa)", bool(lanzador.menu.get("abierta")) and paused, _estado_3())
	await _pulsar_tecla(KEY_I)
	_ok("3 I otra vez la cierra y despausa", not bool(lanzador.menu.get("abierta")) and not paused, _estado_3())
	await avanzar_s(0.5)                       # la bolsa se cierra con una animación: que acabe antes del caso 4

	# 4 · Escribir fuego y flecha; las notas siguen al destino.
	await _pulsar_tecla(KEY_T)
	_lr.elegir_destino("nucleo")
	_ok("4 destino núcleo → delante la hoja de Sellos", _lr.tab_notas() == "sellos")
	var sellos: Array = _lr.ids_de_tab("sellos")
	_ok("4 la hoja de Sellos solo trae sellos (los de la demo que se tienen)", sellos.has("fuego") and sellos.has("agua") and not sellos.has("flecha") and not sellos.has("viento"), str(sellos))
	var ok_f: bool = _lr.cerrar_gesto(_trazos("fuego"))
	_ok("4 fuego en el núcleo entra en la página del lanzador", ok_f and lanzador._gesture_name_of(_ficha()["element"]) == "fuego", lanzador.feedback_text)
	# 21/12/2026 (tanda 1 de PROPUESTA_DIBUJO_SATISFACTORIO, aceptada por Pablo): antes se seguía en Sellos y había que pulsar un hueco; ahora se pasa solo.
	_ok("4 tras escribir el sello se pasa solo al primer hueco, hoja de Glifos", _lr.destino == "hueco:0" and _lr.tab_notas() == "glifos", _lr.destino)
	_lr.elegir_destino("hueco:0")
	_ok("4 destino hueco → delante la hoja de Glifos", _lr.tab_notas() == "glifos")
	var glifos: Array = _lr.ids_de_tab("glifos")
	var sin_sellos: bool = true
	for id in glifos:
		if LibroRojo.FAMILIA_SELLOS.has(String(id)):
			sin_sellos = false
	_ok("4 la hoja de Glifos solo trae glifos (ningún sello)", sin_sellos and glifos.has("flecha"), str(glifos))
	var ok_g: bool = _lr.cerrar_gesto(_trazos("flecha"))
	_ok("4 flecha en el hueco 1 entra en la página", ok_g and _glifo_en(0) == "flecha", str(_lr.glifos_en_huecos()))
	_ok("4 la página tiene fuego + flecha", lanzador._gesture_name_of(_ficha()["element"]) == "fuego" and _glifo_en(0) == "flecha")
	_ok("4 al escribir pasa solo al hueco siguiente y sigue la hoja de Glifos", _lr.destino == "hueco:1" and _lr.tab_notas() == "glifos", _lr.destino)
	_lr.elegir_destino("nucleo")
	_ok("4 volver al núcleo trae otra vez Sellos", _lr.tab_notas() == "sellos")
	_lr.elegir_destino("hueco:3")
	_ok("4 y a otro hueco, Glifos", _lr.tab_notas() == "glifos")

	# 5 · La demo no tiene anidación, segundo sello ni hoja Unión.
	await avanzar(4)
	_ok("5 el libro ha dibujado sus botones", not _lr._botones.is_empty(), "%d botones" % _lr._botones.size())
	if not _lr._botones.is_empty():
		_ok("5 no hay botón «anidacion»", not _lr._botones.has("anidacion"))
		_ok("5 sí hay «vaciar» y «orden»", _lr._botones.has("vaciar") and _lr._botones.has("orden"))
		_ok("5 la hoja Sellos está en las notas y la Unión no", not _lr._botones.has("tabc:union"))
	else:
		_aviso("5 el dibujo no corre en headless: los botones se miran en las capturas")
	_lr._pulsar("anidacion")
	_ok("5 pulsar «anidacion» no hace nada", not _lr.ver_anidacion)
	_lr.elegir_destino("nucleo2")
	_ok("5 no existe el destino nucleo2", _lr.destino != "nucleo2")
	_lr.elegir_destino("condicion")
	_ok("5 ni la condición", _lr.destino != "condicion")
	var hojas: Array = _lr.hojas_notas()
	var ids_hojas: Array = []
	for h in hojas:
		ids_hojas.append(String(h[0]))
	_ok("5 las notas llevan solo Sellos y Glifos", ids_hojas == ["sellos", "glifos"], str(ids_hojas))
	_lr._pulsar("tabc:union")
	_ok("5 abrir el cuaderno por «union» cae en Glifos", _lr.cuaderno_tab == "glifos")
	_lr._pulsar("cerrar_cuaderno")
	var antes_dos: bool = _lr._pagina_tiene_dos_sellos()
	_lr.destino = "nucleo2"
	_ok("5 aunque se forzara nucleo2, el gesto se rechaza", not _lr.cerrar_gesto(_trazos("tierra")) and _lr._pagina_tiene_dos_sellos() == antes_dos)
	_lr.elegir_destino("nucleo")
	_ok("5 «por descubrir» cuenta solo lo de la demo (sellos: tierra)", _lr.por_descubrir("sellos") == 1, "faltan %d" % _lr.por_descubrir("sellos"))
	# 30/11 (Pablo: «cerrar y lanzar»): Escape cierra sin lanzar; la T cierra y lanza la página (fuego + flecha).
	# «Lanzar» es lo de siempre (`cast_current`): se entra en el modo de apuntar con esa página, y el hechizo sale al soltar.
	await _pulsar_tecla(KEY_ESCAPE)
	await avanzar(10)
	_ok("5 Escape cierra sin lanzar", not _lr.abierto and not paused and not lanzador.modo_lanzar)
	await _pulsar_tecla(KEY_T)
	await _pulsar_tecla(KEY_T)
	await avanzar(4)
	_ok("5 T cierra otra vez", not _lr.abierto and not paused)
	_ok("5 y cerrar con la T lanza la página (entra en el modo de apuntar)", lanzador.modo_lanzar)
	lanzador.call("_cancelar_modo")
	await avanzar(4)

	# 6 · Un nivel con kit de pruebas también lleva el libro verde (Pablo, 10/12: «siempre usa el libro más reciente»).
	maqueta.queue_free()
	await avanzar(10)
	kit_de_pruebas = false
	await cargar(ESCENA_PRUEBAS, false)
	if lanzador == null:
		return
	_ok("6 PruebaPtHielo lleva kit de pruebas", String(Lanzador3D.progresion_de(maqueta)) != "" and not Repertoire.kit_de_demo, "kit %s" % Lanzador3D.progresion_de(maqueta))
	_ok("6 lleva el libro nuevo, verde", lanzador.libro_rojo != null and lanzador.tiene_libro_nuevo() and lanzador.libro_rojo.estilo == "verde")
	if lanzador.libro_rojo == null:
		return
	await _pulsar_tecla(KEY_T)
	await avanzar(4)
	_ok("6 T abre el libro verde", lanzador.libro_rojo.abierto)
	await _pulsar_tecla(KEY_ESCAPE)
	await avanzar(10)
	_ok("6 y Escape lo cierra", not lanzador.libro_rojo.abierto and not paused)
