extends SceneTree
## 20/12/2026: DESGLOSE de los dos tirones del combate del Xigantón (TerrafinaC). CON VENTANA, sin vsync.
##   godot --path . --resolution 1600x900 --script res://herramientas/perfil_combate_xiganton_desglose.gd -- [lanzamientos=8] [segundos_ataque=25]
##
## Cada fotograma se parte en tramos:
##   fis_scripts  `_physics_process` de los scripts (los llama la herramienta, uno a uno)
##   fis_motor    el resto del paso de física (cuerpos, áreas, animaciones en modo física)
##   scripts      `_process` de los scripts
##   anim         AnimationPlayer/AnimationTree avanzados a mano (modo MANUAL) por la herramienta, por dueño
##   esqueleto    Skeleton3D.force_update_all_bone_transforms() de cada dueño, justo después de su animación
##   motor        el resto del procesado de nodos (partículas, nodos del motor sin script…)
##   post         desde el último nodo hasta que empieza el render: temporizadores, tweens, call_deferred, borrados
##   render       RenderingServer frame_pre_draw → frame_post_draw (CPU del render, incluida la espera a la GPU)
##   resto        hasta el siguiente fotograma
## Parte 1 · LANZAR: la jugadora fuera del alcance del jefe, lanza como al jugar: entra a apuntar (cast_page), espera 0,4 s, suelta con el conjuro
##   (_salir_modo + lanzar_ahora con conjuro). Por lanzamiento: ms de cada llamada y el peor fotograma del 1,5 s siguiente, desglosado.
## Parte 2 · ATAQUE: la jugadora al alcance del puño, quieta e inmortal. Media de cada tramo con el jefe atacando y sin atacar, y los fotogramas lentos.
const ESCENA: String = "res://escenas/TerrafinaC.tscn"
const BOCA := Vector2i(68, 8)
const DENTRO := Vector2i(73, 9)
const CERCA := Vector2i(76, 6)
const LENTO_MS: float = 20.0
const TRAMOS: Array = ["fis_scripts", "fis_motor", "scripts", "anim", "esqueleto", "motor", "post", "render", "resto"]

var _jug: Node3D = null
var _jefe: Node3D = null
var _lanzador: Node = null
var _vp: RID

var _scripts: Dictionary = {}            ## nodo -> [ruta, proc, fis]
var _mixers: Array = []                  ## [mixer, dueño, fisica, esqueletos]
var _midiendo: bool = false
var _filas: Array = []
var _por_dueno: Dictionary = {}          ## dueño -> ms acumulados de anim + esqueleto en el tramo actual
var _por_script: Dictionary = {}
var _t_pf: int = 0
var _t_nodos_ini: int = 0
var _t_nodos_fin: int = 0
var _t_pre: int = 0
var _t_post: int = 0
var _pipes_prev: int = 0
var _etiqueta: String = ""


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var n_lanz: int = int(a[0]) if a.size() > 0 else 8
	var seg_ataque: float = float(a[1]) if a.size() > 1 else 25.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	change_scene_to_file(ESCENA)
	for i in 120:
		await process_frame
	_lanzador = get_first_node_in_group("spellcaster")
	_jug = _lanzador.get("jugador") as Node3D
	_vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	_poner(BOCA)
	await _esperar(3.0)
	_poner(DENTRO)
	await _esperar(9.0)
	for e in get_nodes_in_group("combate3d"):
		if e.get("_jefe_elem") != null:
			_jefe = e
	_montar_sondas()
	_tomar_scripts()
	_tomar_mixers()
	for n in _todos():
		if n is Timer:
			_envolver_timer(n)
	print("@@MONTADO scripts=%d animaciones=%d (%s)" % [_scripts.size(), _mixers.size(), str(_mixers.map(func(m): return "%s:%s%s" % [m[1], (m[0] as Node).get_class(), "(física)" if m[2] else ""]))])
	if not "sin_golpe" in a:
		await _parte_golpe()
	if "vapor" in a:
		await _parte_vapor()
	if "jefe_a_mano" in a:
		await _parte_jefe_a_mano()
	if seg_ataque > 0.0:
		await _parte_ataque(seg_ataque)
	if n_lanz > 0:
		await _parte_lanzar(n_lanz)
	print("@@FIN")
	quit()


# ---------------------------------------------------------------------------------------------------------------------
#  Montaje
# ---------------------------------------------------------------------------------------------------------------------

func _sonda(prioridad: int, fisica: bool, cb: Callable) -> void:
	var s := GDScript.new()
	s.source_code = "extends Node\nvar cb: Callable\nfunc _process(_d):\n\tif not %s: cb.call()\nfunc _physics_process(_d):\n\tif %s: cb.call()\n" % ["true" if fisica else "false", "true" if fisica else "false"]
	s.reload()
	var n := Node.new()
	n.set_script(s)
	n.set("cb", cb)
	n.process_priority = prioridad
	n.process_physics_priority = prioridad
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	n.name = "SondaPerfil%d%s" % [prioridad, "F" if fisica else "P"]
	root.add_child(n)


