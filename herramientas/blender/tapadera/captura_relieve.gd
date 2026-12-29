extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · Capturas del RELIEVE de la tapadera (Pablo: «me da la impresión de que es textura pintada»). Con ventana:
##   tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/blender/tapadera/captura_relieve.gd -- antes|despues [ruta.glb]
## Deja en output/tapadera/: relieve_<x>.png (gris / con textura / al rojo, con luz rasante desde izquierda, derecha, arriba y abajo),
## giro_<x>.png (el goblin girando en PtTapadera: arriba de cerca, abajo a la cámara del juego) y cueva_<x>.png (lo mismo en la cueva).
## Sin ruta usa el GLB importado del juego; con ruta, ese GLB suelto (para comparar con el de antes).

const SALIDA: String = "res://output/tapadera/"
const CELDA := Vector2i(360, 360)
const CELDA_J := Vector2i(300, 300)
const GIRO: Array = [-60.0, -40.0, -20.0, 0.0, 20.0, 40.0]

const SoltarMateriales = preload("res://presentacion/soltar_materiales.gd")

var _cam: Camera3D = null
var _cam_juego: Camera3D = null


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var x: String = args[0] if args.size() > 0 else "despues"
	var ruta: String = args[1] if args.size() > 1 else ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	Flags.nuevo()
	Estado.nuevo()
	if x != "antes":
		await _relieve(x, ruta)       # relieve_antes.png se sacó antes de tocar el shader
	await _giro("giro_" + x, "res://escenas/PruebaPtTapadera.tscn")
	await _giro("cueva_" + x, "res://escenas/PruebaPtQuimicaCueva.tscn")


func _modelo(ruta: String) -> Node3D:
	if ruta == "":
		return (load(PiezaFuego3D.RUTA_TAPADERA) as PackedScene).instantiate() as Node3D
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	doc.append_from_file(ProjectSettings.globalize_path(ruta), estado)
	return doc.generate_scene(estado) as Node3D


func _relieve(x: String, ruta: String) -> void:
	var vp := SubViewport.new()
	vp.size = CELDA
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.19)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.28
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.light_energy = 1.35
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 6.0
	sol.shadow_bias = 0.02
	vp.add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.66
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 0.0, 3.0), Vector3.ZERO)
	cam.current = true
	var hoja := Image.create(CELDA.x * 4, CELDA.y * 3, false, Image.FORMAT_RGBA8)
	for fila in 3:
		var m: Node3D = _modelo(ruta)
		vp.add_child(m)
		if fila == 0:
			for n in m.find_children("*", "MeshInstance3D", true, false):
				var mi := n as MeshInstance3D
				var base := mi.get_active_material(0) as StandardMaterial3D
				var gris := StandardMaterial3D.new()
				gris.albedo_color = Color(0.55, 0.55, 0.55)
				gris.roughness = 0.55
				if base != null and base.normal_enabled:
					gris.normal_enabled = true
					gris.normal_texture = base.normal_texture
					gris.normal_scale = base.normal_scale
				mi.material_override = gris
		else:
			var viva := TapaderaViva3D.new()
			m.add_child(viva)
			viva.montar(m)
			viva.poner_calor(0.0 if fila == 1 else 0.72)
			viva.set_process(false)
		for col in 4:
			var d: Vector3 = [Vector3(-0.90, 0.0, 0.44), Vector3(0.90, 0.0, 0.44), Vector3(0.0, 0.90, 0.44), Vector3(0.0, -0.90, 0.44)][col]
			sol.look_at_from_position(d.normalized() * 3.0, Vector3.ZERO, Vector3.UP if absf(d.y) < 0.5 else Vector3.BACK)
			for _i in 5:
				await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			hoja.blit_rect(img, Rect2i(Vector2i.ZERO, CELDA), Vector2i(col * CELDA.x, fila * CELDA.y))
		SoltarMateriales.de(m)
		m.queue_free()
		await process_frame
	hoja.save_png(ProjectSettings.globalize_path(SALIDA + "relieve_%s.png" % x))
	vp.queue_free()
	print("hoja relieve_", x)


