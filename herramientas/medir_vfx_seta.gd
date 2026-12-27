extends SceneTree

## COSTE DE TRES SETAS EXHALANDO A LA VEZ (27/12/2026). Con ventana: Godot --path . --script res://herramientas/medir_vfx_seta.gd
## Mide el tiempo de GPU y de CPU de dibujo de un SubViewport de 1920×1080 con la cámara del juego: tres setas sanas, las mismas exhalando, y exhalando más un impacto de veneno.
## También el tiempo de script del gas (`_paso_gas`, el reparto de opacidad de las tres a la vez).

const N: int = 90

var _vp: SubViewport = null


func _initialize() -> void:
	_correr.call_deferred()


func _medir(setas: Array, exhalando: bool, impacto: bool = false) -> Vector3:
	var gpu: float = 0.0
	var cpu: float = 0.0
	var fot: float = 0.0
	var rid: RID = _vp.get_viewport_rid()
	for i in N:
		if exhalando and i % 24 == 0:
			for s in setas:
				s.exhalar()
		if impacto and i % 24 == 0:          # la nube del impacto dura poco: se repone para medirla viva
			ImpactoVeneno.crear(_vp, Vector3(0.0, 0.0, 1.4), 0.8)
		await process_frame
		await RenderingServer.frame_post_draw
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		fot += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	return Vector3(gpu, cpu, fot) / float(N)


func _correr() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_vp = SubViewport.new()
	_vp.size = Vector2i(1920, 1080)
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	RenderingServer.viewport_set_measure_render_time(_vp.get_viewport_rid(), true)
	var cam := Camera3D.new()
	_vp.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6.0
	cam.position = Vector3(0, sin(deg_to_rad(30.0)), cos(deg_to_rad(30.0))) * 20.0
	cam.look_at(Vector3.ZERO)
	var suelo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	suelo.mesh = pm
	_vp.add_child(suelo)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, -30, 0)
	_vp.add_child(sol)
	var setas: Array = []
	for x in [-1.8, 0.0, 1.8]:
		var s := SetaVenenoVfx.new()
		_vp.add_child(s)
		s.position = Vector3(x, 0, 0)
		s.montar(0.9)
		setas.append(s)
	for i in 60:
		await process_frame
	var a: Vector3 = await _medir(setas, false)
	var b: Vector3 = await _medir(setas, true)
	var c: Vector3 = await _medir(setas, true, true)
	for s in setas:
		s.exhalar()
	for i in 8:
		await process_frame
	var t0: int = Time.get_ticks_usec()
	for k in 50:
		for s in setas:
			s._paso_gas(0.0)
	print("SCRIPT DEL GAS (3 setas) %.3f ms por fotograma" % ((Time.get_ticks_usec() - t0) / 50000.0))
	print("CON IMPACTO gpu %.3f ms · cpu de dibujo %.3f ms · diferencia con sanas: gpu %+.3f ms" % [c.x, c.y, c.x - a.x])
	print("SANAS      gpu %.3f ms · cpu de dibujo %.3f ms · proceso %.3f ms" % [a.x, a.y, a.z])
	print("EXHALANDO  gpu %.3f ms · cpu de dibujo %.3f ms · proceso %.3f ms" % [b.x, b.y, b.z])
	print("DIFERENCIA gpu %+.3f ms · cpu de dibujo %+.3f ms · proceso %+.3f ms" % [b.x - a.x, b.y - a.y, b.z - a.z])
	quit()