func _montar_sondas() -> void:
	physics_frame.connect(_al_fisica)                       # antes de los nodos de física
	node_added.connect(_al_nacer)
	node_removed.connect(_al_morir)
	process_frame.connect(_al_proceso)                      # antes de los nodos de process: aquí se llaman scripts y animaciones
	_sonda(-(1 << 30), false, func(): _t_nodos_ini = Time.get_ticks_usec())
	_sonda(1 << 30, false, func(): _t_nodos_fin = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func(): _t_pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func(): _t_post = Time.get_ticks_usec())


func _hereda(n: Node, fin: String) -> bool:
	var s: Script = n.get_script() as Script
	while s != null:
		if s.resource_path.ends_with(fin):
			return true
		s = s.get_base_script()
	return false


func _dueno(n: Node) -> String:
	var p: Node = n
	while p != null and p != root:
		if p == _jefe:
			return "jefe"
		if p == _jug:
			return "jugadora"
		if p.is_in_group("combate3d"):
			return "enemigo:" + String(p.name)
		p = p.get_parent()
	return "otro:" + String(n.get_parent().name) if n.get_parent() else "otro"


func _todos() -> Array:
	var r: Array = []
	var pila: Array = [root]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		pila.append_array(n.get_children(true))
		r.append(n)
	return r


func _tomar_scripts() -> void:
	for n in _todos():
		var sc: Script = (n as Node).get_script() as Script
		if sc == null or _scripts.has(n) or String(n.name).begins_with("SondaPerfil"):
			continue
		var p: bool = n.is_processing() and n.has_method("_process")
		var f: bool = n.is_physics_processing() and n.has_method("_physics_process")
		if not p and not f:
			continue
		_scripts[n] = [sc.resource_path.get_file(), p, f]
		n.set_process(false)
		n.set_physics_process(false)


func _tomar_mixers() -> void:
	for n in _todos():
		if not (n is AnimationMixer):
			continue
		var m: AnimationMixer = n
		if not m.active or m.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:
			continue
		var fisica: bool = m.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		var esq: Array = []
		var raiz: Node = m.get_node_or_null(m.root_node)
		if raiz != null:
			for k in raiz.find_children("*", "Skeleton3D", true, false):
				esq.append(k)
		m.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_mixers.append([m, _dueno(m), fisica, esq])


# ---------------------------------------------------------------------------------------------------------------------
#  Cada fotograma
# ---------------------------------------------------------------------------------------------------------------------

## Línea de tiempo: t_pf(N) → _al_proceso(N) → [nodos N] → post N → render N → resto → física N+1 → t_pf(N+1) → _al_proceso(N+1) → aquí se cierra la
## fila del intervalo [t_pf(N), t_pf(N+1)]: process N (guardado en _proc_prev) + nodos/post/render N (sondas aún sin pisar) + física N+1 (_fis_cur).
var _proc_d: Dictionary = {}
var _proc_prev: Dictionary = {}
var _fis_d: Dictionary = {}
var _fis_cur: Dictionary = {}
var _t_pf_prev: int = 0
var _pendientes: Array = []            ## nodos con script recién nacidos: se cronometran en cuanto estén listos
var _por_timer: Dictionary = {}         ## "script:método" -> µs acumulados (en _midiendo)
var _timer_fot: Dictionary = {}         ## lo de este fotograma
var _nacen: Dictionary = {}             ## clase -> cuántos nodos han entrado al árbol desde el último process
var _mueren: Dictionary = {}


func _al_nacer(n: Node) -> void:
	if n.get_script() != null:
		_pendientes.append(n)
	if n is Timer:
		_envolver_timer.call_deferred(n)
	var c: String = n.get_class()
	_nacen[c] = int(_nacen.get(c, 0)) + 1
	var p: Node = n.get_parent()
	var quien: String = "?"
	while p != null and p != root:
		if p.get_script() != null:
			quien = (p.get_script() as Script).resource_path.get_file() + "/" + String(p.name).left(18)
			break
		p = p.get_parent()
	_nacen["  de " + quien] = int(_nacen.get("  de " + quien, 0)) + 1


func _al_morir(n: Node) -> void:
	var c: String = n.get_class()
	_mueren[c] = int(_mueren.get(c, 0)) + 1