## El goblin con la tapadera girando bajo la luz del nivel.
func _giro(nombre: String, escena: String) -> void:
	await cargar(escena, true)
	if maqueta == null:
		return
	_cam_juego = root.get_camera_3d()
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 0.68
	maqueta.add_child(_cam)
	await avanzar_s(1.0)
	var g: Combate3D = null
	for n in get_nodes_in_group("combate3d"):
		var c := n as Combate3D
		if c.escudo != null and c.escudo.material == "metal" and (g == null or c.position.z > g.position.z):
			g = c
	if g == null:
		var celda: Vector2i = celda_jugador() + Vector2i(0, -2)
		g = Escudo3D.invocar_goblin_escudo(maqueta as Node3D, Terreno3D.centro_de(celda, Terreno3D.y_pies(celda)), jugador as Jugador3D, lanzador, "metal")
	g.quieto = true
	g.health = 1000.0
	g.vida_max = 1000.0
	colocar_jugador(Terreno3D.celda_de(g.position) + Vector2i(0, 1))
	_cam_juego.current = true
	if nombre.ends_with("_antes"):
		_como_antes(g.escudo._entero)
	await avanzar_s(2.5)
	var hoja := Image.create(CELDA_J.x * GIRO.size(), CELDA_J.y * 2, false, Image.FORMAT_RGBA8)
	for col in GIRO.size():
		var a: float = deg_to_rad(float(GIRO[col]))
		g.mirada = Vector3(sin(a), 0.0, cos(a))
		g.pj.mirar(g.mirada, 1.0)
		await avanzar_s(0.35)
		g.pj.mirar(g.mirada, 1.0)
		# De cerca: cámara quieta, siempre desde el mismo sitio; solo gira el goblin.
		_cam.current = true
		var c: Vector3 = g.escudo._entero.global_position if g.escudo != null and is_instance_valid(g.escudo._entero) else g.position + Vector3(0.0, 0.42, 0.0)
		_cam.look_at_from_position(c + Vector3(0.0, 0.35, 0.94).normalized() * 3.2, c)
		var img: Image = await _foto()
		var lado: int = img.get_height()
		var trozo: Image = img.get_region(Rect2i((img.get_width() - lado) / 2, 0, lado, lado))
		trozo.resize(CELDA_J.x, CELDA_J.y, Image.INTERPOLATE_LANCZOS)
		hoja.blit_rect(trozo, Rect2i(Vector2i.ZERO, CELDA_J), Vector2i(col * CELDA_J.x, 0))
		# A la cámara del juego, píxel a píxel.
		_cam_juego.current = true
		img = await _foto()
		var p: Vector2 = root.get_final_transform() * _cam_juego.unproject_position(g.position + Vector3(0.0, 0.35, 0.0))
		var medio := Vector2i(CELDA_J.x / 2, CELDA_J.y / 2)
		var esquina := Vector2i(clampi(int(p.x) - medio.x / 1, 0, img.get_width() - CELDA_J.x), clampi(int(p.y) - medio.y, 0, img.get_height() - CELDA_J.y))
		hoja.blit_rect(img.get_region(Rect2i(esquina, CELDA_J)), Rect2i(Vector2i.ZERO, CELDA_J), Vector2i(col * CELDA_J.x, CELDA_J.y))
	hoja.save_png(ProjectSettings.globalize_path(SALIDA + nombre + ".png"))
	print("hoja ", nombre)
	maqueta.queue_free()
	maqueta = null
	await avanzar(10)


## El «antes» de las tiras: el shader de HEAD (copiado a output/tapadera/antes.gdshader) y sus valores de entonces.
## Vale mientras el GLB publicado siga siendo el viejo.
func _como_antes(raiz: Node) -> void:
	var viejo := Shader.new()
	viejo.code = FileAccess.get_file_as_string(SALIDA + "antes.gdshader")
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).get_active_material(0) as ShaderMaterial
		if m == null or m.shader == null or not m.shader.resource_path.ends_with("tapadera_metal.gdshader"):
			continue
		m.shader = viejo
		m.set_shader_parameter("brillo_frio", 0.26)
		m.set_shader_parameter("metalico", 0.0)
		m.set_shader_parameter("rugosidad", 0.78)


func _foto() -> Image:
	for n in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img
