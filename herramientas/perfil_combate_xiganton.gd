extends SceneTree
## 20/12/2026: ¿qué frena el combate del Xigantón en la Cueva de Terra Fina (TerrafinaC)? CON VENTANA.
##   godot --path . --resolution 1600x900 --script res://herramientas/perfil_combate_xiganton.gd -- [fotogramas=600] [inmortal=si]
## Tres tramos con la misma cámara y el mismo nivel:
##   A · BOCA: la jugadora quieta a la entrada de la arena (sin combate).
##   B · PRESENTACIÓN: entra a la arena; el jefe se despierta (~7 s).
##   C · COMBATE: el jefe pelea; la jugadora quieta (inmortal si se pide).
## En cada tramo: tiempo real de cada fotograma (sin vsync), GPU y CPU de render del viewport, llamadas de dibujo, objetos, nodos, luces y
## partículas vivas, y en el tramo C el `_process` / `_physics_process` de cada script cronometrado (como perfil_picos.gd), también lo que
## nace durante el combate (se va añadiendo).
const ESCENA: String = "res://escenas/TerrafinaC.tscn"
const BOCA := Vector2i(68, 8)
const DENTRO := Vector2i(73, 9)
const CERCA := Vector2i(75, 6)
const LENTO_MS: float = 25.0

var _medidos: Dictionary = {}          ## nodo -> [ruta, procesa, fisica]
var _fot_actual: Dictionary = {}
var _midiendo: bool = false
var _jug: Node3D = null
var _inmortal: bool = true
var _conectado: bool = false
var _nacidos: Array = []
var _lanzador: Node = null
var _jefe: Node3D = null
var _t_fis: int = 0                    ## µs del inicio del último paso de física de este fotograma
var _n_fis: int = 0
var _t_proc: int = 0                   ## µs del inicio del process de este fotograma
var _fis_us: int = 0                   ## µs desde el primer paso de física hasta el process


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var n_fot: int = int(a[0]) if a.size() > 0 else 600
	_inmortal = not (a.size() > 1 and a[1] == "no")
	var crono: bool = not (a.size() > 2 and a[2] == "no")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	change_scene_to_file(ESCENA)
	for i in 120:
		await process_frame
	var l: Node = get_first_node_in_group("spellcaster")
	_jug = l.get("jugador") as Node3D if l != null else null
	if _jug == null:
		print("@@ERROR sin jugadora")
		quit(1)
		return
	var vp: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	_poner(BOCA)
	for i in 180:
		await process_frame
	await _tramo("A_BOCA", 300, false)
	_poner(DENTRO)
	await _tramo("B_PRESENTACION", 0, false, 9.0)
	var jefe: Node = null
	for e in get_nodes_in_group("combate3d"):
		if e.get("_jefe_elem") != null:
			jefe = e
	print("@@JEFE %s guion=%s celda_jefe=%s" % [jefe, current_scene.get("_guion_activo"), str(Terreno3D.celda_de(jefe.global_position)) if jefe else "-"])
	_poner(CERCA)                                 # a tiro del puño: que el jefe pelee de verdad (desde DENTRO no llega y se queda patrullando)
	_tomar_control()
	_lanzador = l
	await _tramo("C_COMBATE", 0, true, float(n_fot) / 30.0)
	_informe_scripts(n_fot)
	print("@@FIN")
	quit()


func _poner(c: Vector2i) -> void:
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var pj: Node3D = _jug.get("pj") as Node3D
	if pj != null:
		pj.position = p
	_jug.position = p


func _curar() -> void:
	if not _inmortal or _jug == null:
		return
	if _jug.get("vida") != null:
		_jug.set("vida", 100.0)


func _contar(n: Node, d: Dictionary) -> void:
	d["nodos"] = int(d.get("nodos", 0)) + 1
	if n is Light3D and (n as Light3D).visible:
		d["luces"] = int(d.get("luces", 0)) + 1
		if (n as Light3D).shadow_enabled:
			d["luces_sombra"] = int(d.get("luces_sombra", 0)) + 1
	elif n is GPUParticles3D and (n as GPUParticles3D).emitting:
		d["gpu_part"] = int(d.get("gpu_part", 0)) + 1
		d["gpu_part_n"] = int(d.get("gpu_part_n", 0)) + (n as GPUParticles3D).amount
	elif n is CPUParticles3D and (n as CPUParticles3D).emitting:
		d["cpu_part"] = int(d.get("cpu_part", 0)) + 1
		d["cpu_part_n"] = int(d.get("cpu_part_n", 0)) + (n as CPUParticles3D).amount
	for h in n.get_children(true):
		_contar(h, d)


func _jefe_txt() -> String:
	if _jefe == null or not is_instance_valid(_jefe):
		return ""
	var je: Variant = _jefe.get("_jefe_elem")
	var est: String = ""
	if je != null:
		est = "jefe fase %s estado %s" % [str(je.get("fase")), str(je.get("estado"))]
	return " [%s ataque %.2f vida %s]" % [est, float(_jefe.get("_ataque")), str(_jefe.get("health"))]


