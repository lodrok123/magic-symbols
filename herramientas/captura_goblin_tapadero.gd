extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · El goblin de la tapadera con cuerpo propio (`goblin_tapadero`), en PtTapadera y con su luz. Deja en output/guerrero_tapadera/godot/:
##   guardia.png   de cerca: de frente, por su izquierda, por su derecha, tres cuartos, espalda y las dos manos
##   manos.png     las dos manos muy de cerca
##   estados.png   bloqueando, aguantando, atacando (2), corriendo, recogiéndola y sin ella
##   golpe.png     el tajo en la marca del daño y sus alrededores
##   suelta.png    soltándola al rojo, con el juego corriendo
##   juego.png     con la cámara del juego, píxel a píxel (arriba) y ampliado ×3 (abajo)
## CON VENTANA:  powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_goblin_tapadero -Ventana
## Con `-- <id>` se hace lo mismo con otro personaje (p. ej. goblin_espadachin, para comparar); los archivos llevan el id delante.
## Con `-- sisa` solo sisas.png: la venda y la axila de los dos brazos en guardia, aguantando, en el tajo y corriendo.
## Con `-- area` solo area.png: un ataque de verdad con la jugadora delante, visto desde arriba: el aviso en el suelo frente a por dónde pasa la espada.
## Con `-- area goblin_warrior_chibi`, lo mismo con el del garrote (goblin_warrior_chibi_area.png).
## Con `-- pantalla` solo la pantalla entera, como al jugar, en las zonas 1 y 5: pantalla_<zona>_<n>.png.

const SALIDA: String = "res://output/guerrero_tapadera/godot/"
const CELDA := Vector2i(560, 640)

