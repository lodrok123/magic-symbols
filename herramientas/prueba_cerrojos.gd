extends "res://herramientas/escenario_base.gd"
## 25/12/2026 · PRUEBA de los cerrojos de Gondemunde: `lengua` (pez y cuenco), `compuerta modelo=tablas` y `modelo=guillotina`, con hechizos de verdad.
## Monta un mapa temporal (`PtTmpCerrojos<pid>`, se borra al cargar) en la escena de PtRevisionPeso.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cerrojos.gd [-- pez|cuenco|tablas|guillotina]

const ESCENA: String = "res://escenas/PruebaPtRevisionPeso.tscn"
const FLAG_YA: String = "pttmp.cerrojos.ya"

const PIEZAS: Array = [
	"; pieza a puerta 4 1 modelo=reja",
	"; pieza le lengua 5 2 tipo=pez reja=a",
	"; pieza b puerta 12 1 modelo=reja",
	"; pieza cu lengua 11 2 tipo=cuenco reja=b",
	"; pieza c puerta 19 1 modelo=reja",
	"; pieza lf lengua 20 2 tipo=pez reja=c flag=pttmp.cerrojos.ya",
	"; pieza d puerta 25 1 modelo=reja",
	"; pieza lj lengua 24 2 tipo=pez reja=d dura=2",
	"; pieza br brasero 8 6",
	"; pieza lo logica 9 6 modo=y entradas=le.suelta+br.encendido",
	"; pieza ta compuerta 4 11 modelo=tablas",
	"; pieza tbi cuenca 10 11 celdas=10,11..12,11 nivel=0 bordes=si",
	"; pieza tbd cuenca 14 11 celdas=14,11..16,11 nivel=0 bordes=si",
	"; pieza tb compuerta 13 11 modelo=tablas",
	"; pieza tci cuenca 18 11 celdas=18,11..20,11 nivel=0 bordes=si",
	"; pieza tcd cuenca 22 11 celdas=22,11..24,11 nivel=0 bordes=si",
	"; pieza tc compuerta 21 11 modelo=tablas",
	"; pieza gai cuenca 2 14 celdas=1,14..3,14 nivel=0 bordes=si",
	"; pieza gad cuenca 5 14 celdas=5,14..7,14 nivel=0 bordes=si",
	"; pieza ga compuerta 4 14 modelo=guillotina abierta=si",
	"; pieza gbi cuenca 10 14 celdas=10,14..12,14 nivel=0 bordes=si",
	"; pieza gbd cuenca 14 14 celdas=14,14..16,14 nivel=0 bordes=si",
	"; pieza gb compuerta 13 14 modelo=guillotina abierta=si",
	"; puzle r1 cuando=le.suelta hace=a.abrir",
	"; puzle r2 cuando=le.echada hace=a.cerrar",
	"; puzle r3 cuando=lj.suelta hace=lj.fijar",
	"; puzle r4 cuando=lo.activado hace=d.abrir",
	"; puzle r5 cuando=cu.suelta hace=b.abrir",
	"; puzle r6 cuando=ta.abierta si=ta.crujiendo hace=flag.poner(pttmp.cerrojos.rotas)",
	"; puzle r7 cuando=ga.cerrada si=!ga.soga_entera hace=flag.poner(pttmp.cerrojos.caida)",
]

var _z: Puzle3D = null


func _mapa() -> String:
	var filas: Array = []
	for y in range(17):
		var f: String = ""
		for x in range(30):
			var c: String = "."
			if x == 0 or x == 29 or y == 0 or y == 16:
				c = "#"
			elif y == 1:
				c = "." if x in [4, 12, 19, 25] else "#"
			elif y == 9 and x == 15:
				c = "S"
			elif y == 6 and x == 8:
				c = "T"
			elif y == 11 or y == 14:
				c = "#" if x in [9, 17, 25, 26, 27, 28] else "c"
			f += c
		filas.append(f)
	return "\n".join(filas + PIEZAS) + "\n"


