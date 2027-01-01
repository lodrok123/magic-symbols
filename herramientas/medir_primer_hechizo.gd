extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · EL PRIMER HECHIZO FRENTE A LOS SIGUIENTES (propuesta de optimización, punto 1: «compilar todo detrás del velo de carga»).
## CON VENTANA (sin ella no se compilan shaders):
##   godot --path . --resolution 1600x900 -s res://herramientas/medir_primer_hechizo.gd -- [escena=res://escenas/...tscn] [elementos=fuego,agua] [vueltas=3]
## Con el velo ya levantado, por cada vuelta y elemento: ENTRA A APUNTAR (cast_page), sale y LANZA una flecha; mide 0,5 s apuntando y 2 s lanzando
## (vuelo e impacto). De cada tramo saca el peor fotograma (ms de pared y de proceso) y los pipelines compilados. Además apunta los SHADERS que
## aparecen por primera vez en la escena en cada tramo (lo que el precalentado no ha estrenado): ruta del .gdshader o «código:<nodo>».
## Imprime «@@PRIMER …». La 1.ª vuelta es la que importa: lo bien hecho es que se parezca a la 2.ª.

var _t_prev: int = 0
var _pipes_prev: int = 0
var _tramo: Array = []                 ## [ms, proc, pipes] de cada fotograma del tramo
var _vistos: Dictionary = {}           ## clave de shader -> true (los que ya estaban)
var _nuevos_nodos: Array = []


func _pipes_por_tipo() -> Array:
	return [int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))]


var _tipos_prev: Array = [0, 0, 0, 0]
var _tipos_tramo: Array = [0, 0, 0, 0]


func _pipes() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))


static func clave_shader(m: Material, dueno: Node) -> String:
	if m is ShaderMaterial:
		var sh: Shader = (m as ShaderMaterial).shader
		if sh == null:
			return ""
		return sh.resource_path if sh.resource_path != "" else "código:%d" % sh.code.hash()
	if m is StandardMaterial3D or m is ORMMaterial3D:
		return ""                       # los estándar comparten shader por combinación de opciones; no se pueden listar por ruta
	return ""


static func materiales_de(n: Node) -> Array:
	var out: Array = []
	if n is GeometryInstance3D:
		var g: GeometryInstance3D = n
		if g.material_override != null:
			out.append(g.material_override)
		if g.material_overlay != null:
			out.append(g.material_overlay)
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var a: Material = mi.get_surface_override_material(s)
				if a == null:
					a = mi.mesh.surface_get_material(s)
				if a != null:
					out.append(a)
	if n is MultiMeshInstance3D:
		var mm: MultiMeshInstance3D = n
		if mm.multimesh != null and mm.multimesh.mesh != null:
			for s in mm.multimesh.mesh.get_surface_count():
				if mm.multimesh.mesh.surface_get_material(s) != null:
					out.append(mm.multimesh.mesh.surface_get_material(s))
	if n is GPUParticles3D:
		var p: GPUParticles3D = n
		if p.process_material != null:
			out.append(p.process_material)
		for i in p.draw_passes:
			var dm: Mesh = p.get_draw_pass_mesh(i)
			if dm != null:
				for s in dm.get_surface_count():
					if dm.surface_get_material(s) != null:
						out.append(dm.surface_get_material(s))
	return out


func _censo(n: Node, destino: Dictionary) -> void:
	for m in materiales_de(n):
		var k: String = clave_shader(m, n)
		if k != "":
			destino[k] = true
	for h in n.get_children():
		_censo(h, destino)


func _al_entrar(n: Node) -> void:
	_nuevos_nodos.append(weakref(n))


## Shaders de los nodos que han nacido desde la última llamada y no estaban vistos.
func _shaders_nuevos() -> Array:
	var out: Dictionary = {}
	for r in _nuevos_nodos:
		var n: Node = (r as WeakRef).get_ref() as Node
		if n == null or not is_instance_valid(n):
			continue
		for m in materiales_de(n):
			var k: String = clave_shader(m, n)
			if k != "" and not _vistos.has(k):
				out[k] = true
	_nuevos_nodos.clear()
	for k in out:
		_vistos[k] = true
	return out.keys()


