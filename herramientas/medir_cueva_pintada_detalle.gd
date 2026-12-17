extends "res://herramientas/escenario_base.gd"

# Segunda pasada del desglose de CuevaPintada (17/12/2026): qué hay dentro de lo que pesa y qué ahorran cambios que no tocan el aspecto.
# Cada experimento se mide contra una base tomada justo antes (la cifra deriva ±0,4 ms en una pasada larga). Sin --headless.
const DIR := "res://output/cueva_pintada_rendimiento/"
var rid: RID
var filas := []

func _gpu(n := 80) -> Array:
	await avanzar(6)
	var g := PackedFloat64Array()
	var c := PackedFloat64Array()
	for i in n:
		await process_frame
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		c.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
	g.sort()
	c.sort()
	return [g[n/2],c[n/2],RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]

func _par(nombre: String, aplicar: Callable, quitar: Callable) -> void:
	var a: Array = await _gpu()
	aplicar.call()
	var b: Array = await _gpu()
	quitar.call()
	var fila := {"caso":nombre,"base":a[0],"con":b[0],"ahorro_gpu":a[0]-b[0],"ahorro_cpu_render":a[1]-b[1],"draw":[a[2],b[2]],"prim":[a[3],b[3]]}
	filas.append(fila)
	print("PAR %-52s base %5.2f → %5.2f ms  ahorro GPU %+5.2f  CPU render %+5.2f  draw %d→%d  prim %d→%d" % [nombre,a[0],b[0],a[0]-b[0],a[1]-b[1],a[2],b[2],a[3],b[3]])
	FileAccess.open(DIR+"detalle.json",FileAccess.WRITE).store_string(JSON.stringify(filas,"\t"))

func _tris(m: Mesh) -> int:
	if m == null:
		return 0
	var t := 0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var idx = arr[Mesh.ARRAY_INDEX]
		t += (idx.size() if idx != null else arr[Mesh.ARRAY_VERTEX].size())/3
	return t

func _inventario(raiz: Node, nombre: String) -> void:
	var total := 0
	var sombra := 0
	var lineas := {}
	for g in raiz.find_children("*","GeometryInstance3D",true,false):
		var t := 0
		var cuantas := 1
		if g is MeshInstance3D:
			t = _tris(g.mesh)
		elif g is MultiMeshInstance3D and g.multimesh:
			cuantas = g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count
			t = _tris(g.multimesh.mesh)*cuantas
		total += t
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			sombra += t
		var clave := "%s %s" % [g.get_class(),String(g.name).rstrip("0123456789_@")]
		var l = lineas.get(clave,[0,0,0])
		lineas[clave] = [l[0]+1,l[1]+t,l[2]+(t if g.cast_shadow else 0)]
	print("INVENTARIO ",nombre," tris ",total," que dan sombra ",sombra)
	var claves := lineas.keys()
	claves.sort_custom(func(x,y): return lineas[x][1] > lineas[y][1])
	for k in claves.slice(0,12):
		print("   ",k," ×",lineas[k][0]," tris ",lineas[k][1]," con sombra ",lineas[k][2])
	for l in raiz.find_children("*","Light3D",true,false):
		if l.shadow_enabled:
			print("   LUZ CON SOMBRA ",l.get_path()," ",l.get_class())

