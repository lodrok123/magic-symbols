extends "res://herramientas/escenario_base.gd"
## 25/12/2026 · Fotos de la prueba del surco de la víbora (output/vibora_surco/), con la cámara real en modo A y la jugadora quieta. NECESITA VENTANA:
##   godot --fixed-fps 30 --path . --script res://herramientas/captura_vibora_surco.gd
## Con `-- --solo-fuego` saca solo el fuego del suelo y el ataque: q_fuego_y_ataque.png (y sus momentos sueltos, q_*.png).
## Con `-- --solo-hojas` saca solo las hojas de la tierra: s_surco_hoja.png y s_surco_secuencia.png (cada celda lleva su rótulo).

const ESCENA: String = "res://escenas/PruebaPtViboraSurco.tscn"
const Vibora = preload("res://escenas/pt_vibora_provisional.gd")
const DIR: String = "res://output/vibora_surco"

var guion: Node = null


func _escenario() -> void:
	Partida.AUTOGUARDADO = false
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	root.get_window().size = Vector2i(1600, 900)
	await cargar(ESCENA)
	if lanzador == null:
		return
	await avanzar(10)
	guion = maqueta.get_node("ViboraSurco")
	_ok("guion montado", guion.montado)
	maqueta.set("_hud_oculto", true)          # sin el texto de depuración de la cámara (en el juego: Mayús+Fin)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	if OS.get_cmdline_user_args().has("--solo-fuego"):
		await _fuego_y_ataque()
		return
	await _hojas_tierra()
	if OS.get_cmdline_user_args().has("--solo-hojas"):
		return

	# (a) al sol, desde la entrada: una y tres.
	await _colocar(Vector2i(8, 11))
	await avanzar_s(2.0)
	var mojadas: Array = []
	for y in range(7, 13):
		for x in range(5, 13):
			if Terreno3D.estados.tiene(Vector2i(x, y), EstadosSuelo3D.MOJADA):
				mojadas.append(Vector2i(x, y))
	print("AVISO casillas mojadas al arrancar: ", mojadas)
	await _foto("a_al_sol")
	guion.poner_numero(3)
	await avanzar_s(1.0)
	await _foto("a_al_sol_tres")
	guion.poner_numero(1)

	# (b) surco a media distancia, en los tres modos (mismo recorrido y mismo momento).
	for m in 3:
		guion.poner_modo(m)
		guion.reiniciar()
		await _colocar(Vector2i(8, 10))
		var v: Node3D = guion.viboras[0]
		var ini: float = reloj.t
		while reloj.t - ini < 10.0 and not (v.estado == Vibora.Estado.SURCO and _casillas(v) <= 2.7):
			await process_frame
		await _foto("b_surco_%s" % String(Vibora.NOMBRE_MODO[m]).to_lower(), "a %.1f casillas" % _casillas(v))

	# (c) surco cruzando junto a ella: posado (se mueve la víbora de oeste a este una casilla por delante).
	guion.poner_modo(1)
	guion.reiniciar()
	await _colocar(Vector2i(8, 9))
	guion.set_process(false)
	var vc: Node3D = guion.viboras[0]
	var y_suelo: float = vc.casa.y
	vc.position = Vector3(6.4 * Terreno3D.casilla, y_suelo, 8.45 * Terreno3D.casilla)
	vc.estado = Vibora.Estado.SURCO
	vc.meta = Vector3(10.8 * Terreno3D.casilla, y_suelo, 8.45 * Terreno3D.casilla)
	var ini_c: float = reloj.t
	while vc.position.x < 9.2 * Terreno3D.casilla and reloj.t - ini_c < 8.0:
		vc.paso(1.0 / 30.0, jugador as Jugador3D)
		await process_frame
	_ok("cruza por delante de ella", vc.position.x >= 9.2 * Terreno3D.casilla)
	await _foto("c_surco_cruzando")
	guion.set_process(true)

	# (d) asoma con el aviso y (e) tendida. Invulnerable para que la foto salga sin viñeta de golpe.
	guion.reiniciar()
	await _colocar(Vector2i(8, 9))
	var vd: Node3D = guion.viboras[0]
	await _hasta(vd, Vibora.Estado.ASOMA)
	jugador.set("_t_inv", 5.0)
	await avanzar_s(0.36)
	await _foto("d_asoma_aviso")
	await _hasta(vd, Vibora.Estado.TENDIDA)
	await avanzar_s(0.45)
	await _foto("e_tendida")

	# (f) tres rodeando. Primero cerca de la entrada (casi todo queda delante de la cámara) y luego en mitad de la sala.
	for caso in [[Vector2i(8, 10), "f_tres_rodeando"], [Vector2i(8, 7), "f_tres_rodeando_en_medio"]]:
		guion.poner_numero(3)
		await _colocar(Vector2i(5, 6))
		await avanzar_s(0.3)
		await _colocar(Vector2i(11, 6))
		await avanzar_s(0.3)
		await _colocar(caso[0])
		var ini2: float = reloj.t
		while reloj.t - ini2 < 30.0:
			jugador.set("vida", 100.0)
			await process_frame
			var bajo: int = 0
			for v in guion.viboras:
				if v.bajo_tierra():
					bajo += 1
			if reloj.t - ini2 > 6.0 and bajo == 3:
				break
		await _foto(String(caso[1]))
		await _medir_coste(String(caso[1]))

	await _fotos_de_combate()


