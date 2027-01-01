extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · EN QUÉ SE VA UN FOTOGRAMA. Menos de un minuto por nivel. CON VENTANA (sin ella no hay GPU ni render de verdad):
##   godot --path . --resolution 1600x900 -s res://herramientas/medir_reparto_fotograma.gd -- [escena=res://escenas/Bosque01C.tscn] [n=300]
## Con la jugadora quieta en el inicio, por fotograma y con reloj propio (Time.get_ticks_usec), no con el monitor TIME_PROCESS:
##   pared (entre fotogramas) · árbol (todo lo que corre dentro del paso de proceso: scripts, animación, tweens) · CPU de render · GPU · llamadas de dibujo.
## OJO con `Performance.TIME_PROCESS`: el motor lo actualiza una vez por segundo con el PEOR fotograma de ese segundo, no con la media. Aquí se imprimen los dos
## para que se vea la diferencia; una media de ese monitor es una media de picos.
## Después apaga por separado grupos enteros de nodos (animación, partículas, esqueletos…) para ver cuánto pesa cada uno en el árbol.

class Marca extends Node:
	var t: int = 0
	func _process(_d: float) -> void:
		t = Time.get_ticks_usec()

var _ini: Marca = null
var _fin: Marca = null
var _vp: RID


func _med(v: Array) -> float:
	var o: Array = v.duplicate()
	o.sort()
	return float(o[o.size() / 2]) if not o.is_empty() else 0.0


func _p95(v: Array) -> float:
	var o: Array = v.duplicate()
	o.sort()
	return float(o[int(o.size() * 0.95)]) if not o.is_empty() else 0.0


func _medir(nombre: String, n: int) -> Dictionary:
	var pared: Array = []
	var arbol: Array = []
	var cpu: Array = []
	var gpu: Array = []
	var monitor: float = 0.0
	for _i in 20:
		await process_frame
	var t: int = Time.get_ticks_usec()
	for _i in n:
		await process_frame
		var a: int = Time.get_ticks_usec()
		pared.append(float(a - t) / 1000.0)
		t = a
		arbol.append(float(_fin.t - _ini.t) / 1000.0)            # los del fotograma anterior: la señal sale antes de procesar los nodos
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu())
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
		monitor += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	print("@@ %-34s pared %6.2f (p95 %6.2f) | arbol %6.2f (p95 %6.2f) | cpu_render %5.2f | gpu %5.2f | monitor %6.2f | dibujos %d objetos %d" % [nombre, _med(pared), _p95(pared),
		_med(arbol), _p95(arbol), _med(cpu), _med(gpu), monitor / float(n), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))])
	return {"arbol": _med(arbol), "pared": _med(pared)}


func _escenario() -> void:
	var escena: String = "res://escenas/Bosque01C.tscn"
	var n: int = 300
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.trim_prefix("escena=")
		elif a.begins_with("n="):
			n = int(a.trim_prefix("n="))
	Engine.set_meta("lab_sin_raton", true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await cargar(escena)
	if maqueta == null:
		return
	Engine.max_fps = 0
	_vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	_ini = Marca.new()
	_ini.process_priority = -1000000
	_ini.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(_ini)
	_fin = Marca.new()
	_fin.process_priority = 1000000
	_fin.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(_fin)
	await avanzar(120)
	print("@@ESCENA %s" % escena)
	await _medir("todo", n)
	var clases: Dictionary = {}
	for x in root.find_children("*", "", true, false):
		if (x as Node).is_processing_internal() or (x as Node).is_processing():
			var k: String = (x as Node).get_class()
			clases[k] = int(clases.get(k, 0)) + 1
	print("@@PROCESAN %s" % str(clases))
	for tipo in ["AnimationMixer", "Skeleton3D", "SkeletonModifier3D", "GPUParticles3D", "CPUParticles3D", "Label3D"]:
		var ns: Array = root.find_children("*", tipo, true, false)
		if ns.is_empty():
			continue
		var antes: Array = []
		for x in ns:
			antes.append((x as Node).process_mode)
			(x as Node).process_mode = Node.PROCESS_MODE_DISABLED
		await _medir("sin %s (%d)" % [tipo, ns.size()], n / 2)
		for i in ns.size():
			if is_instance_valid(ns[i]):
				(ns[i] as Node).process_mode = antes[i]
	paused = true
	await _medir("en pausa", n / 2)
	paused = false
	await _medir("todo otra vez", n)
	print("@@FIN")
