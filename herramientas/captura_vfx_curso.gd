extends SceneTree

## LÁMINAS DE COMPARACIÓN: TEXTURAS DEL CURSO EN LOS VFX ACTUALES (10/12/2026).
## Para cada fila coge un efecto del juego (FuegoToy, AguaToy, TierraToy), lo fotografía tal cual («actual») y luego
## con UNA de sus texturas de ruido (las de Le Lu, assets/vfx/lelu_noise) cambiada por una del curso (arte/vfx_curso).
## No toca los shaders ni los toys: cambia la textura en los materiales ya creados y la devuelve al acabar cada foto.
## Necesita ventana (sin --headless), no espera clics. Antes, importar: godot --headless --path . --import
##   godot --path . --script res://herramientas/captura_vfx_curso.gd -- [carpeta de salida] [fila]
## Luego la lámina con rótulos:  python herramientas/lamina_vfx_curso.py [carpeta de salida]

const TAM: Vector2i = Vector2i(560, 480)
const LELU: String = "res://assets/vfx/lelu_noise/"
const CURSO: String = "res://arte/vfx_curso/"

## [clave, efecto, textura actual, [candidatas del curso]]
const FILAS: Array = [
	["fuego_ruido", "fuego", "T_PerlinNoise_Tiled.png",
		["formas/t_voronoinoise001.tga", "ruidos/sbs/voronoi/voronoi_1.png", "ruidos/sbs/perlin/perlin_10.png"]],
	["fuego_lenguas", "fuego", "T_FirePanningCyl45.png",
		["patrones/vfx_pattern_0000.png", "ruidos/sbs/turbulence/turbulence_3.png", "ruidos/sbs/turbulence/turbulence_11.png"]],
	["agua_causticas", "agua", "T_Noise_Wf4.png",
		["ruidos/basicos/portal_08.png", "formas/t_voronoinoise002.tga", "ruidos/sbs/vein/vein_1.png"]],
	["agua_flujo", "agua", "T_Noise_W5i.png",
		["ruidos/luos_normales/t_noisenormal_01.png", "ruidos/sbs/swirl/swirl_1.png", "ruidos/sbs/turbulence/turbulence_11.png"]],
	["tierra_marca", "tierra", "T_Groundmark19.png",
		["ruidos/sbs/cracks/cracks_2.png", "ruidos/sbs/cracks/cracks_4.png", "ruidos/sbs/cracks/cracks_8.png"]],
]

var _dir: String = "docs/capturas/vfx_curso_2026-12-10"
var _lab: Node3D = null
var _cam: Camera3D = null
var _centro: Vector3 = Vector3.ZERO
var _cambios: Array = []      ## [material, parámetro, textura original]


func _initialize() -> void:
	_correr()