## Lo que cuesta de CPU la tierra de las tres, con ventana: 6 s de partida.
func _medir_coste(donde: String) -> void:
	var us0: int = 0
	for v in guion.viboras:
		us0 -= int(v._tierra.us)
	var n: int = 0
	var ini: float = reloj.t
	while reloj.t - ini < 6.0:
		jugador.set("vida", 100.0)
		await process_frame
		n += 1
	for v in guion.viboras:
		us0 += int(v._tierra.us)
	_aviso("coste de la tierra de tres víboras (%s)" % donde, "%.3f ms por fotograma en %d fotogramas" % [us0 / 1000.0 / maxi(n, 1), n])


## (g) a (j): se la hiere, la sacan la trampa y el Pulso, y muere. Con los hechizos del juego; `_despejar` para que no salga el fuego de la foto anterior.
func _fotos_de_combate() -> void:
	guion.poner_numero(1)
	var v: Node3D = guion.viboras[0]
	var s: float = Terreno3D.casilla

	# (g) flecha de fuego a la tendida: el número, el destello y la barra.
	await _despejar(Vector2i(8, 11))
	var sitio := Vector3(6.5 * s, v.casa.y, 9.5 * s)
	_tender(v, sitio)
	await avanzar_s(0.1)
	var medio: Vector3 = sitio + Vector3(0.75 * s, 0.0, 0.0)
	_hechizo("fuego", ["flecha"], medio - jugador.position)
	var ini: float = reloj.t
	while v.maestra.health >= Vibora.VIDA and reloj.t - ini < 3.0:
		_tender(v, sitio)
		await process_frame
	for i in 4:
		_tender(v, sitio)
		await process_frame
	_ok("la flecha le ha dado", v.maestra.health < Vibora.VIDA and not v.muerta, "vida %.1f" % v.maestra.health)
	await _foto("g_flecha_tendida")

	# (h) el surco pasa por la trampa.
	await _despejar(Vector2i(8, 10))
	_hechizo("fuego", ["suelo"], Vector3.RIGHT)
	await avanzar_s(0.6)
	var trampas: Array = lanzador.suelos_vivos().filter(func(t: Variant) -> bool: return t.caso == GlifoSuelo.Caso.TRAMPA and t.activo)
	_ok("trampa puesta", trampas.size() == 1)
	if not trampas.is_empty():
		var c: Vector2i = trampas[0].celda
		await _colocar(c + Vector2i(2, 0))            # al otro lado de la trampa: el surco tiene que pasar por ella
		v.position = Vector3((c.x - 2.0) * s, v.casa.y, (c.y + 0.5) * s)
		v.estado = Vibora.Estado.SURCO
		v.t = 0.0
		v._primera_vez = false
		ini = reloj.t
		while v.estado != Vibora.Estado.ARDIENDO and reloj.t - ini < 8.0:
			jugador.set("vida", 100.0)
			await process_frame
		await avanzar_s(0.12)
		_ok("la trampa de fuego la saca ardiendo", v.estado == Vibora.Estado.ARDIENDO and absi(Terreno3D.celda_de(v.position).x - c.x) <= 2, "en %s, trampa en %s" % [Terreno3D.celda_de(v.position), c])
		await _foto("h_trampa_saca")

	# (i) el Pulso la saca.
	await _despejar(Vector2i(8, 10))
	var bajo := Vector3(9.5 * s, v.casa.y, 10.5 * s)
	_enterrada(v, bajo)
	await avanzar_s(0.2)
	_hechizo("fuego", ["raido"], Vector3.RIGHT)
	ini = reloj.t
	while v.estado != Vibora.Estado.TENDIDA and reloj.t - ini < 3.0:
		_enterrada(v, bajo)
		await process_frame
	await avanzar_s(0.12)
	_ok("el Pulso la saca", v.estado == Vibora.Estado.TENDIDA)
	await _foto("i_pulso_saca")

	# (j) muere: tendida y desvaneciéndose.
	await _despejar(Vector2i(8, 11))
	_tender(v, sitio)
	v.maestra.health = 10.0                        # el remate: con VIDA 80 una flecha ya no la mata de una
	await avanzar_s(0.1)
	_hechizo("fuego", ["flecha"], medio - jugador.position)
	ini = reloj.t
	while not v.muerta and reloj.t - ini < 5.0:
		_tender(v, sitio)
		jugador.set("vida", 100.0)
		await process_frame
	await avanzar_s(0.35)
	_ok("muere", v.muerta)
	await _foto("j_muere")


