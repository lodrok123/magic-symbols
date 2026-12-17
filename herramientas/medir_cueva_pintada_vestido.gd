extends "res://herramientas/escenario_base.gd"

# Cuarta pasada del desglose de CuevaPintada (17/12/2026): pieza a pieza del vestido V3/V4 y luces por tipo, con el tiempo corriendo.
#   Godot_..._console.exe --path E:\magic-symbols --fixed-fps 60 --resolution 1600x900 -s res://herramientas/medir_cueva_pintada_vestido.gd
const DIR := "res://output/cueva_pintada_rendimiento/"
var rid: RID
var filas := []

func _gpu(n := 90) -> Array:
	await avanzar(8)
	var g := PackedFloat64Array()
	for i in n:
		await process_frame
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	g.sort()
	return [g[n/2],RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]

func _par(nombre: String, aplicar: Callable, quitar: Callable) -> void:
	var a: Array = await _gpu()
	aplicar.call()
	var b: Array = await _gpu()
	quitar.call()
	filas.append({"caso":nombre,"base":a[0],"con":b[0],"ahorro":a[0]-b[0],"prim":[a[1],b[1]]})
	print("VEST %-60s %5.2f → %5.2f ms  ahorro %+5.2f  prim %d→%d draw %d→%d" % [nombre,a[0],b[0],a[0]-b[0],a[1],b[1],a[2],b[2]])
	FileAccess.open(DIR+"vestido.json",FileAccess.WRITE).store_string(JSON.stringify(filas,"\t"))

func _ocultar(nodos: Array, nombre: String) -> void:
	if nodos.is_empty():
		return
	await _par(nombre,func(): for x in nodos: x.visible = false,func(): for x in nodos: x.visible = true)

func _desc(g: Node) -> String:
	var s := String(g.name)
	if g is MultiMeshInstance3D and g.multimesh:
		var m: Mesh = g.multimesh.mesh
		s += " mm×%d" % g.multimesh.instance_count
		if m and m.get_surface_count() > 0:
			var mat = g.material_override if g.material_override else m.surface_get_material(0)
			s += " " + (mat.resource_path.get_file() if mat and mat.resource_path != "" else (mat.get_class() if mat else "-"))
			if mat is BaseMaterial3D:
				s += " transp=%d" % mat.transparency
	elif g is MeshInstance3D and g.mesh:
		var mat = g.get_active_material(0)
		s += " " + (mat.get_class() if mat else "-")
		if mat is BaseMaterial3D:
			s += " transp=%d" % mat.transparency
	return s

func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600,900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/CuevaPintada.tscn",true,4800)
	var p = maqueta.get_node("Pintura")
	while p.modo != 4:
		await process_frame
	await avanzar(120)
	rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var base: Array = await _gpu(120)
	print("BASE tiempo corriendo gpu %.2f prim %d" % [base[0],base[1]])
	Engine.time_scale = 0.
	var quieto: Array = await _gpu(120)
	print("BASE tiempo parado gpu %.2f prim %d" % [quieto[0],quieto[1]])
	Engine.time_scale = 1.
	root.get_texture().get_image().save_jpg(DIR+"vista_medida.jpg",.9)
	for nombre in ["VestidoPilotoCuevaV4","VestidoPilotoCuevaV3","VestidoPilotoCuevaV2","Decorado"]:
		var v := maqueta.find_child(nombre,true,false)
		if v == null:
			continue
		# hijos directos geométricos, de uno en uno (los grupos sin geometría propia se miden enteros)
		for c in v.get_children():
			if not c is Node3D or not c.visible:
				continue
			var geos: Array = [c] if c is GeometryInstance3D else c.find_children("*","GeometryInstance3D",true,false)
			if geos.is_empty():
				continue
			if c is GeometryInstance3D or geos.size() > 3:
				await _ocultar([c],"%s/%s (%d geo)" % [nombre.replace("VestidoPilotoCueva",""),_desc(c),geos.size()])
	# luces por tipo de padre
	var grupos := {}
	for l in maqueta.find_children("*","OmniLight3D",true,false)+maqueta.find_children("*","SpotLight3D",true,false):
		if not l.visible:
			continue
		var padre := String(l.get_parent().name).rstrip("0123456789_@")
		var abuelo := String(l.get_parent().get_parent().name).rstrip("0123456789_@") if l.get_parent().get_parent() else ""
		var clave := abuelo+"/"+padre
		if not grupos.has(clave):
			grupos[clave] = []
		grupos[clave].append(l)
	var claves := grupos.keys()
	claves.sort_custom(func(a,b): return grupos[a].size() > grupos[b].size())
	for k in claves:
		var rangos: Array = grupos[k].map(func(l): return l.omni_range if l is OmniLight3D else l.spot_range)
		print("LUCES ",k," ×",grupos[k].size()," rango ",rangos.min(),"–",rangos.max())
		if grupos[k].size() >= 3:
			await _ocultar(grupos[k],"luces %s (×%d)" % [k,grupos[k].size()])
	_ok("hecho",true)
