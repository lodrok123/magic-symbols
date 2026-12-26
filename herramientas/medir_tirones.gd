extends "res://herramientas/escenario_base.gd"
## 18/12/2026 · DÓNDE ESTÁN LOS TIRONES (Pablo: «puedes hacer la medición para ver dónde están los tirones»). CON VENTANA: sin ella no se compilan shaders ni se
## dibuja y los tirones no salen.
##   godot --path . --resolution 1600x900 -s res://herramientas/medir_tirones.gd -- [escena=res://escenas/...tscn] [paradas=12] [salida=output/tirones/x.json]
##
## Qué hace, en un nivel real:
##   1. BASE: 3 s quieta en el inicio.
##   2. RECORRIDO: anda de verdad (teclas, `mover_hacia`) por un camino que llega hasta la casilla pisable más lejana del inicio (BFS sobre `Terreno3D.pisable`),
##      con una parada cada pocos metros.
##   3. En cada parada: ENTRA A APUNTAR (`cast_page`, cronometrado aparte), sale, y LANZA una flecha de fuego (la primera vez de cada cosa y las siguientes).
## Cada fotograma: ms de pared, ms de GPU del viewport (el tiempo entre fotogramas está topado a ~145 fps), ms de proceso, pipelines de render compilados y
## llamadas de dibujo. Un TIRÓN es un fotograma > max(25 ms, 2,5 × la mediana de la base). Cada tirón lleva la fase en la que cayó.
## Imprime «@@TIRONES …» y deja el detalle en `salida` (JSON).

const UMBRAL_MIN_MS: float = 25.0
const FACTOR_MEDIANA: float = 2.0

var _t_prev: int = 0
var _fase: String = "base"
var _filas: Array = []                   ## un diccionario por fotograma
var _vp: RID
var _pipes_prev: int = 0


func _pipes() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))


## Un fotograma medido (lo llama `avanzar` de abajo en cada `process_frame`).
func _apuntar_fotograma() -> void:
	var t: int = Time.get_ticks_usec()
	var ms: float = float(t - _t_prev) / 1000.0
	_t_prev = t
	var c: Vector2i = celda_jugador() if (jugador != null and is_instance_valid(jugador)) else Vector2i.ZERO
	var pp: int = _pipes()                     # el monitor acumula: aquí, los compilados en ESTE fotograma
	var nuevos: int = pp - _pipes_prev
	_pipes_prev = pp
	_filas.append({"ms": snappedf(ms, 0.01), "gpu": snappedf(RenderingServer.viewport_get_measured_render_time_gpu(_vp), 0.01),
		"cpu_render": snappedf(RenderingServer.viewport_get_measured_render_time_cpu(_vp), 0.01),
		"proc": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01), "fis": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
		"pipes": nuevos, "draw": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"obj": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), "fase": _fase, "celda": [c.x, c.y]})


func _medir_s(segundos: float) -> void:
	var fin: int = Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < fin:
		await process_frame
		_apuntar_fotograma()


