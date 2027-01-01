extends "res://herramientas/escenario_base.gd"
## R0. Un proceso y una carpeta de partida por ensayo. Ejecutar mediante R0_REACTIVIDAD.cmd.
const FUEGO := preload("res://nucleo/fire_rune.tres")
const RADIO_VE_MOVIL: float = 5.3        ## u: dentro de `Combate3D.RADIO_DETECCION` (5,75)
const RADIO_SUELTA_MOVIL: float = 9.4    ## u: dentro de `Combate3D.RADIO_SOLTAR` (10)
const AGUA := preload("res://nucleo/water_rune.tres")
const FRIO := preload("res://nucleo/ice_rune.tres")
var salida: String
var modo: String
var marcas: Dictionary
var archivo: FileAccess
var fotos: bool
var libre: bool

func _dato(paso: String, datos: Dictionary = {}) -> void:
	var fila := {"paso": paso, "piloto": modo, "segundos": reloj.t if reloj else 0.0, "datos": datos}
	var texto := JSON.stringify(fila)
	archivo.store_line(texto)
	archivo.flush()
	print("R0 ", texto)

func _estado(paso: String) -> void:
	_dato(paso, {"misiones": Misiones.i().a_dic(), "flags": Flags.i().a_dic(),
		"mochila": Estado.i().items, "jugadora": celda_jugador(),
		"sellos": Array(Repertoire.active_elements()), "glifos": Array(Repertoire.active_sigils()),
		"paginas": Repertoire.max_pages, "kit": maqueta.get("kit")})

func _escenario() -> void:
	salida = OS.get_environment("MAGIC_R0")
	modo = OS.get_environment("R0_PILOTO")
	if modo == "": modo = "ambos"
	fotos = OS.get_environment("R0_FOTOS") == "1"
	libre = OS.get_environment("R0_LIBRE") == "1"
	if OS.get_environment("R1_COBERTURA") == "1":
		CoberturaVapor.activa = true               # R1: la nube de vapor entre los dos corta la vista; en la sesión libre se queda encendida
	if salida.is_empty():
		_saltar_prueba("escenario_r0 pide la carpeta de salida en MAGIC_R0: se lanza con R0_REACTIVIDAD.cmd")
		return
	if modo not in ["ambos","cuenco","telarana"]:
		_ok("Usar R0_REACTIVIDAD.cmd con una carpeta de salida aislada", false)
		return
	archivo = FileAccess.open(salida.path_join("traza.jsonl"), FileAccess.WRITE)
	if archivo == null:
		_ok("Se puede abrir la traza", false)
		return
	kit_de_pruebas = false
	Partida.carpeta = "user://piloto_r0_%d/" % OS.get_process_id()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	Partida.AUTOGUARDADO = false
	MenuPrincipal.CAMBIAR_ESCENA = false
	var menu := MenuPrincipal.new()
	root.add_child(menu)
	await avanzar(2)
	menu.fila = 0
	if menu.id_elegida() != "nueva" or Partida.ranura_mas_reciente() != -1:
		_ok("Perfil de ensayo limpio con Nueva partida", false)
		return
	menu.accion()
	var ruta := menu.destino
	menu.free()
	# 14/12: desde el 11/12 la partida nueva empieza en el tutorial de Terra Fina. Se comprueba que el menú lleva al primer nivel de la ruta y el piloto se monta
	# en Bosque 02 con ese mismo perfil limpio (sin kit de pruebas): las comprobaciones de kit y repertorio de abajo siguen valiendo.
	_ok("Nueva partida dirige al primer nivel de la ruta (Terra Fina)", ruta == "res://escenas/PruebaTerraFina.tscn", ruta)
	if _fallos: return
	ruta = "res://escenas/PruebaBosque02.tscn"
	_dato("piloto_en", {"escena": ruta})
	await cargar(ruta, true, 3000)
	if _fallos: return
	_estado("inicio")
	_ok("demo_inicio sin sustituciones", maqueta.get("kit") == "demo_inicio" and Lanzador3D.sustituir_kit.is_empty() and Repertoire.kit_de_demo)
	_ok("repertorio efectivo de partida nueva", Array(Repertoire.active_elements()) == ["fuego"] and Array(Repertoire.active_sigils()) == ["flecha"] and Repertoire.max_pages == 2)
	var reglas := maqueta.get_node("Reglas")
	marcas = (reglas.get("_marca") as Dictionary).duplicate()
	for id in ["cuenco_camp", "arquero_fijo_01", "telarana_totem", "telarana_totem_b"]:
		_ok("marcador " + id, marcas.has(id), str(marcas.get(id)))
	var puzles: Puzle3D = maqueta.get_node("Puzles")
	for id in ["cuerda_molino","molino_estanque"]:
		var p := puzles.pieza(id)
		_ok("pieza montada " + id, p != null and is_instance_valid(p.nodo), str(p.celda) if p else "")
		if p: marcas[id] = p.celda
	if _fallos: return
	var cuenco := _pieza("cuenco_camp", "cuenco")
	var tela := _pieza("telarana_totem", "telarana")
	var segunda := _pieza("telarana_totem_b", "telarana")
	var arquero: Combate3D = reglas.get("_arquero_fijo")
	_ok("arquero de puesto", arquero != null and arquero.fijo and Terreno3D.celda_de(arquero.casa) == marcas.arquero_fijo_01)
	if _fallos: return
	var ubicaciones := {}
	for id in ["cuenco_camp","arquero_fijo_01","telarana_totem","telarana_totem_b","cuerda_molino","molino_estanque"]:
		ubicaciones[id] = marcas[id]
	_dato("mapa", ubicaciones)
	if libre:
		colocar_jugador(cuenco.celda + Vector2i.LEFT if modo == "cuenco" else tela.celda + Vector2i.LEFT)
		if modo == "telarana" and OS.get_environment("R0_HIELO") == "1":
			Repertoire.unlock_element("hielo")
			_ok("hielo opcional de laboratorio", Repertoire.element_active("hielo"))
		_estado("libre")
		await root.close_requested
		return
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	if modo != "telarana":
		await _cuenco(cuenco, arquero)
	if modo != "cuenco":
		await _telarana(tela, segunda)
	if OS.get_environment("R0_RELOJ") == "1":
		await _relojes()
	_estado("fin")
	archivo.close()