func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600,900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/CuevaPintada.tscn",true)
	var p = maqueta.get_node("Pintura")
	var n := 0
	while p.modo != 4 and n < 900:
		await process_frame
		n += 1
	await avanzar(30)
	rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var vp := root.get_viewport()
	var env: Environment = maqueta._env
	print("VFOG densidad ",env.volumetric_fog_density," FogVolume ",maqueta.find_children("*","FogVolume",true,false).size()," visibles ",maqueta.find_children("*","FogVolume",true,false).filter(func(f): return f.is_visible_in_tree()).size())
	print("SSAO radio ",env.ssao_radius," intensidad ",env.ssao_intensity," calidad proyecto ",ProjectSettings.get_setting("rendering/environment/ssao/quality")," half ",ProjectSettings.get_setting("rendering/environment/ssao/half_size"))
	print("SOMBRAS calidad suave ",ProjectSettings.get_setting("rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality")," dir ",ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))
	var luces := maqueta.find_children("*","Light3D",true,false)
	for l in luces:
		if l.shadow_enabled:
			var extra = ""
			if l is OmniLight3D:
				extra = "omni rango %.1f modo %d" % [l.omni_range,l.omni_shadow_mode]
			elif l is SpotLight3D:
				extra = "spot rango %.1f" % l.spot_range
			print("LUZ SOMBRA ",l.get_path()," ",extra," visible ",l.is_visible_in_tree()," fade ",l.distance_fade_enabled)
	var dirs := luces.filter(func(l): return l is DirectionalLight3D)
	for d in dirs:
		print("LUZ DIR ",d.get_path()," visible ",d.is_visible_in_tree()," energia ",d.light_energy," sombra ",d.shadow_enabled)
	var mms := maqueta.find_children("*","MultiMeshInstance3D",true,false)
	mms.sort_custom(func(a,b): return (_tris(a.multimesh.mesh)*a.multimesh.instance_count if a.multimesh else 0) > (_tris(b.multimesh.mesh)*b.multimesh.instance_count if b.multimesh else 0))
	for m in mms.slice(0,6):
		print("MULTIMALLA ",m.get_path()," instancias ",m.multimesh.instance_count," tris/inst ",_tris(m.multimesh.mesh)," sombra ",m.cast_shadow," mesh ",m.multimesh.mesh.resource_path)
	var v3 := maqueta.find_child("VestidoPilotoCuevaV3",true,false)
	var v4 := maqueta.find_child("VestidoPilotoCuevaV4",true,false)
	var deco := maqueta.find_child("Decorado",true,false)
	for par in [[v3,"V3"],[v4,"V4"],[deco,"Decorado"]]:
		if par[0]:
			_inventario(par[0],par[1])
	# materiales distintos en el decorado y los muros
	var mats := {}
	for mi in maqueta.find_children("*","MeshInstance3D",true,false):
		var m = mi.get_active_material(0)
		if m:
			mats[m] = true
	print("MATERIALES distintos en mallas ",mats.size())
	# punto de medida: el inicio (el más caro)
	for punto in [celda_jugador()]:
		colocar_jugador(punto)
		maqueta._camara_salto = true
		await avanzar(40)
		Engine.time_scale = 0.
		var con_sombra := luces.filter(func(l): return l.shadow_enabled and l.is_visible_in_tree())
		for l in con_sombra:
			await _par("sin sombra "+String(l.name),func(): l.shadow_enabled = false,func(): l.shadow_enabled = true)
		var omnis := con_sombra.filter(func(l): return l is OmniLight3D)
		await _par("omni sombra paraboloide doble",func(): for l in omnis: l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID,func(): for l in omnis: l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE)
		await _par("atlas sombras 2048",func(): vp.positional_shadow_atlas_size = 2048,func(): vp.positional_shadow_atlas_size = 4096)
		for par in [[v3,"V3"],[v4,"V4"]]:
			if par[0] == null:
				continue
			var geos: Array = par[0].find_children("*","GeometryInstance3D",true,false).filter(func(g): return g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			var antes := geos.map(func(g): return g.cast_shadow)
			await _par(par[1]+" visible pero sin dar sombra",func(): for g in geos: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,func(): for i in geos.size(): geos[i].cast_shadow = antes[i])
			var luz_dentro: Array = par[0].find_children("*","Light3D",true,false).filter(func(l): return l.visible)
			await _par(par[1]+" sin sus %d luces" % luz_dentro.size(),func(): for l in luz_dentro: l.visible = false,func(): for l in luz_dentro: l.visible = true)
			var mallas: Array = par[0].find_children("*","GeometryInstance3D",true,false).filter(func(g): return g.visible)
			await _par(par[1]+" sin sus %d mallas (luces sí)" % mallas.size(),func(): for g in mallas: g.visible = false,func(): for g in mallas: g.visible = true)
		var mm0: MultiMeshInstance3D = mms[0]
		var s0 := mm0.cast_shadow
		await _par("multimalla mayor sin dar sombra",func(): mm0.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,func(): mm0.cast_shadow = s0)
		await _par("multimalla mayor oculta",func(): mm0.visible = false,func(): mm0.visible = true)
		await _par("sin SMAA (MSAA 4x sigue)",func(): vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED,func(): vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA)
		await _par("MSAA off, SMAA sigue",func(): vp.msaa_3d = Viewport.MSAA_DISABLED,func(): vp.msaa_3d = Viewport.MSAA_4X)
		await _par("SSAO a media resolución",func(): RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM,true,0.5,2,50,300),func(): RenderingServer.environment_set_ssao_quality(ProjectSettings.get_setting("rendering/environment/ssao/quality"),ProjectSettings.get_setting("rendering/environment/ssao/half_size"),0.5,2,50,300))
		await _par("SSAO apagado",func(): env.ssao_enabled = false,func(): env.ssao_enabled = true)
		await _par("niebla volumétrica apagada",func(): env.volumetric_fog_enabled = false,func(): env.volumetric_fog_enabled = true)
		var agua := maqueta.find_child("AguaFisica",true,false)
		if agua:
			_inventario(agua,"AguaFisica")
			await _par("agua oculta",func(): agua.visible = false,func(): agua.visible = true)
		await _par("FSR al 0,77 (lo de EoW)",func(): vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = .77,func(): vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 1.)
	# hilo principal andando: tiempo real entre fotogramas sin tope
	Engine.time_scale = 1.
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for dir in ["mover_adelante","mover_derecha"]:
		Input.action_press(dir)
		await avanzar(20)
		var pared := PackedFloat64Array()
		var proc := PackedFloat64Array()
		var fis := PackedFloat64Array()
		var gpu := PackedFloat64Array()
		var t := Time.get_ticks_usec()
		for i in 150:
			await process_frame
			var ahora := Time.get_ticks_usec()
			pared.append((ahora-t)*.001)
			t = ahora
			proc.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.)
			fis.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		Input.action_release(dir)
		for a in [pared,proc,fis,gpu]:
			a.sort()
		print("ANDANDO %s pared %.2f (p95 %.2f, max %.2f) process %.2f (p95 %.2f) physics %.2f (p95 %.2f) gpu %.2f (p95 %.2f)" % [dir,pared[75],pared[142],pared[149],proc[75],proc[142],fis[75],fis[142],gpu[75],gpu[142]])
	_ok("hecho",true)
