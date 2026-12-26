extends "res://herramientas/escenario_base.gd"
## CUÁNTO CUESTA UN NIVEL (13/12/2026, plan de optimización, fase 2). NECESITA VENTANA y GPU real. Objetivo de la demo: 60 fps (16,7 ms) a 1600 × 900.
##
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/medir_rendimiento_demo.gd -- <Nivel> <carpeta de salida absoluta>
##   (<Nivel> = una clave de Niveles.ESCENAS; los seis de la ruta de la demo los pasa tools\medir_rendimiento_demo.cmd)
##
## Mide el tiempo de GPU y de CPU de render del viewport (no el tiempo entre fotogramas, que está topado a unos 145 fps), más el tiempo de
## real por fotograma sin sincronía con la pantalla (`fotograma_ms`: mediana, percentil 95 y peor de 90; es el coste entero de un fotograma y
## por encima de 16,7 ms no se llega a 60 fps; por debajo de unos 7 ms no baja, la ventana tiene ese tope), el pico de proceso y de física de
## los scripts (Performance.TIME_PROCESS da el PEOR fotograma del último segundo, no la media), las llamadas de dibujo, los triángulos, la memoria de vídeo y los segundos de carga.
## Lo hace en cuatro sitios del nivel (la entrada y tres casillas pisables repartidas por alcance) y, en cada uno, primero con todo y después
## quitando UNA categoría cada vez: lo que más baja al quitarla es lo que más cuesta. Con la escala 0,75 se ve cuánto depende de los píxeles.
## 22/12/2026: además mide el RUIDO (repite «todo» al acabar cada sitio: lo que ahorre menos que eso no cuenta), lo que cuestan los ENEMIGOS (con y sin ellos en
## marcha, en la entrada), los GRUPOS de la escena con más triángulos a la vista (así sale el coste de lo que cada nivel tenga, sin saberse los nombres) y las
## TEXTURAS que más memoria de vídeo ocupan. La ruta entera, los tirones y las fugas, de una vez: tools\medir_demo.cmd.
## Deja <carpeta>/<Nivel>.json y lo imprime con «COSTE». Los números dependen de la máquina: comparar siempre en la misma.

const CATEGORIAS: Array = ["todo", "sombra_sol", "sombras_puntuales", "luces_puntuales", "decorado_lotes", "agua", "hierba", "particulas", "personajes",
	"ssao", "glow", "niebla", "msaa", "escala_075"]
const REFERENCIA_CADA: int = 4          ## 22/12: cada cuántas partes se vuelve a medir «todo»: la GPU se calienta y cambia de marcha a lo largo de un sitio
const GRUPOS_MEDIDOS: int = 8            ## 22/12: cuántos grupos de la escena (los de más triángulos en pantalla) se quitan de uno en uno
const TEXTURAS_LISTADAS: int = 40        ## 22/12: cuántas texturas se apuntan, de la que más memoria ocupa a la que menos

