extends "res://herramientas/escenario_base.gd"
## MS-237 (7/12/2026): lo que quedó sin comprobar del TECHO DE SOMBRA de las ruinas. NECESITA VENTANA (en headless no hay GPU):
##   godot --path . --resolution 1600x900 --script res://herramientas/medir_bruma_techo.gd -- [escena]
## 1 · COSTE de la bruma (FogVolume `BrumaTecho` + niebla volumétrica del entorno) y del techo (`TechoSombra`, solo sombra), con el tiempo de
##     render de GPU del viewport (el tiempo entre fotogramas está topado y no sirve): bruma y techo / sin bruma / sin bruma ni techo.
## 2 · HECHIZOS Y ESTADOS bajo la bruma: fuego, agua y tierra lanzados en la sala de salida, captura a 0,25 s y 1,5 s, con bruma y sin ella.
## 3 · LUCES de antorchas y faroles en penumbra: la misma vista con su energía ×1 y ×2 (en los ensayos del techo hubo que doblarlas).
## Salida: docs/capturas/techo_bruma/ (informe.txt y los .png).

const DIR: String = "res://docs/capturas/techo_bruma/"
const SEGUNDOS: float = 4.0

var _informe: PackedStringArray = []


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var escena: String = a[0] if a.size() > 0 else "res://escenas/PruebaRuinasGlifos.tscn"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var gi: FileAccess = FileAccess.open(DIR + ".gdignore", FileAccess.WRITE)
	if gi != null:
		gi.close()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await cargar(escena)
	if maqueta == null:
		return
	await avanzar_s(2.0)
	var vp: Viewport = root.get_viewport()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var brumas: Array = maqueta.find_children("BrumaTecho*", "FogVolume", true, false)
	var techos: Array = maqueta.find_children("TechoSombra*", "MultiMeshInstance3D", true, false)
	var env: Environment = _entorno()
	_linea("ESCENA %s · ventana %s · %s · %d brumas, %d techos" % [escena.get_file(), str(vp.get_visible_rect().size), RenderingServer.get_video_adapter_name(), brumas.size(), techos.size()])
	_ok("la escena tiene techo y bruma", brumas.size() > 0 and techos.size() > 0 and env != null)
	# 1 · coste
	var con: float = await _gpu_ms(vp)
	_bruma(brumas, env, false)
	var sin_bruma: float = await _gpu_ms(vp)
	for t in techos:
		(t as Node3D).visible = false
	var sin_nada: float = await _gpu_ms(vp)
	for t in techos:
		(t as Node3D).visible = true
	_bruma(brumas, env, true)
	_linea("GPU ms medio (%.0f s cada uno): con techo y bruma %.2f · sin bruma %.2f · sin bruma ni techo %.2f" % [SEGUNDOS, con, sin_bruma, sin_nada])
	_linea("  la bruma cuesta %.2f ms; la sombra del techo, %.2f ms" % [con - sin_bruma, sin_bruma - sin_nada])
	# 2 · hechizos bajo la bruma
	var origen: Vector2i = celda_jugador()
	for el in ["fuego", "agua", "tierra"]:
		for con_bruma in [true, false]:
			_bruma(brumas, env, con_bruma)
			colocar_jugador(origen)
			await avanzar_s(0.3)
			_ok("sale la flecha de %s (%s)" % [el, "con bruma" if con_bruma else "sin bruma"], lanzar(el, ["flecha"], Vector3(1, 0, 0)))
			await avanzar_s(0.25)
			_captura("hechizo_%s_%s_025" % [el, "bruma" if con_bruma else "sin_bruma"])
			await avanzar_s(1.25)
			_captura("hechizo_%s_%s_150" % [el, "bruma" if con_bruma else "sin_bruma"])
			await avanzar_s(3.0)
	_bruma(brumas, env, true)
	# 3 · luces ×1 y ×2 (en la vista del jugador y junto a la primera antorcha o farol con luz que haya)
	var luces: Array = []
	for l in maqueta.find_children("*", "OmniLight3D", true, false):
		if (l as OmniLight3D).visible and (l as OmniLight3D).light_energy > 0.0:
			luces.append(l)
	_linea("luces puntuales en la escena: %d" % luces.size())
	if not luces.is_empty():
		colocar_jugador(Terreno3D.celda_de((luces[0] as Node3D).global_position) + Vector2i(1, 1))
	await avanzar_s(1.0)
	_captura("luces_x1")
	for l in luces:
		(l as OmniLight3D).light_energy *= 2.0
	await avanzar_s(0.5)
	_captura("luces_x2")
	for l in luces:
		(l as OmniLight3D).light_energy *= 0.5
	var f := FileAccess.open(DIR + "informe.txt", FileAccess.WRITE)
	f.store_string("\n".join(_informe) + "\n")
	f.close()


func _entorno() -> Environment:
	if maqueta.get("_env") is Environment:
		return maqueta.get("_env")
	var we: WorldEnvironment = maqueta.find_children("*", "WorldEnvironment", true, false).front() if not maqueta.find_children("*", "WorldEnvironment", true, false).is_empty() else null
	if we != null:
		return we.environment
	var mundo: World3D = root.get_viewport().world_3d
	return mundo.environment if mundo != null else null


func _bruma(brumas: Array, env: Environment, si: bool) -> void:
	for b in brumas:
		(b as Node3D).visible = si
	if env != null:
		env.volumetric_fog_enabled = si


func _gpu_ms(vp: Viewport) -> float:
	await avanzar_s(1.0)
	var suma: float = 0.0
	var n: int = 0
	var inicio: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - inicio < int(SEGUNDOS * 1000.0):
		await process_frame
		suma += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
		n += 1
	return suma / maxf(float(n), 1.0)


func _captura(nombre: String) -> void:
	var im: Image = root.get_viewport().get_texture().get_image()
	im.save_png(ProjectSettings.globalize_path(DIR + nombre + ".png"))
	_linea("captura %s.png" % nombre)


func _linea(t: String) -> void:
	print(t)
	_informe.append(t)