var _vp: SubViewport = null
var _cam: Camera3D = null
var _cam_juego: Camera3D = null
var _fotos: Array = []
var _prefijo: String = ""


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtTapadera.tscn", true)
	if maqueta == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	_cam_juego = root.get_camera_3d()
	if OS.get_cmdline_user_args().has("pantalla"):
		await _pantallas()
		return
	_vp = SubViewport.new()
	_vp.size = CELDA
	_vp.world_3d = root.world_3d
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_cam)
	_cam.current = true
	await avanzar_s(1.0)

	var casilla := Vector2i(-1, -1)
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
	await avanzar(3)
	colocar_jugador(casilla + Vector2i(0, 2))
	var args := OS.get_cmdline_user_args()
	var pos: Vector3 = Terreno3D.centro_de(casilla, Terreno3D.y_pies(casilla))
	var g: Combate3D = Escudo3D.invocar_goblin_escudo(maqueta as Node3D, pos, jugador as Jugador3D, lanzador, "metal")
	var otro: String = ""
	for x in args:
		if not x in ["sisa", "area"]:
			otro = x
	if otro != "":
		# Otro personaje en el mismo sitio, para comparar.
		# No se borra: la sala guarda referencias al suyo. Se aparta y se para.
		g.pj.visible = false
		g.pj.position = Vector3(0.0, -50.0, 0.0)
		g.position = g.pj.position
		g.process_mode = Node.PROCESS_MODE_DISABLED
		g.pj.process_mode = Node.PROCESS_MODE_DISABLED
		await avanzar(3)
		var modelo: Pj3D = (maqueta as Node3D).call("_personaje", [otro], pos)
		g = Combate3D.equipar(modelo, maqueta as Node3D, jugador as Jugador3D, lanzador)
		if not args.has("area"):
			Escudo3D.equipar(g, true, "metal")
		_prefijo = otro + "_"
	g.quieto = true
	g.health = 1000.0
	g.vida_max = 1000.0
	g.mirada = Vector3(0.0, 0.0, 1.0)
	g.pj.mirar(g.mirada, 1.0)
	await avanzar_s(1.0)
	print("goblin: ", g.pj.id, " alto ", g.altura)
	var e: Escudo3D = g.escudo

	if args.has("area"):
		await _area(g)
		return

	# a) La cámara del juego, antes de parar nada.
	var juego: Array = []
	_cam_juego.current = true
	await avanzar_s(1.5)
	g.mirada = Vector3(0.0, 0.0, 1.0)
	g.pj.mirar(g.mirada, 1.0)
	await avanzar_s(0.3)
	juego.append(await _foto_juego(g.position))
	for dir in [Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1)]:
		g.mirada = (dir as Vector3).normalized()
		g.pj.mirar(g.mirada, 1.0)
		await avanzar_s(0.3)
		juego.append(await _foto_juego(g.position))
	g.mirada = Vector3(0.0, 0.0, 1.0)
	g.pj.mirar(g.mirada, 1.0)
	_hoja_juego(juego)

	# b) De cerca, con la pose en la mano.
	g.set_physics_process(false)
	g.set_process(false)
	e.set_physics_process(false)
	var ap: AnimationPlayer = g.pj._ap
	g.pj.arbol().active = false
	ap.active = true
	if args.has("sisa"):
		await _sisas(g, ap)
		return
	await _poner(ap, g.pj.clip_de("idle"), 0.5)
	for v in [[0.0, 0.12], [88.0, 0.08], [-88.0, 0.08], [38.0, 0.25], [180.0, 0.2]]:
		_fotos.append(await _foto(g, float(v[0]), float(v[1]), 0.98, 0.42))
	_fotos.append(await _foto(g, -50.0, 0.45, 0.42, 0.33, Vector3(-0.14, 0.0, 0.05)))
	_fotos.append(await _foto(g, 140.0, 0.3, 0.42, 0.36, Vector3(0.08, 0.0, 0.05)))
	_fotos.append(await _foto(g, 0.0, 0.9, 0.98, 0.42))
	# El interior, con una luz puesta desde donde se mira: por detrás del goblin, por dentro del brazo, y la tapadera sola (sin goblin) de frente y en tres cuartos.
	for v in [[Vector3(0.25, 0.2, -1.0), 0.45, true], [Vector3(-0.9, 0.35, -0.55), 0.45, true], [Vector3(0.0, 0.0, -1.0), 0.42, false], [Vector3(-0.75, 0.45, -0.65), 0.42, false]]:
		_fotos.append(await _foto_interior(g, v[0], float(v[1]), bool(v[2])))
	_hoja("guardia", 4)

	await _sisa(g)

	# Las dos manos muy de cerca, desde varios lados. La derecha, donde está el origen de la espada; la izquierda, en el mango de la tapadera (la pose de los huesos
	# que se lee desde fuera no lleva la postura del brazo: los nodos colgados, sí).
	var puntos: Array = [Equipo3D.espada_de(g.pj).global_position, e.global_transform * Vector3(-0.105, 0.04, -0.092)]
	for punto in puntos:
		var mano: Vector3 = (punto as Vector3) - g.pj.global_position
		for v in [[-95.0, 0.15], [-30.0, 0.3], [30.0, 0.3], [150.0, 0.3], [0.0, 3.0]]:
			_fotos.append(await _foto(g, float(v[0]), float(v[1]), 0.2, mano.y, Vector3(mano.x, 0.0, mano.z)))
	_hoja("manos", 5)

	var estados: Array = [
		[String(Escudo3D.ANIM_GOLPE["metal"]), 0.25], [String(Escudo3D.ANIM_AGUANTA["metal"]), 0.5], [g.pj.clip_de("attack"), 0.16],
		[g.pj.clip_de("attack"), 0.26], [g.pj.clip_de("run"), 0.25], [g.pj.clip_de("walk"), 0.3], [g.pj.clip_de("hit"), 0.3], [Escudo3D.CLIP_QUEMA, 0.4]]
	for s in estados:
		var clip: String = s[0]
		await _poner(ap, clip, ap.get_animation(clip).length * float(s[1]))
		_fotos.append(await _foto(g, 12.0, 0.22, 1.15, 0.45))
		_fotos.append(await _foto(g, -70.0, 0.22, 1.15, 0.45))
	_hoja("estados", 4)

	# El golpe: la marca del daño es 0,24 del clip (Combate3D._momento_arma). De frente, de tres cuartos y con la inclinación de la cámara del juego.
	for f in [0.20, 0.22, 0.24, 0.26]:
		var tajo: String = g.pj.clip_de("attack")
		await _poner(ap, tajo, ap.get_animation(tajo).length * float(f))
		for v in [[0.0, 0.15], [35.0, 0.3], [-35.0, 0.3], [0.0, 1.1]]:
			_fotos.append(await _foto(g, float(v[0]), float(v[1]), 0.9, 0.5))
	_hoja("golpe", 4)

	for s in [["death", 0.45], ["death", 0.99], ["mano_quemada", 0.35], ["mano_quemada", 0.65]]:
		var clip: String = g.pj.clip_de(s[0])
		await _poner(ap, clip, ap.get_animation(clip).length * float(s[1]))
		e.visible = s[0] != "death"             # como en el juego: al morir el goblin el escudo se esconde (Escudo3D._physics_process)
		_fotos.append(await _foto(g, 25.0, 0.5, 1.45, 0.35))
		_fotos.append(await _foto(g, -65.0, 0.35, 1.45, 0.35))
	e.visible = true
	_hoja("caer_y_quemarse", 4)

	# Bloqueando y aguantando, desde la cámara del juego (el pantalón ancho: ¿se ve dentro de la pernera?).
	var agachado: Array = []
	for clip in [String(Escudo3D.ANIM_GOLPE["metal"]), String(Escudo3D.ANIM_AGUANTA["metal"])]:
		for dir in [Vector3(0, 0, 1), Vector3(1, 0, 1)]:
			g.mirada = (dir as Vector3).normalized()
			g.pj.mirar(g.mirada, 1.0)
			await _poner(ap, clip, ap.get_animation(clip).length * 0.4)
			agachado.append(await _foto_juego(g.position))
	_cam_juego.current = false
	_cam.current = true
	g.mirada = Vector3(0.0, 0.0, 1.0)
	g.pj.mirar(g.mirada, 1.0)
	var guardado: String = _prefijo
	_prefijo = guardado + "bloqueo_"
	_hoja_juego(agachado)
	_prefijo = guardado
	await _medir_pies(g, ap)

	# c) La suelta de verdad, con el juego corriendo.
	g.pj.arbol().active = true
	g.set_physics_process(true)
	g.set_process(true)
	e.set_physics_process(true)
	g.pj.animacion_actual = ""
	g.pj.jugar("idle")
	await avanzar_s(0.5)
	e._poner_calor(0.97)
	g.calentar(0.2, "fuego")
	var t0: float = reloj.t
	for t in [0.06, 0.2, 0.45, 0.9, 1.6, 2.6]:
		while reloj.t - t0 < float(t):
			await process_frame
		_fotos.append(await _foto(g, 25.0, 0.3, 1.45, 0.42, Vector3(0.12, 0.0, 0.0)))
	# cuando vaya a recogerla
	var espera: float = reloj.t
	while e._recoge_t <= 0.0 and e.estado == "suelto" and reloj.t - espera < 12.0:
		await process_frame
	t0 = reloj.t
	for t in [0.1, 0.4, 0.75, 1.5]:
		while reloj.t - t0 < float(t):
			await process_frame
		_fotos.append(await _foto(g, 25.0, 0.3, 1.45, 0.42, Vector3(0.12, 0.0, 0.0)))
	_hoja("suelta", 5)