func _correr() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() > 0:
		_dir = a[0]
	var solo: String = a[1] if a.size() > 1 else ""
	if not _dir.is_absolute_path():
		_dir = ProjectSettings.globalize_path("res://" + _dir)
	DirAccess.make_dir_recursive_absolute(_dir)
	root.get_window().size = TAM
	root.get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_lab = (load("res://laboratorios/LabVfxComparativa3D.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_lab)
	await _seg(0.4)
	_lab.set("_panel_visible", false)
	_lab.call("limpiar")
	# El efecto va 4 m delante de la jugadora del lab, para que no salga en la foto.
	var pj: Node3D = _lab.get("_pj") as Node3D
	_centro = (pj.global_position if pj else Vector3.ZERO) + Vector3(0, 0, -4.0)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	_lab.add_child(_cam)
	_cam.make_current()
	var f: FileAccess = FileAccess.open(_dir.path_join("filas.txt"), FileAccess.WRITE)
	for fila in FILAS:
		f.store_line("%s|%s|%s" % [fila[0], fila[2], ",".join(fila[3])])
		if solo != "" and solo != fila[0]:
			continue
		await _fila(fila)
	f.close()
	print("CAPTURAS en " + _dir)
	quit()


func _fila(fila: Array) -> void:
	var clave: String = fila[0]
	var original: String = LELU + fila[2]
	await _foto(fila[1], original, null, "%s_0.png" % clave)
	var i: int = 1
	for c in fila[3]:
		var tex: Texture2D = load(CURSO + c) as Texture2D
		if tex == null:
			push_warning("no carga " + CURSO + c + " (¿falta importar?)")
		else:
			await _foto(fila[1], original, tex, "%s_%d.png" % [clave, i])
		i += 1


func _foto(cual: String, original: String, nueva: Texture2D, nombre: String) -> void:
	var e: Node3D = _crear(cual)
	_lab.add_child(e)
	e.global_position = _centro + (Vector3(0, 1.0, 0) if cual != "tierra" else Vector3.ZERO)
	_encuadrar(cual)
	if e.has_method("lanzar"):
		e.call("lanzar", -1.0)
	# Los materiales se crean al lanzar y algunos más tarde: se cambia la textura en cada fotograma hasta la foto.
	var espera_ms: int = 1600 if cual == "tierra" else 1200
	var hasta: int = Time.get_ticks_msec() + espera_ms
	while Time.get_ticks_msec() < hasta:
		if nueva:
			_cambiar(e, original, nueva)
		await process_frame
	await _seg(0.05)
	_guardar(nombre)
	_restaurar()
	e.queue_free()
	await _seg(0.3)


func _crear(cual: String) -> Node3D:
	match cual:
		"fuego":
			var f := FuegoToy.new()
			f.definir(FuegoToy.Figura.BOLA, 0.4, 0.4, 0.4, false)
			return f
		"agua":
			var w := AguaToy.new()
			w.definir(AguaToy.Figura.BOLA, 0.4, 0.4, 0.4, false)
			return w
		_:
			var ti := TierraToy.new()
			ti.definir(TierraToy.Figura.PILAR, 0.5, 1.5, 0.5, false)
			return ti


func _encuadrar(cual: String) -> void:
	var mira: Vector3 = _centro + Vector3(0, 1.0, 0)
	var desde: Vector3 = mira + Vector3(0, 0.6, 2.4)
	if cual == "tierra":
		# Desde arriba y más lejos: la marca del suelo es lo que se compara.
		mira = _centro + Vector3(0, 0.4, 0)
		desde = mira + Vector3(0, 3.2, 3.0)
	_cam.global_position = desde
	_cam.look_at(mira, Vector3.UP)


## Busca en todos los materiales del efecto los parámetros de textura que son `original` y pone `nueva`.
func _cambiar(n: Node, original: String, nueva: Texture2D) -> void:
	for m in _materiales(n):
		var sm := m as ShaderMaterial
		if sm == null or sm.shader == null:
			continue
		for u in sm.shader.get_shader_uniform_list():
			var nom: String = u["name"]
			var v: Variant = sm.get_shader_parameter(nom)
			if v is Texture2D and (v as Texture2D).resource_path == original:
				_cambios.append([sm, nom, v])
				sm.set_shader_parameter(nom, nueva)
	for h in n.get_children():
		_cambiar(h, original, nueva)


func _materiales(n: Node) -> Array:
	var r: Array = []
	if n is GeometryInstance3D:
		r.append((n as GeometryInstance3D).material_override)
		r.append((n as GeometryInstance3D).material_overlay)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				r.append(mi.get_surface_override_material(s))
				r.append(mi.mesh.surface_get_material(s))
	if n is GPUParticles3D:
		var p := n as GPUParticles3D
		r.append(p.process_material)
		for k in p.draw_passes:
			var me: Mesh = p.get("draw_pass_%d" % (k + 1))
			if me:
				for s in me.get_surface_count():
					r.append(me.surface_get_material(s))
	var todos: Array = []
	for m in r:
		var x: Material = m
		while x != null and not todos.has(x):
			todos.append(x)
			x = x.next_pass
	return todos


func _restaurar() -> void:
	for c in _cambios:
		(c[0] as ShaderMaterial).set_shader_parameter(c[1], c[2])
	_cambios.clear()


func _seg(s: float) -> void:
	await create_timer(s).timeout


func _guardar(nombre: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(nombre))
	print("captura " + nombre)