var _vp: RID


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var nivel: String = args[0] if args.size() > 0 else "BosqueProto01"
	var dir: String = args[1] if args.size() > 1 else ProjectSettings.globalize_path("res://output/rendimiento")
	DirAccess.make_dir_recursive_absolute(dir)
	root.size = Vector2i(1600, 900)
	# Sin sincronía con la pantalla ni tope: si no, el fotograma sale clavado en 16,7 ms y no se ve cuánto sobra o falta.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var ruta: String = String(Niveles.ESCENAS.get(nivel, nivel))
	var t0: int = Time.get_ticks_msec()
	await cargar(ruta, true, 4800)
	if maqueta == null or jugador == null:
		return
	while not jugador.puede_lanzar() and Time.get_ticks_msec() - t0 < 180000:          # `cargar` espera al velo 30 s como mucho; con la máquina ocupada puede tardar más
		await process_frame
	var carga_s: float = float(Time.get_ticks_msec() - t0) / 1000.0          # hasta que se puede jugar (velo incluido)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(120)
	_vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	var mb: float = 1024.0 * 1024.0
	var datos: Dictionary = {
		"nivel": nivel, "escena": ruta, "carga_s": snappedf(carga_s, 0.1),
		"ventana": str(root.size), "vista_2d": str(root.get_visible_rect().size), "escala_3d": root.scaling_3d_scale, "msaa": int(root.msaa_3d),
		"gpu": RenderingServer.get_video_adapter_name(), "metodo": RenderingServer.get_current_rendering_method(),
		"censo": _censo(), "vistas": [],
	}
	if args.size() > 2 and args[2] == "fotos":          # solo las fotos de los cuatro sitios y la memoria: para comparar el aspecto antes y después de un cambio
		await _fotos(nivel, dir)
		return
	# El proceso de los scripts se mide ANTES de parar a los enemigos (la IA cuenta), en la entrada.
	var cpu0: Dictionary = await _medir()
	datos["con_enemigos"] = cpu0
	print("COSTE ", JSON.stringify({"nivel": nivel, "carga_s": datos["carga_s"], "con_enemigos": cpu0, "censo": datos["censo"]}))
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED          # que no maten a la jugadora mientras se mide
	await avanzar(90)                                        # el pico de proceso del motor es el del último segundo
	datos["sin_enemigos"] = await _medir()
	var sitios: Array = _sitios()
	for i in sitios.size():
		if i > 0:
			colocar_jugador(sitios[i])
		if maqueta.has_method("set") and "_camara_salto" in maqueta:
			maqueta.set("_camara_salto", true)
		await avanzar(120)
		var vista: Dictionary = {"sitio": "entrada" if i == 0 else "sitio_%d" % i, "celda": [sitios[i].x, sitios[i].y], "filas": []}
		var base: float = 0.0
		var desde_ref: int = 0
		for cat: String in CATEGORIAS:
			if desde_ref >= REFERENCIA_CADA:
				await avanzar(20)
				base = float((await _medir())["gpu_ms"])
				desde_ref = 0
			desde_ref += 1
			var deshacer: Callable = _quitar(cat)
			await avanzar(30)
			var m: Dictionary = await _medir()
			deshacer.call()
			if cat == "todo":
				base = float(m["gpu_ms"])
			m["quita"] = cat
			m["ahorra_gpu_ms"] = snappedf(base - float(m["gpu_ms"]), 0.01)
			(vista["filas"] as Array).append(m)
			print("COSTE ", JSON.stringify({"nivel": nivel, "sitio": vista["sitio"], "fila": m}))
		var grupos: Array = []
		desde_ref = REFERENCIA_CADA
		for g: Dictionary in _grupos_a_la_vista().slice(0, GRUPOS_MEDIDOS):
			if desde_ref >= REFERENCIA_CADA:
				await avanzar(20)
				base = float((await _medir())["gpu_ms"])
				desde_ref = 0
			desde_ref += 1
			var volver: Callable = _esconder(g["nodos"])
			await avanzar(20)
			var mg: Dictionary = await _medir()
			volver.call()
			grupos.append({"grupo": g["nombre"], "mallas": (g["nodos"] as Array).size(), "triangulos": int(g["tris"]),
				"ahorra_gpu_ms": snappedf(base - float(mg["gpu_ms"]), 0.01), "ahorra_llamadas": int((vista["filas"][0] as Dictionary)["llamadas"]) - int(mg["llamadas"])})
		vista["grupos"] = grupos
		await avanzar(30)
		var otra: Dictionary = await _medir()
		vista["ruido_gpu_ms"] = snappedf(absf(base - float(otra["gpu_ms"])), 0.01)
		print("COSTE ", JSON.stringify({"nivel": nivel, "sitio": vista["sitio"], "ruido_gpu_ms": vista["ruido_gpu_ms"], "grupos": grupos}))
		await avanzar(10)
		root.get_texture().get_image().save_png(dir + "/%s_%s.png" % [nivel, vista["sitio"]])
		(datos["vistas"] as Array).append(vista)
	datos["vram_mb"] = snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / mb, 1.0)
	datos["vram_texturas_mb"] = snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / mb, 1.0)
	datos["texturas"] = _texturas()
	var f: FileAccess = FileAccess.open(dir + "/" + nivel + ".json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(datos, "\t"))
		f.close()
	print("informe: " + dir + "/" + nivel + ".json")


func _fotos(nivel: String, dir: String) -> void:
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	var sitios: Array = _sitios()
	for i in sitios.size():
		if i > 0:
			colocar_jugador(sitios[i])
		if "_camara_salto" in maqueta:
			maqueta.set("_camara_salto", true)
		await avanzar(150)
		root.get_texture().get_image().save_png(dir + "/%s_%d.png" % [nivel, i])
	print("FOTOS %s: vídeo %.0f MB, texturas %.0f MB" % [nivel, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])


## Medianas de 90 fotogramas.
func _medir() -> Dictionary:
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	var proc: Array[float] = []
	var fis: Array[float] = []
	var llamadas: float = 0.0
	var tris: float = 0.0
	var objetos: float = 0.0
	var fot: Array[float] = []
	var t_ini: int = Time.get_ticks_usec()
	for _k in 90:
		await process_frame
		var t_ahora: int = Time.get_ticks_usec()
		fot.append(float(t_ahora - t_ini) / 1000.0)
		t_ini = t_ahora
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu())
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		fis.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		llamadas += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		tris += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		objetos += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	gpu.sort()
	cpu.sort()
	proc.sort()
	fis.sort()
	fot.sort()
	return {"fotograma_ms": snappedf(fot[45], 0.01), "fotograma_p95_ms": snappedf(fot[85], 0.01), "fotograma_peor_ms": snappedf(fot[89], 0.01),"gpu_ms": snappedf(gpu[45], 0.01), "gpu_p95_ms": snappedf(gpu[85], 0.01), "cpu_render_ms": snappedf(cpu[45], 0.01),
		"pico_proceso_ms": snappedf(proc[45], 0.01), "pico_fisica_ms": snappedf(fis[45], 0.01),
		"llamadas": int(llamadas / 90.0), "triangulos": int(tris / 90.0), "objetos": int(objetos / 90.0)}


