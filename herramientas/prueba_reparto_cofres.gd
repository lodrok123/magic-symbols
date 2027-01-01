extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · EL REPARTO DE PREMIOS DE LOS COFRES DE LA RUTA (docs/PROPUESTA_REPARTO_COFRES_2026-12-27.md, aprobado por Pablo).
##   1 · los 9 mapas de la ruta con cofres: 66 cofres (uno, común, en la sala opcional cats22 del Bosque 01; otro, raro, en «El cebo»; otro, común, el de provisiones de la cocina del Bosque 02), 27 comunes / 16 raros / 16 épicos / 7 legendarios; lo que dan existe; ningún épico da solo oro o
##       consumibles (salvo los de `EPICOS_POR_DECIDIR`, que salen como AVISO); 6 fragmentos de savia y 3 de tintero; el glifo o el sello van solos en su cofre.
##       30/12/2026: entra GondTerrazas (cofre_b2 común y cofre_b3 épico), que no se contaba; y los demás niveles de la build y sus subniveles no pueden tener cofres sin estar en `MAPAS`.
##       Los premios que Monte Sumicio da por código (escenas/monte_sumicio_visita.gd) no salen de un mapa y no se cuentan aquí.
##   2 · las 7 recetas de cofre: su flag es el `abierto=` de un cofre raro y con lo que da ese cofre se hace una vez.
##   3 · el muro: fuera del libro de la cueva; en el del Bosque 01 y siguientes. En la cueva de verdad, el cofre del claro lo da, se escribe con sus 2 huecos
##       y sigue tras guardar y «Continuar».
##   4 · Bosque 02: el cofre raro de la balsa monta su modelo y, al abrir un cofre raro con receta, sale en un solo aviso, queda conocida y se puede hacer.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_reparto_cofres.gd
## Acaba con «FALLOS: n». Las partidas van a una carpeta de prueba (no toca las ranuras de Pablo).

const MAPAS: Array = ["Cueva_Terrafina", "Bosque01Prototipo01", "BosqueProto02", "PuestoLeonardo", "GondCasas", "GondLadera", "GondPrision", "GondTorre", "GondTerrazas"]
const CUPO: Dictionary = {"comun": 27, "raro": 16, "epico": 16, "legendario": 7}      ## 28/12: el del Xigantón pasa a épico (el hueco de glifo lo suelta él); un raro nuevo, el de «El cebo», y un común, el de cats22 (Bosque 01). 30/12: +1 común y +1 épico, los dos de GondTerrazas. 1/1/2027: +1 común, el de provisiones de la cocina (BosqueProto02/cocina_cofre)
## 30/12/2026: épicos que incumplen la regla y esperan decisión de Pablo («mapa/id»): AVISO, no fallo. Si uno deja de incumplirla (o desaparece), la prueba falla para que se quite de aquí.
const EPICOS_POR_DECIDIR: Array = ["GondTerrazas/cofre_b3"]      # solo da oro y una poción
const RECETAS_DE_COFRE: Array = ["pocion_grande", "balsamo_protector", "bulbo_luz", "bomba_resina", "bomba_humo", "tarro_baba", "cebo_miel"]
const CARPETA: String = "user://prueba_reparto_cofres/"
const S_COFRE: float = 25.0

var _cofres: Dictionary = {}          ## abierto= → Pieza


func _escenario() -> void:
	kit_de_pruebas = false
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"
	_reparto()
	_sin_cofres_fuera()
	_recetas()
	_gemas()
	_libro_de_la_ruta()
	await _muro_en_la_cueva()
	await _bosque02()
	_limpiar()


func _limpiar() -> void:
	for n in range(Partida.RANURAS_MAX + 2):
		Partida.borrar(n)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA))
	Partida.carpeta = Partida.CARPETA_DEFECTO
	Partida.ruta_flags_v1 = Partida.RUTA_FLAGS_V1
	Partida.ruta_misiones_v1 = Partida.RUTA_MISIONES_V1
	Partida.continuar = false
	Partida.ranura_a_cargar = -1
	Partida.recetas_conocidas = []


