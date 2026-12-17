extends "res://herramientas/escenario_base.gd"

# Antes y después de optimizar CuevaPintada (17/12/2026): capturas PNG con el tiempo parado en tres sitios (para comparar píxel a píxel)
# y tiempo de GPU con el tiempo parado. Sin --headless.
#   Godot_..._console.exe --path E:\magic-symbols --fixed-fps 30 --resolution 1600x900 -s res://herramientas/comprobar_cueva_pintada.gd -- <etiqueta>
const DIR := "res://output/cueva_pintada_rendimiento/"

func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var etiqueta: String = a[0] if a.size() > 0 else "prueba"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR+etiqueta))
	root.size = Vector2i(1600,900)
	Flags.nuevo()
	Estado.nuevo()
	seed(1234)
	await cargar("res://laboratorios/CuevaPintada.tscn",true,4800)
	var p = maqueta.get_node("Pintura")
	var n := 0
	while p.modo != 4 and n < 1200:
		await process_frame
		n += 1
	_ok("la pintura llega al modo 4",p.modo == 4)
	await avanzar(30)
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var puntos := []
	for h in maqueta.v5_hitos:
		puntos.append([str(h.tipo),Terreno3D.celda_de(Vector3(h.pos.x,0,h.pos.y))])
	puntos.append(["inicio",Vector2i(13,112)])
	var res := {}
	for punto in puntos:
		colocar_jugador(punto[1])
		maqueta._camara_salto = true
		Engine.time_scale = 1.
		await avanzar(60)
		Engine.time_scale = 0.
		for v in [4,0]:
			p.poner(v)
			await avanzar(10)
			root.get_texture().get_image().save_png(DIR+etiqueta+"/"+punto[0]+"_modo"+str(v)+".png")
		p.poner(4)
		await avanzar(8)
		var g := PackedFloat64Array()
		var c := PackedFloat64Array()
		for i in 120:
			await process_frame
			g.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			c.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
		g.sort()
		c.sort()
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		res[punto[0]] = {"gpu":g[60],"cpu_render":c[60],"draw":dc,"prim":pr}
		print("COMPROBAR %s %s gpu %.2f cpu render %.2f draw %d prim %d" % [etiqueta,punto[0],g[60],c[60],dc,pr])
	Engine.time_scale = 1.
	var mats := {}
	for mi in maqueta.find_children("*","MeshInstance3D",true,false):
		var m = mi.get_active_material(0)
		if m:
			mats[m] = true
	res["materiales"] = mats.size()
	print("COMPROBAR %s materiales distintos %d nodos %d" % [etiqueta,mats.size(),Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	FileAccess.open(DIR+etiqueta+"/medidas.json",FileAccess.WRITE).store_string(JSON.stringify(res,"\t"))
	_ok("hecho",true)