## Camino desde el inicio hasta la casilla pisable más lejana (BFS en 4 direcciones), cada `paso` casillas.
func _camino(desde: Vector2i, paso: int) -> Array:
	var salidas: Dictionary = {}                 # las casillas de salida no se pisan: llevarían a otro nivel
	for s in root.get_tree().get_nodes_in_group("salida_nivel"):
		for c0 in (s.get("celdas") as Array):
			var cs: Vector2i = c0 as Vector2i
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					salidas[cs + Vector2i(dx, dy)] = true
	var previo: Dictionary = {desde: desde}
	var cola: Array = [desde]
	var ultimo: Vector2i = desde
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		ultimo = c
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if previo.has(n) or not Terreno3D.en_mapa(n) or salidas.has(n):
				continue
			# Suelo del mapa, sin mirar lo que lo ocupa: los cierres de puzle cuentan como resueltos (si se atasca, se la coloca en el punto: fase «salto»).
			if Terreno3D.es_vacio(n) or Terreno3D.es_agua(n) or Terreno3D.letra_de(n) == "#" or absi(Terreno3D.altura_en(n) - Terreno3D.altura_en(c)) > 1:
				continue
			previo[n] = c
			cola.append(n)
	var ruta: Array = []
	var c2: Vector2i = ultimo
	while c2 != desde:
		ruta.push_front(c2)
		c2 = previo[c2]
	var puntos: Array = []
	for i in range(paso - 1, ruta.size(), paso):
		puntos.append(ruta[i])
	if not ruta.is_empty() and (puntos.is_empty() or puntos[-1] != ruta[-1]):
		puntos.append(ruta[-1])
	return puntos


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/PruebaBosque01Prototipo01.tscn"
	var paradas: int = 12
	var salida: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("paradas="):
			paradas = int(a.substr(8))
		elif a.begins_with("salida="):
			salida = a.substr(7)
	_vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	var t_carga: int = Time.get_ticks_msec()
	await cargar(escena, false, 4800)
	if maqueta == null:
		print("@@TIRONES no carga ", escena)
		return
	while jugador != null and not jugador.puede_lanzar() and Time.get_ticks_msec() - t_carga < 180000:          # 22/12: `cargar` espera al velo 30 s como mucho
		await process_frame
	print("@@TIRONES %s: carga %.1f s" % [escena.get_file(), (Time.get_ticks_msec() - t_carga) / 1000.0])
	jugador.set("vida", 99999.0)
	Repertoire.unlock_sigil("flecha")
	await avanzar_s(3.0)
	_t_prev = Time.get_ticks_usec()
	_pipes_prev = _pipes()
	_fase = "base"
	await _medir_s(3.0)
	var base: Array = []
	for f in _filas:
		base.append(float(f["ms"]))
	base.sort()
	var mediana: float = base[base.size() / 2] if not base.is_empty() else 16.7
	var umbral: float = maxf(UMBRAL_MIN_MS, mediana * FACTOR_MEDIANA)

	var inicio: Vector2i = celda_jugador()
	var ruta: Array = _camino(inicio, 2)
	var cada_parada: int = maxi(1, int(ceil(float(ruta.size()) / float(maxi(paradas, 1)))))
	print("@@TIRONES recorrido: %d puntos de paso (cada 2 casillas), parada cada %d" % [ruta.size(), cada_parada])
	# Hacia dónde lleva cada tecla (la cámara puede estar girada): como `mover_hacia`, calibrado una vez.
	var w: Vector2 = await _empuje(KEY_W)
	var dd: Vector2 = await _empuje(KEY_D)
	_t_prev = Time.get_ticks_usec()
	var apuntar_ms: Array = []
	var saltos: int = 0
	var dir := Vector3(0, 0, -1)
	for i in ruta.size():
		if not is_instance_valid(jugador) or not is_instance_valid(lanzador):
			print("@@TIRONES el nivel cambió o la jugadora desapareció en el punto %d: se mide hasta aquí" % i)
			break
		_fase = "andar"
		var objetivo: Vector2i = ruta[i]
		var antes: Vector3 = jugador.position
		var meta: Vector3 = Terreno3D.centro_de(objetivo, 0.0)
		var llego: bool = false
		var fin: int = Time.get_ticks_msec() + 4000
		while Time.get_ticks_msec() < fin:
			var a := Vector2(meta.x - jugador.position.x, meta.z - jugador.position.z)
			if a.length() <= 0.5 * Terreno3D.casilla:
				llego = true
				break
			_tecla(KEY_W, a.dot(w) > 0.15 * a.length())
			_tecla(KEY_S, a.dot(w) < -0.15 * a.length())
			_tecla(KEY_D, a.dot(dd) > 0.15 * a.length())
			_tecla(KEY_A, a.dot(dd) < -0.15 * a.length())
			await process_frame
			_apuntar_fotograma()
		if not llego:
			for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
				_tecla(k, false)
			saltos += 1
			_fase = "salto"                          # atascada: se la pone en el punto (esos fotogramas no cuentan como andar)
			colocar_jugador(objetivo)
			await _medir_s(0.3)
		var mov := Vector2(jugador.position.x - antes.x, jugador.position.z - antes.z)
		if mov.length() > 0.1:
			dir = Vector3(mov.x, 0, mov.y).normalized()
		if (i + 1) % cada_parada != 0 and i != ruta.size() - 1:
			continue
		for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
			_tecla(k, false)
		await _medir_s(0.2)
		# Apuntar (lo que Pablo nota como tirón) y lanzar.
		_fase = "apuntar"
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element("fuego")
		lanzador.place_sigil("flecha")
		lanzador.cooldown_left[0] = 0.0
		var u0: int = Time.get_ticks_usec()
		lanzador.cast_page(0)
		apuntar_ms.append(snappedf((Time.get_ticks_usec() - u0) / 1000.0, 0.1))
		await _medir_s(0.4)
		var datos: Dictionary = lanzador._preparado
		lanzador._salir_modo(true)
		lanzador._preparado = {}
		_fase = "lanzar"
		lanzador.lanzar_ahora(datos, jugador.position, dir, false)
		await _medir_s(1.5)

	# Resumen
	var tirones: Array = []
	var por_fase: Dictionary = {}
	var gpu: Array = []
	var draw: Array = []
	for f in _filas:
		gpu.append(float(f["gpu"]))
		draw.append(int(f["draw"]))
		var fa: String = f["fase"]
		if not por_fase.has(fa):
			por_fase[fa] = {"fotogramas": 0, "tirones": 0, "peor": 0.0}
		por_fase[fa]["fotogramas"] += 1
		por_fase[fa]["peor"] = maxf(float(por_fase[fa]["peor"]), float(f["ms"]))
		if float(f["ms"]) > umbral:
			por_fase[fa]["tirones"] += 1
			tirones.append(f)
	gpu.sort()
	draw.sort()
	var med_gpu: float = gpu[gpu.size() / 2] if not gpu.is_empty() else 0.0
	var p95_gpu: float = gpu[int(gpu.size() * 0.95)] if not gpu.is_empty() else 0.0
	print("@@TIRONES base: mediana %.1f ms · umbral de tirón %.1f ms · GPU mediana %.1f ms, p95 %.1f ms · llamadas de dibujo mediana %d, máx %d"
		% [mediana, umbral, med_gpu, p95_gpu, draw[draw.size() / 2] if not draw.is_empty() else 0, draw[-1] if not draw.is_empty() else 0])
	print("@@TIRONES apuntar (cast_page, ms de CPU en la llamada): ", apuntar_ms)
	print("@@TIRONES puntos de paso donde se atascó andando (se la colocó): %d de %d" % [saltos, ruta.size()])
	for fa in por_fase:
		print("@@TIRONES fase %-8s %5d fotogramas · %3d tirones · peor %.0f ms" % [fa, por_fase[fa]["fotogramas"], por_fase[fa]["tirones"], por_fase[fa]["peor"]])
	tirones.sort_custom(func(a, b): return float(a["ms"]) > float(b["ms"]))
	for t in tirones.slice(0, 15):
		print("@@TIRONES   %.0f ms en %s casilla %s · GPU %.1f · proceso %.1f · física %.1f · pipelines %d · dibujo %d"
			% [t["ms"], t["fase"], str(t["celda"]), t["gpu"], t["proc"], t["fis"], t["pipes"], t["draw"]])
	if salida != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(salida.get_base_dir()) if salida.begins_with("res://") else salida.get_base_dir())
		var f2 := FileAccess.open(salida, FileAccess.WRITE)
		if f2 != null:
			f2.store_string(JSON.stringify({"escena": escena, "mediana_base": mediana, "umbral": umbral, "apuntar_ms": apuntar_ms, "fases": por_fase, "fotogramas": _filas}))
			f2.close()
