extends "res://herramientas/escenario_base.gd"
## FOTOS DEL CHAMÁN Y DEL DRUIDA EN SUS SALAS, con la cámara de juego (27/12/2026). Deja en docs/capturas/chaman_druida/en_juego/ un recorte de la pantalla por momento. CON ventana (sin --headless):
##   godot --fixed-fps 30 --resolution 1920x1080 --path . --script res://herramientas/captura_enganche_chaman_druida.gd
## Con `-- --solo=chaman` o `-- --solo=druida` repite solo una sala; `--solo=lado`, solo las puestas de perfil y la comparación.

const DIR: String = "res://docs/capturas/chaman_druida/en_juego/"
const RECORTE: Vector2i = Vector2i(800, 540)
var _j: Jugador3D = null


func _pos(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _jugadora(p: Vector3) -> void:
	_j.pj.position = p
	_j.position = p
	_sanar()


func _sanar() -> void:
	_j.vida = 100000.0
	_j._t_inv = 0.0
	_j._empuje = Vector3.ZERO
	_j.curar_estado("veneno")


func _hasta(cond: Callable, max_s: float) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		_sanar()
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


## Recorte de la pantalla centrado entre los puntos `que` (mundo). La cámara es una COPIA de la de juego desplazada lo que va de la jugadora al sujeto (mismo ángulo, distancia y lente:
## lo que se vería con ella ahí), porque la sala no cabe entera en pantalla y mover a la jugadora cambiaría lo que hacen los goblins.
func _foto(nombre: String, que: Array, recorte: Vector2i = RECORTE, zoom: float = 1.0) -> void:
	var c := Vector3.ZERO
	for p in que:
		c += (p as Vector3) / float(que.size())
	var juego: Camera3D = root.get_camera_3d()
	var cam: Camera3D = juego.duplicate(0) as Camera3D
	for h in cam.get_children():
		h.free()
	root.add_child(cam)
	cam.global_transform = juego.global_transform
	var d: Vector3 = c - _j.position
	cam.global_position += Vector3(d.x, 0.0, d.z)
	if zoom != 1.0:        # acercar sin cambiar el ángulo: la cámara apunta al sujeto desde 1/zoom de la distancia de juego
		var frente: Vector3 = -juego.global_transform.basis.z
		var lejos: float = (_j.position - juego.global_position).dot(frente)
		cam.global_position = c + Vector3(0, 0.4, 0) - frente * (lejos / zoom)
		cam.size /= zoom
	cam.make_current()
	await process_frame
	await RenderingServer.frame_post_draw
	var im: Image = root.get_texture().get_image()
	var k: float = float(im.get_width()) / root.get_visible_rect().size.x
	var s: Vector2 = cam.unproject_position(c + Vector3(0, 0.4, 0)) * k
	var tam := Vector2i(mini(recorte.x, im.get_width()), mini(recorte.y, im.get_height()))
	var o := Vector2i(clampi(int(s.x) - tam.x / 2, 0, im.get_width() - tam.x), clampi(int(s.y) - tam.y / 2, 0, im.get_height() - tam.y))
	var r: Image = im.get_region(Rect2i(o, tam))
	r.convert(Image.FORMAT_RGB8)
	r.save_jpg(ProjectSettings.globalize_path(DIR + nombre + ".jpg"), 0.92)
	var quien: Array = maqueta.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Chaman3D)
	var q: Chaman3D = quien[0] as Chaman3D if not quien.is_empty() else null
	print("foto %s  (%s, clip %s, moviendo %d)" % [nombre, q.c_estado, q.pj.animacion_actual, q.moviendo] if q != null else "foto %s" % nombre)
	juego.make_current()
	cam.queue_free()

func _guerreros() -> Array:
	var r: Array = []
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and not (n is Chaman3D) and not (n as Combate3D).muerto:
			r.append(n)
	return r


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--solo="):
			solo = a.substr(7)
	Flags.nuevo()
	Estado.nuevo()
	if solo != "druida" and solo != "lado":
		await _chaman()
		if maqueta != null:
			maqueta.queue_free()
			await avanzar(5)
		await _trazo_de_frente()
		if maqueta != null:
			maqueta.queue_free()
			await avanzar(5)
		Flags.nuevo()
		Estado.nuevo()
	if solo != "chaman":
		if solo != "lado":
			await _druida()
		if maqueta != null:
			maqueta.queue_free()
			await avanzar(5)
		await _druida_de_lado()