func _despejar(c: Vector2i) -> void:
	guion.reiniciar()
	await _colocar(c)
	await avanzar_s(10.0)          # charcos y suelo quemado del caso anterior
	guion.reiniciar()
	await _colocar(c)


func _tender(v: Node3D, sitio: Vector3) -> void:
	if v.muerta:
		return
	v.position = sitio
	v._origen = sitio
	v.rumbo = Vector3.RIGHT
	v.estado = Vibora.Estado.TENDIDA
	v.t = 0.0
	v._primera_vez = false
	v._t_reaccion = -1.0


func _enterrada(v: Node3D, sitio: Vector3) -> void:
	v.position = sitio
	v.estado = Vibora.Estado.APARTA
	v.t = 0.0
	v._primera_vez = false


func _hechizo(elemento: String, glifos: Array, dir: Vector3) -> void:
	lanzador.tinta.actual = lanzador.tinta.maxima
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	lanzador.lanzar_pagina_ya(0, jugador.position, Vector3(dir.x, 0.0, dir.z).normalized())


func _casillas(v: Node3D) -> float:
	return Vector2(v.position.x - jugador.position.x, v.position.z - jugador.position.z).length() / Terreno3D.casilla


func _hasta(v: Node3D, estado: int) -> void:
	var ini: float = reloj.t
	while reloj.t - ini < 15.0 and v.estado != estado:
		await process_frame
	_ok("llega a %s" % Vibora.NOMBRE_ESTADO[estado], v.estado == estado)


## Teletransporte y cámara de golpe.
func _colocar(c: Vector2i) -> void:
	colocar_jugador(c)
	jugador.set("vida", 100.0)
	jugador.lavar_veneno()
	maqueta.set("_camara_salto", true)
	await process_frame


func _foto(nombre: String, info: String = "") -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_size() != Vector2i(1600, 900):
		img.resize(1600, 900, Image.INTERPOLATE_LANCZOS)
	var ruta: String = "%s/%s.png" % [DIR, nombre]
	var err: int = img.save_png(ruta)
	_ok("foto " + nombre, err == OK, info)


# ---------------------------------------------------------------------------------------------------------------------
#  Hojas de la tierra (26/12): modos y ángulos, y una secuencia de fotogramas seguidos
# ---------------------------------------------------------------------------------------------------------------------

const CELDA_HOJA := Vector2i(640, 432)     ## px de cada celda de la hoja
const RECORTE := Vector2i(400, 270)        ## px del juego (a 1600×900) que entran en cada celda

var _rotulo: Label = null


