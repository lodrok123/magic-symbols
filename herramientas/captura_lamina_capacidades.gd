extends "res://herramientas/escenario_base.gd"
## LÁMINA COMPARATIVA DE CAPACIDADES (17/12/2026, docs/AUDITORIA_CAPACIDADES_2026-12-17.md). NECESITA VENTANA (sin GPU no hay imagen).
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_lamina_capacidades.gd -- <escena.tscn> <carpeta>
## Carga el nivel tal cual (cámara A, luz de serie), saca la foto «base» y luego una foto por variante: cada una cambia UNA cosa del motor,
## se hace la foto y se deshace antes de la siguiente. Para cada variante mide el tiempo de GPU del viewport (media de N fotogramas),
## que es el coste real en esta máquina (el tiempo entre fotogramas está topado). Escribe `medidas.json` en la carpeta.
## Lo que no es un ajuste del motor (anti-tiling, ragdoll, fractura, audio) no sale aquí: en la lámina va sin foto.
## Las nubes y la LUT son PROTOTIPOS para ver la idea (un Decal con ruido y un degradado de color), no la versión final.

## 17/12 (F0 del plan de capacidades): tercer argumento `modo`:
##   lamina  (por defecto) las variantes de la lámina comparativa;
##   diag    desglose del coste de GPU: cada variante QUITA una cosa (sombras, SSAO, MSAA, hierba y matas en MultiMesh, partículas) o baja la
##           resolución 3D a la mitad. Si quitar algo no cambia la cifra, eso no es lo que pesa (regla de medir-coste-gpu-real);
##   capacidades  «sin» y «con» las mejoras de Capacidades3D (presentacion/capacidades_3d.gd), para el antes y después del playtest.
## La GPU se da como MEDIANA de N_VENTANAS ventanas de N_MEDIDA fotogramas (la media varía ±1,5 ms entre pasadas iguales).
## Solo se ocultan las capas de lienzo del HUD (capa ≥ 2): la viñeta, el tilt-shift y el pulso de pantalla salen en la foto, como en el juego.

const T_ASENTAR: float = 3.0
const N_MEDIDA: int = 40
const N_VENTANAS: int = 3
const VARIANTES: Array[String] = ["base", "niebla_altura", "ssil", "lut_bioma", "sombra_blanda_pcss", "mezcla_cascadas", "sombras_nubes", "smaa", "fsr2_67"]
const VARIANTES_DIAG: Array[String] = ["base", "sin_sombras", "sin_ssao", "sin_msaa", "sin_multimesh", "sin_particulas", "escala_50", "base_otra_vez"]
const VARIANTES_CAPACIDADES: Array[String] = ["sin_capacidades", "con_capacidades"]
var _ocultos: Array = []