func _al_nacer(n: Node) -> void:
	_nacidos.append(n)


func _tomar_nacidos() -> void:
	var quedan: Array = []
	for n in _nacidos:
		if not is_instance_valid(n) or _medidos.has(n):
			continue
		var sc: Script = (n as Node).get_script() as Script
		if sc == null:
			continue
		if not (n as Node).is_node_ready():
			quedan.append(n)
			continue
		var p: bool = n.is_processing() and n.has_method("_process")
		var f: bool = n.is_physics_processing() and n.has_method("_physics_process")
		if not p and not f:
			continue
		_medidos[n] = [sc.resource_path, p, f]
		n.set_process(false)
		n.set_physics_process(false)
	_nacidos = quedan


func _al_fisica() -> void:
	if _n_fis == 0:
		_t_fis = Time.get_ticks_usec()
	_n_fis += 1


func _al_proceso() -> void:
	_t_proc = Time.get_ticks_usec()
	_fis_us = _t_proc - _t_fis if _n_fis > 0 else 0


func _disparar() -> String:
	if _lanzador == null or _jefe == null or not is_instance_valid(_jefe):
		return ""
	var d: Vector3 = _jefe.global_position - _jug.global_position
	d.y = 0.0
	_lanzador.call("select_page", 0)
	_lanzador.call("clear_sequence")
	_lanzador.call("place_element", "fuego")
	var cd: Variant = _lanzador.get("cooldown_left")
	if cd is Array or cd is PackedFloat32Array:
		cd[0] = 0.0
		_lanzador.set("cooldown_left", cd)
	var salio: bool = bool(_lanzador.call("lanzar_pagina_ya", 0, _jug.position, d.normalized()))
	return "fuego" if salio else "fuego(no salió)"


func _tramo(nombre: String, n: int, cronometrar: bool, segundos: float = 0.0) -> void:
	var vp: RID = root.get_viewport_rid()
	var fot: Array[float] = []
	var gpu: Array[float] = []
	var cpu_r: Array[float] = []
	var proc: Array[float] = []
	var fis: Array[float] = []
	var dib: Array[float] = []
	var obj: Array[float] = []
	var por_fot: Array = []
	var maxd: Dictionary = {}
	_midiendo = cronometrar
	if not physics_frame.is_connected(_al_fisica):
		physics_frame.connect(_al_fisica)
		process_frame.connect(_al_proceso)
	var t: int = Time.get_ticks_usec()
	var t_ini: int = t
	var lentos_det: Array = []
	var prox_tiro: int = t + 1500000
	var prox_info: int = t
	var i: int = -1
	var evento: String = ""
	if nombre.begins_with("C"):
		for e in get_nodes_in_group("combate3d"):
			if e.get("_jefe_elem") != null:
				_jefe = e
	while (n > 0 and i < n - 1) or (n == 0 and Time.get_ticks_usec() - t_ini < int(segundos * 1000000.0)):
		i += 1
		_fot_actual = {}
		_curar()
		evento = ""
		if nombre.begins_with("C") and Time.get_ticks_usec() >= prox_tiro:
			var tt: int = Time.get_ticks_usec()
			evento = _disparar()
			evento += "(%.1f ms al lanzar)" % (float(Time.get_ticks_usec() - tt) / 1000.0)
			prox_tiro = Time.get_ticks_usec() + 1300000
		_n_fis = 0
		var t_antes_espera: int = Time.get_ticks_usec()
		await process_frame
		var ahora: int = Time.get_ticks_usec()
		var f_ms: float = float(ahora - t) / 1000.0
		fot.append(f_ms)
		if f_ms >= 20.0:
			var scr: Array = []
			var ks: Array = _fot_actual.keys()
			ks.sort_custom(func(x, y): return int(_fot_actual[x]) > int(_fot_actual[y]))
			for k in ks.slice(0, 3):
				scr.append("%s %.1f" % [String(k).get_file(), float(_fot_actual[k]) / 1000.0])
			lentos_det.append("  t=%.2fs %.1f ms · antes de física %.1f · física(%d pasos) %.1f · tras process→fin %.1f · GPU %.1f · CPU render %.1f %s %s" % [
				float(ahora - t_ini) / 1e6, f_ms, float(_t_fis - t) / 1000.0 if _n_fis > 0 else 0.0, _n_fis, float(_fis_us) / 1000.0, float(ahora - _t_proc) / 1000.0,
				RenderingServer.viewport_get_measured_render_time_gpu(vp), RenderingServer.viewport_get_measured_render_time_cpu(vp), evento + _jefe_txt(), str(scr)])
		elif evento != "" and cronometrar:
			lentos_det.append("  t=%.2fs %.1f ms (normal) %s" % [float(ahora - t_ini) / 1e6, f_ms, evento])
		t = ahora
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		cpu_r.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		fis.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		dib.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		obj.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		por_fot.append(_fot_actual)
		if nombre.begins_with("C") and Time.get_ticks_usec() >= prox_info:
			prox_info = Time.get_ticks_usec() + 2000000
			print("@@I t=%.1fs %s estado_combate=%s dist=%.1f vida_jug=%s" % [float(Time.get_ticks_usec() - t_ini) / 1e6, _jefe_txt(), str(_jefe.get("estado")) if _jefe else "-", _jefe.global_position.distance_to(_jug.global_position) if _jefe else -1.0, str(_jug.get("vida"))])
		if cronometrar and not _nacidos.is_empty():
			_tomar_nacidos()       # lo que ha nacido (hechizos del jefe, enredaderas, VFX): sin recorrer el árbol (eso solo ya costaba 20 ms)
	_midiendo = false
	var d0: Dictionary = {}
	_contar(root, d0)
	maxd = d0
	for x in lentos_det:
		print("@@F" + x)
	print("@@%s %d fot · real %s · GPU %s · CPU render %s · process %s · física %s · dibujo %s · objetos %s" % [nombre, n, _r(fot), _r(gpu), _r(cpu_r), _r(proc), _r(fis), _r(dib, "%.0f"), _r(obj, "%.0f")])
	var lentos: int = 0
	for f in fot:
		if f >= LENTO_MS:
			lentos += 1
	n = fot.size()
	print("@@%s lentos(>%d ms)=%d · al acabar %s" % [nombre, int(LENTO_MS), lentos, str(maxd)])
	if cronometrar:
		_reparto(fot, por_fot)