func _al_fisica() -> void:
	var t0: int = Time.get_ticks_usec()
	if not _fis_d.has("ini"):
		_fis_d["ini"] = t0
	var dt: float = root.get_physics_process_delta_time()
	var s_scr: int = 0
	for n in _scripts.keys():
		var e: Array = _scripts[n]
		if not is_instance_valid(n):
			_scripts.erase(n)
			continue
		if not e[2] or not (n as Node).is_inside_tree() or not (n as Node).can_process():
			continue
		if (n as Node).is_physics_processing():
			(n as Node).set_physics_process(false)
		var t: int = Time.get_ticks_usec()
		n.call("_physics_process", dt)
		var d: int = Time.get_ticks_usec() - t
		s_scr += d
		if _midiendo:
			_por_script[e[0] + " (física)"] = int(_por_script.get(e[0] + " (física)", 0)) + d
		if d > 1500:
			_fis_d["top"] = _fis_d.get("top", []) + ["%s(física) %.1f" % [e[0], d / 1000.0]]
	var s_anim: int = 0
	var s_esq: int = 0
	for m in _mixers:
		if m[2]:
			var r: Vector2i = _avanzar(m, dt)
			s_anim += r.x
			s_esq += r.y
	_fis_d["scr"] = float(_fis_d.get("scr", 0.0)) + s_scr / 1000.0
	_fis_d["anim"] = float(_fis_d.get("anim", 0.0)) + s_anim / 1000.0
	_fis_d["esq"] = float(_fis_d.get("esq", 0.0)) + s_esq / 1000.0
	_fis_d["herr"] = float(_fis_d.get("herr", 0.0)) + (Time.get_ticks_usec() - t0) / 1000.0
	_fis_d["pasos"] = int(_fis_d.get("pasos", 0)) + 1


func _avanzar(m: Array, dt: float) -> Vector2i:
	var mx: AnimationMixer = m[0]
	if not is_instance_valid(mx) or not mx.is_inside_tree() or not mx.can_process():
		return Vector2i.ZERO
	var t: int = Time.get_ticks_usec()
	mx.advance(dt)
	var t2: int = Time.get_ticks_usec()
	for k in m[3]:
		if is_instance_valid(k):
			(k as Skeleton3D).force_update_all_bone_transforms()
	var t3: int = Time.get_ticks_usec()
	if _midiendo:
		_por_dueno[m[1]] = float(_por_dueno.get(m[1], 0.0)) + float(t3 - t) / 1000.0
	return Vector2i(t2 - t, t3 - t2)


func _al_proceso() -> void:
	_t_pf_prev = _t_pf
	_t_pf = Time.get_ticks_usec()
	if not _pendientes.is_empty():
		var quedan: Array = []
		for n in _pendientes:
			if not is_instance_valid(n) or _scripts.has(n):
				continue
			if not (n as Node).is_node_ready():
				quedan.append(n)
				continue
			var p2: bool = n.is_processing() and n.has_method("_process")
			var f2: bool = n.is_physics_processing() and n.has_method("_physics_process")
			if p2 or f2:
				_scripts[n] = [((n as Node).get_script() as Script).resource_path.get_file(), p2, f2]
				n.set_process(false)
				n.set_physics_process(false)
		_pendientes = quedan
	_proc_prev = _proc_d
	_proc_prev["timers"] = _timer_fot
	_timer_fot = {}
	_fis_cur = _fis_d
	_nacen = {}
	_mueren = {}
	_fis_d = {}
	var dt: float = root.get_process_delta_time()
	var top: Array = []
	var s_scr: int = 0
	for n in _scripts.keys():
		var e: Array = _scripts[n]
		if not is_instance_valid(n):
			_scripts.erase(n)
			continue
		if not e[1] or not (n as Node).is_inside_tree() or not (n as Node).can_process():
			continue
		if (n as Node).is_processing():
			(n as Node).set_process(false)
		var t: int = Time.get_ticks_usec()
		n.call("_process", dt)
		var d: int = Time.get_ticks_usec() - t
		s_scr += d
		if _midiendo:
			_por_script[e[0]] = int(_por_script.get(e[0], 0)) + d
		if d > 1500:
			top.append("%s %.1f" % [e[0], d / 1000.0])
	var s_anim: int = 0
	var s_esq: int = 0
	for m in _mixers:
		if not m[2]:
			var r: Vector2i = _avanzar(m, dt)
			s_anim += r.x
			s_esq += r.y
	_proc_d = {"top": top, "nacen": _nacen, "mueren": _mueren, "scr": s_scr / 1000.0, "anim": s_anim / 1000.0, "esq": s_esq / 1000.0, "herr": (Time.get_ticks_usec() - _t_pf) / 1000.0}


func _pipes() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))


