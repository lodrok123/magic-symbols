extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · MEDIR EL COSTE DEL GATIPEDRO en la sala real (PtGatipedro). NECESITA VENTANA:
##   godot --path . --fixed-fps 60 --resolution 1600x900 --script res://herramientas/medir_gatipedro.gd --log-file <ruta> [-- salida=<json>]
## Con --fixed-fps 60 hay un paso de física por fotograma, así que «ms de script por fotograma» es el de un juego a 60.
## Los gatos (y la copia) no corren solos: los llama esta herramienta y los cronometra uno a uno. El tiempo entre fotogramas está topado por la
## ventana, así que el coste se mira con los monitores de Godot y con el tiempo de render medido por el viewport.
## Fases: sala sin gatos · 4 en reposo · uno huyendo perseguido · pesadilla con copia · tras una captura · sin las luces de estación.

const ESCENA: String = "res://escenas/PruebaPtGatipedro.tscn"
const DT: float = 1.0 / 60.0

var sala: Node = null
var gatos: Dictionary = {}
var _ms_gatos: float = 0.0          ## script de los gatos (y la copia) en el fotograma en curso
var _resultados: Array = []


func _escenario() -> void:
	kit_de_pruebas = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	root.get_window().size = Vector2i(1600, 900)
	await cargar(ESCENA, true)
	if maqueta == null:
		return
	sala = maqueta.get_node("Gatipedro")
	await avanzar(30)
	for g in sala.gatos():
		gatos[g.apodo] = g
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	physics_frame.connect(_paso_fisica)
	await avanzar_s(3.0)

	_activar(false)
	colocar_jugador(Vector2i(17, 5))
	await avanzar_s(2.0)
	await _fase("sin gatos", 180)

	_activar(true)
	await avanzar_s(3.0)
	await _fase("4 gatos en reposo", 240)

	# Uno huyendo, perseguido: el hambriento, en la sala grande.
	var h: Gatopedro3D = gatos["hambriento"]
	colocar_jugador(Vector2i(16, 5))
	await avanzar(10)
	h.golpe(Hechizo.construir(load("res://nucleo/fire_rune.tres"), {}), Vector3.RIGHT)
	await _fase("uno huyendo perseguido", 420, h)

	# La pesadilla: el tramposo, con Mid delante y el miedo puesto a mano (esto mide, no comprueba).
	var t: Gatopedro3D = gatos["tramposo"]
	colocar_jugador(Vector2i(25, 5))
	await avanzar_s(1.0)
	t.miedo = 75.0
	t.onirica = 100.0
	t.arbitro.cancelar_todo()
	var t_p: int = Time.get_ticks_usec()
	var salio: bool = t.intentar_pesadilla()
	print("pesadilla pedida: %s, %.2f ms" % [str(salio), float(Time.get_ticks_usec() - t_p) / 1000.0])
	await _fase("pesadilla con copia", 240)

	# Captura del dormilón, a mano.
	var d: Gatopedro3D = gatos["dormilon"]
	if is_instance_valid(d):
		d.arbitro.cancelar_todo()
		d.somnolencia = 90.0
		d.miedo = 0.0
		d._pedir_sueno()
		colocar_jugador(Terreno3D.celda_de(d.position) + Vector2i(1, 0))
		await avanzar(2)
		var t_c: int = Time.get_ticks_usec()
		var vale: bool = d.capturar()
		print("captura pedida: %s, %.2f ms" % [str(vale), float(Time.get_ticks_usec() - t_c) / 1000.0])
		await _fase("tras una captura", 240)

	for n in maqueta.get_children():
		if String(n.name).begins_with("LuzEstacion_"):
			(n as Node3D).visible = false
	await avanzar_s(1.0)
	await _fase("sin las luces de estación", 180)

	_sueltas()
	_tabla()


func _activar(si: bool) -> void:
	for g in gatos.values():
		if not is_instance_valid(g):
			continue
		var on: bool = si and g.apodo != "aguador"       # las fases comparan CUATRO gatos; el quinto (la estación de la sal) queda aparte
		g.visible = on
		g.pj.visible = on
		g.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		g.pj.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _paso_fisica() -> void:
	for g in gatos.values():
		if not is_instance_valid(g) or g.is_queued_for_deletion() or g.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		g.set_physics_process(false)
		var t0: int = Time.get_ticks_usec()
		g._physics_process(DT)
		_ms_gatos += float(Time.get_ticks_usec() - t0) / 1000.0
	for c in get_nodes_in_group("gatipedro_copia"):
		c.set_physics_process(false)
		var t1: int = Time.get_ticks_usec()
		c.avanzar(DT)
		_ms_gatos += float(Time.get_ticks_usec() - t1) / 1000.0