func _pieza(id: String, tipo: String) -> Reactivo3D:
	for n in get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if n is Reactivo3D and n.tipo == tipo and n.celda == marcas[id]:
			_ok("receptor " + id, true)
			return n
	_ok("receptor " + id, false)
	return null

func _fotos(id: String, centro: Vector3) -> void:
	if not fotos: return
	var original := root.get_camera_3d()
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 14.0
	cam.cull_mask = original.cull_mask
	cam.make_current()
	paused = true
	for i in range(4):
		cam.position = centro + Vector3(0, 34.64, 20).rotated(Vector3.UP, i * PI / 2)
		cam.look_at(centro)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var nombre := "%s_%d.png" % [id, 90*i]
		_ok(nombre, img != null and not img.is_empty() and img.save_png(salida.path_join(nombre)) == OK)
	original.make_current()
	cam.free()
	paused = false

func _disparar(obj: Reactivo3D) -> void:
	var dir := obj.global_position - jugador.global_position
	dir.y = 0
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("flecha")
	_ok("Se lanza fuego con flecha sin ajustar gravedad", lanzador.lanzar_pagina_ya(0, jugador.position, dir.normalized()))

## Elegir las dos posiciones por geometría antes de crear vapor. No seleccionar por la respuesta que se prueba.
func _puntos(c: Vector2i, a: Combate3D) -> Array[Vector2i]:
	var dentro := Vector2i(-1,-1)
	var detras := Vector2i(-1,-1)
	var mejor := 0.0
	for y in range(-3,4):
		for x in range(-4,5):
			var q := c + Vector2i(x,y)
			if q == c or not Terreno3D.pisable(q, 0, false, 0, false): continue
			var p := Terreno3D.centro_de(q, Terreno3D.y_pies(q))
			if not Terreno3D.linea_libre(a.position, p): continue
			if maxi(absi(x),absi(y)) <= 1:
				dentro = q
				continue
			var recorrido := 0.0
			for j in range(64):
				var d := Terreno3D.celda_de(a.position.lerp(p,(j+0.5)/64.0)) - c
				if maxi(absi(d.x),absi(d.y)) <= 1:
					recorrido += a.position.distance_to(p) / (64.0 * Terreno3D.casilla)
			if recorrido > mejor:
				mejor = recorrido
				detras = q
	_dato("geometria", {"dentro":dentro, "detras":detras, "longitud_casillas":mejor})
	_ok("tramo interior de una casilla o más", mejor >= 1.0 and dentro.x >= 0)
	return [dentro, detras]

## R1: las casillas con vapor que cruza la línea del arquero `a` a `p`, contadas por muestreo (independiente de `CoberturaVapor`: es la comprobación cruzada). En casillas.
func _recorrido_vapor(a: Combate3D, p: Vector3, vapor: Array) -> float:
	var celda_a := Terreno3D.celda_de(a.position)
	var celda_p := Terreno3D.celda_de(p)
	var largo := Vector2(p.x - a.position.x, p.z - a.position.z).length()
	var total := 0.0
	for j in range(64):
		var q := Terreno3D.celda_de(a.position.lerp(p, (j + 0.5) / 64.0))
		if q != celda_a and q != celda_p and vapor.has(q):
			total += largo / (64.0 * Terreno3D.casilla)
	return total