func _reparto() -> void:
	var n: int = 0
	var calidades: Dictionary = {"comun": 0, "raro": 0, "epico": 0, "legendario": 0}
	var savia: int = 0
	var tintero: int = 0
	var no_existen: Array = []
	var epicos_flojos: Array = []
	var glifos_con_mas: Array = []
	for mapa in MAPAS:
		var texto: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % mapa)
		for pz in Puzle3D.parsear(texto)["piezas"]:
			if String(pz.tipo) != "cofre":
				continue
			n += 1
			var calidad: String = String(pz.p.get("modelo", ""))
			calidad = "comun" if calidad == "" else calidad
			calidades[calidad] = int(calidades.get(calidad, 0)) + 1
			_cofres[String(pz.p.get("abierto", ""))] = pz
			var da: Array = pz.p.get("da", [])
			var algo_que_dura: bool = false
			for it in da:
				if (it as Dictionary).has("tabla"):
					if not Botin.existe(String(it["tabla"])):
						no_existen.append("%s/%s tabla:%s" % [mapa, pz.id, it["tabla"]])
					continue
				var que: String = String(it["que"])
				if que == "oro":
					continue
				if BD.objeto(que).is_empty():
					no_existen.append("%s/%s %s" % [mapa, pz.id, que])
					continue
				if que == "fragmento_savia":
					savia += int(it["n"])
				elif que == "fragmento_tintero":
					tintero += int(it["n"])
				if String(BD.objeto(que).get("categoria", "")) != "consumible" and not Objetos.es_lanzable(que):      # 30/12: era «tipo», columna que no existe: un consumible pasaba por premio que dura
					algo_que_dura = true
			if calidad == "epico" and not algo_que_dura:
				epicos_flojos.append("%s/%s" % [mapa, pz.id])
			if (String(pz.p.get("glifo", "")) != "" or String(pz.p.get("sello", "")) != "") and not da.is_empty():
				glifos_con_mas.append("%s/%s" % [mapa, pz.id])
	_ok("1 la ruta tiene 66 cofres en sus 9 mapas", n == 66, str(n))
	_ok("1 cupo 27 común / 16 raro / 16 épico / 7 legendario", calidades == CUPO, str(calidades))
	_ok("1 todo lo que dan existe", no_existen.is_empty(), str(no_existen))
	for id in EPICOS_POR_DECIDIR:
		if epicos_flojos.has(id):
			epicos_flojos.erase(id)
			_aviso("1 épico que da solo oro o consumibles, pendiente de que Pablo decida", id)
		else:
			_ok("1 %s ya no incumple la regla: quítalo de EPICOS_POR_DECIDIR" % id, false)
	_ok("1 ningún otro épico da solo oro o consumibles", epicos_flojos.is_empty(), str(epicos_flojos))
	_ok("1 6 fragmentos de savia y 3 de tintero", savia == 6 and tintero == 3, "savia %d · tintero %d" % [savia, tintero])
	_ok("1 un glifo o un sello va solo en su cofre", glifos_con_mas.is_empty(), str(glifos_con_mas))