func _poner(ap: AnimationPlayer, clip: String, t: float) -> void:
	ap.play(clip)
	ap.seek(minf(t, ap.get_animation(clip).length - 0.001), true)
	ap.pause()
	for _i in 12:
		await process_frame


## `ang` = grados alrededor del goblin desde su frente (+ = su izquierda); `alto` = u de encuadre.
func _foto(g: Combate3D, ang: float, subida: float, alto: float, mira_y: float, aparte: Vector3 = Vector3.ZERO) -> Image:
	_cam.size = alto
	var a: float = deg_to_rad(ang)
	var c: Vector3 = g.pj.global_position + Vector3(0.0, mira_y, 0.0) + aparte
	var desde := Vector3(sin(a), subida, cos(a)).normalized() * 4.0
	_cam.look_at_from_position(c + desde, c)
	_cam.near = 2.6
	for _i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


## Fila de arriba, casi en planta; fila de abajo, con la inclinación del juego. Columnas: preparándose, arrancando, a 0,1 s del golpe, en el golpe y 0,1 s después.
func _area(g: Combate3D) -> void:
	var j: Jugador3D = jugador as Jugador3D
	j.vida = 1.0e6
	for camara in [[0.0, 6.0], [35.0, 1.1]]:
		var p0: Vector3 = g.position
		var ella: Vector3 = p0 + Vector3(0.0, 0.0, 0.9)
		g.quieto = false
		g.estado = "persigue"
		g.objetivo = j
		g._descanso = 0.0
		var t0: float = reloj.t
		while g._aviso == null and reloj.t - t0 < 8.0:
			j.position = ella
			await process_frame
		var a: AvisoAtaque3D = g._aviso
		if a == null:
			push_error("no ha atacado")
			return
		for queda in [0.9, 0.5, 0.1, 0.0, -0.1]:
			while is_instance_valid(a) and a.t_impacto - a.t > float(queda) and not (float(queda) <= 0.0 and a.t >= a.t_impacto):
				j.position = ella
				await process_frame
			if float(queda) < 0.0:
				await avanzar_s(-float(queda))
			var aparte: Vector3 = p0 - g.pj.global_position
			_fotos.append(await _foto(g, float(camara[0]), float(camara[1]), 2.6, 0.2, Vector3(aparte.x, 0.0, aparte.z + 0.4)))
		g.quieto = true
		g._cancelar_ataque()
		g.position = p0
		g.pj.position = p0
		await avanzar_s(0.5)
	_hoja("area", 5)


