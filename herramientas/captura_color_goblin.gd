extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · EL COLOR DE LOS GOBLINS, medido por capas: los cuatro (guerrero, espadachín, asesino y el de la tapadera) en el mismo sitio, con la misma cámara,
## en la cueva (PtTapadera) y en un bosque de día. De cada uno saca cuatro pasadas: «juego» (lo que se ve), «sin_rim», «sin_rim_matcap» y «textura» (el albedo que
## entra en la luz), y apunta la mediana de piel, chaleco, pantalón, cuerda y cuero en los MISMOS píxeles de las cuatro (se clasifican en la pasada «textura»).
## Deja en output/guerrero_tapadera/godot/color/ (o en la carpeta que diga el primer argumento, para comparar antes y después).
## CON VENTANA:  powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_color_goblin -Ventana [-Extra "antes"]

const IDS: Array = ["goblin_warrior_chibi", "goblin_espadachin", "goblin_asesino", "goblin_tapadero"]
const CELDA := Vector2i(420, 520)
const NIVELES: Array = [["cueva", "res://escenas/PruebaPtTapadera.tscn"], ["bosque", "res://escenas/PruebaBosque01.tscn"]]
const CLASES: Array = ["piel", "chaleco", "pantalon", "cuerda", "cuero"]

var _vp: SubViewport = null
var _cam: Camera3D = null
var _sufijo: String = "despues"


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_sufijo = args[0]
	var salida: String = "res://output/guerrero_tapadera/godot/color/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(salida))
	for nivel in NIVELES:
		Flags.nuevo()
		Estado.nuevo()
		await cargar(nivel[1], true)
		if maqueta == null:
			return
		if _vp == null:
			_vp = SubViewport.new()
			_vp.size = CELDA
			_vp.msaa_3d = Viewport.MSAA_4X
			_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(_vp)
			_cam = Camera3D.new()
			_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			_vp.add_child(_cam)
		_vp.world_3d = root.world_3d
		_cam.current = true
		await avanzar_s(1.0)
		var casilla: Vector2i = Terreno3D.celda_de(jugador.position) + Vector2i(0, -2)
		if nivel[0] == "cueva":
			var viejo: Combate3D = null
			for n in get_nodes_in_group("combate3d"):
				var c: Combate3D = n as Combate3D
				if c.escudo != null and c.escudo.material == "metal" and (viejo == null or c.position.z > viejo.position.z):
					viejo = c
			casilla = Terreno3D.celda_de(viejo.position)
		for n in get_nodes_in_group("combate3d"):
			var c: Combate3D = n as Combate3D
			c.pj.visible = false
			c.pj.position = Vector3(0.0, -50.0, 0.0)
			c.position = c.pj.position
			c.process_mode = Node.PROCESS_MODE_DISABLED
			c.pj.process_mode = Node.PROCESS_MODE_DISABLED
		if nivel[0] == "cueva":
			colocar_jugador(casilla + Vector2i(0, 2))
		var pos: Vector3 = Terreno3D.centro_de(casilla, Terreno3D.y_pies(casilla))
		var fotos: Array = []
		for id in IDS:
			var modelo: Pj3D = (maqueta as Node3D).call("_personaje", [id], pos)
			var g: Combate3D = Combate3D.equipar(modelo, maqueta as Node3D, jugador as Jugador3D, lanzador)
			g.quieto = true
			if _sufijo == "antes" and id == "goblin_tapadero":
				g.tinte = Color(1.12, 0.9, 0.85)          # el tinte cálido de serie, para enseñar cómo salía
				g._aplicar_tinte(g.tinte)
			g.health = 1000.0
			g.mirada = Vector3(0.0, 0.0, 1.0)
			g.pj.mirar(g.mirada, 1.0)
			g.pj.jugar("idle")
			await avanzar_s(1.2)
			g.set_physics_process(false)
			g.set_process(false)
			g.pj.arbol().active = false
			g.pj._ap.active = true
			g.pj._ap.play(g.pj.clip_de("idle"))
			g.pj._ap.seek(0.5, true)
			g.pj._ap.pause()
			var cuatro: Array = await _medir(nivel[0], id, g)
			(cuatro[0] as Image).save_png(ProjectSettings.globalize_path(salida + "j_%s_%s_%s.png" % [nivel[0], id, _sufijo]))
			fotos.append_array(cuatro)
			g.pj.visible = false
			g.queue_free()
			g.pj.queue_free()
			await avanzar(4)
		var hoja := Image.create(CELDA.x * 4, CELDA.y * IDS.size(), false, Image.FORMAT_RGBA8)
		for i in fotos.size():
			hoja.blit_rect(fotos[i], Rect2i(Vector2i.ZERO, CELDA), Vector2i((i % 4) * CELDA.x, (i / 4) * CELDA.y))
		hoja.save_png(ProjectSettings.globalize_path(salida + "%s_%s.png" % [nivel[0], _sufijo]))
	_componer(salida)