func _chaman() -> void:
	await cargar("res://escenas/PruebaSalaChaman.tscn", true)
	_j = jugador as Jugador3D
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var ch: Chaman3D = z.nodo("chaman_a") as Chaman3D
	var gs: Array = _guerreros()
	for g in gs:
		(g as Combate3D).quieto = true
	ch.quieto = true
	_jugadora(_pos(Vector2i(12, 6)))
	await avanzar_s(3.0)
	ch._cd_ritual = 0.0
	ch.quieto = false
	await _hasta(func() -> bool: return ch.c_estado == "ritual", 20.0)
	await avanzar_s(1.6)
	await _hasta(func() -> bool: return ch.ritual != null and ch.ritual.runa.estado == "activa", 10.0)
	await avanzar_s(0.3)
	await avanzar_s(2.0)
	await _foto("05_aliado_con_burbuja", [(gs[0] as Combate3D).position, (gs[1] as Combate3D).position], Vector2i(900, 860))
	await _hasta(func() -> bool: return ch.pj.animacion_actual == "acechar" and ch.moviendo == 0, 25.0)
	await avanzar_s(0.8)
	await _foto("01_chaman_acechando", [ch.position, (gs[0] as Combate3D).position, (gs[1] as Combate3D).position], Vector2i(1000, 860))
	var g0: Combate3D = gs[0]
	for g in gs:
		if (g as Combate3D).escudo_natural != null:
			(g as Combate3D).escudo_natural.queue_free()
			(g as Combate3D).escudo_natural = null
	g0.health = g0.vida_max * 0.2
	ch._cd_ritual = 0.0
	var curas: int = ch.curas_dadas
	await _hasta(func() -> bool: return ch.curas_dadas > curas, 25.0)
	await avanzar_s(0.3)
	await _foto("04_aliado_curado", [g0.position])
	await _hasta(func() -> bool: return ch.c_estado == "vigila", 8.0)
	ch._cd_ritual = 0.0
	await _hasta(func() -> bool: return ch.c_estado == "ritual", 25.0)
	await avanzar_s(1.4)
	ch.receive_damage(1.0)
	await avanzar_s(0.25)
	await _foto("06_chaman_ritual_roto", [ch.position])
	await avanzar_s(1.5)
	for g in gs:
		(g as Combate3D).receive_damage(10000.0)
	await avanzar_s(2.5)
	_jugadora(ch.position + Vector3(-4.0, 0.0, 1.0))
	ch.quieto = true
	await avanzar_s(2.0)
	ch.quieto = false
	await _hasta(func() -> bool: return ch.pj.animacion_actual == "huir", 4.0)
	await avanzar_s(0.8)
	await _foto("07_chaman_huyendo", [ch.position])


## Trazar y clavar, con los suyos al norte de ella para que el ritual quede de cara a la cámara.
func _trazo_de_frente() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaSalaChaman.tscn", true)
	_j = jugador as Jugador3D
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var ch: Chaman3D = z.nodo("chaman_a") as Chaman3D
	var gs: Array = _guerreros()
	for g in gs:
		(g as Combate3D).quieto = true
	ch.quieto = true
	ch._interrumpir_todo()          # la sala ya lo tenía ritualizando al cargar
	ch.c_estado = "vigila"
	(gs[0] as Combate3D).position = _pos(Vector2i(13, 5))
	(gs[1] as Combate3D).position = _pos(Vector2i(15, 5))
	for g in gs:
		(g as Combate3D).pj.position = (g as Combate3D).position
	ch.position = _pos(Vector2i(16, 4))
	ch.pj.position = ch.position
	_jugadora(_pos(Vector2i(14, 8)))
	await avanzar_s(3.0)
	ch._cd_ritual = 0.0
	ch.quieto = false
	await _hasta(func() -> bool: return ch.c_estado == "ritual", 20.0)
	await avanzar_s(1.6)
	await _foto("02_chaman_trazando", [ch.position])
	await _hasta(func() -> bool: return ch.ritual != null and ch.ritual.runa.estado == "activa", 10.0)
	await avanzar_s(0.3)
	await _foto("03_chaman_clava_sello_activo", [ch.position])