## R1: busca por geometría casillas pisables con línea libre al arquero, sin vapor en ellas y a menos de 28 u (dentro de su radio de visión de 30).
## Devuelve [lateral, oculta]: `lateral` = la más cercana a la nube con recorrido por vapor < 0,25 casillas; `oculta` = la de mayor recorrido (≥ 1,1), distinta de `excepto`.
func _buscar_vapor(c: Vector2i, a: Combate3D, excepto: Vector2i) -> Array[Vector2i]:
	var vapor: Array = Terreno3D.estados.celdas(EstadosSuelo3D.VAPOR)
	var lateral := Vector2i(-1, -1)
	var oculta := Vector2i(-1, -1)
	var dist_lat := 1.0e9
	var mejor := 1.1
	for y in range(-12, 13):
		for x in range(-12, 13):
			var q := c + Vector2i(x, y)
			if q == excepto or q == Terreno3D.celda_de(a.position) or vapor.has(q) or not Terreno3D.pisable(q, 0, false, 0, false): continue
			var p := Terreno3D.centro_de(q, Terreno3D.y_pies(q))
			if not Terreno3D.linea_libre(a.position, p) or Vector2(p.x - a.position.x, p.z - a.position.z).length() > 28.0: continue
			var rec := _recorrido_vapor(a, p, vapor)
			if rec < 0.25 and CoberturaVapor.casillas(a.position, p, vapor, Terreno3D.casilla) < 0.25:
				var d := float(maxi(absi(x), absi(y)))
				if d < dist_lat:
					dist_lat = d
					lateral = q
			elif rec > mejor:
				mejor = rec
				oculta = q
	return [lateral, oculta]