func _escenario() -> void:
	var solo: PackedStringArray = OS.get_cmdline_user_args()
	await _montar()
	if _z == null:
		return
	var casos: Dictionary = {"pez": _pez, "cuenco": _cuenco, "tablas": _tablas, "guillotina": _guillotina}
	for k in casos:
		if solo.is_empty() or solo.has(k):
			print("--- %s" % k)
			await (casos[k] as Callable).call()


func _montar() -> void:
	var nombre: String = "PtTmpCerrojos%d" % OS.get_process_id()
	var ruta: String = HorneadorNivel.MAPAS + nombre + ".txt"
	var fa := FileAccess.open(ruta, FileAccess.WRITE)
	fa.store_string(_mapa())
	fa.close()
	Flags.nuevo()
	Flags.i().poner(FLAG_YA)
	reloj = Reloj.new()
	root.add_child(reloj)
	Lanzador3D.sustituir_kit = {"demo_inicio": "pruebas"}
	maqueta = (load(ESCENA) as PackedScene).instantiate()
	maqueta.set("usar_escena", false)
	maqueta.set("nivel", nombre)
	maqueta.set("kit", "pruebas")
	maqueta.set("camara_por_sala", false)
	root.add_child(maqueta)
	var n: int = 0
	while n < 600 and (get_first_node_in_group("spellcaster") == null or Terreno3D.agua_sim == null):
		await process_frame
		n += 1
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador
	var pared: int = Time.get_ticks_msec()
	while not jugador.puede_lanzar() and Time.get_ticks_msec() - pared < 30000:
		await process_frame
	await avanzar(30)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	lanzador.tinta = null
	jugador.set("vida", 9999.0)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("0 el nivel monta las piezas sin avisos", _z != null and _z.avisos.is_empty(), str(_z.avisos) if _z != null else "")


func _n(id: String) -> Node3D:
	return _z.nodo(id) as Node3D


func _abierta(id: String) -> bool:
	return bool(_n(id).get("abierta"))


func _preparar_glifos(glifos: Array) -> void:
	if Repertoire.max_glifos > 0:
		Repertoire.max_glifos = maxi(Repertoire.max_glifos, Repertoire._sigils.size() + glifos.size())
	for g in glifos:
		if not String(g).begins_with("linea_"):
			Repertoire.unlock_sigil(String(g))


func _tirar(elemento: String, objetivo: Vector2i, desde: Vector2i, glifos: Array = ["flecha"], espera: float = 2.0) -> void:
	_preparar_glifos(glifos)
	var salio: bool = lanzar_a_celda(elemento, glifos, objetivo, desde)
	if not salio:
		_ok("  el hechizo %s %s sale" % [elemento, str(glifos)], false)
	await avanzar_s(espera)


func _haz(elemento: String, objetivo: Vector2i, desde: Vector2i, seg: float) -> void:
	var glifos: Array = ["linea_x"]
	_preparar_glifos(glifos)
	colocar_jugador(desde)
	var dir: Vector3 = Terreno3D.centro_de(objetivo, 0.0) - Terreno3D.centro_de(desde, 0.0)
	dir = Vector3(dir.x, 0.0, dir.z).normalized()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	lanzador.cast_page(0)
	var datos: Dictionary = lanzador._preparado
	datos["haz_sostenible"] = true
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	if not lanzador.lanzar_ahora(datos, jugador.position, dir, false):
		_ok("  el haz sale", false)
		return
	var n: int = 0
	while lanzador._haz_sost.is_empty() and n < 120:
		await process_frame
		n += 1
	if not lanzador._empezar_haz_sostenido():
		_ok("  el haz se sostiene", false)
		return
	# 01/01/2027: desde el 31/12 el chorro sostenido gira hacia el ratón (`Hechizo.HAZ_GIRA`). Sin nadie que apunte, el ratón se queda donde estuviera y el
	# chorro se iba girando fuera del objetivo (medido: las tablas recibían +0,29 en vez de 0,44). Se lleva el ratón al objetivo cada fotograma, como quien apunta.
	var inicio: float = reloj.t
	while reloj.t - inicio < seg - 1.0e-6:
		_raton_en(objetivo)
		await process_frame
	lanzador._terminar_haz_sostenido("suelta")