func _hojas_tierra() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 20
	root.add_child(capa)
	_rotulo = Label.new()
	_rotulo.add_theme_font_size_override("font_size", 18)
	_rotulo.add_theme_color_override("font_color", Color.WHITE)
	_rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	_rotulo.add_theme_constant_override("outline_size", 5)
	capa.add_child(_rotulo)
	guion.poner_numero(1)
	var hoja: Array = []
	var lado: Array = [Vector2(6.45, 8.45), Vector2(9.2, 8.45)]
	for m in 3:
		var v: Node3D = await _andar(m, Vector2i(8, 9), lado)
		hoja.append(await _recorte("de lado · %s" % Vibora.NOMBRE_MODO[m], v.position + Vector3(-1.1, 0.1, 0.0)))
	var vf: Node3D = await _andar(1, Vector2i(8, 10), [Vector2(8.5, 5.6), Vector2(8.5, 8.1)])
	hoja.append(await _recorte("de frente (viene hacia ella)", vf.position + Vector3(0.0, 0.2, -0.8)))
	var vd: Node3D = await _andar(1, Vector2i(8, 10), [Vector2(6.3, 6.6), Vector2(9.0, 8.4)])
	hoja.append(await _recorte("en diagonal", vd.position + Vector3(-1.0, 0.1, -0.7)))
	var vc: Node3D = await _andar(1, Vector2i(8, 10), [Vector2(6.3, 8.9), Vector2(7.3, 7.6), Vector2(8.5, 7.4), Vector2(9.7, 8.4)])
	hoja.append(await _recorte("en curva", vc.position + Vector3(-1.3, 0.1, -0.6)))

	guion.set_process(true)
	guion.reiniciar()
	await _colocar(Vector2i(8, 9))
	var va: Node3D = guion.viboras[0]
	await _hasta(va, Vibora.Estado.ASOMA)
	jugador.set("_t_inv", 6.0)
	await avanzar_s(0.40)
	hoja.append(await _recorte("asomada (agujero)", va.position + Vector3(0.0, 0.5, 0.0)))
	await _hasta(va, Vibora.Estado.TENDIDA)
	await avanzar_s(0.6)
	hoja.append(await _recorte("tendida", va.position + Vector3(0.0, 0.1, 0.5)))

	var vz: Node3D = await _andar(1, Vector2i(8, 11), lado)
	var cam := Camera3D.new()
	maqueta.add_child(cam)
	cam.fov = 40.0
	var foco: Vector3 = vz.position + Vector3(-0.7, 0.15, 0.0)
	cam.look_at_from_position(foco + Vector3(1.6, 1.9, 2.5), foco)
	var antes: Camera3D = root.get_camera_3d()
	cam.make_current()
	for i in 3:
		await process_frame
	hoja.append(await _entera("de cerca"))
	antes.make_current()
	cam.queue_free()
	_guardar_hoja("s_surco_hoja", hoja, 3)

	# La secuencia: seis fotogramas, uno cada 0,1 s (tres pasos a 30 fps), con la cámara del juego.
	var vs: Node3D = await _andar(1, Vector2i(8, 9), [Vector2(6.45, 8.45), Vector2(8.7, 8.45)])
	var centro: Vector3 = vs.position + Vector3(0.1, 0.15, 0.0)
	vs.meta = Vector3(11.0 * Terreno3D.casilla, vs.position.y, vs.position.z)
	var sec: Array = []
	for i in 6:
		sec.append(await _recorte("t = %.1f s" % (0.1 * i), centro, Vector2i(320, 216)))
		for k in 3:
			vs.paso(1.0 / 30.0, jugador as Jugador3D)
			await process_frame
	# Y parada en el sitio: la tierra se hunde y se allana (sin saltos).
	vs.meta = vs.position
	var pasado: float = 0.0
	for hasta in [1.6, 2.8, 3.8]:
		while pasado < hasta:
			vs.paso(1.0 / 30.0, jugador as Jugador3D)
			pasado += 1.0 / 30.0
			await process_frame
		sec.append(await _recorte("parada, %.1f s después" % hasta, centro, Vector2i(320, 216)))
	_guardar_hoja("s_surco_secuencia", sec, 3)
	_rotulo.text = ""
	guion.set_process(true)
	guion.reiniciar()