## La entrada y tres casillas pisables más, repartidas por alcance a pie desde la entrada (a 1/3, 2/3 y al final del recorrido en anchura).
func _sitios() -> Array:
	var c0: Vector2i = Terreno3D.celda_de(jugador.global_position)
	var res: Array = [c0]
	if not Terreno3D.en_mapa(c0):
		return res
	var vistos: Dictionary = {c0: true}
	var cola: Array = [c0]
	var i: int = 0
	while i < cola.size() and cola.size() < 20000:
		var c: Vector2i = cola[i]
		i += 1
		for v: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + v
			if vistos.has(q) or not Terreno3D.en_mapa(q) or Terreno3D.bloqueada(q) or Terreno3D.es_agua(q):
				continue
			vistos[q] = true
			cola.append(q)
	if cola.size() > 12:
		for k: int in [1, 2, 3]:
			res.append(cola[(cola.size() - 1) * k / 3])
	return res


## Esconde o apaga una categoría y devuelve cómo dejarla como estaba.
func _quitar(cat: String) -> Callable:
	var env: Environment = null
	for we in root.find_children("*", "WorldEnvironment", true, false):
		if (we as WorldEnvironment).environment != null:
			env = (we as WorldEnvironment).environment
	if env == null and root.get_camera_3d() != null:
		env = root.get_camera_3d().environment
	match cat:
		"sombra_sol":
			var soles: Array = root.find_children("*", "DirectionalLight3D", true, false).filter(func(l): return (l as Light3D).visible and (l as Light3D).shadow_enabled)
			for l in soles:
				(l as Light3D).shadow_enabled = false
			return func():
				for l in soles:
					(l as Light3D).shadow_enabled = true
		"sombras_puntuales":
			var con: Array = _luces().filter(func(l): return (l as Light3D).shadow_enabled)
			for l in con:
				(l as Light3D).shadow_enabled = false
			return func():
				for l in con:
					(l as Light3D).shadow_enabled = true
		"luces_puntuales":
			return _esconder(_luces())
		"decorado_lotes":
			return _esconder(maqueta.find_children("lote_*", "MultiMeshInstance3D", true, false))
		"agua":
			return _esconder(maqueta.find_children("*Agua*", "GeometryInstance3D", true, false))
		"hierba":
			return _esconder(maqueta.find_children("*ierba*", "GeometryInstance3D", true, false))
		"particulas":
			return _esconder(root.find_children("*", "GPUParticles3D", true, false) + root.find_children("*", "CPUParticles3D", true, false))
		"personajes":
			var pjs: Array = get_nodes_in_group("combate3d")
			pjs.append(jugador)
			return _esconder(pjs)
		"ssao":
			if env == null:
				return func(): pass
			var a: bool = env.ssao_enabled
			var b: bool = env.ssil_enabled
			env.ssao_enabled = false
			env.ssil_enabled = false
			return func():
				env.ssao_enabled = a
				env.ssil_enabled = b
		"glow":
			if env == null:
				return func(): pass
			var g: bool = env.glow_enabled
			env.glow_enabled = false
			return func(): env.glow_enabled = g
		"niebla":
			if env == null:
				return func(): pass
			var n1: bool = env.fog_enabled
			var n2: bool = env.volumetric_fog_enabled
			env.fog_enabled = false
			env.volumetric_fog_enabled = false
			return func():
				env.fog_enabled = n1
				env.volumetric_fog_enabled = n2
		"msaa":
			var m: Viewport.MSAA = root.msaa_3d
			root.msaa_3d = Viewport.MSAA_DISABLED
			return func(): root.msaa_3d = m
		"escala_075":
			var e: float = root.scaling_3d_scale
			root.scaling_3d_scale = 0.75
			return func(): root.scaling_3d_scale = e
	return func(): pass


