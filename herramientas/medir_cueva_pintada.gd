extends "res://herramientas/escenario_base.gd"

# Desglose del coste de CuevaPintada.tscn (17/12/2026). Mide el tiempo real de GPU del viewport (no el de pared, que está topado)
# en varios puntos, en cada modo de la pintura y apagando una cosa cada vez. Ejecutar SIN --headless (hace falta GPU):
#   Godot_..._console.exe --path E:\magic-symbols --script res://herramientas/medir_cueva_pintada.gd --fixed-fps 30
const DIR := "res://output/cueva_pintada_rendimiento/"
var rid: RID
var filas := []
var base_gpu := 0.0

func _medir(nombre: String, n := 45) -> float:
	await avanzar(8)
	var gpu := PackedFloat64Array()
	var cpu := PackedFloat64Array()
	for i in n:
		await process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
	gpu.sort()
	cpu.sort()
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var ob := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var g := gpu[n/2]
	var fila := {"caso":nombre,"gpu":g,"gpu_p90":gpu[int(n*.9)],"cpu":cpu[n/2],"draw":dc,"objetos":ob,"prim":pr,"ahorro":base_gpu-g if base_gpu>0 else 0.0}
	filas.append(fila)
	print("MEDIDA %-44s gpu %6.2f ms  p90 %6.2f  cpu %5.2f  draw %5d  obj %5d  prim %8d  ahorro %+.2f" % [nombre,g,gpu[int(n*.9)],cpu[n/2],dc,ob,pr,fila.ahorro])
	FileAccess.open(DIR+"desglose.json",FileAccess.WRITE).store_string(JSON.stringify(filas,"\t"))
	return g

func _ocultar(nodos: Array, nombre: String) -> void:
	var antes := []
	for nd in nodos:
		antes.append(nd.visible)
		nd.visible = false
	await _medir(nombre)
	for i in nodos.size():
		nodos[i].visible = antes[i]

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
	_ok("la pintura llega al modo 4",p.modo == 4)
	if p.modo != 4:
		return
	await avanzar(30)
	rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var vp := root.get_viewport()
	print("RESOLUCION ",root.size," msaa ",vp.msaa_3d," escala3d ",vp.scaling_3d_scale," modo ",vp.scaling_3d_mode," aa ",vp.screen_space_aa)
	var env: Environment = maqueta._env
	print("ENTORNO ssao ",env.ssao_enabled," ssil ",env.ssil_enabled," sdfgi ",env.sdfgi_enabled," glow ",env.glow_enabled," vfog ",env.volumetric_fog_enabled," fog ",env.fog_enabled," ssr ",env.ssr_enabled," tonemap ",env.tonemap_mode)
	var luces := maqueta.find_children("*","Light3D",true,false)
	var con_sombra := luces.filter(func(l): return l.shadow_enabled and l.visible)
	print("LUCES ",luces.size()," con sombra ",con_sombra.size(),"  omni ",luces.filter(func(l): return l is OmniLight3D).size()," spot ",luces.filter(func(l): return l is SpotLight3D).size()," dir ",luces.filter(func(l): return l is DirectionalLight3D).size())
	print("ATLAS sombras ",vp.positional_shadow_atlas_size," cuadrantes ",[vp.positional_shadow_atlas_quad_0,vp.positional_shadow_atlas_quad_1,vp.positional_shadow_atlas_quad_2,vp.positional_shadow_atlas_quad_3])
	var mallas := maqueta.find_children("*","MeshInstance3D",true,false)
	var multis := maqueta.find_children("*","MultiMeshInstance3D",true,false)
	var parts := maqueta.find_children("*","GPUParticles3D",true,false)
	print("NODOS mallas ",mallas.size()," multimallas ",multis.size()," partículas ",parts.size())
	# puntos: la sala de la raíz (lo pintado), la salida y hasta 3 hitos más
	var puntos := []
	var raiz := Vector2(-500,-500)
	for h in maqueta.v5_hitos:
		print("HITO ",h.tipo," ",h.pos)
		if h.tipo == "raiz":
			raiz = h.pos
	if raiz.x > -400:
		puntos.append(["raiz",Terreno3D.celda_de(Vector3(raiz.x,0,raiz.y))])
	puntos.append(["inicio",celda_jugador()])
	for h in maqueta.v5_hitos:
		if h.tipo != "raiz" and puntos.size() < 5:
			puntos.append([str(h.tipo),Terreno3D.celda_de(Vector3(h.pos.x,0,h.pos.y))])
	for punto in puntos:
		colocar_jugador(punto[1])
		maqueta._camara_salto = true
		Engine.time_scale = 1.
		await avanzar(40)
		Engine.time_scale = 0.
		print("PUNTO ",punto[0]," celda ",punto[1])
		root.get_texture().get_image().save_jpg(DIR+str(punto[0])+".jpg",.9)
		base_gpu = 0.
		for v in [0,1,2,3,4]:
			p.poner(v)
			await _medir("%s · modo %d" % [punto[0],v])
		p.poner(4)
		base_gpu = await _medir("%s · BASE modo 4" % punto[0])
		if punto[0] != "raiz" and punto[0] != "inicio":
			continue
		# render global
		vp.msaa_3d = Viewport.MSAA_DISABLED
		await _medir("%s · sin MSAA" % punto[0])
		vp.msaa_3d = Viewport.MSAA_2X
		await _medir("%s · MSAA 2x" % punto[0])
		vp.msaa_3d = Viewport.MSAA_4X
		for prop in ["ssao_enabled","ssil_enabled","glow_enabled","volumetric_fog_enabled","fog_enabled","ssr_enabled","sdfgi_enabled"]:
			if env.get(prop):
				env.set(prop,false)
				await _medir("%s · sin %s" % [punto[0],prop])
				env.set(prop,true)
		# luces
		for l in con_sombra:
			l.shadow_enabled = false
		await _medir("%s · ninguna luz con sombra" % punto[0])
		for l in con_sombra:
			l.shadow_enabled = true
		var omnis := luces.filter(func(l): return not l is DirectionalLight3D and l.visible)
		await _ocultar(omnis,"%s · sin luces puntuales" % punto[0])
		# partículas
		await _ocultar(parts.filter(func(x): return x.visible),"%s · sin partículas GPU" % punto[0])
		# por subárbol: hijos directos de la maqueta y de su laboratorio de piloto
		var grupos := []
		for c in maqueta.get_children():
			if c is Node3D and c.visible:
				grupos.append(c)
		var lab = maqueta.get("_pc_lab")
		if lab is Node:
			for c in lab.get_children():
				if c is Node3D and c.visible:
					grupos.append(c)
		for c in p.get_children():
			if c is Node3D and c.visible:
				grupos.append(c)
		for c in grupos:
			var cuantas: int = c.find_children("*","MeshInstance3D",true,false).size()
			await _ocultar([c],"%s · sin %s (%d mallas)" % [punto[0],c.name,cuantas])
		# por material: los muros y el suelo pintados sin pintar
	Engine.time_scale = 1.
	p.poner(4)
	_ok("hecho",true)
