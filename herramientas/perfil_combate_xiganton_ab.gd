extends SceneTree
## 20/12/2026: A/B del combate del Xigantón (TerrafinaC). CON VENTANA, sin vsync. La jugadora al alcance del puño (75,6), inmortal y quieta.
##   godot --path . --resolution 1600x900 --script res://herramientas/perfil_combate_xiganton_ab.gd -- [segundos_por_tramo=6]
## Tramos seguidos de combate, cada uno apagando una sospecha (y volviéndola a encender al acabar), con base al principio y al final:
## mediana, p95, peor, fotogramas >20 ms y >33 ms, GPU media. Lo que baje mucho al apagarlo es lo que pesa.
const ESCENA: String = "res://escenas/TerrafinaC.tscn"
const BOCA := Vector2i(68, 8)
const DENTRO := Vector2i(73, 9)
const CERCA := Vector2i(75, 6)

var _jug: Node3D = null
var _jefe: Node3D = null


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var seg: float = float(a[0]) if a.size() > 0 else 6.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	change_scene_to_file(ESCENA)
	for i in 120:
		await process_frame
	var l: Node = get_first_node_in_group("spellcaster")
	_jug = l.get("jugador") as Node3D
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	_poner(BOCA)
	await _esperar(3.0)
	_poner(DENTRO)
	await _esperar(9.0)
	for e in get_nodes_in_group("combate3d"):
		if e.get("_jefe_elem") != null:
			_jefe = e
	_poner(CERCA)
	await _esperar(2.0)
	var todos: Array = []
	var pila: Array = [root]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		pila.append_array(n.get_children(true))
		todos.append(n)
	var gatos: Array = todos.filter(func(n): return n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("gatopedro_3d.gd"))
	var luces_s: Array = todos.filter(func(n): return n is Light3D and (n as Light3D).shadow_enabled)
	var svp: Array = todos.filter(func(n): return n is SubViewport)
	var sondas: Array = todos.filter(func(n): return n is ReflectionProbe or n is VoxelGI or n is LightmapGI)
	var omni: Array = todos.filter(func(n): return n is OmniLight3D and (n as Light3D).visible)
	var particulas: Array = todos.filter(func(n): return n is GPUParticles3D and (n as GPUParticles3D).emitting)
	print("@@HAY gatopedros=%d luces_con_sombra=%d %s subviewports=%d %s sondas=%d omni_visibles=%d particulas=%d" % [gatos.size(), luces_s.size(), str(luces_s.map(func(x): return String(x.name))), svp.size(), str(svp.map(func(x): return "%s(%s,%s)" % [x.name, x.size, x.render_target_update_mode])), sondas.size(), omni.size(), particulas.size()])
	await _tramo("base", seg)
	await _tramo("sin_gatopedros", seg, func(on): for g in gatos: (g as Node).process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED)
	await _tramo("sin_sombras", seg, func(on): for x in luces_s: (x as Light3D).shadow_enabled = on)
	await _tramo("sin_subviewports", seg, func(on): for x in svp: (x as SubViewport).render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if on else SubViewport.UPDATE_DISABLED)
	await _tramo("sin_omni", seg, func(on): for x in omni: (x as Light3D).visible = on)
	await _tramo("sin_particulas", seg, func(on): for x in particulas: (x as GPUParticles3D).visible = on)
	await _tramo("jefe_quieto", seg, func(on): _jefe.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED)
	await _tramo("jefe_oculto", seg, func(on): _jefe.visible = on)
	await _tramo("jugadora_lejos", seg, func(on): _poner(CERCA if on else BOCA))
	await _tramo("base_final", seg)
	print("@@FIN")
	quit()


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


func _tramo(nombre: String, seg: float, cambiar: Callable = Callable()) -> void:
	if cambiar.is_valid():
		cambiar.call(false)
	await _esperar(0.5)
	var vp: RID = root.get_viewport_rid()
	var fot: Array[float] = []
	var gpu: float = 0.0
	var t0: int = Time.get_ticks_usec()
	var t: int = t0
	while Time.get_ticks_usec() - t0 < int(seg * 1e6):
		_jug.set("vida", 100.0)
		await process_frame
		var ahora: int = Time.get_ticks_usec()
		fot.append(float(ahora - t) / 1000.0)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		t = ahora
	if cambiar.is_valid():
		cambiar.call(true)
	var o: Array[float] = fot.duplicate()
	o.sort()
	var m20: int = fot.filter(func(x): return x > 20.0).size()
	var m33: int = fot.filter(func(x): return x > 33.0).size()
	print("@@T %-17s fot=%4d  med %5.1f  p95 %5.1f  peor %6.1f  >20ms %3d (%4.1f/s)  >33ms %3d  GPU media %4.1f  dibujo %d  jefe_ataque %.2f" % [nombre, fot.size(), o[o.size() / 2], o[int(o.size() * 0.95)], o[o.size() - 1], m20, m20 / seg, m33, gpu / fot.size(), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), float(_jefe.get("_ataque")) if _jefe else -1.0])