func _cuenco(k: Reactivo3D, a: Combate3D) -> void:
	var activa_antes := CoberturaVapor.activa
	CoberturaVapor.activa = false                # el control de antes de R1 se mide con la opción apagada
	var c := k.celda
	var puntos := _puntos(c,a)
	var dentro := puntos[0]
	var detras := puntos[1]
	if dentro.x < 0 or detras.x < 0:
		CoberturaVapor.activa = activa_antes
		return
	colocar_jugador(detras)
	_ok("V01 visión inicial detrás", a._ve(30.0))
	colocar_jugador(dentro)
	_estado("cuenco_antes")
	_ok("cuenco lleno, piedra y previsión", k._lleno_agua and k.material() == "piedra" and k.spell_reacts(FUEGO) and k.reaccion_a(FUEGO) == "vaporiza")
	_ok("V01 visión inicial", a._ve(30.0))
	colocar_jugador(c + Vector2i.LEFT)
	_disparar(k)
	for i in range(60):
		await avanzar(1)
		if not k._lleno_agua: break
	var inicio := reloj.t
	await avanzar(2)
	_ok("cuenco vacío y segundo impacto rechazado", not k._lleno_agua and not k.spell_reacts(FUEGO))
	colocar_jugador(dentro)
	_ok("V02 vapor en extremo oculta", Terreno3D.estados.hay_vapor(dentro) and not a._ve(30.0))
	colocar_jugador(detras)
	var intermedia := Terreno3D.estados.hay_vapor(c) and not Terreno3D.estados.hay_vapor(detras) and not Terreno3D.estados.hay_vapor(Terreno3D.celda_de(a.position))
	_ok("V03 solo nube intermedia y línea libre", intermedia and Terreno3D.linea_libre(a.position, jugador.position))
	_dato("V03", {"detecta":a._ve(30.0), "observador":a.position, "objetivo":jugador.position, "vapor":Terreno3D.estados.celdas(EstadosSuelo3D.VAPOR)})
	_ok("V03 control sin la opción: la nube intermedia no corta (comportamiento anterior)", a._ve(30.0) and a.motivo_no_ve == "")

	# R1: con la opción encendida la nube intermedia SÍ corta la vista.
	CoberturaVapor.activa = true
	var vapor: Array = Terreno3D.estados.celdas(EstadosSuelo3D.VAPOR)
	var cubiertas := CoberturaVapor.casillas(a.position, jugador.position, vapor, Terreno3D.casilla)
	_dato("V03_cobertura", {"casillas_cubiertas":cubiertas, "umbral":CoberturaVapor.UMBRAL_CASILLAS, "tramos":CoberturaVapor.tramos(a.position, jugador.position, vapor, Terreno3D.casilla), "muestreo":_recorrido_vapor(a, jugador.position, vapor)})
	_ok("V03 nube intermedia oculta", not a._ve(30.0) and a.motivo_no_ve == "vapor_intermedio", "%.2f casillas, motivo «%s»" % [cubiertas, a.motivo_no_ve])
	colocar_jugador(dentro)
	_ok("V02 extremo sigue vetando", not a._ve(30.0) and a.motivo_no_ve == "vapor_extremo", a.motivo_no_ve)

	var sitios := _buscar_vapor(c, a, detras)
	var lateral := sitios[0]
	var oculta := sitios[1]
	_dato("geometria_vapor", {"lateral":lateral, "oculta_2":oculta})
	if lateral.x < 0:
		_ok("V04 lateral: existe una casilla con línea libre y casi sin vapor en medio", false, "ninguna casilla pisable a ≤ 12 de la nube con recorrido por vapor < 0,25 y línea libre al arquero")
	else:
		colocar_jugador(lateral)
		_ok("V04 lateral: la nube no la oculta", a._ve(30.0) and a.motivo_no_ve == "", "%s, motivo «%s»" % [str(lateral), a.motivo_no_ve])
	# Solo hay una casilla oculta tras esta nube (la cobertura del Bosque 02 desde el puesto del arquero): si no hay otra, ella se mueve DENTRO de la misma casilla.
	var desfase := Vector3.ZERO
	if oculta.x < 0:
		oculta = detras
		# el punto de la casilla más alejado del centro que sigue con línea libre y ≥ 1,1 casillas de vapor en medio (por geometría)
		var centro := Terreno3D.centro_de(detras, Terreno3D.y_pies(detras))
		var lejos := 0.0
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var of := Vector3(dx * 0.45, 0.0, dz * 0.45)
				var punto := centro + of
				if Terreno3D.celda_de(punto) == detras and Terreno3D.linea_libre(a.position, punto) and _recorrido_vapor(a, punto, vapor) >= 1.1 and of.length() > lejos:
					lejos = of.length()
					desfase = of
		_dato("V05_nota", {"sin_otra_casilla_oculta":true, "se_mueve_dentro_de":detras, "desfase":desfase})
	if lateral.x >= 0:
		# La IA real del arquero fijo (no `quieto`): la ve desde el lado, fija el objetivo, y luego ella pasa a otra posición oculta.
		a.quieto = false
		var visto := false
		for i in range(20):
			await avanzar(1)
			if a.objetivo != null:
				visto = true
				break
		_ok("V05 rastro: el arquero la ve desde el lado (objetivo fijado por su IA)", visto)
		var antes_ultima := a.ultima_pos
		var celda_arquero := Terreno3D.celda_de(a.position)
		var pos_arquero := a.position
		var avisos := a.avisos_dados
		var flechas := _flechas_de(a)
		colocar_jugador(oculta)
		if desfase != Vector3.ZERO:
			var pj := jugador.get("pj") as Node3D
			if pj != null:
				pj.position += desfase
			jugador.position += desfase
		var tapada := not a._ve(30.0) and a.motivo_no_ve == "vapor_intermedio"
		await avanzar_s(1.0)
		var nuevas := _flechas_de(a) - flechas
		_dato("V05", {"oculta":oculta, "posicion_ella":jugador.position, "ultima_pos_antes":antes_ultima, "ultima_pos_despues":a.ultima_pos, "avisos_nuevos":a.avisos_dados - avisos, "flechas_nuevas":nuevas, "objetivo":a.objetivo != null})
		_ok("V05 rastro: la segunda posición está oculta por el vapor intermedio", tapada, a.motivo_no_ve)
		_ok("V05 rastro: ultima_pos no se mueve hacia la posición oculta", a.ultima_pos == antes_ultima and a.ultima_pos != jugador.position)
		_ok("V05 rastro: el arquero fijo no se ha movido", Terreno3D.celda_de(a.position) == celda_arquero and a.position.distance_to(pos_arquero) < 0.01)
		_ok("V05 rastro: pierde el objetivo y no dispara en ese segundo", a.objetivo == null and nuevas == 0, "flechas nuevas %d" % nuevas)
		a.quieto = true
	colocar_jugador(detras)
	await _r1_instantaneos(a)
	colocar_jugador(detras)
	await _fotos("cuenco_vapor", k.global_position)
	while reloj.t - inicio < 12.0 and Terreno3D.estados.hay_vapor(c):
		await avanzar(1)
	var duracion := reloj.t - inicio
	_ok("disipación y recuperación de visión", duracion >= 8.5 and duracion <= 10.5 and a._ve(30.0), str(duracion))
	_dato("disipado", {"duracion":duracion})

	# V06: sin vapor, una casilla sin línea libre sigue sin verse, y el motivo es la pared (no el vapor).
	var tapiada := Vector2i(-1, -1)
	var mejor := 1.0e9
	for y in range(-8, 9):
		for x in range(-8, 9):
			var q := c + Vector2i(x, y)
			if q == Terreno3D.celda_de(a.position) or not Terreno3D.pisable(q, 0, false, 0, false): continue
			var p := Terreno3D.centro_de(q, Terreno3D.y_pies(q))
			var dist := Vector2(p.x - a.position.x, p.z - a.position.z).length()
			if dist <= 28.0 and dist < mejor and not Terreno3D.linea_libre(a.position, p):
				mejor = dist
				tapiada = q
	if tapiada.x < 0:
		_ok("V06 sin línea libre sigue sin verse (pared)", false, "ninguna casilla pisable a ≤ 8 de la nube sin línea libre al arquero")
	else:
		colocar_jugador(tapiada)
		_ok("V06 sin línea libre sigue sin verse (pared)", not a._ve(30.0) and a.motivo_no_ve == "pared", "%s, motivo «%s»" % [str(tapiada), a.motivo_no_ve])
	await _r1_movil(a, c, vapor)
	await _rf03_oido(a, c)
	CoberturaVapor.activa = activa_antes
	k.on_spell_hit(AGUA) # Estímulo de laboratorio, no concede el sello.
	_ok("V09 agua vuelve a llenar", k._lleno_agua and k.reaccion_a(FUEGO) == "vaporiza")
	_estado("cuenco_despues")