func _fotograma() -> Dictionary:
	await process_frame
	var P: Dictionary = _proc_prev
	var F: Dictionary = _fis_cur
	var r: Dictionary = {}
	var total: float = float(_t_pf - _t_pf_prev) / 1000.0
	r["total"] = total
	r["scripts"] = float(P.get("scr", 0.0))
	r["motor"] = maxf(float(_t_nodos_fin - _t_nodos_ini) / 1000.0, 0.0)
	r["post"] = maxf(float(_t_pre - _t_nodos_fin) / 1000.0, 0.0)
	r["render"] = maxf(float(_t_post - _t_pre) / 1000.0, 0.0)
	var fis_total: float = float(_t_pf - int(F["ini"])) / 1000.0 if F.has("ini") else 0.0
	r["fis_scripts"] = float(F.get("scr", 0.0))
	r["fis_motor"] = maxf(fis_total - float(F.get("herr", 0.0)), 0.0)
	r["anim"] = float(P.get("anim", 0.0)) + float(F.get("anim", 0.0))
	r["esqueleto"] = float(P.get("esq", 0.0)) + float(F.get("esq", 0.0))
	r["pasos"] = int(F.get("pasos", 0))
	var herr_p: float = float(P.get("herr", 0.0))
	r["resto"] = maxf(total - herr_p - r["motor"] - r["post"] - r["render"] - fis_total, 0.0)
	r["gpu"] = RenderingServer.viewport_get_measured_render_time_gpu(_vp)
	var pp: int = _pipes()
	r["pipes"] = pp - _pipes_prev
	_pipes_prev = pp
	r["ataque"] = float(_jefe.get("_ataque")) if _jefe != null and is_instance_valid(_jefe) else 0.0
	r["etiqueta"] = _etiqueta
	_etiqueta = ""
	r["top"] = P.get("top", []) + F.get("top", [])
	var tm: Dictionary = P.get("timers", {})
	for k in tm:
		if int(tm[k]) > 1000:
			r["top"].append("%s %.1f" % [k, int(tm[k]) / 1000.0])
	r["nacen"] = P.get("nacen", {})        # entraron entre el process anterior y el de N (lo que nace en los nodos de N-1 y en el post/render)
	r["mueren"] = P.get("mueren", {})
	return r


func _txt(r: Dictionary) -> String:
	var s: String = "%6.1f ms =" % float(r["total"])
	for k in TRAMOS:
		var v: float = float(r.get(k, 0.0))
		if v >= 0.3:
			s += " %s %.1f" % [k, v]
	s += " · GPU %.1f · pasos %d" % [float(r.get("gpu", 0.0)), int(r.get("pasos", 0))]
	if int(r.get("pipes", 0)) > 0:
		s += " · shaders compilados %d" % int(r["pipes"])
	if String(r.get("etiqueta", "")) != "":
		s += " · " + String(r["etiqueta"])
	if not (r.get("top", []) as Array).is_empty():
		s += " · scripts>1,5 ms " + str(r["top"])
	if not (r.get("nacen", {}) as Dictionary).is_empty():
		var cl: Dictionary = {}
		var pa: Dictionary = {}
		for k in r["nacen"]:
			if String(k).begins_with("  de "):
				pa[String(k).substr(5)] = r["nacen"][k]
			else:
				cl[k] = r["nacen"][k]
		s += " · nacen " + _resumen_clases(cl) + " bajo " + _resumen_clases(pa)
	if not (r.get("mueren", {}) as Dictionary).is_empty():
		s += " · mueren " + _resumen_clases(r["mueren"])
	return s


func _resumen_clases(d: Dictionary) -> String:
	var k: Array = d.keys()
	k.sort_custom(func(x, y): return int(d[x]) > int(d[y]))
	var t: int = 0
	for x in k:
		t += int(d[x])
	return "%d (%s)" % [t, ", ".join(k.slice(0, 5).map(func(x): return "%s %d" % [x, int(d[x])]))]


func _poner(c: Vector2i) -> void:
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var pj: Node3D = _jug.get("pj") as Node3D
	if pj != null:
		pj.position = p
	_jug.position = p