## Pone el ratón sobre la casilla `c` (el punto de pantalla donde cae ahora mismo con la cámara que hay).
func _raton_en(c: Vector2i) -> void:
	if lanzador.camara == null:
		return
	var p: Vector3 = Terreno3D.centro_de(c, 0.0)
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * lanzador.camara.unproject_position(Vector3(p.x, float(jugador.call("y_pies_actual")), p.z))
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _pez() -> void:
	var le: Node3D = _n("le")
	var barra: Node3D = le.find_child("lengua", true, false) as Node3D
	var x0: float = barra.position.x
	_ok("pez: fría, la barra puesta y la casilla bloqueada", not bool(le.get("suelta")) and Terreno3D.bloqueada(Vector2i(5, 2)) and not _abierta("a"))
	_ok("pez: la reja a la izquierda gira el modelo 180°", absf((le.get_node("Modelo") as Node3D).rotation.y - PI) < 0.01)
	_ok("pez: con la flag puesta nace retirada y no reacciona", bool(_n("lf").get("suelta")) and bool(_n("lf").get("fijada")))
	await _tirar("agua", Vector2i(5, 2), Vector2i(5, 5))
	_ok("pez: el agua en frío no hace nada", not bool(le.get("suelta")))
	await _tirar("fuego", Vector2i(5, 2), Vector2i(5, 5))
	_ok("pez: el fuego la ablanda, la barra se retira y la regla abre", bool(le.get("suelta")) and float(le.get("blanda")) > 5.0 and absf(barra.position.x - (x0 - 1.35)) < 0.02 and _abierta("a"), "blanda %.1f barra %.2f" % [float(le.get("blanda")), barra.position.x - x0])
	await avanzar_s(2.0)
	var antes: float = float(le.get("blanda"))
	await _tirar("fuego", Vector2i(5, 2), Vector2i(5, 5), ["flecha"], 2.0)
	_ok("pez: otro golpe rearma el tiempo", float(le.get("blanda")) > antes + 1.5, "%.1f → %.1f" % [antes, float(le.get("blanda"))])
	await avanzar_s(maxf(float(le.get("blanda")) - 0.6, 0.0))
	_ok("pez: a punto de endurecerse sigue suelta pero la barra ya asoma", bool(le.get("suelta")) and float(le.get("_barra_k")) < 0.8 and float(le.get("_barra_k")) > 0.4, "k %.2f" % float(le.get("_barra_k")))
	await avanzar_s(3.0)
	_ok("pez: al enfriarse la barra vuelve y la regla cierra", not bool(le.get("suelta")) and absf(barra.position.x - x0) < 0.02 and not _abierta("a"))
	await _tirar("fuego", Vector2i(5, 2), Vector2i(5, 5))
	await _tirar("agua", Vector2i(5, 2), Vector2i(5, 5))
	_ok("pez: el agua sobre la pez blanda la endurece al momento", not bool(le.get("suelta")) and float(le.get("blanda")) == 0.0)
	await _tirar("fuego", Vector2i(24, 2), Vector2i(24, 5))
	await avanzar_s(4.0)
	_ok("pez: `fijar` la deja retirada para siempre", bool(_n("lj").get("suelta")) and bool(_n("lj").get("fijada")))
	await _tirar("agua", Vector2i(24, 2), Vector2i(24, 5))
	_ok("pez: fijada, el agua ya no la toca", bool(_n("lj").get("suelta")))
	var cx: Array = []
	var raiz: Node = maqueta.find_child("Conexiones", true, false)
	if raiz != null:
		for h in raiz.get_children():
			cx.append(String(h.name))
	_ok("pez: de la lógica sale surco del brasero y no de la lengua", cx.has("C_br_d") and not cx.has("C_le_d") and not cx.has("C_le_a"), str(cx))