## R1 (14/12), lo que faltaba de la tabla V01–V10 y no necesita que pase el tiempo. Se llama con la nube del cuenco viva, la jugadora DETRÁS de ella (oculta por
## vapor intermedio) y la opción encendida. No deja nada cambiado: la nube sigue con el tiempo que le quedaba.
##   V07 · las excepciones anteriores mandan sobre la nube: un enemigo cegado dice «cegado» y uno fuera de radio dice «lejos», no «vapor_intermedio».
##         (La oscuridad y la columna del jefe van ANTES que la nube en `Combate3D._ve`; aquí no se montan: no hay zona oscura ni jefe en el campamento.)
##   V08 · girar la cámara a los cuatro lados y silenciar el sonido no cambia el resultado.
##   V10 · guardar y volver con la nube viva: el suelo se guarda con lo que le queda al vapor; al restaurarlo la nube vuelve a tapar, con las mismas casillas
##         y el mismo tiempo (ni se duplica ni se alarga).
func _r1_instantaneos(a: Combate3D) -> void:
	var tapa := not a._ve(30.0) and a.motivo_no_ve == "vapor_intermedio"
	_ok("R1 punto de partida: oculta por la nube intermedia", tapa, a.motivo_no_ve)
	if not tapa:
		return
	# V07
	var cegado_antes := a.cegado
	a.cegado = 1.0
	_ok("V07 un enemigo cegado sigue diciendo «cegado» (va antes que la nube)", not a._ve(30.0) and a.motivo_no_ve == "cegado", a.motivo_no_ve)
	a.cegado = cegado_antes
	_ok("V07 fuera de radio sigue diciendo «lejos» (va antes que la nube)", not a._ve(0.5) and a.motivo_no_ve == "lejos", a.motivo_no_ve)
	# V08
	var giro_antes: Variant = maqueta.get("_giro_cam")
	var mudo_antes := AudioServer.is_bus_mute(0)
	var iguales := true
	var vistos: Array = []
	for g in range(4):
		maqueta.set("_giro_cam", float(g))
		AudioServer.set_bus_mute(0, g % 2 == 1)
		await avanzar(2)
		var ve := a._ve(30.0)
		vistos.append([g, g % 2 == 1, ve, a.motivo_no_ve])
		iguales = iguales and not ve and a.motivo_no_ve == "vapor_intermedio"
	maqueta.set("_giro_cam", giro_antes)
	AudioServer.set_bus_mute(0, mudo_antes)
	await avanzar(2)
	_dato("V08", {"giro_mudo_ve_motivo": vistos})
	_ok("V08 los cuatro giros de cámara y el sonido apagado dan el mismo resultado", iguales, str(vistos))
	# V10
	var est: EstadosSuelo3D = Terreno3D.estados
	var celdas_antes: Array = est.celdas(EstadosSuelo3D.VAPOR).duplicate()
	celdas_antes.sort()
	var queda_antes := 0.0
	for q in celdas_antes:
		queda_antes = maxf(queda_antes, est.queda(q, EstadosSuelo3D.VAPOR))
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(est.a_dic()))      # como en el archivo de partida: ida y vuelta por JSON
	est.limpiar()
	_ok("V10 (control) sin la nube, la ve", a._ve(30.0), a.motivo_no_ve)
	est.desde_dic(guardado)
	var celdas_despues: Array = est.celdas(EstadosSuelo3D.VAPOR).duplicate()
	celdas_despues.sort()
	var queda_despues := 0.0
	for q in celdas_despues:
		queda_despues = maxf(queda_despues, est.queda(q, EstadosSuelo3D.VAPOR))
	_dato("V10", {"casillas_antes": celdas_antes.size(), "casillas_despues": celdas_despues.size(), "queda_antes": queda_antes, "queda_despues": queda_despues})
	_ok("V10 al restaurar, la nube vuelve a tapar", not a._ve(30.0) and a.motivo_no_ve == "vapor_intermedio", a.motivo_no_ve)
	_ok("V10 mismas casillas de vapor (ninguna duplicada ni perdida)", celdas_antes == celdas_despues and not celdas_antes.is_empty(), "%d y %d" % [celdas_antes.size(), celdas_despues.size()])
	_ok("V10 mismo tiempo restante (no se alarga)", absf(queda_antes - queda_despues) <= 0.02 and queda_antes > 0.0, "%.2f y %.2f" % [queda_antes, queda_despues])