## color.png: la lámina a la izquierda; arriba «antes», abajo «después»; en cada fila, los cuatro en el bosque y los cuatro en la cueva
## (guerrero, espadachín, asesino, tapadera). Sale cuando están las dos tandas.
func _componer(salida: String) -> void:
	var lamina := Image.load_from_file(ProjectSettings.globalize_path("res://docs/conceptos/guerrero_tapadera/3.webp"))
	lamina.convert(Image.FORMAT_RGBA8)
	var trozo: Image = lamina.get_region(Rect2i(650, 70, 550, 745))
	var ancho_l: int = 767
	trozo.resize(ancho_l, CELDA.y * 2, Image.INTERPOLATE_LANCZOS)
	var sep: int = 16
	var hoja := Image.create(ancho_l + sep + CELDA.x * 8 + sep, CELDA.y * 2 + sep, false, Image.FORMAT_RGBA8)
	hoja.fill(Color(0.9, 0.9, 0.9))
	hoja.blit_rect(trozo, Rect2i(Vector2i.ZERO, trozo.get_size()), Vector2i.ZERO)
	for fila in 2:
		for n in 2:
			for i in IDS.size():
				var ruta: String = salida + "j_%s_%s_%s.png" % [["bosque", "cueva"][n], IDS[i], ["antes", "despues"][fila]]
				if not FileAccess.file_exists(ruta):
					return
				var foto := Image.load_from_file(ProjectSettings.globalize_path(ruta))
				foto.convert(Image.FORMAT_RGBA8)
				hoja.blit_rect(foto, Rect2i(Vector2i.ZERO, CELDA), Vector2i(ancho_l + sep + n * (CELDA.x * 4 + sep) + i * CELDA.x, fila * (CELDA.y + sep)))
	hoja.save_png(ProjectSettings.globalize_path("res://output/guerrero_tapadera/godot/color.png"))
	print("color.png")