func _cuenco() -> void:
	var cu: Node3D = _n("cu")
	var sueltas: Array = [0]
	# el fuego, lo primero (con el suelo seco: sobre un charco la flecha de fuego se apaga antes de llegar)
	cu.call("llenar_chorro", 0.5, "agua")
	var v0: float = float(cu.get("volumen"))
	await _tirar("fuego", Vector2i(11, 2), Vector2i(11, 5), ["flecha"], 2.0)
	_ok("cuenco: el fuego evapora 0,6 (más 2 s de goteo)", v0 - float(cu.get("volumen")) > 0.95 and v0 - float(cu.get("volumen")) < 1.25, "%.2f → %.2f" % [v0, float(cu.get("volumen"))])
	await avanzar_s(8.0)
	await _tirar("agua", Vector2i(11, 2), Vector2i(11, 5), ["flecha"], 0.0)
	var sube: float = 0.0
	for i in range(75):                          # la flecha tarda 1,5 s en llegar: se sigue la barra 2,5 s
		await process_frame
		sube = maxf(sube, float(cu.get("_barra_k")))
	_ok("cuenco: una flecha no lo suelta pero la barra ya se levanta", not bool(cu.get("suelta")) and sube > 0.08 and sube < 0.5, "k %.2f" % sube)
	await avanzar_s(8.0)
	cu.connect("cambio", _contar.bind(sueltas))
	for i in range(4):
		await _tirar("agua", Vector2i(11, 2), Vector2i(11, 5), ["flecha"], 1.5)
		print("      flecha %d: %.2f u³" % [i + 1, float(cu.get("volumen"))])
	_ok("cuenco: 4 flechas sueltas cada 1,5 s no lo sueltan", sueltas[0] == 0 and not bool(cu.get("suelta")), "%.2f u³" % float(cu.get("volumen")))
	await avanzar_s(8.0)
	_ok("cuenco: el goteo lo baja hasta la raja y ahí se queda", absf(float(cu.get("volumen")) - float(cu.get("resto"))) < 0.001 and float(cu.get("_barra_k")) < 0.01)
	await _tirar("agua", Vector2i(11, 2), Vector2i(11, 5), ["flecha"], 2.0)
	print("      una flecha (2 s después de lanzar): %.2f u³" % float(cu.get("volumen")))
	await avanzar_s(3.0)
	await _tirar("agua", Vector2i(11, 2), Vector2i(11, 3), ["barrera", "linea_x"], 0.6)
	_ok("cuenco: un muro de una línea lo suelta", bool(cu.get("suelta")) and float(cu.get("volumen")) > 1.9 and float(cu.get("volumen")) < 2.9, "%.2f u³" % float(cu.get("volumen")))
	_ok("cuenco: la regla abre la reja", _abierta("b"))
	await avanzar_s(10.0)
	_ok("cuenco: goteando, la barra vuelve a salir", not bool(cu.get("suelta")), "%.2f u³" % float(cu.get("volumen")))
	await avanzar_s(3.0)
	await _haz("agua", Vector2i(11, 2), Vector2i(11, 4), 1.0)      # 29/12/2026: el haz llega a 2 casillas
	_ok("cuenco: el haz sostenido lo llena de forma continua hasta el tope", bool(cu.get("suelta")) and float(cu.get("volumen")) > 2.6 and float(cu.get("volumen")) <= 3.0, "%.2f u³" % float(cu.get("volumen")))


func _contar(_si: bool, cuenta: Array) -> void:
	cuenta[0] += 1


func _agua(celdas: Array, u3: float) -> void:
	for c in celdas:
		Terreno3D.agua_sim.anadir(Terreno3D.centro_de(c as Vector2i, Terreno3D.y_pies(c as Vector2i)), u3 / float(celdas.size()), Terreno3D.casilla * 0.4)