func _druida() -> void:
	await cargar("res://escenas/PruebaSalaDruida.tscn", true)
	_j = jugador as Jugador3D
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var dr: Druida3D = z.nodo("druida_a") as Druida3D
	for g in _guerreros():
		(g as Combate3D).quieto = true
		(g as Combate3D).position = _pos(Vector2i(18, 10))
	dr.quieto = true
	_jugadora(_pos(Vector2i(13, 5)))
	await avanzar_s(3.0)
	dr._cd_flecha = 0.0
	dr._cd_bola = 99.0
	dr.quieto = false
	var f0: int = dr.flechas
	await _hasta(func() -> bool: return dr.flechas > f0, 6.0)
	await avanzar(4)
	await _foto("15_druida_dispara_dardo", [dr.position, dr.ultima_flecha.global_position if is_instance_valid(dr.ultima_flecha) else dr.position], Vector2i(1100, 700))
	await _hasta(func() -> bool: return dr.pj.animacion_actual == "correr_agachado" and dr.moviendo > 0, 8.0)
	await avanzar_s(0.25)
	await _hasta(func() -> bool: return dr.c_estado == "cubierto", 30.0)
	dr._cd_bola = 3.0
	await _hasta(func() -> bool: return dr.pj.animacion_actual == "asomar", 4.0)
	await avanzar_s(1.0)
	var b0: int = dr.bolas
	await _hasta(func() -> bool: return dr.pj.animacion_actual == "lanzar_alto", 6.0)
	await avanzar_s(0.6)
	await _foto("09b_druida_gesto_lanzar_alto", [dr.position])
	await _hasta(func() -> bool: return dr.bolas > b0, 6.0)
	var b: BolaVeneno3D = dr.ultima_bola
	var destino: Vector3 = b.destino
	await avanzar_s(b.t_vuelo * 0.45)
	await _foto("09_druida_lanza_por_encima_con_aviso", [dr.position, destino], Vector2i(1700, 1040))
	var wb: WeakRef = weakref(b)
	await _hasta(func() -> bool: return wb.get_ref() == null or (wb.get_ref() as BolaVeneno3D).llego, 6.0)
	await avanzar_s(0.3)
	await _foto("10_impacto", [destino])
	# retirada
	await _hasta(func() -> bool: return dr.c_estado != "lanzando", 4.0)
	_jugadora(dr.position + Vector3(-2.2, 0.0, 0.8))
	await _hasta(func() -> bool: return dr.c_estado == "huyendo" and dr.pj.animacion_actual == "retirada", 3.0)
	await avanzar_s(0.7)
	# setas
	dr.quieto = true
	dr._marchitar_setas(0.0)
	_jugadora(_pos(Vector2i(6, 7)))
	await avanzar_s(7.0)
	dr.setas.clear()
	dr._sembrar(_pos(Vector2i(4, 4)))
	dr._sembrar(_pos(Vector2i(5, 4)) + Vector3(0.3, 0, 0))
	dr._sembrar(_pos(Vector2i(13, 5)))
	var s1: Respiradero3D = dr.setas[0]
	var s2: Respiradero3D = dr.setas[1]
	var s3: Respiradero3D = dr.setas[2]
	var s2_sitio: Vector3 = s2.position
	var tres: Array = [s1.position, s2.position, s3.position]
	await avanzar_s(1.4)
	await _foto("11_seta_brotada", [s1.position, s2.position])
	await _hasta(func() -> bool: return s1.exhalaciones == 1, 5.0)
	await avanzar_s(0.35)
	await _foto("12_seta_exhalando", [s1.position, s2.position])
	await avanzar_s(4.3)
	s1.prender()
	s2.apagar(8.0)
	await avanzar_s(0.6)
	await _foto("13_seta_ardiendo", [s1.position])
	await _foto("14_seta_mojada", [s2.position])
	await avanzar_s(2.0)
	dr.receive_damage(10000.0)
	await avanzar_s(Druida3D.T_MARCHITAR_MUERTE + 1.0)
	for v in maqueta.find_children("*", "", true, false):
		if v is SetaVenenoVfx:
			print("   seta %s en %s" % [(v as SetaVenenoVfx).estado_actual, str((v as Node3D).global_position)])
	await _foto("18_setas_marchitas", [s2_sitio])