## `perseguido`: Mid anda hacia él a paso de andar.
func _fase(nombre: String, fotogramas: int, perseguido: Gatopedro3D = null) -> void:
	var m: Dictionary = {"script": [], "proceso": [], "fisica": [], "rcpu": [], "rgpu": [], "pared": [], "dibujo": [], "nodos": [], "objetos": []}
	var rid: RID = root.get_viewport_rid()
	var antes_obj: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var cambios: int = 0
	var estado_antes: String = perseguido.estado if perseguido != null else ""
	await process_frame
	_ms_gatos = 0.0
	var t_ant: int = Time.get_ticks_usec()
	for i in range(fotogramas):
		if perseguido != null and is_instance_valid(perseguido):
			var a: Vector3 = perseguido.position - jugador.position
			a.y = 0.0
			if a.length() > 1.6:
				var p: Vector3 = jugador.position + a.normalized() * 1.1 * DT
				if Terreno3D.pisable(Terreno3D.celda_de(p), 0, false, 0, false):
					jugador.position = p
					jugador.pj.position = p
			if perseguido.estado != estado_antes:
				estado_antes = perseguido.estado
				cambios += 1
		await process_frame
		var ahora: int = Time.get_ticks_usec()
		(m["pared"] as Array).append(float(ahora - t_ant) / 1000.0)
		t_ant = ahora
		(m["script"] as Array).append(_ms_gatos)
		_ms_gatos = 0.0
		(m["proceso"] as Array).append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		(m["fisica"] as Array).append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		(m["rcpu"] as Array).append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
		(m["rgpu"] as Array).append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		(m["dibujo"] as Array).append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		(m["nodos"] as Array).append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		(m["objetos"] as Array).append(Performance.get_monitor(Performance.OBJECT_COUNT))
	var r: Dictionary = {"fase": nombre, "cambios_estado": cambios, "objetos_de_mas": int(Performance.get_monitor(Performance.OBJECT_COUNT)) - antes_obj}
	for k in m:
		var v: Array = (m[k] as Array).duplicate()
		v.sort()
		var suma: float = 0.0
		for x in v:
			suma += float(x)
		r[k] = snappedf(suma / maxf(v.size(), 1.0), 0.001)
		r[k + "_p95"] = snappedf(float(v[int(v.size() * 0.95)]), 0.001)
		r[k + "_max"] = snappedf(float(v[v.size() - 1]), 0.001)
	_resultados.append(r)
	print("FASE ", JSON.stringify(r))


## Coste suelto de las consultas sospechosas (media de muchas llamadas, en ms).
func _sueltas() -> void:
	var g: Gatopedro3D = null
	for x in gatos.values():
		if is_instance_valid(x) and not x.muerto:
			g = x
			break
	if g == null:
		return
	var c: Vector2i = Terreno3D.celda_de(g.position)
	var lejos: Vector3 = g.position + Vector3(2.0, 0.0, 0.0)
	_cronometrar("_braseros_recien_encendidos", func() -> void: g._braseros_recien_encendidos(), 500)
	_cronometrar("_fuego_aqui().duplicate()", func() -> void: g._fuego_aqui().duplicate(), 500)
	_cronometrar("celdas_de_fuego sin caché", func() -> void:
		Combate3D.olvidar_fuego()
		g._fuego_aqui(), 200)
	_cronometrar("_hay_salida", func() -> void: g._hay_salida(lejos), 200)
	_cronometrar("linea_libre", func() -> void: Terreno3D.linea_libre(g.position, jugador.position), 500)
	_cronometrar("SalNivel.en", func() -> void: SalNivel.en(self, c), 500)
	_cronometrar("_siguiente_hacia lejos", func() -> void:
		g._cache_paso.clear()
		g._siguiente_hacia(c + Vector2i(8, 0)), 50)
	# Las piezas del paso de un gato en reposo.
	_cronometrar("paso entero de un gato", func() -> void: g._physics_process(DT), 300)
	_cronometrar("  _ia", func() -> void: g._ia(DT), 300)
	_cronometrar("    _percibir", func() -> void: g._percibir(DT), 300)
	_cronometrar("    _decidir", func() -> void: g._decidir(DT, g.vel_mult()), 300)
	_cronometrar("  _efectos", func() -> void: g._efectos(DT), 300)
	_cronometrar("  _ajustar_al_suelo", func() -> void: g._ajustar_al_suelo(DT), 300)
	_cronometrar("  _animar", func() -> void: g._animar(), 300)
	_cronometrar("  _dibujar_estado", func() -> void: g._dibujar_estado(DT), 300)
	_cronometrar("  _sonar_pasos", func() -> void: g._sonar_pasos(), 300)
	_cronometrar("  _mirar_sal", func() -> void: g._mirar_sal(), 300)
	_cronometrar("  _rastrear", func() -> void: g._rastrear(), 300)
	_cronometrar("PlayLog.event", func() -> void: PlayLog.event("medida", {}), 500)


func _cronometrar(nombre: String, f: Callable, veces: int) -> void:
	var t0: int = Time.get_ticks_usec()
	for i in range(veces):
		f.call()
	print("SUELTA %-32s %.4f ms" % [nombre, float(Time.get_ticks_usec() - t0) / 1000.0 / veces])


func _tabla() -> void:
	print("TABLA fase | script gatos ms (media/p95/máx) | proceso | física | render CPU | render GPU | dibujo | nodos | fotograma media/máx")
	for r in _resultados:
		print("TABLA %-28s | %.3f/%.3f/%.3f | %.2f | %.2f | %.2f | %.2f | %d | %d | %.1f/%.1f  cambios %d" % [r["fase"], r["script"], r["script_p95"], r["script_max"],
			r["proceso"], r["fisica"], r["rcpu"], r["rgpu"], int(r["dibujo"]), int(r["nodos"]), r["pared"], r["pared_max"], r["cambios_estado"]])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("salida="):
			var f := FileAccess.open(a.trim_prefix("salida="), FileAccess.WRITE)
			f.store_string(JSON.stringify(_resultados, "\t"))