func _tablas() -> void:
	var ta: Node3D = _n("ta")
	var tb: Node3D = _n("tb")
	var tc: Node3D = _n("tc")
	_ok("tablas: nacen cerradas y enteras", not _abierta("ta") and float(ta.get("desgaste")) == 0.0 and not _abierta("tb") and not _abierta("tc"))
	# golpes
	await _tirar("agua", Vector2i(4, 11), Vector2i(4, 8))
	_ok("tablas: una flecha de agua quita 0,16", absf(float(ta.get("desgaste")) - 0.16) < 0.001, "%.2f" % float(ta.get("desgaste")))
	await avanzar_s(4.5)
	await _tirar("fuego", Vector2i(4, 11), Vector2i(4, 8))
	_ok("tablas: fuego en seco quita 0,40 y ya crujen", absf(float(ta.get("desgaste")) - 0.56) < 0.001 and bool(ta.get("crujiendo")), "%.2f" % float(ta.get("desgaste")))
	await _tirar("agua", Vector2i(4, 11), Vector2i(4, 8))
	# el golpe directo: la flecha de agua deja un charco delante y una flecha de fuego de verdad se apagaría al cruzarlo
	print("      tras el agua: %.2f · agua delante %.2f" % [float(ta.get("desgaste")), Terreno3D.agua_sim.profundidad_casilla(Vector2i(4, 10))])
	ta.call("on_spell_hit", _runa("fuego"))
	_ok("tablas: recién mojadas, el fuego solo quita 0,26", absf(float(ta.get("desgaste")) - 0.98) < 0.001, "%.2f" % float(ta.get("desgaste")))
	await _tirar("agua", Vector2i(4, 11), Vector2i(4, 8), ["flecha"], 2.0)
	_ok("tablas: a 1 saltan y queda abierta; la regla ve `crujiendo`", _abierta("ta") and bool(ta.get("rota")) and Flags.i().tiene("pttmp.cerrojos.rotas"))
	ta.call("cerrar")
	_ok("tablas: rotas no se cierran", _abierta("ta"))
	# fuego con agua al lado
	_agua([Vector2i(18, 11), Vector2i(19, 11), Vector2i(20, 11)], 8.0)
	_agua([Vector2i(22, 11), Vector2i(23, 11), Vector2i(24, 11)], 8.0)
	await avanzar_s(3.0)
	var h: Vector2 = tc.call("profundidades_lados")
	await _tirar("fuego", Vector2i(21, 11), Vector2i(21, 8))
	_ok("tablas: con agua en un lado, el fuego quita 0,26", maxf(h.x, h.y) > 0.3 and absf(h.x - h.y) < 0.55 and absf(float(tc.get("desgaste")) - 0.26) < 0.001, "lados %.2f / %.2f desgaste %.2f" % [h.x, h.y, float(tc.get("desgaste"))])
	# haz sostenido
	var d0: float = float(tc.get("desgaste"))
	await _haz("agua", Vector2i(21, 11), Vector2i(21, 9), 1.0)
	_ok("tablas: el haz sostenido 1 s quita 0,24 + 0,20/s", float(tc.get("desgaste")) - d0 > 0.38 and float(tc.get("desgaste")) - d0 < 0.55, "+%.2f" % (float(tc.get("desgaste")) - d0))
	# pura presión
	_ok("tablas: sin agua no hay desgaste", float(tb.get("desgaste")) == 0.0)
	var t0: float = reloj.t
	var n: int = 0
	while not _abierta("tb") and n < 40:
		_agua([Vector2i(10, 11), Vector2i(11, 11), Vector2i(12, 11)], 2.0)
		await avanzar_s(0.5)
		var hb: Vector2 = tb.call("profundidades_lados")
		if n % 4 == 0:
			print("      presión t=%.1f lados %.2f / %.2f desgaste %.2f" % [reloj.t - t0, hb.x, hb.y, float(tb.get("desgaste"))])
		n += 1
	await avanzar_s(1.5)
	_ok("tablas: la sola presión las revienta", _abierta("tb") and bool(tb.get("rota")), "%.1f s" % (reloj.t - t0))
	var der: float = Terreno3D.agua_sim.profundidad_casilla(Vector2i(14, 11))
	_ok("tablas: y el agua pasa", der > 0.1, "%.2f" % der)


func _runa(elemento: String) -> RuneData:
	return Puzle3D.runa(["calor"] if elemento == "fuego" else [elemento])