## R1 (14/12) · V05 con un observador MÓVIL. Un goblin que persigue ve a la jugadora desde el lado; se le pone la nube en medio y ella pasa a la posición oculta.
## El goblin no sigue la posición oculta: va a buscarla al último punto donde la vio. `nube` = las casillas que tuvo la nube del cuenco (se vuelve a poner aquí).
## Las tres casillas (goblin, vista, oculta) se eligen por geometría alrededor de la nube, dentro de los radios del goblin: ve a 5,75 u y suelta a 10 u.
func _r1_movil(a: Combate3D, centro: Vector2i, nube: Array) -> void:
	var g: Combate3D = null
	for n in get_nodes_in_group("combate3d"):
		var e := n as Combate3D
		if e != null and e != a and not e.fijo and not e.arquero and not e.muerto and e._jefe_elem == null and (g == null or e.position.distance_to(a.position) < g.position.distance_to(a.position)):
			g = e
	_ok("V05 móvil: hay un goblin que persigue en el mapa", g != null)
	if g == null:
		return
	var est: EstadosSuelo3D = Terreno3D.estados
	for q in est.celdas(EstadosSuelo3D.VAPOR).duplicate():
		est.poner(q, EstadosSuelo3D.VAPOR, false)
	var sitio := Vector2i(-1, -1)
	var lateral := Vector2i(-1, -1)
	var detras := Vector2i(-1, -1)
	var libre := func(q: Vector2i) -> bool: return Terreno3D.pisable(q, 0, false, 0, false) and not nube.has(q) and q != Terreno3D.celda_de(a.position)
	var punto := func(q: Vector2i) -> Vector3: return Terreno3D.centro_de(q, Terreno3D.y_pies(q))
	for gy in range(-4, 5):
		for gx in range(-4, 5):
			if sitio.x >= 0: break
			var cg := centro + Vector2i(gx, gy)
			if not libre.call(cg): continue
			var pg: Vector3 = punto.call(cg)
			var h := Vector2i(-1, -1)
			for y in range(-4, 5):
				for x in range(-4, 5):
					var q := cg + Vector2i(x, y)
					if h.x >= 0 or not libre.call(q): continue
					var pq: Vector3 = punto.call(q)
					if pg.distance_to(pq) <= RADIO_SUELTA_MOVIL and Terreno3D.linea_libre(pg, pq) and CoberturaVapor.casillas(pg, pq, nube, Terreno3D.casilla) >= 1.1:
						h = q
			if h.x < 0: continue
			for y in range(-2, 3):
				for x in range(-2, 3):
					var q := cg + Vector2i(x, y)
					if lateral.x >= 0 or q == cg or not libre.call(q): continue
					var pq: Vector3 = punto.call(q)
					if pg.distance_to(pq) <= RADIO_VE_MOVIL and Terreno3D.linea_libre(pg, pq) and CoberturaVapor.casillas(pg, pq, nube, Terreno3D.casilla) < 0.05 \
							and pq.distance_to(punto.call(h)) > 2.0 * Terreno3D.casilla:
						lateral = q
			if lateral.x >= 0:
				sitio = cg
				detras = h
	_dato("V05_movil_geometria", {"goblin_en": sitio, "vista": lateral, "oculta": detras})
	_ok("V05 móvil: hay sitio para el goblin, una casilla a la vista y otra oculta por la nube", sitio.x >= 0)
	if sitio.x < 0:
		return
	var pos_g := g.position
	g.position = punto.call(sitio)
	colocar_jugador(lateral)
	g.quieto = false
	var visto := false
	for i in range(40):
		await avanzar(1)
		if g.objetivo != null:
			visto = true
			break
	_ok("V05 móvil: el goblin la ve desde el lado y va a por ella", visto and g.estado == "persigue", g.estado)
	if not visto:
		g.quieto = true
		g.position = pos_g
		return
	for q in nube:
		est.poner(q, EstadosSuelo3D.VAPOR, true, 1.0, 9.0)
	colocar_jugador(detras)
	var ultima := g.ultima_pos
	var d0 := Vector2(g.position.x - ultima.x, g.position.z - ultima.z).length()
	var tapada := not g._ve(30.0) and g.motivo_no_ve in ["vapor_intermedio", "vapor_extremo"]
	await avanzar_s(1.0)
	var d1 := Vector2(g.position.x - ultima.x, g.position.z - ultima.z).length()
	var hacia_ella := Vector2(g.position.x - jugador.position.x, g.position.z - jugador.position.z).length()
	_dato("V05_movil", {"goblin": g.name, "estado": g.estado, "motivo": g.motivo_no_ve, "ultima_pos": ultima, "ultima_pos_despues": g.ultima_pos, "dist_a_ultima_antes": d0, "dist_a_ultima_despues": d1, "dist_a_ella": hacia_ella})
	_ok("V05 móvil: la nube la oculta también para él", tapada, g.motivo_no_ve)
	_ok("V05 móvil: pasa a buscar (no persigue la posición oculta)", g.estado == "busca" and g.ultima_pos.distance_to(ultima) < 0.01 and ultima.distance_to(jugador.position) > 1.0, "estado %s" % g.estado)
	_ok("V05 móvil: se acerca al último punto donde la vio", d1 < d0 - 0.1, "%.2f → %.2f u" % [d0, d1])
	g.quieto = true
	g.objetivo = null
	g.position = pos_g
	for q in est.celdas(EstadosSuelo3D.VAPOR).duplicate():
		est.poner(q, EstadosSuelo3D.VAPOR, false)