func _luces() -> Array:
	return root.find_children("*", "Light3D", true, false).filter(func(l): return not l is DirectionalLight3D and (l as Light3D).visible)


func _esconder(nodos: Array) -> Callable:
	var antes: Array = []
	for n in nodos:
		if n is Node3D and is_instance_valid(n) and (n as Node3D).visible:
			(n as Node3D).visible = false
			antes.append(n)
	return func():
		for n in antes:
			if is_instance_valid(n):
				(n as Node3D).visible = true


## Qué hay en la escena, se vea o no: nodos, mallas sueltas, lotes y sus copias, luces (y cuántas con sombra) y partículas.
func _censo() -> Dictionary:
	var sueltas: int = 0
	var lotes: int = 0
	var copias: int = 0
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			lotes += 1
			copias += (n as MultiMeshInstance3D).multimesh.instance_count
		elif n is MeshInstance3D:
			sueltas += 1
	var luces: Array = _luces()
	return {"nodos": get_node_count(), "mallas_sueltas": sueltas, "lotes": lotes, "copias_en_lotes": copias,
		"luces_puntuales": luces.size(), "luces_con_sombra": luces.filter(func(l): return (l as Light3D).shadow_enabled).size(),
		"particulas": root.find_children("*", "GPUParticles3D", true, false).size() + root.find_children("*", "CPUParticles3D", true, false).size(),
		"enemigos": get_nodes_in_group("combate3d").size()}