## Lleva la víbora bajo tierra por los puntos (en casillas), con el coordinador parado, y la deja donde acaba.
func _andar(modo: int, ella: Vector2i, puntos: Array) -> Node3D:
	guion.set_process(true)
	guion.poner_modo(modo)
	guion.reiniciar()
	await _colocar(ella)
	guion.set_process(false)
	var v: Node3D = guion.viboras[0]
	var s: float = Terreno3D.casilla
	var y: float = v.casa.y
	v.position = Vector3(puntos[0].x * s, y, puntos[0].y * s)
	v.estado = Vibora.Estado.SURCO
	v.t = 0.0
	v._primera_vez = false
	for i in range(1, puntos.size()):
		var meta := Vector3(puntos[i].x * s, y, puntos[i].y * s)
		v.meta = meta
		var ini: float = reloj.t
		while Vector2(v.position.x - meta.x, v.position.z - meta.z).length() > (0.12 if i == puntos.size() - 1 else 0.45) and reloj.t - ini < 6.0:
			v.paso(1.0 / 30.0, jugador as Jugador3D)
			await process_frame
	return v


func _recorte(rotulo: String, mundo: Vector3, tam: Vector2i = RECORTE) -> Image:
	var cam: Camera3D = root.get_camera_3d()
	var escala: Vector2 = Vector2(1600, 900) / root.get_visible_rect().size
	var c: Vector2 = cam.unproject_position(mundo) * escala
	var esquina := Vector2i(clampi(int(c.x) - tam.x / 2, 0, 1600 - tam.x), clampi(int(c.y) - tam.y / 2, 0, 900 - tam.y))
	_rotulo.position = (Vector2(esquina) + Vector2(8, 4)) / escala
	_rotulo.text = rotulo
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_size() != Vector2i(1600, 900):
		img.resize(1600, 900, Image.INTERPOLATE_LANCZOS)
	var res: Image = img.get_region(Rect2i(esquina, tam))
	res.resize(CELDA_HOJA.x, CELDA_HOJA.y, Image.INTERPOLATE_LANCZOS)
	return res


func _entera(rotulo: String) -> Image:
	_rotulo.position = Vector2(420, 110) / (Vector2(1600, 900) / root.get_visible_rect().size)
	_rotulo.text = rotulo
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(1600, 900, Image.INTERPOLATE_LANCZOS)
	var res: Image = img.get_region(Rect2i(400, 100, 1000, 675))
	res.resize(CELDA_HOJA.x, CELDA_HOJA.y, Image.INTERPOLATE_LANCZOS)
	return res


func _guardar_hoja(nombre: String, celdas: Array, columnas: int) -> void:
	var filas: int = ceili(float(celdas.size()) / columnas)
	var hoja: Image = Image.create_empty(columnas * CELDA_HOJA.x, filas * CELDA_HOJA.y, false, (celdas[0] as Image).get_format())
	for i in celdas.size():
		hoja.blit_rect(celdas[i], Rect2i(Vector2i.ZERO, CELDA_HOJA), Vector2i(i % columnas, i / columnas) * CELDA_HOJA)
	_ok("hoja " + nombre, hoja.save_png("%s/%s.png" % [DIR, nombre]) == OK)


# ---------------------------------------------------------------------------------------------------------------------
#  El fuego del suelo y el ataque (26/12)
# ---------------------------------------------------------------------------------------------------------------------

const RECORTE_FUEGO := Vector2i(480, 324)

var _cuadros: Array = []


func _cuadro_de(nombre: String, rotulo: String, mundo: Vector3) -> void:
	var img: Image = await _recorte(rotulo, mundo, RECORTE_FUEGO)
	_cuadros.append(img)
	_ok("momento " + nombre, img.save_png("%s/q_%s.png" % [DIR, nombre]) == OK)


func _esperar(que: Callable, max_s: float = 10.0) -> void:
	var ini: float = reloj.t
	while reloj.t - ini < max_s and not que.call():
		jugador.set("vida", 100.0)
		await process_frame


