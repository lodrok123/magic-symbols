extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · QUÉ GASTA LA GPU EN UN NIVEL. CON VENTANA; alrededor de un minuto contando la carga:
##   godot --path . --resolution 1600x900 -s res://herramientas/medir_gpu_desglose.gd -- [escena=res://escenas/Bosque01C.tscn] [n=50]
## Con la jugadora quieta en el inicio, apaga una cosa cada vez y la compara con una base tomada JUSTO ANTES (la cifra deriva). Mide el tiempo de GPU del viewport.
## «ahorra» = base − sin esa cosa. No arregla nada: dice dónde mirar. Las partidas se solapan, así que no suman el total.

var _vp: RID
var _n: int = 50


func _med(v: Array) -> float:
	v.sort()
	return float(v[v.size() / 2])


func _gpu() -> float:
	for _i in 8:
		await process_frame
	var v: Array = []
	for _i in _n:
		await process_frame
		v.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
	return _med(v)


func _caso(nombre: String, quitar: Callable, poner: Callable) -> void:
	var a: float = await _gpu()
	quitar.call()
	var b: float = await _gpu()
	var dib: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	poner.call()
	print("@@ ahorra %6.2f ms  (%5.2f -> %5.2f, dibujos %4d)  %s" % [a - b, a, b, dib, nombre])


func _visibles(tipo: String, filtro: Callable = Callable()) -> Array:
	var r: Array = []
	for x in root.find_children("*", tipo, true, false):
		if x is Node3D and (x as Node3D).is_visible_in_tree() and (not filtro.is_valid() or filtro.call(x)):
			r.append(x)
	return r


func _ocultar(nombre: String, ns: Array) -> void:
	if ns.is_empty():
		return
	await _caso("%s (%d)" % [nombre, ns.size()], func(): for x in ns: x.visible = false, func(): for x in ns: if is_instance_valid(x): x.visible = true)


func _shader_de(g: GeometryInstance3D) -> String:
	var m: Material = g.material_override
	if m == null and g is MeshInstance3D and (g as MeshInstance3D).mesh != null and (g as MeshInstance3D).mesh.get_surface_count() > 0:
		m = (g as MeshInstance3D).get_active_material(0)
	if m == null and g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null and (g as MultiMeshInstance3D).multimesh.mesh != null \
			and (g as MultiMeshInstance3D).multimesh.mesh.get_surface_count() > 0:
		m = (g as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0)
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var r: String = (m as ShaderMaterial).shader.resource_path.get_file()
		return r if r != "" else "shader en codigo %d" % (m as ShaderMaterial).shader.code.length()
	return m.get_class() if m != null else "sin material"


func _escenario() -> void:
	var escena: String = "res://escenas/Bosque01C.tscn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.trim_prefix("escena=")
		elif a.begins_with("n="):
			_n = int(a.trim_prefix("n="))
	Engine.set_meta("lab_sin_raton", true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await cargar(escena)
	if maqueta == null:
		return
	Engine.max_fps = 0
	_vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	await avanzar(90)
	var vp: Viewport = root
	print("@@ESCENA %s  tam=%s msaa=%d ssaa=%d taa=%s escala=%.2f atlas_puntual=%d" % [escena, str(vp.get_visible_rect().size), vp.msaa_3d, vp.screen_space_aa, str(vp.use_taa), vp.scaling_3d_scale, vp.positional_shadow_atlas_size])
	for sv in root.find_children("*", "SubViewport", true, false):
		print("@@SUBVIEWPORT %s tam=%s modo=%d" % [str((sv as Node).get_path()), str((sv as SubViewport).size), (sv as SubViewport).render_target_update_mode])
	await _caso("mitad de resolucion (si ahorra mucho: pesan los pixeles)", func(): vp.scaling_3d_scale = 0.5, func(): vp.scaling_3d_scale = 1.0)
	var msaa: int = vp.msaa_3d
	await _caso("MSAA", func(): vp.msaa_3d = Viewport.MSAA_DISABLED, func(): vp.msaa_3d = msaa as Viewport.MSAA)
	var cam: Camera3D = vp.get_camera_3d()
	var env: Environment = cam.environment if cam != null and cam.environment != null else cam.get_world_3d().environment
	if env != null:
		for p in ["ssao_enabled", "ssil_enabled", "ssr_enabled", "sdfgi_enabled", "glow_enabled", "volumetric_fog_enabled", "fog_enabled", "adjustment_enabled"]:
			if bool(env.get(p)):
				await _caso("entorno " + p, func(): env.set(p, false), func(): env.set(p, true))
	var comp: Compositor = cam.compositor if cam != null else null
	if comp != null:
		await _caso("compositor de la camara", func(): cam.compositor = null, func(): cam.compositor = comp)
	for l in _visibles("DirectionalLight3D"):
		var d: DirectionalLight3D = l
		print("@@SOL %s sombra=%s modo=%d dist=%.0f energia=%.2f" % [d.name, str(d.shadow_enabled), d.directional_shadow_mode, d.directional_shadow_max_distance, d.light_energy])
		if d.shadow_enabled:
			await _caso("sombra de " + d.name, func(): d.shadow_enabled = false, func(): d.shadow_enabled = true)
	await _ocultar("luces puntuales", _visibles("OmniLight3D") + _visibles("SpotLight3D"))
	await _ocultar("particulas", _visibles("GPUParticles3D"))
	await _ocultar("decals y niebla", _visibles("Decal") + _visibles("FogVolume"))
	await _ocultar("multimallas", _visibles("MultiMeshInstance3D"))
	# por shader: los que mas pesan
	var por: Dictionary = {}
	for g in _visibles("GeometryInstance3D"):
		if g is GPUParticles3D:
			continue
		var k: String = _shader_de(g)
		if not por.has(k):
			por[k] = []
		por[k].append(g)
	var ks: Array = por.keys()
	ks.sort_custom(func(a, b): return por[a].size() > por[b].size())
	print("@@SHADERS %d distintos" % ks.size())
	for k in ks.slice(0, 26):
		await _ocultar("shader " + k, por[k])
	var resto: Array = []
	for k in ks.slice(26):
		resto.append_array(por[k])
	await _ocultar("resto de shaders: " + ", ".join(PackedStringArray(ks.slice(26))).left(700), resto)
	print("@@FIN")
