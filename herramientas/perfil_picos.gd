extends "res://herramientas/escenario_base.gd"
## DE DÓNDE SALEN LOS TIRONES (13/12/2026, plan de optimización, fase 2). CON VENTANA.
##
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/perfil_picos.gd -- <Nivel o escena.tscn> [fotogramas=600]
##
## Un nivel puede ir bien de media y dar tirones: fotogramas sueltos de 40 ms. Esta herramienta mide el tiempo real de cada fotograma (sin
## sincronía con la pantalla) y, a la vez, cronometra el `_process` y el `_physics_process` de cada nodo con script (los llama ella, una vez
## por fotograma, como herramientas/perfil_cpu_scripts.gd). Al acabar dice, para los fotogramas LENTOS (más de 25 ms), qué scripts se llevaron
## el tiempo y cuánto queda sin explicar (motor, render, nodos nacidos después).
##   1 · BASE: fotogramas sin tocar nada (mediana, p95, peor, cuántos lentos y cada cuántos fotogramas caen).
##   2 · CRONOMETRADO: lo mismo con la herramienta llamando a los scripts.

const LENTO_MS: float = 25.0

var _medidos: Array = []              ## [nodo, ruta del script, procesa, procesa_fisica]
var _fot_actual: Dictionary = {}      ## script -> µs en este fotograma
var _midiendo: bool = false


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var nivel: String = a[0] if a.size() > 0 else "Bosque01Prototipo01"
	var n_fot: int = int(a[1]) if a.size() > 1 else 600
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await cargar(String(Niveles.ESCENAS.get(nivel, nivel)), true, 4800)
	if maqueta == null:
		return
	await avanzar(240)
	# 1 · base
	var base: Array[float] = []
	var t: int = Time.get_ticks_usec()
	for _i in n_fot:
		await process_frame
		var ahora: int = Time.get_ticks_usec()
		base.append(float(ahora - t) / 1000.0)
		t = ahora
	_resumen("BASE", base)
	# 2 · cronometrado
	_tomar_control()
	var fot: Array[float] = []
	var por_fot: Array = []
	_midiendo = true
	t = Time.get_ticks_usec()
	for _i in n_fot:
		_fot_actual = {}
		await process_frame
		var ahora2: int = Time.get_ticks_usec()
		fot.append(float(ahora2 - t) / 1000.0)
		por_fot.append(_fot_actual)
		t = ahora2
	_midiendo = false
	_resumen("CRONOMETRADO", fot)
	var suma: Dictionary = {}
	var total_lento: float = 0.0
	var n_lentos: int = 0
	var suma_todos: Dictionary = {}
	for i in fot.size():
		for s in por_fot[i]:
			suma_todos[s] = float(suma_todos.get(s, 0.0)) + float(por_fot[i][s]) / 1000.0
		if fot[i] < LENTO_MS:
			continue
		n_lentos += 1
		total_lento += fot[i]
		for s in por_fot[i]:
			suma[s] = float(suma.get(s, 0.0)) + float(por_fot[i][s]) / 1000.0
	print("@@LENTOS %d fotogramas de más de %d ms; media %.1f ms. Reparto medio de un fotograma lento:" % [n_lentos, int(LENTO_MS), total_lento / maxf(n_lentos, 1.0)])
	var claves: Array = suma.keys()
	claves.sort_custom(func(x, y): return float(suma[x]) > float(suma[y]))
	var explicado: float = 0.0
	for k in claves.slice(0, 12):
		explicado += float(suma[k])
		print("@@L  %7.2f ms | %s" % [float(suma[k]) / maxf(n_lentos, 1.0), String(k).replace("res://", "")])
	for k in claves.slice(12):
		explicado += float(suma[k])
	print("@@L  %7.2f ms | (sin explicar: motor, render, nodos nacidos después)" % [(total_lento - explicado) / maxf(n_lentos, 1.0)])
	print("@@NORMAL reparto medio de TODOS los fotogramas:")
	var c2: Array = suma_todos.keys()
	c2.sort_custom(func(x, y): return float(suma_todos[x]) > float(suma_todos[y]))
	for k in c2.slice(0, 10):
		print("@@N  %7.2f ms | %s" % [float(suma_todos[k]) / float(fot.size()), String(k).replace("res://", "")])
	print("@@FIN")


func _resumen(nombre: String, v: Array[float]) -> void:
	var o: Array[float] = v.duplicate()
	o.sort()
	var lentos: Array = []
	for i in v.size():
		if v[i] >= LENTO_MS:
			lentos.append(i)
	var saltos: Array = []
	for i in range(1, mini(lentos.size(), 14)):
		saltos.append(int(lentos[i]) - int(lentos[i - 1]))
	print("@@%s %d fotogramas: mediana %.1f ms · p95 %.1f · peor %.1f · lentos (>%d ms): %d · cada cuántos fotogramas caen: %s" % [
		nombre, v.size(), o[o.size() / 2], o[int(o.size() * 0.95)], o[o.size() - 1], int(LENTO_MS), lentos.size(), str(saltos)])


func _tomar_control() -> void:
	var pila: Array = [root]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		pila.append_array(n.get_children())
		var sc: Script = n.get_script() as Script
		if sc == null or n == self:
			continue
		var p: bool = n.is_processing() and n.has_method("_process")
		var f: bool = n.is_physics_processing() and n.has_method("_physics_process")
		if not p and not f:
			continue
		_medidos.append([n, sc.resource_path, p, f])
		n.set_process(false)
		n.set_physics_process(false)
	process_frame.connect(_tic.bind(false))
	physics_frame.connect(_tic.bind(true))


func _tic(fisica: bool) -> void:
	var dt: float = root.get_physics_process_delta_time() if fisica else root.get_process_delta_time()
	for e in _medidos:
		if not e[3 if fisica else 2] or not is_instance_valid(e[0]):
			continue
		var nodo: Node = e[0]
		if not nodo.is_inside_tree() or not nodo.can_process():
			continue
		var t0: int = Time.get_ticks_usec()
		nodo.call("_physics_process" if fisica else "_process", dt)
		if _midiendo:
			var clave: String = String(e[1]) + (" (física)" if fisica else "")
			_fot_actual[clave] = int(_fot_actual.get(clave, 0)) + Time.get_ticks_usec() - t0