## 30/12/2026: un cofre en un mapa que la prueba no mira no se contaría. Se recorren los niveles de la ruta hasta el final de la build y todos los subniveles.
func _sin_cofres_fuera() -> void:
	var niveles: Array = [String(Niveles.RUTA_DEMO[0][0])]
	for t in Niveles.RUTA_DEMO:
		if niveles.has(HiloDemo.FIN_RUINAS01):      # 31/12: la ronda acaba antes (Monte Sumicio), pero el reparto es el de la demo entera
			break
		var destino: String = String(t[2]).get_slice(Niveles.SEPARADOR, 0)
		if not niveles.has(destino):
			niveles.append(destino)
	_ok("1b la ruta llega hasta el final de la build (%s)" % HiloDemo.FIN_DE_LA_BUILD, niveles.has(HiloDemo.FIN_DE_LA_BUILD), str(niveles))
	for s in Niveles.SUBNIVELES:
		if not niveles.has(s):
			niveles.append(s)
	var sin_mapa: Array = []
	var con_cofre: Array = []
	var mirados: Array = []
	for nivel in niveles:
		if MAPAS.has(nivel):
			continue
		var ruta: String = HorneadorNivel.ruta_mapa(String(nivel))
		var texto: String = FileAccess.get_file_as_string(ruta) if ruta != "" else ""
		if texto == "":
			sin_mapa.append(nivel)
			continue
		mirados.append(nivel)
		for pz in Puzle3D.parsear(texto)["piezas"]:
			if String(pz.tipo) == "cofre":
				con_cofre.append("%s/%s" % [nivel, pz.id])
	_ok("1b los niveles fuera de MAPAS se pueden leer", sin_mapa.is_empty(), "sin mapa: %s · mirados: %s" % [str(sin_mapa), str(mirados)])
	_ok("1b ninguno de ellos tiene un cofre en su mapa", con_cofre.is_empty(), str(con_cofre))


## Las gemas: la lista que usa `Partida` para devolverlas al cargar tiene que ser la de los cofres que de verdad las dan.
func _gemas() -> void:
	var dan: Dictionary = {}              ## gema → abierto= del cofre de la ruta que la da
	for flag in _cofres:
		for it in (_cofres[flag].p.get("da", []) as Array):
			if Estado.GEMAS.has(String(it.get("que", ""))):
				dan[String(it["que"])] = String(flag)
	var malas: Array = []
	for i in Estado.GEMAS.size():
		if String(Estado.COFRES_GEMAS[i]) != String(dan.get(Estado.GEMAS[i], "")):
			malas.append("%s: lista «%s», mapa «%s»" % [Estado.GEMAS[i], Estado.COFRES_GEMAS[i], dan.get(Estado.GEMAS[i], "")])
	_ok("2b gemas: fuego, agua y tierra, y la lista de recuperación al cargar es la de los mapas", dan.size() == 3 and malas.is_empty(), str(malas))
	Flags.nuevo()
	Estado.nuevo()
	Flags.i().poner("bosque01prototipo01.cats5.cofre")
	Flags.i().poner("bosque01prototipo01.cats10.lugar.cofre")
	_ok("2b guardar y cargar con los cofres viejos del Bosque 01 abiertos no regala ninguna gema", Partida.guardar(2, {"mapa_actual": "x", "punto": "x.1_1"})
		and not Partida.cargar(2).is_empty() and Estado.GEMAS.filter(func(g: String) -> bool: return Estado.i().cuenta(g) > 0).is_empty(), str(Estado.i().items))


## Deja la mochila nueva con SOLO lo que da la pieza.
func _meter(pz: Variant) -> void:
	Estado.nuevo()
	for it in (pz.p.get("da", []) as Array):
		if String(it.get("que", "oro")) != "oro":
			Estado.i().agregar(String(it["que"]), int(it["n"]))


