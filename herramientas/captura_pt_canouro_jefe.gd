extends "res://herramientas/escenario_base.gd"
## PRUEBA Y CAPTURA de la sala oscura del canouro como jefe (12/12/2026): nivel `PtCanouroJefe`, guion `escenas/pt_canouro_jefe.gd`.
## Afirma: el jefe sale a escala y con su vida; el fuego NO le quita el velo; una antorcha encendida sí (y al salir de su luz le rebrota);
## un mote de luz lanzado encima también, y su charco se acaba a los MOTE_S s. Fotos tal como se ve en el juego (sin luz añadida).
##   godot --path . --script res://herramientas/captura_pt_canouro_jefe.gd      (con --headless hace las afirmaciones y no las fotos)
## Salida: docs/capturas/canouro_jefe_2026-12-12/

const NIVEL: String = "res://escenas/PruebaPtCanouroJefe.tscn"
const DIR: String = "res://docs/capturas/canouro_jefe_2026-12-12"
const Guion: GDScript = preload("res://escenas/pt_canouro_jefe.gd")

var _g: Node = null
var _jefe: Combate3D = null
var _n: int = 0


func _escenario() -> void:
	root.get_window().size = Vector2i(1600, 900)
	await cargar(NIVEL, false)
	if maqueta == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_g = maqueta.get_node_or_null("CanouroJefe")
	await avanzar(20)
	_jefe = _g.get("jefe") as Combate3D if _g != null else null
	_ok("1 el guion crea al jefe", _jefe != null)
	if _jefe == null:
		return
	var cv2: CanouroV2 = _jefe._cv2
	_ok("2 es un canouro v2 con %d de vida" % int(Guion.VIDA), cv2 != null and is_equal_approx(_jefe.vida_max, Guion.VIDA), str(_jefe.vida_max))
	var propio: bool = bool(_g.get("con_modelo_propio"))
	var alto_esperado: float = Guion.ALTO_JEFE if propio else 0.55 * Guion.ESCALA
	_ok("3 tiene la talla de jefe (%s)" % ("modelo propio" if propio else "canouro normal agrandado"), absf(_jefe.altura - alto_esperado) < 0.05, "altura %.2f u" % _jefe.altura)
	_ok("3b el modelo trae los clips que usa el combate", _jefe.pj.duracion("attack") > 0.0 and _jefe.pj.duracion("walk") > 0.0 and _jefe.pj.duracion("idle") > 0.0,
		"attack %.2f s, walk %.2f s" % [_jefe.pj.duracion("attack"), _jefe.pj.duracion("walk")])
	var gl: Node = maqueta.get_node_or_null("GlifosJefe")
	if gl != null:
		gl.set("activo", false)                 # 13/12: aquí se mide la sala (velo, luz, clips); los usos de glifo tienen su prueba (prueba_canouro_jefe_glifos.gd)
	var j: Jugador3D = jugador as Jugador3D
	j.vida = 100000.0
	lanzador.tinta = null
	var braseros: Array = []
	for r in (maqueta.get("_reactivos") as Array):
		if r.tipo == "brasero" and absi(r.celda.x - 6) == 3:        # las cuatro de la arena (13/12: hay dos más, las de los refugios, en x = 2 y 10)
			braseros.append(r)
	_ok("4 hay cuatro antorchas, apagadas", braseros.size() == 4 and braseros.all(func(b) -> bool: return not bool(b.is_lit)), str(braseros.size()))
	if braseros.size() != 4:
		return

	# --- la arena desde la entrada, con la cámara A (antes de que el jefe la vea: en combate el encuadre se corre hacia él) ---
	colocar_jugador(Vector2i(6, 9))
	_llevar(Vector2i(6, 2))
	await avanzar_s(1.5)
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	_ok("4b la sala usa la cámara A (perspectiva)", cam != null and cam.projection == Camera3D.PROJECTION_PERSPECTIVE and int(maqueta.get("cp_modo")) == 1, "modo %s" % str(maqueta.get("cp_modo")))
	var vistas: int = 0
	var marco: Rect2 = Rect2(Vector2.ZERO, Vector2(root.get_window().size)).grow(-20.0)
	for bb in braseros:
		var pb: Vector3 = (bb as Node3D).global_position + Vector3(0.0, 0.5, 0.0)
		if cam != null and not cam.is_position_behind(pb) and marco.has_point(cam.unproject_position(pb)):
			vistas += 1
	_ok("4c desde la entrada las cuatro antorchas caen dentro de la pantalla", vistas == 4, "%d de 4" % vistas)
	await _foto("0_arena_desde_la_entrada")
	for bb in braseros:
		(bb as Reactivo3D).encender_llama()
	await avanzar_s(0.8)
	await _foto("0b_arena_antorchas_encendidas")
	for bb in braseros:
		(bb as Reactivo3D).apagar_llama()
	await avanzar_s(Guion.COLA_S + CanouroV2.T_REBROTE + 1.0)

	# --- cartel de jefe y motes sueltos ---
	var pres: PresentacionJefe = _g.get("presentacion") as PresentacionJefe
	await avanzar_s(0.5)
	_ok("14a antes de verte come, sin cartel", not bool(_g.get("despierto")) and _jefe.pj.clip_actual() == Guion.CLIP_ANTES and pres != null and not pres.titulo_visible, _jefe.pj.clip_actual())
	colocar_jugador(Vector2i(6, 4))
	await avanzar_s(0.4)
	_ok("14 al verte entra saltando y sale el cartel de jefe (rótulo)", pres != null and pres.titulo_visible and _jefe.pj.clip_actual() == Guion.CLIP_ENTRADA, _jefe.pj.clip_actual())
	await avanzar_s(1.2)
	_ok("14b acabada la entrada, pelea", bool(_g.get("despierto")) and not _jefe.quieto)
	colocar_jugador(Vector2i(6, 9))
	_llevar(Vector2i(6, 2))
	await avanzar_s(0.4)
	await _foto("0c_cartel_de_jefe")
	var sueltos: Array = _g.get("sueltos") as Array
	var vivos: int = 0
	for s in sueltos:
		if is_instance_valid(s["nodo"]):
			vivos += 1
	_ok("15 hay motes sueltos en la arena", sueltos.size() == Guion.CELDAS_MOTES.size() and vivos == sueltos.size(), "%d de %d" % [vivos, sueltos.size()])
	var m0: int = Estado.i().cuenta(Guion.OBJETO_MOTE)
	colocar_jugador(Guion.CELDAS_MOTES[0])
	await avanzar_s(1.5)
	_ok("16 al pasar por encima se recoge y va a la bolsa", Estado.i().cuenta(Guion.OBJETO_MOTE) == m0 + 1 and not is_instance_valid(sueltos[0]["nodo"]), "%d → %d" % [m0, Estado.i().cuenta(Guion.OBJETO_MOTE)])
	Estado.i().quitar(Guion.OBJETO_MOTE, 1)
	await avanzar_s(maxf(PresentacionJefe.duracion_titulo() - 2.0, 0.1))
	_ok("17 al irse el rótulo queda la barra de vida del jefe", pres != null and pres.barra_visible and not pres.titulo_visible)

	# --- a oscuras, con velo ---
	colocar_jugador(Vector2i(6, 6))
	_llevar(Vector2i(6, 4))
	await avanzar(40)
	_llevar_p(jugador.position + Vector3(3.0, 0.0, -1.2))      # para la foto: cerca, pero fuera de la luz de la jugadora
	await avanzar(8)
	_ok("5 a oscuras tiene el velo", not cv2.expuesto() and not bool(_g.get("en_luz")))
	await _foto("1_a_oscuras_con_velo")

	# --- el fuego no se lo quita ---
	var hf: Hechizo = Hechizo.construir(load("res://nucleo/fire_rune.tres") as RuneData, {"flecha": 1}, 1.0)
	var vida_antes: float = _jefe.health
	_jefe.golpe(hf, Vector3.RIGHT)
	await avanzar(3)
	_ok("6 un golpe de fuego le hace daño pero NO le quita el velo", not cv2.expuesto() and _jefe.health < vida_antes, "vida %.1f → %.1f" % [vida_antes, _jefe.health])

	# --- antorcha ---
	var b: Reactivo3D = braseros[0]
	b.encender_llama()
	var junto: Vector2i = b.celda + Vector2i(1, 0)
	colocar_jugador(b.celda + Vector2i(1, 1))
	_llevar(junto)
	await avanzar(6)
	_ok("7 junto a una antorcha encendida pierde el velo", cv2.expuesto() and bool(_g.get("en_luz")))
	await avanzar(30)
	_llevar_p((b as Node3D).global_position + Vector3(3.0, 0.0, -0.6))
	await avanzar(8)
	await _foto("2_antorcha_sin_velo")
	colocar_jugador(Vector2i(6, 9))
	_llevar(Vector2i(10, 8))
	await avanzar(4)
	_ok("8 al salir de la luz sigue sin velo un momento (cola)", cv2.expuesto() and not bool(_g.get("en_luz")))
	var t: float = 0.0
	while t < Guion.COLA_S + CanouroV2.T_REBROTE + 0.5:
		_llevar(Vector2i(10, 8))               # que no se meta él solo en la luz mientras se mide
		t += await avanzar_s(0.2)
	_ok("9 pasada la cola, el velo le rebrota", cv2.niebla_estado == CanouroV2.Niebla.PUESTA, str(cv2.niebla_estado))
	b.apagar_llama()

	# --- mote de luz ---
	Estado.i().agregar(Guion.OBJETO_MOTE, 3)
	colocar_jugador(Vector2i(6, 8))
	_llevar_p(jugador.position + Vector3(-2.6, 0.0, -2.4))
	await avanzar(4)
	var antes: int = Estado.i().cuenta(Guion.OBJETO_MOTE)
	var l: Lanzable3D = Lanzables.lanzar(maqueta as Node3D, lanzador, j, Guion.OBJETO_MOTE, j.position, _jefe.position)
	_ok("10 el mote sale y gasta uno del lote", l != null and Estado.i().cuenta(Guion.OBJETO_MOTE) == antes - 1, "%d → %d" % [antes, Estado.i().cuenta(Guion.OBJETO_MOTE)])
	t = 0.0
	while t < 1.2:
		_llevar_p(l.hasta if is_instance_valid(l) else _jefe.position)
		t += await avanzar_s(0.1)
	_ok("11 el mote que le cae encima le quita el velo", cv2.expuesto() and (_g.get("motes") as Array).size() == 1)
	_llevar_p(l.hasta + Vector3(0.9, 0.0, 0.3))
	await avanzar(8)
	await _foto("3_mote_sin_velo")
	_llevar(Vector2i(10, 8))
	await avanzar_s(Guion.MOTE_S + 0.5)
	_ok("12 el charco del mote se acaba a los %d s" % int(Guion.MOTE_S), (_g.get("motes") as Array).is_empty() and not is_instance_valid(l),
		"charcos %d, nodo %s" % [(_g.get("motes") as Array).size(), "vivo" if is_instance_valid(l) else "liberado"])

	# --- en movimiento, a la luz (para ver cómo se deforma el modelo) ---
	if propio:
		_ok("13 lleva la postura y las medidas de jefe (perfil canouro_jefe)", _jefe._marcha != null and _jefe._marcha.id == "canouro_jefe", str(_jefe._marcha.id) if _jefe._marcha != null else "sin marcha")
	for bb in braseros:
		(bb as Reactivo3D).encender_llama()
	colocar_jugador(Vector2i(6, 7))
	_llevar_p(jugador.position + Vector3(-1.5, 0.0, -3.0))
	await avanzar_s(0.6)
	for i in range(4):
		await avanzar_s(0.45)
		await _foto_cerca("4_movimiento_%d" % (i + 1))