func _foto() -> Image:
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _medir(nivel: String, id: String, g: Combate3D) -> Array:
	_cam.size = 1.15
	var c: Vector3 = g.pj.global_position + Vector3(0.0, 0.44, 0.0)
	var desde := Vector3(0.26, 0.3, 1.0).normalized() * 4.0
	_cam.look_at_from_position(c + desde, c)
	_cam.near = 2.6
	var sms: Array = []
	for par in g.pj._juguete:
		sms.append(par[1])
	for pieza in g.pj._equipo:
		for n in pieza.find_children("*", "MeshInstance3D", true, false) + ([pieza] if pieza is MeshInstance3D else []):
			var mi := n as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				if mi.get_active_material(i) is ShaderMaterial:
					sms.append(mi.get_active_material(i))
	var juego: Image = await _foto()
	var siguientes: Array = []
	for m in sms:
		siguientes.append(m.next_pass)
		m.next_pass = null
	var sin_rim: Image = await _foto()
	var brillos: Array = []
	for m in sms:
		brillos.append(m.get_shader_parameter("matcap_intensidad"))
		m.set_shader_parameter("matcap_intensidad", 0.0)
	var sin_matcap: Image = await _foto()
	_vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	var textura: Image = await _foto()
	g.pj.visible = false
	var fondo: Image = await _foto()
	g.pj.visible = true
	# Las mismas dos, sin el grado de color del nivel (tonemap y ajustes): el entorno de la cámara manda sobre el del mundo.
	var we: Environment = root.world_3d.environment if root.world_3d.environment != null else root.world_3d.fallback_environment
	if we != null:
		if id == IDS[0]:
			print("ENTORNO %s: tonemap %d exposición %.2f blanco %.2f · ajustes %s brillo %.2f contraste %.2f saturación %.2f lut %s · ambiente %s × %.2f · glow %s" % [nivel, we.tonemap_mode, we.tonemap_exposure, we.tonemap_white,
				we.adjustment_enabled, we.adjustment_brightness, we.adjustment_contrast, we.adjustment_saturation, we.adjustment_color_correction != null, we.ambient_light_color, we.ambient_light_energy, we.glow_enabled])
		var neutro: Environment = we.duplicate() as Environment
		neutro.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		neutro.tonemap_exposure = 1.0
		neutro.adjustment_enabled = false
		neutro.glow_enabled = false
		neutro.fog_enabled = false
		_cam.environment = neutro
	var textura_sg: Image = await _foto()
	_vp.debug_draw = Viewport.DEBUG_DRAW_DISABLED
	var sg: Image = await _foto()
	_cam.environment = null
	for m in sms:
		if m.get_shader_parameter("albedo_color") != Color.WHITE or int(m.get_shader_parameter("sumicio") if m.get_shader_parameter("sumicio") != null else 0) != 0:
			print("TINTE ", id, " ", m.get_shader_parameter("albedo_color"), " sumicio ", m.get_shader_parameter("sumicio"))
	for i in sms.size():
		sms[i].next_pass = siguientes[i]
		sms[i].set_shader_parameter("matcap_intensidad", brillos[i])

	var pix: Dictionary = {}
	for cl in CLASES:
		pix[cl] = []
	for y in range(0, CELDA.y):
		for x in range(0, CELDA.x):
			var t: Color = textura_sg.get_pixel(x, y)
			var f: Color = fondo.get_pixel(x, y)
			var t0: Color = textura.get_pixel(x, y)
			if absf(t0.r - f.r) + absf(t0.g - f.g) + absf(t0.b - f.b) < 0.03:
				continue
			var cl: String = _clase(t)
			if cl != "":
				(pix[cl] as Array).append(Vector2i(x, y))
	for cl in CLASES:
		var lista: Array = pix[cl]
		if lista.size() < 80:
			print("COLOR %-6s %-21s %-8s (%d píxeles: no hay)" % [nivel, id, cl, lista.size()])
			continue
		var linea: String = "COLOR %-6s %-21s %-8s" % [nivel, id, cl]
		for par in [["textura", textura], ["juego", juego], ["sin_rim", sin_rim], ["sin_rim_matcap", sin_matcap], ["textura_sin_grado", textura_sg], ["sin_grado", sg]]:
			var img: Image = par[1]
			var rr: Array = []
			var gg: Array = []
			var bb: Array = []
			var quemados: int = 0
			for p in lista:
				var q: Color = img.get_pixelv(p)
				rr.append(q.r8)
				gg.append(q.g8)
				bb.append(q.b8)
				if maxi(q.r8, q.g8) >= 250:
					quemados += 1
			rr.sort()
			gg.sort()
			bb.sort()
			var m: int = lista.size() / 2
			linea += " | %s (%d,%d,%d) G/R %.2f q %d%%" % [par[0], rr[m], gg[m], bb[m], float(gg[m]) / maxf(rr[m], 1.0), 100 * quemados / lista.size()]
		print(linea)
	return [juego, sin_rim, sg, textura_sg]


## La clase de un píxel por su color de textura (tono en grados, saturación y valor).
func _clase(c: Color) -> String:
	var h: float = c.h * 360.0
	if h >= 52.0 and h <= 115.0 and c.s > 0.28 and c.v > 0.42:
		return "piel"
	if h >= 175.0 and h <= 222.0 and c.s > 0.28 and c.v > 0.15 and c.v < 0.62:
		return "chaleco"
	if h >= 200.0 and h <= 300.0 and c.s > 0.05 and c.s < 0.3 and c.v > 0.12 and c.v < 0.45:
		return "pantalon"
	if h >= 24.0 and h <= 48.0 and c.s > 0.18 and c.s < 0.5 and c.v > 0.6:
		return "cuerda"
	if h >= 8.0 and h <= 30.0 and c.s >= 0.6 and c.v > 0.2 and c.v < 0.75:
		return "cuero"
	return ""