func _r(v: Array[float], f: String = "%.1f") -> String:
	var o: Array[float] = v.duplicate()
	o.sort()
	var s: float = 0.0
	for x in v:
		s += x
	return ("med " + f + " / media " + f + " / p95 " + f + " / peor " + f) % [o[o.size() / 2], s / v.size(), o[int(o.size() * 0.95)], o[o.size() - 1]]


func _reparto(fot: Array[float], por_fot: Array) -> void:
	var suma: Dictionary = {}
	var lento: Dictionary = {}
	var n_l: int = 0
	for i in fot.size():
		for s in por_fot[i]:
			suma[s] = float(suma.get(s, 0.0)) + float(por_fot[i][s]) / 1000.0
		if fot[i] >= LENTO_MS:
			n_l += 1
			for s in por_fot[i]:
				lento[s] = float(lento.get(s, 0.0)) + float(por_fot[i][s]) / 1000.0
	var c: Array = suma.keys()
	c.sort_custom(func(x, y): return float(suma[x]) > float(suma[y]))
	print("@@SCRIPTS media por fotograma (todos):")
	for k in c.slice(0, 18):
		print("@@N  %7.3f ms | %s" % [float(suma[k]) / fot.size(), String(k).replace("res://", "")])
	if n_l > 0:
		var c2: Array = lento.keys()
		c2.sort_custom(func(x, y): return float(lento[x]) > float(lento[y]))
		print("@@SCRIPTS en los %d fotogramas lentos (media):" % n_l)
		for k in c2.slice(0, 10):
			print("@@L  %7.2f ms | %s" % [float(lento[k]) / n_l, String(k).replace("res://", "")])


func _informe_scripts(_n: int) -> void:
	var cuenta: Dictionary = {}
	for nodo in _medidos:
		var r: String = String(_medidos[nodo][0])
		cuenta[r] = int(cuenta.get(r, 0)) + 1
	print("@@COPIAS con proceso: %s" % str(cuenta))


func _tomar_control() -> void:
	var pila: Array = [root]
	var nuevos: int = 0
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		pila.append_array(n.get_children())
		var sc: Script = n.get_script() as Script
		if sc == null or _medidos.has(n):
			continue
		var p: bool = n.is_processing() and n.has_method("_process")
		var f: bool = n.is_physics_processing() and n.has_method("_physics_process")
		if not p and not f:
			continue
		_medidos[n] = [sc.resource_path, p, f]
		n.set_process(false)
		n.set_physics_process(false)
		nuevos += 1
	if not _conectado:
		_conectado = true
		process_frame.connect(_tic.bind(false))
		physics_frame.connect(_tic.bind(true))


func _tic(fisica: bool) -> void:
	var dt: float = root.get_physics_process_delta_time() if fisica else root.get_process_delta_time()
	for nodo in _medidos.keys():
		var e: Array = _medidos[nodo]
		if not is_instance_valid(nodo):
			_medidos.erase(nodo)
			continue
		if not e[2 if fisica else 1]:
			continue
		var nd: Node = nodo
		if not nd.is_inside_tree() or not nd.can_process():
			continue
		if fisica and nd.is_physics_processing():
			nd.set_physics_process(false)
		elif not fisica and nd.is_processing():
			nd.set_process(false)
		var t0: int = Time.get_ticks_usec()
		nd.call("_physics_process" if fisica else "_process", dt)
		if _midiendo:
			var clave: String = String(e[0]) + (" (física)" if fisica else "")
			_fot_actual[clave] = int(_fot_actual.get(clave, 0)) + Time.get_ticks_usec() - t0