## RF03 (14/12): ruido lateral con la jugadora lejos y sin ser vista. El móvil va al origen del ruido y vuelve; el arquero de puesto lo oye y no se mueve;
## la pista de oído y el último avistamiento son registros distintos; con el sonido silenciado pasa lo mismo.
func _rf03_oido(a: Combate3D, centro: Vector2i) -> void:
	var g: Combate3D = null
	for n in get_nodes_in_group("combate3d"):
		var e := n as Combate3D
		if e != null and e != a and not e.fijo and not e.arquero and not e.muerto and e._jefe_elem == null and (g == null or e.position.distance_to(a.position) < g.position.distance_to(a.position)):
			g = e
	_ok("RF03: hay un goblin móvil", g != null)
	if g == null:
		return
	var libre := func(q: Vector2i) -> bool: return Terreno3D.pisable(q, 0, false, 0, false) and q != Terreno3D.celda_de(a.position)
	var punto := func(q: Vector2i) -> Vector3: return Terreno3D.centro_de(q, Terreno3D.y_pies(q))
	var sitio := Vector2i(-1, -1)
	var suena := Vector2i(-1, -1)
	var lejos := Vector2i(-1, -1)
	for gy in range(-4, 5):
		for gx in range(-4, 5):
			if sitio.x >= 0: break
			var cg := centro + Vector2i(gx, gy)
			if not libre.call(cg): continue
			var pg: Vector3 = punto.call(cg)
			var s := Vector2i(-1, -1)
			var l := Vector2i(-1, -1)
			for y in range(-9, 10):
				for x in range(-9, 10):
					var q := cg + Vector2i(x, y)
					if not libre.call(q): continue
					var pq: Vector3 = punto.call(q)
					var dist: float = pg.distance_to(pq)
					if s.x < 0 and dist > 2.5 * Terreno3D.casilla and dist < 3.6 * Terreno3D.casilla and Terreno3D.linea_libre(pg, pq):
						s = q
					if l.x < 0 and dist > 13.0:
						l = q
			if s.x >= 0 and l.x >= 0 and punto.call(s).distance_to(punto.call(l)) > 6.0:
				sitio = cg
				suena = s
				lejos = l
	_dato("RF03_geometria", {"goblin_en": sitio, "ruido_en": suena, "jugadora_en": lejos})
	_ok("RF03: hay sitio para el goblin, un punto de ruido a la vista y la jugadora lejos", sitio.x >= 0)
	if sitio.x < 0:
		return
	var pos_g := g.position
	var casa_g := g.casa
	var pos_a := a.position
	g.position = punto.call(sitio)
	g.casa = g.position
	g.objetivo = null
	g.estado = "patrulla"
	g.quieto = false
	colocar_jugador(lejos)
	await avanzar(5)
	_ok("RF03: antes del ruido no la ve ni la busca", g.objetivo == null and g.estado != "oye", g.estado)
	var ultima := g.ultima_pos
	var p_ruido: Vector3 = punto.call(suena)
	var oidos_g := g.ruidos_oidos
	var oidos_a := a.ruidos_oidos
	var n_oyen: int = Combate3D.ruido(self, p_ruido, 60.0)
	var d0 := Vector2(g.position.x - p_ruido.x, g.position.z - p_ruido.z).length()
	_ok("RF03: el móvil oye el ruido y va a mirar", g.ruidos_oidos == oidos_g + 1 and g.estado == "oye" and g.pista_oido.distance_to(p_ruido) < 0.01, "estado %s · lo oyen %d" % [g.estado, n_oyen])
	_ok("RF03: la pista de oído no pisa el último avistamiento", g.ultima_pos.distance_to(ultima) < 0.01 and g.objetivo == null)
	_ok("RF03: el arquero de puesto lo oye", a.ruidos_oidos == oidos_a + 1 and a.pista_oido.distance_to(p_ruido) < 0.01)
	await avanzar_s(1.5)
	var d1 := Vector2(g.position.x - p_ruido.x, g.position.z - p_ruido.z).length()
	_dato("RF03_movil", {"goblin": g.name, "estado": g.estado, "dist_antes": d0, "dist_despues": d1})
	_ok("RF03: el móvil se acerca al origen del ruido", d1 < d0 - 0.5, "%.2f → %.2f u" % [d0, d1])
	_ok("RF03: el de puesto no abandona el puesto ni cambia de estado", a.position.distance_to(pos_a) < 0.05 and a.estado != "oye", "%.2f u · %s" % [a.position.distance_to(pos_a), a.estado])
	await avanzar_s(Combate3D.T_OIDO)
	_ok("RF03: sin encontrar nada, deja de buscar y vuelve", g.estado in ["vuelve", "patrulla"] and g.objetivo == null, g.estado)
	# Silenciar no cambia la conducta: mismo ruido con el sonido cortado.
	var bus: int = AudioServer.get_bus_index("Master")
	var mudo: bool = AudioServer.is_bus_mute(bus)
	AudioServer.set_bus_mute(bus, true)
	g.position = punto.call(sitio)
	g.estado = "patrulla"
	Combate3D.ruido(self, p_ruido, 60.0)
	var estado_mudo: String = g.estado
	await avanzar_s(1.5)
	var d2 := Vector2(g.position.x - p_ruido.x, g.position.z - p_ruido.z).length()
	AudioServer.set_bus_mute(bus, mudo)
	_ok("RF03: con el sonido silenciado hace lo mismo", estado_mudo == "oye" and d2 < d0 - 0.5, "estado %s · %.2f → %.2f u" % [estado_mudo, d0, d2])
	# Fuera de alcance no se oye.
	var antes_lejos := g.ruidos_oidos
	g.estado = "patrulla"
	g.oir(g.position + Vector3(40.0, 0.0, 0.0), 9.0)
	_ok("RF03: un ruido fuera de alcance no se oye", g.ruidos_oidos == antes_lejos and g.estado == "patrulla")
	g.quieto = true
	g.objetivo = null
	g.estado = "patrulla"
	g.oido_s = 0.0
	g.casa = casa_g
	g.position = pos_g