func _sisas(g: Combate3D, ap: AnimationPlayer) -> void:
	for s in [[g.pj.clip_de("idle"), 0.2], [String(Escudo3D.ANIM_AGUANTA["metal"]), 0.5], [g.pj.clip_de("attack"), 0.24], [g.pj.clip_de("run"), 0.25]]:
		await _poner(ap, s[0], ap.get_animation(s[0]).length * float(s[1]))
		await _sisa(g, 1.0)
		await _sisa(g, -1.0)
	_hoja("sisas", 8)


## La sisa (`lado` 1 = izquierda, −1 = derecha), sobre FONDO MAGENTA y sin nada más (ni nivel, ni escudo): lo que se vea magenta dentro de la silueta es que se ve a través. Deja sisa.png.
func _sisa(g: Combate3D, lado: float = 0.0) -> void:
	var antes: Array = _fotos.duplicate()
	if lado == 0.0:
		_fotos.clear()
	for m in g.pj.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = 1 << 19
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(1.0, 0.0, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	_cam.environment = env
	_cam.cull_mask = 1 << 19
	g.escudo.visible = false
	var sk: Skeleton3D = g.pj._esqueleto()
	var hombro := BoneAttachment3D.new()
	sk.add_child(hombro)
	hombro.bone_idx = Equipo3D._hueso(sk, "RightArm" if lado < 0.0 else "LeftArm")
	for _i in 3:
		await process_frame
	var h: Vector3 = hombro.global_position - g.pj.global_position
	for v in [[15.0, 0.15], [55.0, 0.2], [90.0, 0.05], [135.0, 0.3]]:
		_fotos.append(await _foto(g, float(v[0]) * (-1.0 if lado < 0.0 else 1.0), float(v[1]), 0.24, h.y - 0.02, Vector3(h.x, 0.0, h.z)))
	if lado == 0.0:
		_hoja("sisa", 4)
	hombro.queue_free()
	g.escudo.visible = true
	_cam.environment = null
	_cam.cull_mask = 0xFFFFF
	for m in g.pj.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = 1
	if lado == 0.0:
		_fotos.assign(antes)


## La tapadera por dentro: `desde` = dirección en el espacio del escudo (su −Z es el interior), encuadrando la correa y el mango. Con `con_goblin` = false, sola.
func _foto_interior(g: Combate3D, desde: Vector3, alto: float, con_goblin: bool) -> Image:
	var t: Transform3D = g.escudo.global_transform
	var c: Vector3 = t * Vector3(-0.02, 0.02, -0.06)
	var dir: Vector3 = (t.basis.orthonormalized() * desde.normalized()).normalized()
	g.pj.visible = con_goblin
	var luz := DirectionalLight3D.new()
	luz.light_energy = 1.6
	root.add_child(luz)
	luz.look_at_from_position(c + dir + Vector3(0.0, 0.5, 0.0), c)
	_cam.size = alto
	_cam.look_at_from_position(c + dir * 4.0, c)
	_cam.near = 3.6
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	luz.queue_free()
	g.pj.visible = true
	return img


## La ventana entera, con la cámara y los letreros del juego, sin parar nada.
func _pantallas() -> void:
	root.size = Vector2i(1920, 1080)
	await avanzar_s(1.0)
	var atajos: AtajosPlaytest = maqueta.get_node_or_null("AtajosPlaytest") as AtajosPlaytest
	for zona in [1, 5]:
		atajos.ir_a(zona)
		for i in 3:
			await avanzar_s(4.0 if i == 0 else 0.6)        # que se vaya el rótulo de la zona
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path(SALIDA + "pantalla_%d_%d.png" % [zona, i]))
	print("pantallas ", root.size)