func _recetas() -> void:
	var de_flag: Array = []
	for id in BD.recetas():
		if String((BD.recetas()[id] as Dictionary).get("se_conoce", "")).begins_with("flag:"):
			de_flag.append(String(id))
	de_flag.sort()
	var esperadas: Array = RECETAS_DE_COFRE.duplicate()
	esperadas.sort()
	_ok("2 las recetas que se conocen por una flag son las 7 de cofre", de_flag == esperadas, str(de_flag))
	for id in RECETAS_DE_COFRE:
		var flag: String = String(BD.receta(id).get("se_conoce", "")).trim_prefix("flag:")
		var pz: Variant = _cofres.get(flag)
		_ok("2 %s: su flag «%s» es la de un cofre raro" % [id, flag], pz != null and String(pz.p.get("modelo", "")) == "raro")
		if pz == null:
			continue
		Flags.nuevo()
		Partida.recetas_conocidas = []
		_meter(pz)
		var antes: bool = Sintesis.es_conocida(id)
		var nuevas: Array = Sintesis.aprender_de_flag(flag)
		_ok("2 %s: sin abrir no se conoce (aunque se tengan los ingredientes); al abrir, sí, y solo la primera vez" % id,
			not antes and nuevas == [id] and Sintesis.es_conocida(id) and Sintesis.aprender_de_flag(flag).is_empty(), str(nuevas))
		Estado.i().oro = int(BD.receta(id).get("oro", 0))      # la poción grande cobra al alquimista; el cofre no da ese oro
		var eleccion: Dictionary = Sintesis.sugerir(id)
		_ok("2 %s: con lo que da el cofre se hace una vez" % id, Sintesis.hacer(id, eleccion, "alquimista") and Estado.i().cuenta(id) == 1
			and not bool(Sintesis.puede(id, Sintesis.sugerir(id), "alquimista")["ok"]), str(eleccion))


func _libro_de_la_ruta() -> void:
	var cueva: Array = Niveles.hechizos_ruta("Cueva_Terrafina")["glifos"]
	_ok("3 la cueva arranca sin muro", not cueva.has("muro"), str(cueva))
	var sin: Array = []
	for n in ["Bosque01Prototipo01", "BosqueProto02", "MonteSumicio", "PuestoLeonardo", "CuevaCanouro", "Ruinas_01", "TransitoPantano", "GondCasas", "GondTorre", "BosqueCabana", "PtCanouroJefe"]:
		var h: Dictionary = Niveles.hechizos_ruta(String(Niveles.KIT_COMO_RUTA.get(n, n)))
		if not (h.get("glifos", []) as Array).has("muro"):
			sin.append(n)
	_ok("3 el Bosque 01 y todo lo que viene después arrancan con muro", sin.is_empty(), str(sin))


## Abre un cofre y espera a que acabe; si su ceremonia pide confirmación, pulsa E.
func _abrir(c: Node) -> bool:
	var empezo: bool = false
	for _i in range(20):
		if bool(c.call("abrir")):
			empezo = true
			break
		await avanzar_s(0.5)
	var t0: float = reloj.t
	while empezo and reloj.t - t0 < S_COFRE:
		var seq: Variant = c.get("secuencia")
		if seq != null and is_instance_valid(seq) and bool(seq.get("esperando_input")):
			await _pulsar_e()
		if bool(c.get("es_abierto")) and (seq == null or not is_instance_valid(seq) or bool(seq.get("hecha"))):
			break
		await process_frame
	return empezo and bool(c.get("es_abierto"))


func _pulsar_e() -> void:
	for pulsada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_E
		ev.physical_keycode = KEY_E
		ev.pressed = pulsada
		Input.parse_input_event(ev)
		await process_frame


func _glifos_en_la_pagina() -> int:
	var n: int = 0
	for c in lanzador.current_components:
		n += (c["sigils"] as Array).size()
	return n