func _esperar(s: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		_jug.set("vida", 100.0)
		await process_frame


func _medir(s: float) -> Array:
	var r: Array = []
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		_jug.set("vida", 100.0)
		r.append(await _fotograma())
	return r


func _media(filas: Array) -> String:
	if filas.is_empty():
		return "(sin fotogramas)"
	var s: String = "%d fot, total %.2f ms =" % [filas.size(), filas.map(func(f): return float(f["total"])).reduce(func(a, b): return a + b, 0.0) / filas.size()]
	for k in TRAMOS:
		var v: float = filas.map(func(f): return float(f.get(k, 0.0))).reduce(func(a, b): return a + b, 0.0) / filas.size()
		s += " %s %.2f" % [k, v]
	s += " · GPU %.2f" % (filas.map(func(f): return float(f.get("gpu", 0.0))).reduce(func(a, b): return a + b, 0.0) / filas.size())
	return s


func _ordenados(d: Dictionary, div: float, n: int) -> String:
	var k: Array = d.keys()
	k.sort_custom(func(x, y): return float(d[x]) > float(d[y]))
	var s: Array = []
	for x in k.slice(0, n):
		s.append("%s %.2f" % [x, float(d[x]) / div])
	return ", ".join(s)


# ---------------------------------------------------------------------------------------------------------------------
#  Parte 1 · lanzar
# ---------------------------------------------------------------------------------------------------------------------

func _parte_lanzar(n: int) -> void:
	_poner(DENTRO)
	await _medir(2.0)
	var hechizos: Array = [["fuego", "flecha"], ["fuego", ""]]
	var peores: Array = []
	for i in n:
		var h: Array = hechizos[i % hechizos.size()]
		if _lanzador.get("tinta") != null:
			_lanzador.get("tinta").call("rellenar")
		_lanzador.call("select_page", 0)
		_lanzador.call("clear_sequence")
		_lanzador.call("place_element", h[0])
		if h[1] != "":
			_lanzador.call("place_sigil", h[1])
		var cd: Variant = _lanzador.get("cooldown_left")
		cd[0] = 0.0
		_lanzador.set("cooldown_left", cd)
		await _medir(0.3)
		var u: int = Time.get_ticks_usec()
		_lanzador.call("cast_page", 0)
		var ms_apuntar: float = (Time.get_ticks_usec() - u) / 1000.0
		_etiqueta = "entra a apuntar (%.1f ms)" % ms_apuntar
		var f_apuntar: Array = await _medir(0.4)
		var datos: Dictionary = _lanzador.get("_preparado")
		if datos.is_empty():
			print("@@L%d %s+%s: no entró a apuntar" % [i + 1, h[0], h[1]])
			await _medir(1.0)
			continue
		var jefe_p: Vector3 = _jefe.global_position if _jefe else _jug.position + Vector3.FORWARD
		var dir: Vector3 = jefe_p - _jug.position
		dir.y = 0.0
		u = Time.get_ticks_usec()
		_lanzador.call("_salir_modo", true)
		var ms_salir: float = (Time.get_ticks_usec() - u) / 1000.0
		_lanzador.set("_preparado", {})
		u = Time.get_ticks_usec()
		var _ok: bool = bool(_lanzador.call("lanzar_ahora", datos, _jug.position, dir.normalized(), true))
		var ms_lanzar: float = (Time.get_ticks_usec() - u) / 1000.0
		_etiqueta = "suelta (salir %.1f + lanzar_ahora %.1f ms)" % [ms_salir, ms_lanzar]
		var f_vuelo: Array = await _medir(1.5)
		print("@@L%d %s+%s · llamadas: apuntar %.1f · salir %.1f · lanzar_ahora %.1f ms" % [i + 1, h[0], h[1] if h[1] != "" else "(solo)", ms_apuntar, ms_salir, ms_lanzar])
		var todos: Array = f_apuntar + f_vuelo
		var t_acum: float = 0.0
		for f in todos:
			if float(f["total"]) >= LENTO_MS:
				print("@@L    a los %.2f s: %s" % [t_acum - 0.4, _txt(f)])
				peores.append(f)
			t_acum += float(f["total"]) / 1000.0
	print("@@LANZAR suma de los fotogramas lentos (>%d ms) de todos los lanzamientos, media por fotograma lento: %s" % [int(LENTO_MS), _media(peores)])


# ---------------------------------------------------------------------------------------------------------------------
#  Parte 2 · ataque del jefe
# ---------------------------------------------------------------------------------------------------------------------

func _parte_ataque(seg: float) -> void:
	_poner(CERCA)
	await _medir(1.0)
	_por_dueno = {}
	_por_script = {}
	_midiendo = true
	var filas: Array = []
	var t0: int = Time.get_ticks_msec()
	var prox: int = 0
	while Time.get_ticks_msec() - t0 < int(seg * 1000.0):
		_jug.set("vida", 100.0)
		if Time.get_ticks_msec() >= prox:
			prox = Time.get_ticks_msec() + 2000
			var je: Variant = _jefe.get("_jefe_elem")
			print("@@I t=%.0fs combate=%s ataque=%.2f fase=%s modo=%s dist=%.1f vida_jefe=%s" % [(Time.get_ticks_msec() - t0) / 1000.0, str(_jefe.get("estado")), float(_jefe.get("_ataque")), str(je.get("fase")) if je else "-", str(je.get("estado")) if je else "-", _jefe.global_position.distance_to(_jug.global_position), str(_jefe.get("health"))])
		filas.append(await _fotograma())
	_midiendo = false
	var at: Array = filas.filter(func(f): return float(f["ataque"]) > 0.0)
	var no: Array = filas.filter(func(f): return float(f["ataque"]) <= 0.0)
	var lentos: Array = filas.filter(func(f): return float(f["total"]) >= LENTO_MS)
	print("@@ATAQUE jefe atacando: " + _media(at))
	print("@@ATAQUE sin atacar:    " + _media(no))
	print("@@ATAQUE lentos (>%d ms): %s" % [int(LENTO_MS), _media(lentos)])
	print("@@ATAQUE lentos con el jefe atacando: %d de %d · sin atacar: %d de %d" % [lentos.filter(func(f): return float(f["ataque"]) > 0.0).size(), at.size(), lentos.filter(func(f): return float(f["ataque"]) <= 0.0).size(), no.size()])
	print("@@ATAQUE animación+esqueleto por dueño, ms por fotograma: " + _ordenados(_por_dueno, filas.size(), 10))
	var ps: Dictionary = {}
	for k in _por_script:
		ps[k] = float(_por_script[k]) / 1000.0
	print("@@ATAQUE scripts, ms por fotograma: " + _ordenados(ps, filas.size(), 10))
	lentos.sort_custom(func(x, y): return float(x["total"]) > float(y["total"]))
	for f in lentos.slice(0, 20):
		print("@@A   %s · ataque %.2f" % [_txt(f), float(f["ataque"])])


# ---------------------------------------------------------------------------------------------------------------------
#  Parte 0 · un golpe a la jugadora, sin jefe de por medio (lo que el puño del jefe dispara al acertar)
# ---------------------------------------------------------------------------------------------------------------------

func _parte_golpe() -> void:
	_poner(BOCA)
	await _medir(2.0)
	for i in 3:
		_jug.set("vida", 100.0)
		_jug.set("_t_inv", 0.0)
		var desde: Vector3 = _jug.position + Vector3(2.0, 0.0, 0.0)
		var u: int = Time.get_ticks_usec()
		_jug.call("recibir_dano", 30.0, desde)
		var ms: float = (Time.get_ticks_usec() - u) / 1000.0
		_etiqueta = "golpe a la jugadora (recibir_dano %.1f ms)" % ms
		var f: Array = await _medir(1.5)
		print("@@G%d recibir_dano(30): %.1f ms en la llamada" % [i + 1, ms])
		var t_acum: float = 0.0
		for x in f:
			if float(x["total"]) >= LENTO_MS:
				print("@@G    a los %.2f s: %s" % [t_acum, _txt(x)])
			t_acum += float(x["total"]) / 1000.0
		await _medir(1.0)


# ---------------------------------------------------------------------------------------------------------------------
#  Parte E · los ataques del jefe provocados a mano (sin esperar a su IA): raíces, enredaderas (con sus tirantes) y quemarlas
# ---------------------------------------------------------------------------------------------------------------------

func _accion(nombre: String, c: Callable, seg: float = 2.5) -> void:
	_midiendo = true
	_por_script = {}
	var u: int = Time.get_ticks_usec()
	c.call()
	var ms: float = (Time.get_ticks_usec() - u) / 1000.0
	_etiqueta = "%s (%.1f ms en la llamada)" % [nombre, ms]
	var f: Array = await _medir(seg)
	_midiendo = false
	var lentos: Array = f.filter(func(x): return float(x["total"]) >= LENTO_MS)
	if not _por_timer.is_empty():
		var tt: Dictionary = {}
		for k in _por_timer:
			tt[k] = float(_por_timer[k]) / 1000.0
		print("@@T %s · temporizadores, ms por fotograma: %s" % [nombre, _ordenados(tt, f.size(), 6)])
	_por_timer = {}
	if not _por_script.is_empty():
		var ps: Dictionary = {}
		for k in _por_script:
			ps[k] = float(_por_script[k]) / 1000.0
		print("@@S %s · scripts, ms por fotograma: %s" % [nombre, _ordenados(ps, f.size(), 6)])
	var peor: float = 0.0
	for x in f:
		peor = maxf(peor, float(x["total"]))
	print("@@E %s · llamada %.1f ms · %d fotogramas lentos de %d · peor %.1f ms · media %.1f ms" % [nombre, ms, lentos.size(), f.size(), peor, f.map(func(x): return float(x["total"])).reduce(func(a2, b2): return a2 + b2, 0.0) / maxf(f.size(), 1.0)])
	var t_acum: float = 0.0
	for x in f:
		if float(x["total"]) >= LENTO_MS:
			print("@@E    a los %.2f s: %s" % [t_acum, _txt(x)])
		t_acum += float(x["total"]) / 1000.0


func _vides() -> Array:
	var v: Variant = _jefe.get("_vides")
	return (v as Array).filter(func(x): return is_instance_valid(x)) if v is Array else []


func _parte_jefe_a_mano() -> void:
	_poner(DENTRO)
	await _medir(2.0)
	await _accion("raíces 1", func(): _jefe.call("_lanzar_raices"))
	await _accion("raíces 2", func(): _jefe.call("_lanzar_raices"))
	await _accion("enredaderas 1", func(): _jefe.call("_brotar_enredaderas"), 4.0)
	print("@@E   enredaderas vivas %d · tirantes %d" % [_vides().size(), int(_jefe.call("n_tirantes"))])
	await _accion("quemar enredaderas 1", func(): for v in _vides(): (v as Enredadera3D).quemar(), 2.4)
	await _censo_y_ab()
	await _medir(2.0)
	for r in range(2, 5):
		await _accion("enredaderas %d" % r, func(): _jefe.call("_brotar_enredaderas"), 3.0)
		print("@@E   enredaderas vivas %d · tirantes %d" % [_vides().size(), int(_jefe.call("n_tirantes"))])
		await _accion("quemar enredaderas %d" % r, func(): for v in _vides(): (v as Enredadera3D).quemar(), 6.0)
		await _medir(1.0)


## Con las enredaderas ardiendo: qué nodos SIN script procesan (internal process) por clase, y A/B apagando cada clase 0,4 s.
func _censo_y_ab() -> void:
	var por_clase: Dictionary = {}
	var nodos: Dictionary = {}
	var detalle: Dictionary = {}
	for n in _todos():
		var nd: Node = n
		if nd.get_script() != null:
			continue
		if not (nd.is_processing_internal() or nd.is_physics_processing_internal()):
			continue
		var c: String = nd.get_class()
		por_clase[c] = int(por_clase.get(c, 0)) + 1
		if not nodos.has(c):
			nodos[c] = []
		nodos[c].append(nd)
		if nd is CPUParticles3D:
			detalle["cpu_part_amount"] = int(detalle.get("cpu_part_amount", 0)) + (nd as CPUParticles3D).amount
			detalle["cpu_part_emitiendo"] = int(detalle.get("cpu_part_emitiendo", 0)) + (1 if (nd as CPUParticles3D).emitting else 0)
	print("@@C nodos sin script que procesan, por clase: %s · %s" % [str(por_clase), str(detalle)])
	var padres: Dictionary = {}
	for c in nodos:
		for nd in nodos[c]:
			var p: Node = (nd as Node).get_parent()
			var quien: String = "?"
			while p != null and p != root:
				if p.get_script() != null:
					quien = (p.get_script() as Script).resource_path.get_file()
					break
				p = p.get_parent()
			var k: String = c + " bajo " + quien
			padres[k] = int(padres.get(k, 0)) + 1
	print("@@C   por dueño: %s" % str(padres))
	var base: Array = await _medir(0.4)
	print("@@C   base: motor %.2f ms · total %.2f ms" % [_m(base, "motor"), _m(base, "total")])
	for c in nodos:
		var lista: Array = nodos[c].filter(func(x): return is_instance_valid(x))
		for nd in lista:
			(nd as Node).process_mode = Node.PROCESS_MODE_DISABLED
		var f: Array = await _medir(0.4)
		for nd in lista:
			if is_instance_valid(nd):
				(nd as Node).process_mode = Node.PROCESS_MODE_INHERIT
		print("@@C   sin %-22s (%3d): motor %.2f ms · total %.2f ms" % [c, lista.size(), _m(f, "motor"), _m(f, "total")])


func _m(f: Array, k: String) -> float:
	return f.map(func(x): return float(x.get(k, 0.0))).reduce(func(a2, b2): return a2 + b2, 0.0) / maxf(f.size(), 1.0)


## Cambia cada conexión de `timeout` del Timer por una que cronometra la llamada original (con sus argumentos ligados).
func _envolver_timer(t: Timer) -> void:
	if not is_instance_valid(t) or t.has_meta("perfil_envuelto"):
		return
	t.set_meta("perfil_envuelto", true)
	for c in t.timeout.get_connections():
		var cb: Callable = c["callable"]
		var obj: Object = cb.get_object()
		var nombre: String = "%s:%s (Timer %.2fs)" % [((obj.get_script() as Script).resource_path.get_file() if obj != null and obj.get_script() != null else str(obj)), cb.get_method(), t.wait_time]
		var flags: int = int(c["flags"])
		t.timeout.disconnect(cb)
		t.timeout.connect(func():
			var u: int = Time.get_ticks_usec()
			if cb.is_valid():
				cb.call()
			var d: int = Time.get_ticks_usec() - u
			_timer_fot[nombre] = int(_timer_fot.get(nombre, 0)) + d
			if _midiendo:
				_por_timer[nombre] = int(_por_timer.get(nombre, 0)) + d, flags)


# ---------------------------------------------------------------------------------------------------------------------
#  Parte V · nubes de vapor (mundo/vapor_material_3d.gd): las crea el fuego al dar en agua (reacciones_agua_3d.gd)
# ---------------------------------------------------------------------------------------------------------------------

func _parte_vapor() -> void:
	_poner(DENTRO)
	await _medir(2.0)
	var V: GDScript = load("res://mundo/vapor_material_3d.gd")
	var base: Vector3 = Terreno3D.centro_de(Vector2i(75, 8), Terreno3D.y_pies(Vector2i(75, 8)))
	var nubes: Array = []
	_comprobar_vapor(V, base)
	await _accion("1 nube de vapor", func(): nubes.append(V.crear(Mundo3D.actual, base, 1.0, Terreno3D.agua_sim)), 4.0)
	await _accion("4 nubes de vapor", func():
		for k in 3:
			nubes.append(V.crear(Mundo3D.actual, base + Vector3(2.5 * (k + 1), 0, 0), 1.0, Terreno3D.agua_sim)), 4.0)
	# coste de un tic y de total() por nube, llamados a mano (avanzan el estado)
	var n0: Node = nubes[0]
	if is_instance_valid(n0):
		var c: RefCounted = n0.get("campo")
		var activas: int = 0
		for v in (c.get("concentracion") as PackedFloat32Array):
			if v > 0.000001:
				activas += 1
		var u: int = Time.get_ticks_usec()
		for k in 5:
			c.call("_avanzar", 0.1)
		var tic: float = (Time.get_ticks_usec() - u) / 5000.0
		u = Time.get_ticks_usec()
		for k in 20:
			c.call("total")
		var tot: float = (Time.get_ticks_usec() - u) / 20000.0
		print("@@V una nube (12×12×12 = 1728 celdas, %d con gas): un tic (_avanzar, cada 0,1 s) %.2f ms · total() (cada fotograma) %.3f ms · nubes vivas %d" % [activas, tic, tot, (V.get("vivas") as Array).size()])
	await _accion("las 4 nubes 6 s después", func(): pass, 3.0)
	for n in nubes:
		if is_instance_valid(n):
			(n as Node).queue_free()
	await _accion("sin nubes", func(): pass, 2.0)


## 20/12: el atajo por columnas de _ready bloquea las mismas celdas que el bloqueador celda a celda, y el visual nuevo
## sube los mismos bytes que el original (ruta del original en la variable de entorno VISUAL_ORIGINAL, si se da).
func _comprobar_vapor(V: GDScript, base: Vector3) -> void:
	for desv in [Vector3.ZERO, Vector3(1.7, 0, -2.3), Vector3(-6.0, 0, 3.1)]:
		var a: Node = V.crear(Mundo3D.actual, base + desv, 1.0, Terreno3D.agua_sim)
		var b: Node = V.new()
		b.sim = Terreno3D.agua_sim
		b.cantidad_inicial = 1.0
		b.bloqueador = a.bloqueador
		b.bloqueo_terreno = false
		b.position = a.position
		Mundo3D.actual.add_child(b)
		var ba: PackedByteArray = a.campo.bloqueada
		var bb: PackedByteArray = b.campo.bloqueada
		var bloq: int = 0
		for v in ba:
			bloq += v
		print("@@CHK bloqueo por columnas en %s: %s (%d celdas bloqueadas) · concentración igual %s" % [str(desv), "IGUAL" if ba == bb else "DISTINTO", bloq, str(a.campo.concentracion == b.campo.concentracion)])
		a.free()
		b.free()
	var ruta: String = OS.get_environment("VISUAL_ORIGINAL")
	if ruta != "":
		var VO: GDScript = load(ruta)
		var VN: GDScript = load("res://presentacion/elementos/gas_visual_3d.gd")
		var g: RefCounted = load("res://mundo/campo_gas_3d.gd").new()
		g.configurar(Vector3i(12, 12, 12), 0.35, Vector3(-2.1, -0.3, -2.1))
		g.anadir(Vector3(0, 0.3, 0), 3.0)
		var vo: MeshInstance3D = VO.new()
		var vn: MeshInstance3D = VN.new()
		Mundo3D.actual.add_child(vo)
		Mundo3D.actual.add_child(vn)
		vo.enlazar(g)
		vn.enlazar(g)
		var iguales: bool = true
		for k in 12:
			g.paso(0.1)
			var dt: float = 0.033 * float(k % 4 + 1)
			vo.actualizar(dt)
			vn.actualizar(dt)
			for z in 12:
				if vo.imagenes[z].get_data() != vn.imagenes[z].get_data():
					iguales = false
			if vo.anterior != vn.anterior:
				iguales = false
		var u: int = Time.get_ticks_usec()
		for k in 10:
			g.version += 1
			vo.actualizar(0.1)
		var t_o: float = (Time.get_ticks_usec() - u) / 10000.0
		u = Time.get_ticks_usec()
		for k in 10:
			g.version += 1
			vn.actualizar(0.1)
		var t_n: float = (Time.get_ticks_usec() - u) / 10000.0
		print("@@CHK visual: bytes %s · subir la textura antes %.2f ms, ahora %.2f ms" % ["IGUALES" if iguales else "DISTINTOS", t_o, t_n])
		vo.free()
		vn.free()