## Teletransporta al jefe a la casilla `c` (él sigue con su IA desde ahí).
	# --- el rastro de niebla, a oscuras y ardiendo (fotos; lo afirma herramientas/prueba_canouro_jefe_fases.gd) ---
	var fases: Node = maqueta.get_node_or_null("FasesJefe")
	if fases != null:
		for bb in braseros:
			(bb as Reactivo3D).apagar_llama()
		_jefe.quieto = true
		colocar_jugador(Vector2i(6, 7))
		_llevar_p(jugador.position + Vector3(3.6, 0.0, -3.0))
		await avanzar_s(Guion.COLA_S + CanouroV2.T_EXPUESTO + CanouroV2.T_REBROTE + 1.0)
		for tr in (fases.get("rastro") as Array):
			tr["t"] = 0.0
		await avanzar(3)
		for k in range(6, 0, -1):
			fases.call("poner_tramo", _jefe.position + Vector3(-float(k) * 1.2, 0.0, 0.15 * float(k % 2)))
		await avanzar_s(0.5)
		await _foto("5_rastro_de_niebla")
		fases.call("prender", 0)
		await avanzar_s(0.45)
		await _foto("6_rastro_ardiendo")
		await avanzar_s(0.6)
		await _foto("7_combustion_lo_alcanza")


