extends 'res://herramientas/prueba_canouro_ruta_especiales.gd'
## 2/1/2027 · FPS DEL COMBATE DEL CANOURO, ATAQUE POR ATAQUE, en la cueva de la ruta. NECESITA VENTANA y GPU real; mide a tiempo real
## (nunca con fotogramas fijos ni sin ventana).
##   godot --path . --resolution 1920x1080 --script res://herramientas/medir_canouro_combate_fps.gd -- dir=C:/ruta/de/salida
## Con el lanzador:
##   tools\gd_claude.ps1 medir_canouro_combate_fps -Ventana -ALaVez 1 -Segundos 900 -Extra "dir=..."
## El `extends` va con comillas simples A PROPÓSITO: así el lanzador no le pone 30 fps fijos.
## Recorre los ataques de las tres fases (`_caso_ataques` de la prueba) y deja <dir>/CuevaCanouro_combate.json. Los «FALLO» que salgan son de la prueba
## heredada y aquí solo informan.

const UMBRAL_LENTO_MS: float = 20.0


class Registrador extends Node:
	var etiqueta: Callable
	var vp: RID
	var t_prev: int = 0
	var inicio: int = 0
	var pipes_prev: int = 0
	var filas: Array = []

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		vp = get_tree().root.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp, true)
		inicio = Time.get_ticks_usec()
		t_prev = inicio
		pipes_prev = _pipes()

	func _pipes() -> int:
		return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
			+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)
			+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))

	func _process(_delta: float) -> void:
		var ahora: int = Time.get_ticks_usec()
		var pp: int = _pipes()
		filas.append({"etiqueta": String(etiqueta.call()), "t": snappedf(float(ahora - inicio) / 1000000.0, 0.001), "ms": snappedf(float(ahora - t_prev) / 1000.0, 0.01),
			"gpu": snappedf(RenderingServer.viewport_get_measured_render_time_gpu(vp), 0.01),
			"proc": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
			"fis": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
			"pipes": pp - pipes_prev, "draw": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))})
		t_prev = ahora
		pipes_prev = pp


var _jefe_listo: bool = false


func _escenario() -> void:
	var dir: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			dir = a.substr(4).replace("\\", "/").trim_suffix("/")
	if dir == "":
		_ok("argumentos: dir=<carpeta absoluta>", false)
		return
	DirAccess.make_dir_recursive_absolute(dir)
	kit_de_pruebas = false
	seed(31)
	Partida.carpeta = "user://medir_canouro_fps_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	var reg := Registrador.new()
	reg.etiqueta = _etiqueta_actual
	root.add_child(reg)
	await _caso_ataques()
	reg.set_process(false)
	_escribir(dir, reg.filas)


func _etiqueta_actual() -> String:
	if not _jefe_listo or not is_instance_valid(g) or not is_instance_valid(lab):
		return "carga"
	var accion: String = lab.action
	return "fase %d · %s" % [g.fase, accion if accion != "" else "entre ataques"]


# Las tres esperas del padre cuentan fotogramas pensados para 30 fps fijos: aquí, por tiempo.
func _esperar_jefe(_max_fotogramas: int = 900) -> bool:
	var fin: float = reloj.t + 30.0
	while reloj.t < fin and (g.get("jefe") == null or g.guarida.entrada):
		await avanzar(1)
	await avanzar(5)
	_enganchar()
	var listo: bool = c != null and lab != null and bool(lab.get("loaded"))
	_jefe_listo = listo
	return listo


func _forzar(op: String) -> bool:
	lab.forced = op
	var fin: float = reloj.t + 10.0
	while reloj.t < fin:
		if lab.action == op:
			return true
		jugador.set("vida", 9999.0)
		await avanzar(1)
	return false


func _especial(fase: int, op: String) -> void:
	var empieza: bool = await _forzar(op)
	_ok("b fase %d empieza %s" % [fase, op], empieza, str([g.fase, g.paso, lab.action]))
	if not empieza:
		lab.forced = ""
		return
	await avanzar_s(0.9)
	if op == "circulo" and not lab.rastro.is_empty():
		var p: Vector3 = lab.rastro.back().p
		lab.trace(p, p, false)
	var fin: float = reloj.t + 17.0
	while reloj.t < fin:
		if lab.action == "":
			break
		jugador.set("vida", 9999.0)
		await avanzar(1)
	_ok("b fase %d termina %s" % [fase, op], lab.action == "", lab.action)
	await avanzar_s(0.1)


static func _pct(ordenados: Array, p: float) -> float:
	if ordenados.is_empty():
		return 0.0
	return float(ordenados[clampi(int(round(float(ordenados.size() - 1) * p)), 0, ordenados.size() - 1)])


func _escribir(dir: String, filas: Array) -> void:
	var por: Dictionary = {}
	var lentos: Array = []
	for f: Dictionary in filas:
		var e: String = f["etiqueta"]
		if not por.has(e):
			por[e] = []
		(por[e] as Array).append(f)
		if float(f["ms"]) > UMBRAL_LENTO_MS:
			lentos.append(f)
	var etiquetas: Dictionary = {}
	for e: String in por:
		var ms: Array = []
		var gpu: Array = []
		var suma: float = 0.0
		var proc: float = 0.0
		var fis: float = 0.0
		for f: Dictionary in por[e]:
			ms.append(f["ms"])
			gpu.append(f["gpu"])
			suma += float(f["ms"])
			proc = maxf(proc, float(f["proc"]))
			fis = maxf(fis, float(f["fis"]))
		ms.sort()
		gpu.sort()
		etiquetas[e] = {"fotogramas": ms.size(), "segundos": snappedf(suma / 1000.0, 0.01), "ms_mediana": _pct(ms, 0.5), "ms_p95": _pct(ms, 0.95),
			"ms_p99": _pct(ms, 0.99), "ms_max": _pct(ms, 1.0), "gpu_mediana": _pct(gpu, 0.5), "proc_max": proc, "fis_max": fis}
	var ruta: String = dir + "/CuevaCanouro_combate.json"
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	_ok("escribe %s" % ruta, archivo != null)
	if archivo != null:
		archivo.store_string(JSON.stringify({"escena": ESCENA, "resolucion": [root.size.x, root.size.y], "fotogramas": filas.size(),
			"etiquetas": etiquetas, "lentos": lentos}))
		archivo.close()
	for e: String in etiquetas:
		var d: Dictionary = etiquetas[e]
		print("@@CANOURO %-24s %6d fot · %6.1f s · mediana %.2f ms · p95 %.2f · p99 %.2f · máx %.1f · GPU %.2f"
			% [e, d["fotogramas"], d["segundos"], d["ms_mediana"], d["ms_p95"], d["ms_p99"], d["ms_max"], d["gpu_mediana"]])
	var peores: Array = lentos.duplicate()
	peores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ms"]) > float(b["ms"]))
	for f: Dictionary in peores.slice(0, 10):
		print("@@CANOURO peor %.0f ms en «%s» t %.1f s · GPU %.1f · proceso %.1f · física %.1f · pipelines %d · dibujo %d"
			% [f["ms"], f["etiqueta"], f["t"], f["gpu"], f["proc"], f["fis"], f["pipes"], f["draw"]])