## 22/12: las mallas y lotes dentro de la cámara, juntados por el recurso del que salen (la malla o la escena .glb/.tscn) y ordenados por triángulos.
func _grupos_a_la_vista() -> Array:
	var cam: Camera3D = root.get_camera_3d()
	if cam == null:
		return []
	var planos: Array[Plane] = cam.get_frustum()
	var por: Dictionary = {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = n
		if not gi.is_visible_in_tree() or not _en_camara(gi, planos):
			continue
		var malla: Mesh = null
		var copias: int = 1
		if gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			malla = (gi as MultiMeshInstance3D).multimesh.mesh
			copias = (gi as MultiMeshInstance3D).multimesh.visible_instance_count
			if copias < 0:
				copias = (gi as MultiMeshInstance3D).multimesh.instance_count
		elif gi is MeshInstance3D:
			malla = (gi as MeshInstance3D).mesh
		if malla == null:
			continue
		var de: String = malla.resource_path.get_slice("::", 0).get_file()
		if de == "":
			de = String(gi.name).rstrip("0123456789_@")
		if not por.has(de):
			por[de] = {"nombre": de, "nodos": [], "tris": 0}
		(por[de]["nodos"] as Array).append(gi)
		por[de]["tris"] += _tris(malla) * copias
	var lista: Array = por.values()
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tris"]) > int(b["tris"]))
	return lista


func _en_camara(gi: GeometryInstance3D, planos: Array[Plane]) -> bool:
	var caja: AABB = gi.global_transform * gi.get_aabb()
	for pl in planos:
		if pl.is_point_over(caja.get_support(-pl.normal)):
			return false
	return true


var _tris_de: Dictionary = {}

func _tris(m: Mesh) -> int:
	if _tris_de.has(m):
		return _tris_de[m]
	var n: int = 0
	if m is ArrayMesh:
		for s in m.get_surface_count():
			var i: int = (m as ArrayMesh).surface_get_array_index_len(s)
			n += (i if i > 0 else (m as ArrayMesh).surface_get_array_len(s)) / 3
	else:
		n = m.get_faces().size() / 3
	_tris_de[m] = n
	return n


## 22/12: las texturas que usan los materiales de la escena, de la que más memoria de vídeo ocupa a la que menos, y el total por carpeta. El motor no deja preguntar por
## todas las que tiene subidas: lo que falta hasta `vram_texturas_mb` son atlas de sombras, pantallas intermedias, sondas y texturas que retienen otros niveles.
const BITS: Dictionary = {Image.FORMAT_L8: 8, Image.FORMAT_LA8: 16, Image.FORMAT_R8: 8, Image.FORMAT_RG8: 16, Image.FORMAT_RGB8: 32, Image.FORMAT_RGBA8: 32, Image.FORMAT_RF: 32,
	Image.FORMAT_RGF: 64, Image.FORMAT_RGBAF: 128, Image.FORMAT_RH: 16, Image.FORMAT_RGH: 32, Image.FORMAT_RGBAH: 64, Image.FORMAT_DXT1: 4, Image.FORMAT_RGTC_R: 4}

func _texturas() -> Dictionary:
	var mats: Dictionary = {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = n
		if gi.material_override != null:
			mats[gi.material_override] = true
		if gi.material_overlay != null:
			mats[gi.material_overlay] = true
		var malla: Mesh = null
		if gi is MeshInstance3D:
			malla = (gi as MeshInstance3D).mesh
			for k in (gi as MeshInstance3D).get_surface_override_material_count():
				if (gi as MeshInstance3D).get_surface_override_material(k) != null:
					mats[(gi as MeshInstance3D).get_surface_override_material(k)] = true
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			malla = (gi as MultiMeshInstance3D).multimesh.mesh
		if malla != null:
			for k in malla.get_surface_count():
				if malla.surface_get_material(k) != null:
					mats[malla.surface_get_material(k)] = true
	var texs: Dictionary = {}
	for m0 in mats:
		var m: Material = m0
		while m != null:
			for pr: Dictionary in m.get_property_list():
				if int(pr["type"]) == TYPE_OBJECT and m.get(pr["name"]) is Texture:
					texs[m.get(pr["name"])] = true
			m = m.next_pass
	var lista: Array = []
	var total: float = 0.0
	var por: Dictionary = {}
	for x in texs:
		if not x is Texture2D:
			continue
		var tx: Texture2D = x
		var bits: int = int(BITS.get(RenderingServer.texture_get_format(tx.get_rid()), 8))          # BC7, BC5 y DXT5 son 8
		var mb: float = float(tx.get_width() * tx.get_height() * bits) / 8.0 * 1.333 / 1048576.0
		var ruta: String = tx.resource_path.trim_prefix("res://")
		total += mb
		lista.append([snappedf(mb, 0.1), tx.get_width(), tx.get_height(), ruta])
		var clave: String = "(hecha por código)" if ruta == "" else "/".join(ruta.get_slice("::", 0).split("/").slice(0, clampi(ruta.get_slice("::", 0).get_slice_count("/") - 1, 1, 3)))
		por[clave] = float(por.get(clave, 0.0)) + mb
	lista.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var carpetas: Array = []
	for k in por:
		carpetas.append([k, snappedf(por[k], 0.1)])
	carpetas.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	return {"cuantas": lista.size(), "materiales": mats.size(), "total_mb": snappedf(total, 0.1), "carpetas": carpetas.slice(0, 20), "mayores": lista.slice(0, TEXTURAS_LISTADAS)}