func _guillotina() -> void:
	var ga: Node3D = _n("ga")
	var gb: Node3D = _n("gb")
	var hoja: Node3D = ga.find_child("hoja", true, false) as Node3D
	var y0: float = hoja.position.y
	_ok("guillotina: nace abierta con la soga entera", _abierta("ga") and bool(ga.get("soga_entera")))
	await _tirar("agua", Vector2i(13, 14), Vector2i(13, 12), ["flecha"], 0.0)
	var hb: Node3D = gb.find_child("hoja", true, false) as Node3D
	var tb0: Transform3D = hb.transform
	var mov: float = 0.0
	for i in range(90):
		await process_frame
		mov = maxf(mov, hb.transform.origin.distance_to(tb0.origin) + absf(hb.rotation.z - tb0.basis.get_euler().z))
	_ok("guillotina: el agua la balancea y vuelve a su sitio sin cerrarse", mov > 0.03 and hb.transform.is_equal_approx(tb0) and _abierta("gb") and bool(gb.get("soga_entera")), "movió %.2f" % mov)
	# salvada con agua
	await _tirar("fuego", Vector2i(13, 14), Vector2i(13, 12), ["flecha"], 0.0)
	var t0: float = reloj.t
	while float(gb.get("_t_arde")) < 0.0 and reloj.t - t0 < 4.0:
		await process_frame
	var vuelo: float = reloj.t - t0
	_ok("guillotina: arde la soga", float(gb.get("_t_arde")) >= 0.0, "la flecha tarda %.2f s en llegar" % vuelo)
	gb.call("on_spell_hit", _runa("agua"))
	_ok("guillotina: el agua a tiempo apaga", float(gb.get("_t_arde")) < 0.0)
	await avanzar_s(1.5)
	_ok("guillotina: y queda abierta con su soga", _abierta("gb") and bool(gb.get("soga_entera")))
	# y con dos flechas de verdad: el agua lanzada 0,4 s detrás del fuego
	await _tirar("fuego", Vector2i(13, 14), Vector2i(13, 12), ["flecha"], 0.4)
	await _tirar("agua", Vector2i(13, 14), Vector2i(13, 12), ["flecha"], 3.0)
	_ok("guillotina: el agua lanzada detrás del fuego la salva", _abierta("gb") and bool(gb.get("soga_entera")))
	# quemada
	await _tirar("fuego", Vector2i(4, 14), Vector2i(4, 12), ["flecha"], 4.0)
	_ok("guillotina: quemada cae y se cierra", not _abierta("ga") and not bool(ga.get("soga_entera")) and absf(hoja.position.y - (y0 - 1.25)) < 0.02, "bajó %.2f" % (y0 - hoja.position.y))
	_ok("guillotina: la regla ve `!soga_entera`", Flags.i().tiene("pttmp.cerrojos.caida"))
	ga.call("abrir")
	_ok("guillotina: no vuelve a subir", not _abierta("ga"))
	_agua([Vector2i(1, 14), Vector2i(2, 14), Vector2i(3, 14)], 8.0)
	await avanzar_s(5.0)
	var izq: float = Terreno3D.agua_sim.profundidad_casilla(Vector2i(3, 14))
	var der: float = Terreno3D.agua_sim.profundidad_casilla(Vector2i(5, 14))
	_ok("guillotina: cerrada, el agua no pasa", izq > 0.2 and der < 0.02, "%.2f / %.2f" % [izq, der])
	# abierta, el agua pasa y suena
	var sim: AguaSim3D = Terreno3D.agua_sim
	sim.fuente_en(Vector2i(10, 14), 1.5)
	var sonaba: bool = false
	for i in range(16):
		await avanzar_s(0.5)
		sonaba = sonaba or gb.get("_corriente") != null
	_ok("guillotina: abierta, el agua pasa", sim.profundidad_casilla(Vector2i(15, 14)) > 0.05, "%.2f" % sim.profundidad_casilla(Vector2i(15, 14)))
	_ok("guillotina: y se oye correr", sonaba)
	await _tirar("fuego", Vector2i(13, 14), Vector2i(13, 12), ["flecha"], 4.0)
	_ok("guillotina: con el agua corriendo por debajo, la flecha de fuego aún llega a la soga", not bool(gb.get("soga_entera")) and not _abierta("gb"))