var _dir: String = "res://docs/capturas/lamina_capacidades"
var _env: Environment = null
var _sol: DirectionalLight3D = null
var _medidas: Dictionary = {}
var _antes: Dictionary = {}
var _nubes: Decal = null


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var ruta: String = a[0] if a.size() > 0 else "res://escenas/PruebaDemoNovedades.tscn"
	if a.size() > 1:
		_dir = a[1]
	DirAccess.make_dir_recursive_absolute(_dir)
	var gi: FileAccess = FileAccess.open(_dir.path_join(".gdignore"), FileAccess.WRITE)
	if gi != null:
		gi.close()
	Flags.nuevo()
	Misiones.nuevo()
	await cargar(ruta, true)
	if maqueta == null or jugador == null:
		print("ERROR: no cargó ", ruta)
		return
	_ocultar_ui(root)
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	_env = _buscar_entorno()
	_sol = _buscar_sol()
	print("entorno=", _env != null, " sol=", _sol != null)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport().get_viewport_rid(), true)
	await avanzar_s(T_ASENTAR)
	var modo: String = a[2] if a.size() > 2 else "lamina"
	var lista: Array[String] = VARIANTES
	if modo == "piezas":                      # coste de cada pieza de Capacidades3D: todo encendido menos esa
		lista = ["con_capacidades", "pieza_SUELO_HEX", "pieza_NUBES", "pieza_LUT", "pieza_AA_SMAA", "pieza_REALCE_JUGADORA",
			"pieza_SOMBRAS_FINAS", "pieza_HACES_CUEVA", "pieza_FONDO_SIN_SOMBRA", "sin_capacidades", "con_otra_vez"]
	elif modo == "diag_mm":                     # quitar cada grupo de MultiMesh por separado (nombre del nodo o de su padre)
		lista = ["base", "sin_mm_TechoSombra", "sin_mm_MusgoCueva", "sin_mm_VestidoPilotoCuevaV4", "sin_mm_VestidoPilotoCuevaV3",
			"sin_mm_VestidoPilotoCuevaV2", "sin_mm_Decorado", "base_otra_vez"]
		modo = "diag"
	elif modo == "diag":
		lista = VARIANTES_DIAG
	if modo == "diag":
		if a.size() > 3:
			var xy2: PackedStringArray = a[3].split(",")
			colocar_jugador(Vector2i(int(xy2[0]), int(xy2[1])))
			await avanzar_s(3.0)
	elif modo == "capacidades":
		lista = VARIANTES_CAPACIDADES
		# Cuarto argumento opcional: casilla «x,y» donde poner a la jugadora (si no, donde empieza el nivel; en la cueva su sala ya tiene haz).
		if a.size() > 3 and a[3] == "inicio":
			pass                                  # donde empieza el nivel
		elif a.size() > 3:
			var xy: PackedStringArray = a[3].split(",")
			colocar_jugador(Vector2i(int(xy[0]), int(xy[1])))
			await avanzar_s(3.0)
		elif maqueta.get_node_or_null("Capacidades3D/HazCueva0") != null:
			# Cueva: el haz con más suelo libre hacia la cámara (al sur), para que la cámara no choque con un muro y se acerque.
			var mapa: PackedStringArray = maqueta.get("_mapa")
			var mejor: Vector2i = Vector2i(-1, -1)
			var mejor_n: int = -1
			for h in maqueta.get_node("Capacidades3D").get_children():
				if not String(h.name).begins_with("HazCueva"):
					continue
				var c := Vector2i(floori((h as Node3D).global_position.x / Terreno3D.casilla), floori((h as Node3D).global_position.z / Terreno3D.casilla))
				var n: int = 0
				for dy in range(1, 9):
					for dx in range(-2, 3):
						var y: int = c.y + dy
						var x: int = c.x + dx
						if y < mapa.size() and x >= 0 and x < mapa[y].length() and ".g".contains(mapa[y][x]):
							n += 1
				if n > mejor_n:
					mejor_n = n
					mejor = c
			print("haz elegido para la foto: ", mejor, " (", mejor_n, " casillas libres)")
			colocar_jugador(mejor + Vector2i(0, 4))
			await avanzar_s(3.0)
	for v in lista:
		if not _se_puede(v):
			print("salta ", v)
			_medidas[v] = {"no_disponible": true}
			continue
		await _poner(v)
		await avanzar_s(1.2)
		await _medir_y_foto(v)
		_quitar(v)
		await avanzar(4)
	var f: FileAccess = FileAccess.open(_dir.path_join("medidas.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(_medidas, "  "))
	f.close()
	print("hecho: ", _dir)


func _smaa() -> int:
	var c: PackedStringArray = ClassDB.class_get_enum_constants("Viewport", "ScreenSpaceAA")
	if c.has("SCREEN_SPACE_AA_SMAA"):
		return ClassDB.class_get_integer_constant("Viewport", "SCREEN_SPACE_AA_SMAA")
	return -1


func _se_puede(v: String) -> bool:
	match v:
		"niebla_altura", "ssil", "lut_bioma":
			return _env != null
		"sombra_blanda_pcss", "mezcla_cascadas":
			return _sol != null
		"smaa":
			return _smaa() >= 0
	return true


func _poner(v: String) -> void:
	var vp: Viewport = root.get_viewport()
	match v:
		"niebla_altura":
			for k in ["fog_enabled", "fog_density", "fog_height", "fog_height_density", "fog_aerial_perspective", "fog_light_color", "fog_sky_affect"]:
				_antes[k] = _env.get(k)
			_env.fog_enabled = true
			_env.fog_density = 0.018
			_env.fog_height = 0.8
			_env.fog_height_density = 0.7
			_env.fog_aerial_perspective = 0.8
			_env.fog_sky_affect = 0.3
			_env.fog_light_color = _color_ambiente().lerp(Color(0.85, 0.88, 0.95), 0.4)
		"ssil":
			_antes["ssil_enabled"] = _env.ssil_enabled
			_antes["ssil_intensity"] = _env.ssil_intensity
			_env.ssil_enabled = true
			_env.ssil_intensity = 1.5
		"lut_bioma":
			for k in ["adjustment_enabled", "adjustment_color_correction", "adjustment_contrast", "adjustment_saturation", "adjustment_brightness"]:
				_antes[k] = _env.get(k)
			_env.adjustment_enabled = true
			_env.adjustment_color_correction = _lut_calida()
			_env.adjustment_contrast = 1.05
			_env.adjustment_saturation = 1.0
			_env.adjustment_brightness = 1.0
		"sombra_blanda_pcss":
			_antes["light_angular_distance"] = _sol.light_angular_distance
			_sol.light_angular_distance = 3.0
		"mezcla_cascadas":
			_antes["directional_shadow_blend_splits"] = _sol.directional_shadow_blend_splits
			_sol.directional_shadow_blend_splits = true
		"sombras_nubes":
			_nubes = _decal_nubes()
			maqueta.add_child(_nubes)
			_nubes.global_position = jugador.global_position + Vector3(0.0, 4.0, 0.0)
		"smaa":
			_antes["screen_space_aa"] = vp.screen_space_aa
			vp.screen_space_aa = _smaa() as Viewport.ScreenSpaceAA
		"fsr2_67":
			_antes["scaling_3d_mode"] = vp.scaling_3d_mode
			_antes["scaling_3d_scale"] = vp.scaling_3d_scale
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
			vp.scaling_3d_scale = 0.67
		# --- diag: cada una QUITA algo ---
		"sin_sombras":
			for n in root.find_children("*", "Light3D", true, false):
				if (n as Light3D).shadow_enabled:
					_ocultos.append([n, "shadow_enabled", true])
					(n as Light3D).shadow_enabled = false
		"sin_ssao":
			if _env != null:
				_antes["ssao_enabled"] = _env.ssao_enabled
				_env.ssao_enabled = false
		"sin_msaa":
			_antes["msaa_3d"] = vp.msaa_3d
			vp.msaa_3d = Viewport.MSAA_DISABLED
		"sin_multimesh":
			for n in root.find_children("*", "MultiMeshInstance3D", true, false):
				if (n as Node3D).visible:
					_ocultos.append([n, "visible", true])
					(n as Node3D).visible = false
		_ when v.begins_with("sin_mm_"):
			var clave: String = v.trim_prefix("sin_mm_")
			for n in root.find_children("*", "MultiMeshInstance3D", true, false):
				if ((String(n.name).begins_with(clave) or String(n.get_parent().name).begins_with(clave))) and (n as Node3D).visible:
					_ocultos.append([n, "visible", true])
					(n as Node3D).visible = false
		"sin_particulas":
			for n in root.find_children("*", "GPUParticles3D", true, false) + root.find_children("*", "CPUParticles3D", true, false):
				if (n as Node3D).visible:
					_ocultos.append([n, "visible", true])
					(n as Node3D).visible = false
		"escala_50":
			_antes["scaling_3d_mode"] = vp.scaling_3d_mode
			_antes["scaling_3d_scale"] = vp.scaling_3d_scale
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 0.5
		# --- capacidades: sin y con las mejoras de Capacidades3D ---
		"sin_capacidades":
			Capacidades3D.activar_en(maqueta, false)
		"con_capacidades", "con_otra_vez":
			Capacidades3D.activar_en(maqueta, true)
		_ when v.begins_with("pieza_"):
			Capacidades3D.activar_en(maqueta, false)
			await avanzar(3)
			Capacidades3D.pieza(v.trim_prefix("pieza_"), false)
			Capacidades3D.activar_en(maqueta, true)
			await avanzar(3)
			Capacidades3D.pieza(v.trim_prefix("pieza_"), true)


func _quitar(v: String) -> void:
	for o in _ocultos:
		if is_instance_valid(o[0]):
			(o[0] as Object).set(o[1], o[2])
	_ocultos.clear()
	var destino: Object = null
	match v:
		"sin_ssao":
			destino = _env
		"sin_msaa", "escala_50":
			destino = root.get_viewport()
		"niebla_altura", "ssil", "lut_bioma":
			destino = _env
		"sombra_blanda_pcss", "mezcla_cascadas":
			destino = _sol
		"smaa", "fsr2_67":
			destino = root.get_viewport()
		"sombras_nubes":
			if _nubes != null:
				_nubes.queue_free()
				_nubes = null
	if destino != null:
		for k in _antes:
			destino.set(k, _antes[k])
	_antes.clear()


func _medir_y_foto(nombre: String) -> void:
	var rid: RID = root.get_viewport().get_viewport_rid()
	var ventanas: Array[float] = []
	var peor: float = 0.0
	for w in N_VENTANAS:
		var suma: float = 0.0
		for i in N_MEDIDA:
			await avanzar(1)
			var ms: float = RenderingServer.viewport_get_measured_render_time_gpu(rid)
			suma += ms
			peor = maxf(peor, ms)
		ventanas.append(suma / N_MEDIDA)
	ventanas.sort()
	_medidas[nombre] = {"gpu_ms": snappedf(ventanas[ventanas.size() / 2], 0.01), "gpu_ms_peor": snappedf(peor, 0.01),
			"ventanas": ventanas.map(func(x): return snappedf(x, 0.01))}
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	if cam != null and jugador != null:            # para el medidor de look (herramientas/medidor_look.py): dónde está la jugadora en la foto
		var pj: Vector2 = cam.unproject_position(jugador.global_position + Vector3(0.0, 0.9, 0.0))
		pj *= Vector2(root.get_viewport().get_texture().get_size()) / root.get_viewport().get_visible_rect().size     # la foto sale a la resolución de la ventana
		_medidas[nombre]["jugadora_px"] = [roundi(pj.x), roundi(pj.y)]
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("foto ", nombre, " gpu=", _medidas[nombre]["gpu_ms"], " ms")


func _buscar_entorno() -> Environment:
	for n in root.find_children("*", "WorldEnvironment", true, false):
		var we: WorldEnvironment = n as WorldEnvironment
		if we.environment != null:
			return we.environment
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	if cam != null and cam.environment != null:
		return cam.environment
	return null


func _buscar_sol() -> DirectionalLight3D:
	var mejor: DirectionalLight3D = null
	for n in root.find_children("*", "DirectionalLight3D", true, false):
		var d: DirectionalLight3D = n as DirectionalLight3D
		if d.visible and d.shadow_enabled and (mejor == null or d.light_energy > mejor.light_energy):
			mejor = d
	return mejor


func _color_ambiente() -> Color:
	if _env != null and _env.sky != null and _env.sky.sky_material is ProceduralSkyMaterial:
		return (_env.sky.sky_material as ProceduralSkyMaterial).sky_horizon_color
	return Color(0.7, 0.75, 0.8)


## LUT de prueba: sombras hacia azul verdoso, luces neutras sin amarillo (el «color script» de un bosque en sombra).
func _lut_calida() -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.06, 0.08))
	g.set_color(1, Color(1.0, 0.98, 0.95))
	g.add_point(0.35, Color(0.30, 0.36, 0.34))
	g.add_point(0.7, Color(0.72, 0.75, 0.71))
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 256
	return t


## Prototipo de sombras de nubes: un Decal grande con ruido que oscurece el albedo desde arriba.
func _decal_nubes() -> Decal:
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.008
	ruido.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.noise = ruido
	var g := Gradient.new()
	g.set_color(0, Color(0.0, 0.02, 0.06, 0.85))
	g.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	g.add_point(0.45, Color(0.0, 0.02, 0.06, 0.75))
	g.add_point(0.6, Color(0.0, 0.0, 0.0, 0.0))
	tex.color_ramp = g
	var d := Decal.new()
	d.size = Vector3(60.0, 14.0, 60.0)
	d.texture_albedo = tex
	d.albedo_mix = 1.0
	d.upper_fade = 0.0
	d.lower_fade = 0.0
	return d


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer and (h as CanvasLayer).layer >= 1:      # el HUD (capa ≥ 1); la viñeta y el tilt-shift (capa 0) se quedan, como en el juego
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