func _llevar(c: Vector2i) -> void:
	_llevar_p(Terreno3D.centro_de(c, Terreno3D.y_pies(c)))


func _llevar_p(p: Vector3) -> void:
	_jefe.position = p
	if _jefe.pj != null:
		_jefe.pj.position = p


func _foto(nombre: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await avanzar(4)
	var img: Image = root.get_viewport().get_texture().get_image()
	_n += 1
	img.save_png(ProjectSettings.globalize_path("%s/%s.png" % [DIR, nombre]))
	print("foto: %s" % nombre)


## Foto con una cámara propia pegada al jefe y una luz de estudio (solo para juzgar el modelo: en el juego la cámara sigue a la jugadora y la sala está a oscuras).
func _foto_cerca(nombre: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var cam := Camera3D.new()
	cam.fov = 40.0
	maqueta.add_child(cam)
	var luz := OmniLight3D.new()
	luz.omni_range = 12.0
	luz.light_energy = 1.5
	maqueta.add_child(luz)
	var p: Vector3 = _jefe.position + Vector3(0.0, 0.5, 0.0)
	cam.global_position = p + Vector3(0.0, 2.6, 4.2)
	cam.look_at(p)
	luz.global_position = p + Vector3(0.0, 4.0, 2.0)
	cam.current = true
	await avanzar(3)
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s.png" % [DIR, nombre]))
	print("foto: %s" % nombre)
	cam.queue_free()
	luz.queue_free()
	if cj != null:
		cj.current = true