func _medir_s(segundos: float) -> void:
	var fin: int = Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < fin:
		await process_frame
		var t: int = Time.get_ticks_usec()
		var pp: int = _pipes()
		var ms_f: float = float(t - _t_prev) / 1000.0
		_tramo.append([ms_f, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, pp - _pipes_prev])
		if _contar_tras > 0:
			_contar_tras -= 1
			print("@@PRIMER   … y el fotograma siguiente (%.0f ms): render %.1f · proceso %.1f · física %.1f · GPU %.1f" % [ms_f, _render_ms,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())])
		if ms_f > 500.0:
			_contar_tras = 2
			print("@@PRIMER   [%.1f s desde la carga] fotograma de %.0f ms: render" % [float(Time.get_ticks_msec() - _ms_carga) / 1000.0] + "" if false else "@@PRIMER   [%.1f s tras cargar]" % (float(Time.get_ticks_msec() - _ms_carga) / 1000.0))
			print("@@PRIMER   fotograma de %.0f ms: render (pre→post draw) %.1f ms · proceso %.1f · física %.1f · GPU %.1f · objetos %d · VRAM %.0f MB" % [ms_f, _render_ms,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()), int(Performance.get_monitor(Performance.OBJECT_COUNT)),
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		_t_prev = t
		_pipes_prev = pp
		_shaders_tramo.append_array(_shaders_nuevos())
		var tp: Array = _pipes_por_tipo()
		for i in 4:
			_tipos_tramo[i] += int(tp[i]) - int(_tipos_prev[i])
		_tipos_prev = tp


var _shaders_tramo: Array = []
var _t_pre: int = 0
var _t_post: int = 0
var _render_ms: float = 0.0       ## de frame_pre_draw a frame_post_draw del último fotograma
var _t_antes_render: int = 0
var _contar_tras: int = 0
var _ms_carga: int = 0


func _al_pre() -> void:
	_t_pre = Time.get_ticks_usec()


func _al_post() -> void:
	_t_post = Time.get_ticks_usec()
	_render_ms = float(_t_post - _t_pre) / 1000.0


func _al_terminar(causa: String, pos: Vector3, _normal: Vector3, material: String) -> void:
	print("@@PRIMER   el hechizo termina: %s en %s (casilla %s), material «%s»" % [causa, str(pos.snapped(Vector3(0.01, 0.01, 0.01))), str(Terreno3D.celda_de(pos)), material])


var _sin_terminado: String = ""     ## «sin_terminado=texto»: desconecta de `terminado` los oyentes cuyo objeto o método contenga el texto («todos» = todos); para buscar quién tarda

func _al_nodo_lanzador(n: Node) -> void:
	if n is HechizoVivo and _sin_terminado != "":
		_desconectar.call_deferred(n)
	if n is HechizoVivo and not (n as HechizoVivo).terminado.is_connected(_al_terminar):
		(n as HechizoVivo).terminado.connect(_al_terminar)


func _desconectar(n: Node) -> void:
	if n is HechizoVivo and _sin_terminado != "":
		for c in (n as HechizoVivo).terminado.get_connections():
			var cb: Callable = c["callable"]
			var rotulo: String = "%s::%s" % [str(cb.get_object()), cb.get_method()]
			if cb.get_method() == "_al_terminar" and cb.get_object() == self:
				continue
			if _sin_terminado == "todos" or rotulo.contains(_sin_terminado):
				print("@@PRIMER desconecto de terminado: ", rotulo)
				(n as HechizoVivo).terminado.disconnect(cb)
			else:
				print("@@PRIMER oyente de terminado que se queda: ", rotulo)
	if n is HechizoVivo and not (n as HechizoVivo).terminado.is_connected(_al_terminar):
		(n as HechizoVivo).terminado.connect(_al_terminar)


func _resumen(nombre: String) -> Dictionary:
	var peor: float = 0.0
	var proc: float = 0.0
	var pipes: int = 0
	var lentos: int = 0
	for f in _tramo:
		peor = maxf(peor, float(f[0]))
		proc = maxf(proc, float(f[1]))
		pipes += int(f[2])
		if float(f[0]) > 25.0:
			lentos += 1
	var r: Dictionary = {"tramo": nombre, "peor_ms": snappedf(peor, 0.1), "peor_proc_ms": snappedf(proc, 0.1), "pipelines": pipes, "lentos_25ms": lentos,
		"shaders_nuevos": _shaders_tramo.duplicate(), "dibujo_superficie_especializacion_malla": _tipos_tramo.duplicate()}
	print("@@PRIMER %-22s peor %6.1f ms · proceso %6.1f ms · pipelines %3d (dibujo %d, superficie %d, especialización %d, malla %d) · fotogramas >25 ms %d · shaders nuevos %d %s" % [nombre, peor, proc, pipes, _tipos_tramo[0], _tipos_tramo[1], _tipos_tramo[2], _tipos_tramo[3], lentos,
		_shaders_tramo.size(), str(_shaders_tramo) if not _shaders_tramo.is_empty() else ""])
	_tramo.clear()
	_shaders_tramo.clear()
	_tipos_tramo = [0, 0, 0, 0]
	return r


## «frio»: simula la caché de shaders VACÍA (la primera partida tras instalar o actualizar el driver) sin tocar la caché del disco. A cada shader del juego
## se le añade un comentario único: para la caché es otro código y se compila de cero. Los recursos se quedan retenidos (`_frios`), así que el juego
## usa estos mismos al cargar el nivel.
var _frios: Array = []

func _enfriar() -> void:
	var marca: String = "\n// frio %d\n" % Time.get_ticks_usec()
	for r in CalentadorShaders.rutas():
		var s: Shader = load(r) as Shader
		if s != null:
			s.code = s.code + marca
			_frios.append(s)
	for s in CalentadorShaders.shaders_de_codigo():
		s.code = s.code + marca
		_frios.append(s)
	print("@@PRIMER en frío: %d shaders con código nuevo" % _frios.size())


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/Bosque01C.tscn"
	var elementos: Array = ["fuego"]
	var vueltas: int = 3
	var salida: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("elementos="):
			elementos = Array(a.substr(10).split(","))
		elif a.begins_with("vueltas="):
			vueltas = int(a.substr(8))
		elif a.begins_with("salida="):
			salida = a.substr(7)
		elif a.begins_with("sin_terminado="):
			_sin_terminado = a.substr(14)
		elif a == "sin_calentador":
			CalentadorShaders.ACTIVO = false
		elif a == "frio":
			_enfriar()
	print("@@PRIMER calentador de shaders: ", "encendido" if CalentadorShaders.ACTIVO else "apagado")
	var t_carga: int = Time.get_ticks_msec()
	await cargar(escena, false, 4800)
	if maqueta == null:
		print("@@PRIMER no carga ", escena)
		return
	print("@@PRIMER %s: carga %.1f s" % [escena.get_file(), (Time.get_ticks_msec() - t_carga) / 1000.0])
	_ms_carga = Time.get_ticks_msec()
	jugador.set("vida", 99999.0)
	Repertoire.unlock_sigil("flecha")
	await avanzar_s(2.0)
	_censo(root, _vistos)
	root.get_tree().node_added.connect(_al_entrar)
	RenderingServer.frame_pre_draw.connect(_al_pre)
	RenderingServer.frame_post_draw.connect(_al_post)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	lanzador.child_entered_tree.connect(_al_nodo_lanzador)
	_nuevos_nodos.clear()
	_t_prev = Time.get_ticks_usec()
	_pipes_prev = _pipes()
	_tipos_prev = _pipes_por_tipo()
	var filas: Array = []
	await _medir_s(1.5)
	filas.append(_resumen("quieta"))
	var dirs: Array = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
	for v in vueltas:
		for e in elementos:
			var dir: Vector3 = dirs[v % dirs.size()]
			lanzador.select_page(0)
			lanzador.clear_sequence()
			lanzador.place_element(String(e))
			lanzador.place_sigil("flecha")
			lanzador.cooldown_left[0] = 0.0
			if lanzador.tinta != null:
				lanzador.tinta.rellenar()
			lanzador.cast_page(0)
			await _medir_s(0.5)
			filas.append(_resumen("%d.ª apuntar %s" % [v + 1, e]))
			var datos: Dictionary = lanzador._preparado
			lanzador._salir_modo(true)
			lanzador._preparado = {}
			lanzador.lanzar_ahora(datos, jugador.position, dir, false)
			await _medir_s(2.0)
			filas.append(_resumen("%d.ª lanzar %s" % [v + 1, e]))
	if salida != "":
		var f := FileAccess.open(salida, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"escena": escena, "tramos": filas}, "\t"))
	print("@@PRIMER fin")
