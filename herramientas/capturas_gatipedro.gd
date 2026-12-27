extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · CAPTURAS DEL GATIPEDRO DENTRO DEL JUEGO (sala PtGatipedro) para revisarlo a la vista. NECESITA VENTANA:
##   godot --path . --fixed-fps 30 --resolution 1600x900 --script res://herramientas/capturas_gatipedro.gd [-- solo=tiras|momentos|cerca|galeria]
## `solo=galeria` carga la cueva (CuevaTerrafinaPrototipo01) y deja g01/g02 con la jaula, los cuencos y la ranura de la galería del gato.
## Deja en docs/conceptos/gatipedro/en_juego/: una tira por secuencia (00…12, una imagen por pose en su fotograma central, cámara propia a 2,6 u),
## los momentos con efecto (m…, ángulo de la cámara A centrado en el motivo) y los primeros planos (p…). Sin el texto de ayuda de la cámara.

const DIR: String = "res://docs/conceptos/gatipedro/en_juego"
const ESCENA: String = "res://escenas/PruebaPtGatipedro.tscn"
const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")
const FUEGO: RuneData = preload("res://nucleo/fire_rune.tres")
const AGUA: RuneData = preload("res://nucleo/water_rune.tres")
const ANCHO_MAXIMO: int = 1600
const TIRAS: Array = [["00_Marcha5", "marcha"], ["01_Dormido", "dormido"], ["02_Sal", "sal"], ["03_Ronroneo", "ronroneo"], ["04_Susto", "susto"],
	["05_Goteo", "goteo"], ["06_Lenguetazo", "lenguetazo"], ["07_Estornudo", "estornudo"], ["08_Pesadilla", "pesadilla"], ["09_Alerta", "alerta"],
	["10_Despertar", "despertar"], ["11_Giro180", "giro180"], ["12_Capturado", "capturado"]]

var sala: Node = null
var puzles: Node = null
var gatos: Dictionary = {}