func _fuego_y_ataque() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 20
	root.add_child(capa)
	_rotulo = Label.new()
	_rotulo.add_theme_font_size_override("font_size", 18)
	_rotulo.add_theme_color_override("font_color", Color.WHITE)
	_rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	_rotulo.add_theme_constant_override("outline_size", 5)
	capa.add_child(_rotulo)
	guion.poner_numero(1)
	var v: Node3D = guion.viboras[0]
	var s: float = Terreno3D.casilla

	# La trampa de fuego en su camino.
	await _despejar(Vector2i(8, 10))
	_hechizo("fuego", ["suelo"], Vector3.RIGHT)
	await avanzar_s(0.6)
	var trampas: Array = lanzador.suelos_vivos().filter(func(t: Variant) -> bool: return t.caso == GlifoSuelo.Caso.TRAMPA and t.activo)
	_ok("trampa puesta", trampas.size() == 1)
	var c: Vector2i = trampas[0].celda
	await _colocar(c + Vector2i(1, 0))
	v.position = Vector3((c.x - 1.9) * s, v.casa.y, (c.y + 0.5) * s)
	v.estado = Vibora.Estado.SURCO
	v.t = 0.0
	v._primera_vez = false
	await _esperar(func() -> bool: return v._t_prende >= 0.08)
	await _cuadro_de("1_prende", "1 · la tierra prende", v.position + Vector3(-0.5, 0.1, 0.0))
	await _esperar(func() -> bool: return v._t_prende >= 0.3)
	await _cuadro_de("2_reguero", "2 · el reguero corre por el surco", v.position + Vector3(-0.7, 0.1, 0.0))
	await _foto("q_reguero_entera")
	await _esperar(func() -> bool: return v.estado == Vibora.Estado.ARDIENDO)
	await avanzar_s(0.05)
	await _cuadro_de("3_reventon", "3 · revienta y sale", v.position + Vector3(0.0, 0.5, 0.0))
	await _esperar(func() -> bool: return v.t >= 0.55)
	await _cuadro_de("4_ardiendo", "4 · ardiendo (0,6 s)", v.position + v._cabeza.position * 0.6 + Vector3(0.0, 0.3, 0.0))
	await _foto("q_ardiendo_entera")
	await _esperar(func() -> bool: return v.t >= 1.35)
	await _cuadro_de("5_ardiendo", "5 · ardiendo (1,4 s)", v.position + v._cabeza.position * 0.6 + Vector3(0.0, 0.3, 0.0))
	await _esperar(func() -> bool: return v.estado == Vibora.Estado.SE_ENTIERRA)
	await avanzar_s(0.08)
	await _cuadro_de("6_apaga", "6 · se entierra: la tierra lo ahoga", v.position + v.rumbo * 0.6 + Vector3(0.0, 0.3, 0.0))

	# El aviso: la sigue mientras ella corre, se fija, y el segundo mordisco.
	await _despejar(Vector2i(8, 9))
	await _hasta(v, Vibora.Estado.ASOMA)
	jugador.set("_t_inv", 6.0)
	var lado := Vector3(-v.rumbo.z, 0.0, v.rumbo.x)
	var parte: Vector3 = jugador.position
	var k: float = 0.0
	while v.t < 0.1:
		await process_frame
	await _cuadro_de("7_aviso", "7 · el aviso sale hacia ella…", v._origen + v.rumbo * 1.7)
	while not v.fijado:
		k += 1.0 / 30.0
		var p: Vector3 = parte + lado * k * 2.6
		(jugador.get("pj") as Node3D).position = p
		jugador.position = p
		await process_frame
	await _cuadro_de("8_fijado", "8 · …la sigue y se fija (blanco)", v._origen + v.rumbo * 1.7)
	# La devuelve cerca para que el segundo tenga sentido.
	(jugador.get("pj") as Node3D).position = parte - lado * 0.6
	jugador.position = parte - lado * 0.6
	await _esperar(func() -> bool: return v.estado == Vibora.Estado.RECOGE)
	await avanzar_s(0.1)
	await _cuadro_de("9_recoge", "9 · falla: recoge el cuerpo", v._origen + v.rumbo * 1.5)
	await _esperar(func() -> bool: return v.estado == Vibora.Estado.ASOMA and v.fijado)
	await avanzar_s(0.12)
	await _cuadro_de("10_segundo", "10 · segundo aviso, fijado", v._origen + v.rumbo * 1.7)
	await _esperar(func() -> bool: return v.estado == Vibora.Estado.MUERDE and v.t > 0.14)
	await _cuadro_de("11_muerde", "11 · segundo mordisco", v._origen + v.rumbo * 1.7)
	await _esperar(func() -> bool: return v.estado == Vibora.Estado.TENDIDA)
	await avanzar_s(0.3)
	await _cuadro_de("12_tendida", "12 · tendida (para comparar)", v._origen + v.rumbo * 1.7)
	_rotulo.text = ""
	_guardar_hoja("q_fuego_y_ataque", _cuadros, 3)