## R1: cuántas flechas en vuelo tiene el mundo de `a` lanzadas por él (se marcan con `tirador`). Para saber si dispara.
func _flechas_de(a: Combate3D) -> int:
	var n := 0
	for h in a.mundo.get_children():
		if h.has_meta("tirador") and h.get_meta("tirador") == a:
			n += 1
	return n

func _telarana(t: Reactivo3D, otra: Reactivo3D) -> void:
	var c := t.celda
	var vecina := otra.celda
	colocar_jugador(c + Vector2i.LEFT)
	_estado("tela_antes")
	var bolsa := Estado.i()
	var seda := bolsa.cuenta("seda")
	_ok("dos telas distintas bloquean", c != vecina and Terreno3D.bloqueada(c) and Terreno3D.bloqueada(vecina))
	_ok("alternativas de la tela", t.reaccion_a(FUEGO) == "prende" and otra.reaccion_a(FRIO) == "hiela")
	otra.on_spell_hit(FRIO) # Control de retorno sin desbloquear hielo en el kit.
	_ok("frío libera y protege del fuego", otra.helada and not otra.spell_reacts(FUEGO) and not Terreno3D.bloqueada(vecina))
	await _fotos("telarana_helada", t.global_position)
	var capacidad := bolsa.capacidad
	bolsa.capacidad = bolsa.huecos_usados()
	_ok("bolsa llena conserva la tela", not otra.recoger_helado() and not otra.cogida and bolsa.cuenta("seda") == seda)
	bolsa.capacidad = capacidad
	_ok("una sola recogida de seda", otra.recoger_helado() and not otra.recoger_helado() and bolsa.cuenta("seda") == seda + 1)
	_dato("seda", {"antes":seda,"despues":bolsa.cuenta("seda"),"celda":vecina})
	_disparar(t)
	await avanzar_s(8.0)
	_ok("fuego abre paso sin segunda seda", not Terreno3D.bloqueada(c) and bolsa.cuenta("seda") == seda + 1)
	_estado("tela_despues")

func _relojes() -> void:
	var c := Vector2i(-1,-1)
	for y in range(Terreno3D.lado_del_mapa()):
		for x in range(Terreno3D.lado_del_mapa()):
			var q := Vector2i(x,y)
			if Terreno3D.en_mapa(q) and maqueta.call("_es_hierba", q) and maqueta.call("_puede_prender", q):
				c = q
				break
		if c.x >= 0: break
	_ok("F01 hierba de control", c.x >= 0)
	if c.x < 0: return
	var seto := Reactivo3D.new()
	seto.preparar("seto", c, "", null, null)
	seto.mojable = true
	seto.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	root.add_child(seto)
	seto.on_spell_hit(AGUA)
	maqueta.call("_apagar_area", c, seto.position)
	Terreno3D.estados.aplicar(c,"agua")
	var t := Time.get_ticks_msec()
	for paso in ["antes_pausa", "despues_pausa"]:
		if paso == "despues_pausa":
			paused = true
			while Time.get_ticks_msec() - t < 10000:
				await process_frame
				OS.delay_msec(40)
			paused = false
		_dato(paso, {"pared_ms":Time.get_ticks_msec()-t, "hierba_prende":maqueta.call("_puede_prender",c), "suelo_s":Terreno3D.estados.queda(c,EstadosSuelo3D.MOJADA), "seto_s":seto._mojado_s})
	_ok("F01 la pausa no gasta la protección de la hierba", not maqueta.call("_puede_prender", c))
	await avanzar_s(9.0)
	_ok("F01 la protección caduca a los 8 s de juego", maqueta.call("_puede_prender", c) and float(maqueta.get("_mojada")[c]) <= float(maqueta.get("_reloj_hierba")))
	seto.queue_free()

