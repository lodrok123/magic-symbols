extends "res://herramientas/escenario_base.gd"
## Desglose del coste de render de la cueva de prueba (7/12/2026, piloto de cueva V3). NECESITA VENTANA.
##
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/medir_piloto_cueva_v3.gd [-- escena=v2|v3]
##
## Mide el tiempo de GPU del viewport (no el tiempo entre fotogramas, que está topado a ~145 fps) en cuatro vistas, primero con todo y
## después quitando UNA categoría cada vez. Lo que más baja al quitarlo es lo que más cuesta. Deja el resultado en
## docs/capturas/piloto_cueva_v3_2026-12-07/coste_<escena>.json y lo imprime con «COSTE».
const DIR := "res://docs/capturas/piloto_cueva_v3_2026-12-07"
const VISTAS: Array = [
	["galeria", Vector2i(18, 15), 0.0, 3],
	["charca", Vector2i(28, 21), 0.0, 3],
	["mina", Vector2i(35, 29), 0.0, 3],
	["panoramica", Vector2i(28, 22), 0.0, 0],
]
## Categorías que se quitan de una en una.
const CATEGORIAS: Array = ["todo", "sombras_puntuales", "luces_puntuales", "atrezo", "paredes", "agua", "vestido_piloto", "ssao", "glow", "niebla", "msaa"]

var _vp: RID
var _escena := "v2"


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	LuzTitila3D.activo = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("escena="):
			_escena = String(a).substr(7)
	var ruta := "res://laboratorios/piloto_cueva/PilotoCueva%s.tscn" % _escena.to_upper()
	await cargar(ruta, false, 2400)
	if maqueta == null:
		return
	var marca := "v3_listo" if _escena == "v3" else "v2_listo"
	var t0 := Time.get_ticks_msec()
	while not bool(maqueta.get(marca)) and Time.get_ticks_msec() - t0 < 150000:
		await process_frame
	_ok("el piloto está listo", bool(maqueta.get(marca)))
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(200)
	_vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	var res: Array = []
	for v in VISTAS:
		colocar_jugador(v[1])
		maqueta.call("fijar_modo", 1, v[3])
		maqueta.set("_giro_cam", v[2])
		maqueta.set("_camara_salto", true)
		await avanzar(90)
		var base := 0.0
		for cat in CATEGORIAS:
			var deshacer: Callable = _quitar(cat)
			await avanzar(30)
			var ms: float = await _mediana_gpu()
			deshacer.call()
			if cat == "todo":
				base = ms
			var r := {"vista": v[0], "quita": cat, "gpu_ms": snappedf(ms, 0.01), "ahorra_ms": snappedf(base - ms, 0.01)}
			res.append(r)
			print("COSTE ", JSON.stringify(r))
	var f := FileAccess.open(DIR + "/coste_%s.json" % _escena, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(res, "\t"))


func _mediana_gpu() -> float:
	var gpu: Array[float] = []
	for _k in 90:
		await process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
	gpu.sort()
	return gpu[45]


## Esconde o apaga una categoría y devuelve cómo dejarla como estaba.
func _quitar(cat: String) -> Callable:
	var env: Environment = maqueta.get("_env") as Environment
	var luces: Array = []
	for nd in maqueta.find_children("*", "Light3D", true, false):
		if not nd is DirectionalLight3D and (nd as Light3D).visible:
			luces.append(nd)
	match cat:
		"sombras_puntuales":
			var con: Array = luces.filter(func(l): return (l as Light3D).shadow_enabled)
			for l in con:
				(l as Light3D).shadow_enabled = false
			return func():
				for l in con:
					(l as Light3D).shadow_enabled = true
		"luces_puntuales":
			for l in luces:
				(l as Light3D).visible = false
			return func():
				for l in luces:
					(l as Light3D).visible = true
		"atrezo":
			return _esconder([maqueta.get("_props")])
		"paredes":
			var lab: Node = maqueta.get("_pc_lab")
			return _esconder(lab.get("_paredes") if lab != null else [])
		"agua":
			var aguas: Array = maqueta.find_children("*Agua*", "GeometryInstance3D", true, false)
			return _esconder(aguas)
		"vestido_piloto":
			var v: Array = []
			for n in ["VestidoPilotoCuevaV2", "VestidoPilotoCuevaV3"]:
				var nd: Node = maqueta.get_node_or_null(n)
				if nd != null:
					v.append(nd)
			return _esconder(v)
		"ssao":
			var a: bool = env.ssao_enabled
			env.ssao_enabled = false
			return func(): env.ssao_enabled = a
		"glow":
			var g: bool = env.glow_enabled
			env.glow_enabled = false
			return func(): env.glow_enabled = g
		"niebla":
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
	return func(): pass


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