func _escenario() -> void:
	kit_de_pruebas = false
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=")
	root.get_window().size = Vector2i(1600, 900)
	if solo == "galeria":
		await _galeria()
		return
	await cargar(ESCENA, true)
	if maqueta == null:
		return
	await avanzar(20)
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	if "_raton_liberado" in maqueta:
		maqueta.set("_raton_liberado", true)
		maqueta.set("_giro_cam", 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	sala = maqueta.get_node("Gatipedro")
	puzles = maqueta.get_node("Puzles")
	for g in sala.gatos():
		gatos[g.apodo] = g
	_ok("están los cuatro gatos", gatos.size() == 4, str(gatos.keys()))
	await avanzar_s(3.0)                 # que se vaya el rótulo de la entrada
	maqueta.set("_hud_oculto", true)     # el texto de ayuda de la cámara (Mayús+Fin)
	var texto_cam: CanvasItem = maqueta.get("_hud_cp") as CanvasItem
	if texto_cam != null:
		texto_cam.visible = false
	if solo in ["", "tiras"]:
		await _tiras()
	if solo in ["", "momentos"]:
		await _momentos()
	if solo in ["", "cerca"]:
		await _primeros_planos()


# ---------------------------------------------------------------------------------------------------------------------
#  Utilidades
# ---------------------------------------------------------------------------------------------------------------------
## La foto del momento, con el mundo parado.
func _foto() -> Image:
	Engine.time_scale = 0.0
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	Engine.time_scale = 1.0
	return img


func _guardar(img: Image, nombre: String) -> void:
	if img.get_width() > ANCHO_MAXIMO:
		img.resize(ANCHO_MAXIMO, int(round(float(img.get_height()) * ANCHO_MAXIMO / float(img.get_width()))), Image.INTERPOLATE_LANCZOS)
	img.save_jpg(ProjectSettings.globalize_path("%s/%s.jpg" % [DIR, nombre]), 0.9)      # JPG: en PNG las 49 capturas pesaban 75 MB
	print("FOTO %s %dx%d" % [nombre, img.get_width(), img.get_height()])


func _capturar(nombre: String) -> void:
	_guardar(await _foto(), nombre)


func _camara_propia(fov: float) -> Camera3D:
	var juego: Camera3D = root.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.fov = fov
	cam.cull_mask = juego.cull_mask
	cam.environment = juego.environment
	cam.attributes = juego.attributes
	root.add_child(cam)
	cam.current = true
	return cam


## La foto del momento con la inclinación de la cámara A pero centrada en `foco`; `desde` es hacia dónde queda la cámara (por defecto al sur,
## como al entrar; en un callejón, detrás de quien entra).
func _capturar_en(nombre: String, foco: Vector3, lejos: float = 6.0, desde: Vector3 = Vector3(0, 0, 1)) -> void:
	var juego: Camera3D = root.get_viewport().get_camera_3d()
	var cam: Camera3D = _camara_propia(juego.fov)
	var a: float = deg_to_rad(36.0)
	cam.global_position = foco + (desde.normalized() * cos(a) + Vector3.UP * sin(a)) * lejos
	cam.look_at(foco)
	await _capturar(nombre)
	juego.current = true
	cam.queue_free()


func _rejilla(trozos: Array, nombre: String, columnas: int = 3) -> void:
	var w: int = (trozos[0] as Image).get_width()
	var h: int = (trozos[0] as Image).get_height()
	var filas: int = int(ceil(float(trozos.size()) / columnas))
	var cols: int = mini(columnas, trozos.size())
	var todo := Image.create(w * cols, h * filas, false, (trozos[0] as Image).get_format())
	for i in range(trozos.size()):
		todo.blit_rect(trozos[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	_guardar(todo, nombre)


func _quieto(g: Gatopedro3D, si: bool) -> void:
	g.set_physics_process(not si)


func _todos_quietos(si: bool) -> void:
	for g in gatos.values():
		if is_instance_valid(g):
			_quieto(g, si)


func _poner(g: Gatopedro3D, donde: Vector3, mira: Vector3) -> void:
	g.position = donde
	g.pj.position = donde
	g.mirada = mira.normalized()
	g.pj.poner_rumbo(atan2(mira.x, mira.z))


func _centro(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _jugadora(c: Vector2i) -> void:
	colocar_jugador(c)
	await avanzar_s(2.5)


func _reproductor(g: Gatopedro3D) -> AnimationPlayer:
	var lista: Array[Node] = g.pj.find_children("*", "AnimationPlayer", true, false)
	return lista[0] as AnimationPlayer if not lista.is_empty() else null


## Deja el modelo clavado en el fotograma `f` (de la ficha) de la secuencia `seq`.
func _posar(g: Gatopedro3D, seq: String, f: float) -> void:
	var ficha: Dictionary = F.secuencia(seq)
	var clip: String = GatipedroActuacion.clip_real(g.pj, String(ficha["clip"]))
	var ap: AnimationPlayer = _reproductor(g)
	g.pj.arbol().active = false
	ap.active = true                   # el árbol lo tiene apagado mientras manda él
	ap.play(clip)
	ap.seek(ap.get_animation(clip).length * (f - 1.0) / float(int(ficha["total"])), true)
	ap.pause()


func _soltar_pose(g: Gatopedro3D) -> void:
	_reproductor(g).stop()
	_reproductor(g).active = false
	g.pj.arbol().active = true
	g.pj.animacion_actual = ""


## Gato como recién puesto y quieto en `c`.
func _reponer(g: Gatopedro3D, c: Vector2i, mira: Vector3 = Vector3(1, 0, 0.3)) -> void:
	_soltar_pose(g)
	g.olvidar_pelea()
	g.estado = "patrulla"
	g.casa = _centro(c)
	_poner(g, _centro(c), mira)
	g.pj.jugar("idle")


# ---------------------------------------------------------------------------------------------------------------------
#  Tiras de poses
# ---------------------------------------------------------------------------------------------------------------------
## Cámara de cerca, de tres cuartos por delante, sin HUD ni barras. Cada casilla comprueba dónde está de verdad el AnimationPlayer.
func _tiras() -> void:
	_todos_quietos(true)
	var g: Gatopedro3D = gatos["hambriento"]
	_reponer(g, Vector2i(17, 4), Vector3(1, 0, 0))
	await _jugadora(Vector2i(13, 4))
	var capas: Array = _ocultar_capas()
	var del_juego: Camera3D = root.get_viewport().get_camera_3d()
	var cam: Camera3D = _camara_propia(32.0)
	for t in TIRAS:
		var seq: String = t[1]
		var ficha: Dictionary = F.secuencia(seq)
		var lejos: float = 4.8 if seq == "lenguetazo" else (3.4 if seq in ["susto", "marcha"] else 2.9)
		var trozos: Array = []
		var casillas: Array = ficha["poses"]
		if casillas.size() == 1:                   # los cuatro clips sin lámina: seis instantes repartidos
			var total: int = int(ficha["total"])
			casillas = []
			for i in range(6):
				casillas.append(["Momento %d" % (i + 1), 1 + i * total / 6, (i + 1) * total / 6])
			casillas = casillas.map(func(a: Array) -> Dictionary: return {"nombre": a[0], "ini": a[1], "fin": a[2]})
		for p in casillas:
			var medio: float = float((int(p["ini"]) + int(p["fin"])) / 2)
			_posar(g, seq, medio)
			await avanzar(3)
			var foco: Vector3 = _centro_modelo(g)      # la cámara sigue al modelo: ninguna pose se sale de su casilla
			cam.global_position = foco + Vector3(0.75, 0.45, 0.8).normalized() * lejos
			cam.look_at(foco)
			var ap: AnimationPlayer = _reproductor(g)
			var esperado: float = ap.get_animation(ap.assigned_animation).length * (medio - 1.0) / float(int(ficha["total"]))
			_ok("tira %s f%d: el modelo está en su fotograma" % [seq, int(medio)], absf(ap.current_animation_position - esperado) < 0.02,
				"%s %.3f s (esperado %.3f)" % [ap.assigned_animation, ap.current_animation_position, esperado])
			var img: Image = await _foto()
			var trozo: Image = img.get_region(Rect2i(img.get_width() / 2 - 400, img.get_height() / 2 - 300, 800, 600))
			trozo.resize(520, 390, Image.INTERPOLATE_LANCZOS)
			trozos.append(await _rotular(trozo, "%s · %s (f %d)" % [seq, String(p["nombre"]), int(medio)]))
		_rejilla(trozos, t[0])
		_soltar_pose(g)
	del_juego.current = true
	cam.queue_free()
	for c in capas:
		if is_instance_valid(c):
			(c as CanvasLayer).visible = true


## El centro de la caja que ocupan los huesos ahora mismo.
func _centro_modelo(g: Gatopedro3D) -> Vector3:
	var sk: Skeleton3D = g.pj.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var caja := AABB(sk.global_transform * sk.get_bone_global_pose(0).origin, Vector3.ZERO)
	for i in range(1, sk.get_bone_count()):
		var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin
		if p.distance_to(g.position) < 3.0:
			caja = caja.expand(p)
	return caja.get_center()


## El nombre de la pose sobre su casilla (se dibuja en una vista aparte).
func _rotular(trozo: Image, texto: String) -> Image:
	var vista := SubViewport.new()
	vista.size = trozo.get_size()
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var fondo := TextureRect.new()
	fondo.texture = ImageTexture.create_from_image(trozo)
	vista.add_child(fondo)
	var l := Label.new()
	l.text = texto
	l.position = Vector2(10, 6)
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	vista.add_child(l)
	root.add_child(vista)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = vista.get_texture().get_image()
	img.convert(trozo.get_format())
	vista.queue_free()
	return img


func _ocultar_capas() -> Array:
	var res: Array = []
	for n in root.find_children("*", "CanvasLayer", true, false):
		if (n as CanvasLayer).visible:
			(n as CanvasLayer).visible = false
			res.append(n)
	return res


# ---------------------------------------------------------------------------------------------------------------------
#  Momentos con efecto
# ---------------------------------------------------------------------------------------------------------------------
func _hasta(cond: Callable, max_s: float = 20.0) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		if cond.call():
			return true
		await process_frame
	return false


func _momentos() -> void:
	_todos_quietos(true)
	var h: Gatopedro3D = gatos["hambriento"]
	var t: Gatopedro3D = gatos["tramposo"]

	# Vista de cada estación tal como se entra (cámara del juego).
	for e in [["m00_estacion1", Vector2i(2, 5)], ["m00_estacion2", Vector2i(14, 5)], ["m00_estacion3", Vector2i(26, 5)]]:
		await _jugadora(e[1])
		await _capturar(e[0])

	# Goteo.
	await _jugadora(Vector2i(17, 4))
	_reponer(h, Vector2i(18, 4), Vector3(-1, 0, 0.2))
	_quieto(h, false)
	await _hasta(func() -> bool: return h.actuacion.secuencia == "goteo" and h.actuacion.fotograma >= 20)
	await _capturar_en("m01_goteo_aviso", h.position + Vector3(-1.0, 0.3, 0), 7.5)
	var bien: bool = await _hasta(func() -> bool: return h.actuacion.secuencia == "goteo" and h.actuacion.fotograma >= 37)
	_ok("m goteo: se forma la gota", bien, "%s %s %d" % [h.arbitro.actual, h.actuacion.secuencia, h.actuacion.fotograma])
	await _capturar_en("m02_gota_formandose", h.position + Vector3(-0.4, 0.5, 0), 3.6)
	await _hasta(func() -> bool: return h.actuacion.fotograma >= 45)
	await _capturar_en("m03_gota_cayendo", h.position + Vector3(-0.4, 0.4, 0), 3.6)
	await _hasta(func() -> bool: return h.actuacion.fotograma >= 53, 4.0)
	await _capturar_en("m04_impacto_onda_neblina", h.position + Vector3(-0.6, 0.2, 0), 6.0)
	_quieto(h, true)
	Gatopedro3D.GOTEO_ACTIVO = false

	# Somnolencia de Mid.
	_reponer(h, Vector2i(20, 3))
	var s: SomnolenciaMid = SomnolenciaMid.de(jugador, true)
	s.reiniciar()
	for paso in [["m05_somnolencia_25", 25.0], ["m05_somnolencia_50", 25.0], ["m06_somnolencia_75", 25.0], ["m07_dormida_Zz", 25.0]]:
		s.sumar(paso[1])
		s._t_goteo = 30.0
		await avanzar_s(0.3)
		await _capturar(paso[0])
	s.reiniciar()
	await avanzar_s(1.5)

	# Lengüetazo.
	await _jugadora(Vector2i(17, 4))
	_reponer(h, Vector2i(18, 4), Vector3(-1, 0, 0.1))
	jugador.position = h.position + Vector3(-1.7, 0.0, 0.1)
	await avanzar(10)
	_quieto(h, false)
	h.arbitro.pedir("lenguetazo", h.habilidades._iniciar_lengua, h._limpiar.bind("lenguetazo"))
	await _hasta(func() -> bool: return h.actuacion.fotograma >= 6, 3.0)
	await _capturar_en("m08_lenguetazo_aviso", h.position + Vector3(-0.9, 0.3, 0), 5.0)
	await _hasta(func() -> bool: return h.actuacion.fotograma >= 11, 3.0)
	await _capturar_en("m09_lenguetazo_contacto", h.position + Vector3(-0.9, 0.3, 0), 5.0)
	_quieto(h, true)
	s.reiniciar()

	# Falsa pesadilla.
	await _jugadora(Vector2i(15, 4))
	_reponer(h, Vector2i(17, 4), Vector3(-1, 0, 0.2))
	h.miedo = 70.0
	h.onirica = 60.0
	_quieto(h, false)
	bien = await _hasta(func() -> bool: return h.habilidades.copia != null and is_instance_valid(h.habilidades.copia), 8.0)
	_ok("m pesadilla: sale la copia", bien, "%s miedo %.0f" % [h.arbitro.actual, h.miedo])
	var cop: GatipedroCopia = h.habilidades.copia
	_ok("m pesadilla: la copia nace pegada al real", cop.position.distance_to(h.position) < 0.2, "%.2f u" % cop.position.distance_to(h.position))
	await avanzar(7)
	var separadas: float = cop.position.distance_to(h.position)
	_ok("m pesadilla: foto al separarse (a 1 u o menos y alejándose)", separadas <= 1.0 and separadas > 0.3, "%.2f u" % separadas)
	var lado: Vector3 = (cop.position - h.position).cross(Vector3.UP).normalized()      # de perfil: los dos uno al lado del otro
	if lado.z < 0.0:
		lado = -lado
	await _capturar_en("m13_copia_recien_separada", h.position.lerp(cop.position, 0.5) + Vector3(0, 0.3, 0), 4.0, lado)
	await avanzar_s(1.0)
	var donde_copia: Vector3 = cop.position if is_instance_valid(cop) else h.position
	await _capturar_en("m14_copia_al_segundo", h.position.lerp(donde_copia, 0.5) + Vector3(0, 0.3, 0), maxf(6.0, h.position.distance_to(donde_copia) * 1.5))
	_quieto(h, true)
	Gatopedro3D.GOTEO_ACTIVO = true

	# Huellas: cruza el charco hacia el oeste (la misma llamada que hace al apoyar).
	_reponer(h, Vector2i(19, 7), Vector3(-1, 0, 0))
	await _jugadora(Vector2i(14, 5))
	var x: float = _centro(Vector2i(19, 7)).x
	while x > _centro(Vector2i(12, 7)).x:
		_poner(h, Vector3(x, h.position.y, _centro(Vector2i(16, 7)).z), Vector3(-1, 0, 0))
		h.dejar_huella()
		x -= float(F.marcha()["avance"])        # un apoyo por ciclo, como en la marcha de verdad
	await avanzar(6)
	var rastro: GatipedroRastro3D = GatipedroRastro3D.de(maqueta)
	print("rastro: huellas %d, mojadas %d, lenguas %d" % [rastro.huellas, rastro.mojadas, rastro.lenguas])
	await _capturar_en("m15_huellas_tras_charco", _centro(Vector2i(14, 7)) + Vector3(0, 0.1, 0), 4.0)
	await _capturar_en("m15_huellas_suelo_seco", _centro(Vector2i(18, 7)) + Vector3(0, 0.1, 0), 4.0)

	# Susto, estornudo y brasero.
	s.reiniciar()
	await _jugadora(Vector2i(26, 6))
	var br: Reactivo3D = (puzles.get("_piezas")["br1"]).nodo as Reactivo3D
	_reponer(t, Vector2i(27, 5), Vector3(1, 0, 0.1))
	_quieto(t, false)
	await avanzar_s(0.3)
	br.on_spell_hit(FUEGO, Vector3.RIGHT)
	await avanzar(2)
	var entre: Vector3 = t.position.lerp(br.global_position, 0.5) + Vector3(0, 0.4, 0)
	await _capturar_en("m10_brasero_encendido", entre, 4.5)
	bien = await _hasta(func() -> bool: return t.actuacion.secuencia == "estornudo" and t.actuacion.fotograma >= 27, 10.0)
	_ok("m estornudo: estornuda a la llama", bien, "%s miedo %.0f agua %.0f" % [t.arbitro.actual, t.miedo, t.agua])
	await _capturar_en("m11_estornudo_chorro", entre, 4.5)
	await avanzar_s(4.0)
	_ok("m estornudo: el brasero se apaga", not br.esta_ardiendo())
	await _capturar_en("m12_brasero_apagado", entre, 4.5)
	_quieto(t, true)

	# Sal seca y diluida: la ranura (con un estornudo de verdad) y el cuenco.
	await _jugadora(Vector2i(30, 8))
	Combate3D.olvidar_fuego()
	_reponer(t, Vector2i(31, 8), Vector3(1, 0, 0))
	await avanzar_s(1.0)
	t.pj.visible = false
	await _capturar_en("m16_ranura_seca", _centro(Vector2i(32, 8)), 4.5, Vector3(-1, 0, 0.1))
	t.pj.visible = true
	_quieto(t, false)
	t.arbitro.pedir("estornudo", t.habilidades._iniciar_estornudo.bind(Vector3.RIGHT), t._limpiar.bind("estornudo"))
	await _hasta(func() -> bool: return t.actuacion.fotograma >= 34 or t.actuacion.secuencia != "estornudo", 4.0)
	_quieto(t, true)
	await avanzar_s(3.0)
	var ranura: SalNivel = SalNivel.en(self, Vector2i(32, 8))
	_ok("m sal: el estornudo diluye la ranura", ranura != null and ranura.diluida)
	t.pj.visible = false
	await _capturar_en("m17_ranura_diluida", _centro(Vector2i(32, 8)), 4.5, Vector3(-1, 0, 0.1))
	t.pj.visible = true
	await _jugadora(Vector2i(4, 2))
	var en_cuenco: Vector3 = _centro(Vector2i(2, 2)) + Vector3(0, 0.2, 0)
	await _capturar_en("m18_cuenco_seco", en_cuenco, 3.8)
	var cuenco: SalNivel = SalNivel.en(self, Vector2i(2, 2))
	cuenco.on_spell_hit(AGUA)
	await avanzar_s(3.0)
	await _capturar_en("m19_cuenco_diluido", en_cuenco, 3.8)

	# Jaula.
	var j: JaulaGato3D = (puzles.get("_piezas")["j1"]).nodo as JaulaGato3D
	_reponer(t, Vector2i(31, 5))
	await _jugadora(Vector2i(33, 3))
	jugador.visible = false
	var en_jaula: Vector3 = _centro(j.celda) + Vector3(0, 0.6, 0)
	await _capturar_en("m20_jaula_abierta", en_jaula, 4.2, Vector3(-1, 0, 0.35))
	_ok("m jaula: se cierra", j.cerrar())
	t.jaula = j
	_poner(t, _centro(j.celda), Vector3(-1, 0, 0.6))
	_quieto(t, false)
	t.arbitro.pedir("captura", t._iniciar_captura)
	await avanzar_s(3.0)
	await _capturar_en("m21_gato_en_la_jaula", en_jaula, 4.2, Vector3(-1, 0, 0.35))
	jugador.visible = true

	# La ayuda de valores.
	await _jugadora(Vector2i(17, 5))
	_reponer(h, Vector2i(18, 4), Vector3(-1, 0, 0.3))
	sala.poner_ayuda(true)
	await avanzar_s(0.5)
	await _capturar_en("m22_ayuda_de_valores", h.position + Vector3(-0.8, 0.8, 0), 6.0)
	sala.poner_ayuda(false)


# ---------------------------------------------------------------------------------------------------------------------
#  La galería del gato en la cueva
# ---------------------------------------------------------------------------------------------------------------------
func _galeria() -> void:
	await cargar("res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn", true)
	if maqueta == null:
		return
	await avanzar(20)
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	await _jugadora(Vector2i(26, 107))
	await avanzar_s(3.0)
	for g in get_nodes_in_group("combate3d"):
		(g as Node).set_physics_process(false)
	maqueta.set("_hud_oculto", true)
	var capas: Array = _ocultar_capas()
	var piezas: Array = []
	for n in get_nodes_in_group(SalNivel.GRUPO):
		var s: SalNivel = n as SalNivel
		piezas.append([s.celda, s.forma])
	for n in root.find_children("*", "JaulaGato3D", true, false):
		piezas.append([(n as JaulaGato3D).celda, "jaula"])
	_ok("g galería: dos cuencos, una ranura y una jaula", piezas.size() == 4, str(piezas))
	jugador.visible = false
	await _capturar_en("g01_galeria", _centro(Vector2i(26, 107)), 30.0)
	var trozos: Array = []
	for c in [[Vector2i(21, 107), 5.5], [Vector2i(23, 104), 4.2], [Vector2i(22, 103), 4.2], [Vector2i(31, 111), 4.2]]:
		await _jugadora(Vector2i(c[0].x + 1, c[0].y))
		await avanzar_s(2.0)
		_ocultar_capas()                    # el rótulo de zona sale al moverse
		await _capturar_en("g_tmp", _centro(c[0]) + Vector3(0, 0.3, 0), c[1])
		var img := Image.load_from_file(ProjectSettings.globalize_path(DIR + "/g_tmp.png"))
		img.resize(800, 450, Image.INTERPOLATE_LANCZOS)
		trozos.append(img)
	_rejilla(trozos, "g02_galeria_jaula_sal", 2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/g_tmp.png"))
	for k in capas:
		if is_instance_valid(k):
			(k as CanvasLayer).visible = true


# ---------------------------------------------------------------------------------------------------------------------
#  Primeros planos (cámara propia, más cerca)
# ---------------------------------------------------------------------------------------------------------------------
func _primeros_planos() -> void:
	_todos_quietos(true)
	var g: Gatopedro3D = gatos["hambriento"]
	if g.muerto:
		return
	_reponer(g, Vector2i(17, 4))
	await _jugadora(Vector2i(13, 4))
	var capas: Array = _ocultar_capas()
	var del_juego: Camera3D = root.get_viewport().get_camera_3d()
	var cam: Camera3D = _camara_propia(30.0)
	var planos: Array = [
		["p01_reposo", "alerta", 20.0, Vector3(1, 0, 0.45), Vector3(1.6, 0.75, 2.2)],
		["p02_reposo_de_frente", "alerta", 20.0, Vector3(0, 0, 1), Vector3(0.35, 0.65, 2.4)],
		["p03_andando_planta", "marcha", 12.0, Vector3(1, 0, 0.25), Vector3(0.9, 0.7, 2.4)],
		["p04_andando_avanza", "marcha", 29.0, Vector3(1, 0, 0.25), Vector3(0.9, 0.7, 2.4)],
		["p05_susto_ojos", "susto", 20.0, Vector3(0.3, 0, 1), Vector3(0.3, 0.45, 1.9)],
		["p06_parpados", "dormido", 40.0, Vector3(0.3, 0, 1), Vector3(0.3, 0.6, 1.9)],
		["p07_lengua_fuera", "lenguetazo", 11.0, Vector3(1, 0, 0.25), Vector3(1.9, 1.7, 5.2)]]
	for p in planos:
		_poner(g, g.position, p[3])
		_posar(g, p[1], p[2])
		var foco: Vector3 = g.position + Vector3(1.1 if p[1] == "lenguetazo" else (0.25 if p[1] == "marcha" else 0.0), 0.75 if p[1] == "susto" else (0.22 if p[1] == "dormido" else 0.38), 0.0)
		cam.global_position = foco + (p[4] as Vector3)
		cam.look_at(foco)
		await avanzar(4)
		await _capturar(p[0])
	_soltar_pose(g)
	del_juego.current = true
	cam.queue_free()
	for c in capas:
		if is_instance_valid(c):
			(c as CanvasLayer).visible = true
