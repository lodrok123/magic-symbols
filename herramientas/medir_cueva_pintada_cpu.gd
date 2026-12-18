extends "res://herramientas/escenario_base.gd"

# Tercera pasada del desglose de CuevaPintada (17/12/2026): tiempo REAL de fotograma (sin tope ni sincronía) y qué parte es CPU.
#   Godot_..._console.exe --path E:\magic-symbols --fixed-fps 60 --resolution 1600x900 -s res://herramientas/medir_cueva_pintada_cpu.gd
const DIR := "res://output/cueva_pintada_rendimiento/"
var rid: RID
var filas := []

func _pared(n := 150) -> Array:
	await avanzar(10)
	var w := PackedFloat64Array()
	var g := PackedFloat64Array()
	var c := PackedFloat64Array()
	var t := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var ahora := Time.get_ticks_usec()
		w.append((ahora-t)*.001)
		t = ahora
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		c.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
	w.sort()
	g.sort()
	c.sort()
	return [w[n/2],w[int(n*.95)],g[n/2],c[n/2]]

func _par(nombre: String, aplicar: Callable, quitar: Callable) -> void:
	var a: Array = await _pared()
	aplicar.call()
	var b: Array = await _pared()
	quitar.call()
	filas.append({"caso":nombre,"base":a,"con":b})
	print("CPU %-46s fotograma %5.2f → %5.2f ms (p95 %5.2f → %5.2f)  gpu %5.2f → %5.2f  cpu render %4.2f → %4.2f" % [nombre,a[0],b[0],a[1],b[1],a[2],b[2],a[3],b[3]])
	FileAccess.open(DIR+"cpu.json",FileAccess.WRITE).store_string(JSON.stringify(filas,"\t"))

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
	print("NODOS ",Performance.get_monitor(Performance.OBJECT_NODE_COUNT)," objetos fisica activos ",Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)," pares ",Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)," islas ",Performance.get_monitor(Performance.PHYSICS_3D_ISLAND_COUNT))
	# coste suelto de lo que hace el repartidor de sombras cada 0,3 s
	var t := Time.get_ticks_usec()
	var luces := maqueta.find_children("*","Light3D",true,false)
	print("REPARTO find_children Light3D: %.2f ms (%d luces)" % [(Time.get_ticks_usec()-t)*.001,luces.size()])
	t = Time.get_ticks_usec()
	for l in luces:
		if not l is DirectionalLight3D:
			l.shadow_enabled = l.shadow_enabled
	print("REPARTO reasignar shadow_enabled igual: %.2f ms" % ((Time.get_ticks_usec()-t)*.001))
	# reparto de un fotograma normal
	var base: Array = await _pared(300)
	print("BASE fotograma %.2f ms p95 %.2f gpu %.2f cpu render %.2f · proceso %.2f ms física %.2f ms (monitor del motor)" % [base[0],base[1],base[2],base[3],Performance.get_monitor(Performance.TIME_PROCESS)*1000.,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.])
	# sin el repartidor (el piloto lo salta si piloto_activo es falso)
	await _par("sin repartidor de sombras",func(): maqueta.set("_v3_t",-1.0e9),func(): maqueta.set("_v3_t",0.0))
	var deco := maqueta.find_child("Decorado",true,false)
	await _par("sin Decorado (3691 mallas sueltas)",func(): deco.visible = false,func(): deco.visible = true)
	var con := luces.filter(func(l): return l.shadow_enabled)
	await _par("sin las 4 sombras",func(): for l in con: l.shadow_enabled = false,func(): for l in con: l.shadow_enabled = true)
	var puntuales := luces.filter(func(l): return not l is DirectionalLight3D and l.visible)
	await _par("sin luces puntuales (%d)" % puntuales.size(),func(): for l in puntuales: l.visible = false,func(): for l in puntuales: l.visible = true)
	var v4 := maqueta.find_child("VestidoPilotoCuevaV4",true,false)
	await _par("sin V4",func(): v4.visible = false,func(): v4.visible = true)
	await _par("física en pausa (PhysicsServer3D)",func(): PhysicsServer3D.set_active(false),func(): PhysicsServer3D.set_active(true))
	var procesos := maqueta.find_children("*","Node",true,false).filter(func(x): return x.get_script() != null and x.is_processing() and x != maqueta)
	await _par("sin _process de %d scripts (no la maqueta)" % procesos.size(),func(): for x in procesos: x.set_process(false),func(): for x in procesos: x.set_process(true))
	var fis := maqueta.find_children("*","Node",true,false).filter(func(x): return x.get_script() != null and x.is_physics_processing())
	await _par("sin _physics_process de %d scripts" % fis.size(),func(): for x in fis: x.set_physics_process(false),func(): for x in fis: x.set_physics_process(true))
	await _par("maqueta sin _process",func(): maqueta.set_process(false),func(): maqueta.set_process(true))
	_ok("hecho",true)