func _muro_en_la_cueva() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Partida.recetas_conocidas = []
	await cargar(Niveles.escena_de("Cueva_Terrafina"), true)
	if maqueta == null or jugador == null:
		return
	var pz: Puzle3D = maqueta.get_node("Puzles") as Puzle3D
	var cofre: Node = pz.nodo("cofre_m1")
	_ok("3 en la cueva se entra sin muro, con 2 huecos y el cofre del claro da el muro", not Repertoire.sigil_active("muro") and Repertoire.max_sigils_per_page == 2
		and cofre != null and String(cofre.get("glifo")) == "muro", "%s · huecos %d" % [str(Repertoire.active_sigils()), Repertoire.max_sigils_per_page])
	if cofre == null:
		return
	colocar_jugador(cofre.get("celda") + Vector2i.DOWN)
	await avanzar(10)
	_ok("3 abrir el cofre desbloquea el muro", await _abrir(cofre) and Repertoire.sigil_active("muro"), str(Repertoire.active_sigils()))
	await avanzar_s(2.0)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("muro")
	lanzador.place_sigil("muro")
	var puestos: int = _glifos_en_la_pagina()
	var salio: bool = lanzar("fuego", ["muro", "muro"], Vector3.LEFT)
	_ok("3 el muro de 2 glifos se escribe en los 2 huecos y se lanza", puestos == 2 and salio, "puestos %d · salió %s" % [puestos, str(salio)])
	await avanzar_s(1.0)
	var celda: Vector2i = celda_jugador()
	_ok("3 se guarda", Partida.guardar(1, Partida.extra_de(maqueta, jugador, celda)))
	maqueta.queue_free()
	maqueta = null
	jugador = null
	await avanzar(6)
	Flags.nuevo()
	Estado.nuevo()
	Partida.preparar_carga(1)
	await cargar(Niveles.escena_de("Cueva_Terrafina"), true)
	if maqueta == null or jugador == null:
		return
	await avanzar(30)
	var otro: Node = (maqueta.get_node("Puzles") as Puzle3D).nodo("cofre_m1")
	_ok("3 tras «Continuar» el cofre sigue abierto y el muro en el libro", not Partida.continuar and otro != null and bool(otro.get("es_abierto")) and Repertoire.sigil_active("muro"),
		str(Repertoire.active_sigils()))
	maqueta.queue_free()
	maqueta = null
	jugador = null
	await avanzar(6)


func _bosque02() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Partida.recetas_conocidas = []
	await cargar("res://escenas/PruebaBosqueProto02.tscn", true)
	if maqueta == null or jugador == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()
	await avanzar(6)
	var pz: Puzle3D = maqueta.get_node("Puzles") as Puzle3D
	var balsa: Variant = pz.nodo("cat7_cofre")
	_ok("4 el cofre raro de la balsa monta su modelo", balsa != null and balsa.modelo != null and balsa.ctrl != null and balsa.es_cerrado and balsa.modelo.visible
		and String(balsa.modelo.scene_file_path) == String(Puzle3D.ESCENAS_COFRE_CUEVA["raro"]), "" if balsa == null or balsa.modelo == null else String(balsa.modelo.scene_file_path))
	var cofre: Node = pz.nodo("cat2_cofre")
	var nombre: String = Sintesis.nombre_receta("cebo_miel")
	_ok("4 antes de abrir, la receta del muíño no se conoce", cofre != null and not Partida.recetas_conocidas.has("cebo_miel"))
	if cofre == null:
		return
	colocar_jugador(cofre.get("celda") + Vector2i.DOWN)
	await avanzar(10)
	var abierto: bool = await _abrir(cofre)
	var aviso: String = String((lanzador.get("_aviso") as Label).text)
	_ok("4 al abrirlo, un solo aviso dice lo que da y «Receta nueva»", abierto and aviso.begins_with("Cofre abierto: ") and aviso.contains("Receta nueva: " + nombre), aviso.replace("\n", " · "))
	_ok("4 la receta queda conocida y apuntada en la partida", Partida.recetas_conocidas.has("cebo_miel") and Sintesis.conocidas("hoguera").has("cebo_miel"), str(Partida.recetas_conocidas))
	_ok("4 con los ingredientes del cofre se hace una vez", Sintesis.puede("cebo_miel", Sintesis.sugerir("cebo_miel"), "hoguera")["ok"]
		and Sintesis.hacer("cebo_miel", Sintesis.sugerir("cebo_miel"), "hoguera") and Estado.i().cuenta("cebo_miel") == 1, str(Estado.i().items))