## Asomado, recolocándose y en retirada puestos a propósito de perfil (la jugadora al oeste), y el chamán junto al druida para compararlos.
func _sala_druida() -> Druida3D:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaSalaDruida.tscn", true)
	_j = jugador as Jugador3D
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var dr: Druida3D = z.nodo("druida_a") as Druida3D
	for g in _guerreros():
		(g as Combate3D).quieto = true
		(g as Combate3D).position = _pos(Vector2i(18, 2))
		(g as Combate3D).pj.position = (g as Combate3D).position
	dr.quieto = true
	return dr


func _colocar(dr: Chaman3D, c: Vector2i) -> void:
	dr.position = _pos(c)
	dr.pj.position = dr.position


func _druida_de_lado() -> void:
	var dr: Druida3D = await _sala_druida()
	_colocar(dr, Vector2i(14, 8))
	_jugadora(_pos(Vector2i(11, 8)))
	await avanzar_s(1.0)
	dr.objetivo = _j
	dr.sitio = dr.position
	dr._en_sitio = true
	dr._cd_bola = 3.0
	dr._cd_flecha = 99.0
	dr.quieto = false
	await _hasta(func() -> bool: return dr.pj.animacion_actual == "asomar", 4.0)
	await avanzar_s(1.0)
	await _foto("08_druida_asomado", [dr.position, _pos(Vector2i(13, 8))], RECORTE, 1.35)
	# corriendo de una cobertura a otra, hacia el este
	dr.quieto = true
	_colocar(dr, Vector2i(14, 6))
	_jugadora(_pos(Vector2i(11, 6)))
	await avanzar_s(1.0)
	dr.objetivo = _j
	dr.sitio = _pos(Vector2i(17, 6))
	dr._en_sitio = false
	dr._t_desde_sitio = 0.0
	dr._cd_bola = 99.0
	dr.quieto = false
	await _hasta(func() -> bool: return dr.pj.animacion_actual == "correr_agachado" and dr.moviendo > 0, 3.0)
	await avanzar_s(0.35)
	await _foto("17_druida_recolocandose", [dr.position], RECORTE, 1.7)
	# la jugadora se le echa encima
	dr.quieto = true
	_colocar(dr, Vector2i(12, 6))
	_jugadora(dr.position + Vector3(-2.2, 0.0, 0.0))
	dr.sitio = Vector3.INF
	dr.quieto = false
	await _hasta(func() -> bool: return dr.pj.animacion_actual == "retirada", 3.0)
	await avanzar_s(0.7)
	await _foto("16_druida_retirada", [dr.position], RECORTE, 1.7)
	# los dos juntos, misma luz
	maqueta.queue_free()
	await avanzar(5)
	var d2: Druida3D = await _sala_druida()
	_colocar(d2, Vector2i(16, 8))
	_jugadora(_pos(Vector2i(15, 10)))
	var ch: Chaman3D = Chaman3D.invocar_chaman(maqueta, _pos(Vector2i(15, 8)), _j)
	ch.quieto = true
	await avanzar_s(4.0)          # la cartela de entrada de la sala tapa los primeros segundos
	for q in [ch, d2]:
		(q as Chaman3D).pj.mirar(Vector3(0.0, 0.0, 1.0), 1.0)
		(q as Chaman3D).mirada = Vector3(0.0, 0.0, 1.0)
	await avanzar_s(1.0)
	await _foto("19_chaman_y_druida", [ch.position, d2.position], RECORTE, 1.7)