## La cámara del juego, recortada alrededor del goblin sin ampliar.
func _foto_juego(centro: Vector3) -> Image:
	_cam_juego.current = true
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var p: Vector2 = root.get_final_transform() * _cam_juego.unproject_position(centro + Vector3(0.0, 0.42, 0.0))
	var tam := Vector2i(150, 160)
	print("ventana ", img.get_size())
	var esquina := Vector2i(clampi(int(p.x) - tam.x / 2, 0, img.get_width() - tam.x), clampi(int(p.y) - tam.y / 2, 0, img.get_height() - tam.y))
	return img.get_region(Rect2i(esquina, tam))


func _hoja_juego(fotos: Array) -> void:
	var tam := Vector2i(150, 160)
	var hoja := Image.create(tam.x * 3 * fotos.size(), tam.y * 4, false, Image.FORMAT_RGBA8)
	hoja.fill(Color(0.1, 0.1, 0.1))
	for i in fotos.size():
		hoja.blit_rect(fotos[i], Rect2i(Vector2i.ZERO, tam), Vector2i(i * tam.x * 3 + tam.x, 0))
		var grande: Image = (fotos[i] as Image).duplicate()
		grande.resize(tam.x * 3, tam.y * 3, Image.INTERPOLATE_NEAREST)
		hoja.blit_rect(grande, Rect2i(Vector2i.ZERO, tam * 3), Vector2i(i * tam.x * 3, tam.y))
	hoja.save_png(ProjectSettings.globalize_path(SALIDA + _prefijo + "juego.png"))
	print("hoja juego")


func _hoja(nombre: String, columnas: int) -> void:
	var filas: int = ceili(float(_fotos.size()) / columnas)
	var hoja := Image.create(CELDA.x * columnas, CELDA.y * filas, false, Image.FORMAT_RGBA8)
	for i in _fotos.size():
		hoja.blit_rect(_fotos[i], Rect2i(Vector2i.ZERO, CELDA), Vector2i((i % columnas) * CELDA.x, (i / columnas) * CELDA.y))
	hoja.save_png(ProjectSettings.globalize_path(SALIDA + _prefijo + nombre + ".png"))
	print("hoja ", nombre)
	_fotos.clear()


## La altura del hueso más bajo de cada pie (colgando un BoneAttachment3D, que sí lleva los modificadores) frente a la que tiene de pie en reposo. En u del mundo.
func _medir_pies(g: Combate3D, ap: AnimationPlayer) -> void:
	var sk: Skeleton3D = g.pj._esqueleto()
	var colgados: Array = []
	for nombre in ["LeftToeBase", "RightToeBase", "LeftFoot", "RightFoot"]:
		var b := BoneAttachment3D.new()
		sk.add_child(b)
		b.bone_idx = Equipo3D._hueso(sk, nombre)
		colgados.append(b)
	var reposo: Array = []
	for b in colgados:
		reposo.append((sk.global_transform * sk.get_bone_global_rest((b as BoneAttachment3D).bone_idx)).origin.y - g.pj.global_position.y)
	for rol in ["idle", "walk", "walk02", "run", "death"]:
		var clip: String = g.pj.clip_de(rol)
		var largo: float = ap.get_animation(clip).length
		var bajo: float = INF
		var alto: float = -INF
		for i in 24:
			ap.play(clip)
			ap.seek(largo * i / 24.0, true)
			ap.pause()
			await process_frame
			await process_frame
			var apoyo: float = INF
			for k in colgados.size():
				apoyo = minf(apoyo, (colgados[k] as Node3D).global_position.y - g.pj.global_position.y - float(reposo[k]))
			bajo = minf(bajo, apoyo)
			alto = maxf(alto, apoyo)
		print("PIES %-7s el pie de apoyo va de %+.3f a %+.3f u respecto al reposo" % [rol, bajo, alto])
	for b in colgados:
		(b as Node).queue_free()
