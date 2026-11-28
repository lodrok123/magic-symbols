extends "res://herramientas/escenario_base.gd"
## Fotos del LAGO DE LA COCA (escenas/PruebaLagoCoca.tscn, 28/11) CON LA CÁMARA DEL JUEGO (la de la sala, más tumbada): lo que ve la jugadora desde la orilla.
## Acechando en cada poza, la pose del aviso con las alas abiertas, el chorro (el haz de agua) y varada en el bajío.
## NECESITA VENTANA:
##   godot --path . --resolution 1280x720 --script res://herramientas/captura_lago_coca.gd -- [carpeta] [inclinación]   (por defecto res://docs/capturas/coca_lago y la de la escena)

var _dir: String = "res://docs/capturas/coca_lago"
var co: Coca3D = null


func _foto(archivo: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(archivo + ".png"))
	print("foto ", archivo, "  fase ", co.fase, "  haces ", co.chorros_con_haz, "  ", img.get_size())


func _poner(c: Vector2i, por_bajio: bool) -> void:
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	co.reiniciar()
	co._salir_por(c, por_bajio)


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] != "":
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir) if _dir.begins_with("res://") else _dir)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaLagoCoca.tscn", true)
	if maqueta == null:
		return
	if args.size() > 1 and float(args[1]) > 0.0:
		maqueta.set("inclinacion_camara", float(args[1]))
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	co = z.nodo("coca") as Coca3D
	(jugador as Jugador3D).vida = 1.0e9
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var viejo: Array = [Coca3D.ACECHA_S, Coca3D.POSE_S, Coca3D.CHORRO_S, Coca3D.VARADA_S, Coca3D.BAJO_AGUA_S]
	Coca3D.BAJO_AGUA_S = 999.0
	Coca3D.ACECHA_S = 999.0
	print("inclinación ", maqueta.get("_incl"), "  zoom ", maqueta.get("_tam_camara"), "  suelo ", Terreno3D.alto_suelo, "  agua ", Terreno3D.alto_agua)
	# 1 · acechando en la poza del centro, la jugadora en el inicio
	colocar_jugador(Vector2i(5, 9))
	_poner(Vector2i(5, 5), false)
	await avanzar_s(Coca3D.EMERGE_S + 0.8)
	await _foto("01_acecha_centro")
	# 2 · en la poza de la derecha, la jugadora en la otra punta de la orilla
	colocar_jugador(Vector2i(3, 8))
	_poner(Vector2i(8, 6), false)
	await avanzar_s(Coca3D.EMERGE_S + 0.8)
	await _foto("02_acecha_derecha")
	# 3 · la pose del aviso (alas abiertas, rectángulo rojo)
	Coca3D.POSE_S = 6.0                                      # se recoge despacio (FRACCION_RECOGER): hay que esperar a que acabe
	colocar_jugador(Vector2i(6, 9))
	_poner(Vector2i(5, 5), false)
	await avanzar_s(Coca3D.EMERGE_S + 0.8)
	co._empezar_pose()
	await avanzar_s(5.4)
	await _foto("03_aviso")
	# 4 · el chorro: el haz de agua
	Coca3D.CHORRO_S = 3.0
	co._quitar_aviso()
	co._empezar_chorro()
	await avanzar_s(0.6)
	await _foto("04_chorro_haz")
	await avanzar_s(0.5)
	await _foto("04b_chorro_haz_despues")
	# 4c · el chorro contra un muro de tierra (tierra + ᛁ vertical, de pie): el agua se abre contra él y no llega a la jugadora
	Coca3D.CHORRO_S = viejo[2]
	_poner(Vector2i(5, 5), false)
	await avanzar_s(1.6)                                     # el haz anterior se apaga
	Repertoire.activate_all()
	colocar_jugador(Vector2i(6, 9))                          # la columna 5 tiene un hueco de la cola en (5,8)
	await avanzar_s(0.3)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.place_sigil("linea_z")
	lanzador.cooldown_left[0] = 0.0
	var muro: bool = lanzador.lanzar_pagina_ya(0, Terreno3D.centro_de(Vector2i(6, 8), Terreno3D.y_pies(Vector2i(6, 8))), Vector3(0, 0, -1))
	await avanzar_s(1.5)
	await _foto("06_muro_de_tierra_de_pie")
	Coca3D.CHORRO_S = 3.0
	co._mirar_a_la_jugadora(true)
	co._empezar_pose()
	co._quitar_aviso()
	co._empezar_chorro()
	await avanzar_s(0.9)
	print("muro lanzado ", muro, "  chorro cortado ", co.chorro_cortado(), "  largo ", snappedf(co._largo_u, 0.01), "  choques ", co.chorro_choques.size(), "  golpes a la jugadora ", co.golpes_jugadora)
	await _foto("07_chorro_contra_muro")
	for b in lanzador._bloques.duplicate():
		lanzador._deshacer_bloque(b)
	for sv in lanzador._solideces_v2.duplicate():
		if is_instance_valid(sv):
			lanzador._solideces_v2.erase(sv)
			(sv as Node).queue_free()
	await avanzar_s(1.0)
	# 8 · el mordisco: se recoge con el círculo donde está la jugadora, y muerde (queda con la cabeza tendida)
	var m_viejo: Array = [Coca3D.POSE_MORDISCO_S, Coca3D.MORDIDA_S, Coca3D.COLA_AVISO_S, Coca3D.COLA_GOLPE_S]
	Coca3D.POSE_MORDISCO_S = 6.0
	Coca3D.MORDIDA_S = 999.0
	colocar_jugador(Vector2i(2, 8))
	_poner(Vector2i(2, 6), false)
	await avanzar_s(Coca3D.EMERGE_S + 0.8)
	var jp: Vector3 = (jugador as Node3D).global_position
	co._empezar_mordisco(jp, Vector2(jp.x - co.global_position.x, jp.z - co.global_position.z).length())
	await avanzar_s(5.4)
	await _foto("08_mordisco_aviso")
	colocar_jugador(Vector2i(4, 9))                          # se aparta: se ve la cabeza tendida en el suelo
	co._morder()
	await avanzar_s(0.6)
	await _foto("09_mordisco_cabeza_tendida")
	# 10 · el coletazo: aviso en el hueco y la cola saliendo por él
	Coca3D.COLA_AVISO_S = 6.0
	Coca3D.COLA_GOLPE_S = 3.0
	colocar_jugador(Vector2i(7, 10))
	_poner(Vector2i(5, 5), false)
	await avanzar_s(Coca3D.EMERGE_S + 0.8)
	co._empezar_coletazo(Vector2i(7, 9))
	await avanzar_s(5.4)
	await _foto("10_coletazo_aviso")
	colocar_jugador(Vector2i(5, 10))
	co._golpear_con_cola()
	await avanzar_s(0.45)
	await _foto("11_coletazo")
	Coca3D.POSE_MORDISCO_S = m_viejo[0]
	Coca3D.MORDIDA_S = m_viejo[1]
	Coca3D.COLA_AVISO_S = m_viejo[2]
	Coca3D.COLA_GOLPE_S = m_viejo[3]
	# 15 · esconderse en arco, nadar a la otra poza y el anillo de aviso (referencias de Pablo)
	var n_viejo: Array = [Coca3D.HUNDE_S, Coca3D.BAJO_AGUA_S, Coca3D.AVISO_EMERGE_S]
	Coca3D.HUNDE_S = 4.0
	Coca3D.BAJO_AGUA_S = 6.0
	Coca3D.AVISO_EMERGE_S = 6.0
	colocar_jugador(Vector2i(5, 9))
	_poner(Vector2i(2, 6), false)
	await avanzar_s(Coca3D.EMERGE_S + 0.8)
	co._cambiar(Coca3D.Fase.HUNDE)
	await avanzar_s(4.0 * Coca3D.FRACCION_ARCO * 0.97)
	await _foto("15_arco_al_esconderse")
	await avanzar_s(4.0 * (1.0 - Coca3D.FRACCION_ARCO) + 0.2 + 3.0)
	print("nadando hacia ", co._proxima, "  viaja ", co._viaja, "  nado visible ", co._nado.visible if co._nado != null else false)
	await _foto("16_nadando")
	await avanzar_s(3.0 + 3.3)
	await _foto("17_anillo_de_salida")
	Coca3D.HUNDE_S = n_viejo[0]
	Coca3D.BAJO_AGUA_S = n_viejo[1]
	Coca3D.AVISO_EMERGE_S = n_viejo[2]
	# 18 · aturdida: la cabeza tendida hacia la jugadora, la runa encendida y las estrellas (ahí es donde hay que darle, con flecha + sello)
	var at_viejo: float = Coca3D.ATURDIDA_S
	Coca3D.ATURDIDA_S = 999.0
	colocar_jugador(Vector2i(2, 9))
	_poner(Vector2i(2, 6), false)
	await avanzar_s(Coca3D.EMERGE_S + 0.8)
	co._danarse(0.0, "¡Crac!")
	await avanzar_s(1.2)
	await _foto("18_aturdida_ensena_la_runa")
	Coca3D.ATURDIDA_S = at_viejo
	# 5 · varada en el bajío
	Coca3D.VARADA_S = 999.0
	colocar_jugador(Vector2i(8, 9))
	_poner(Vector2i(4, 6), true)
	await avanzar_s(Coca3D.EMERGE_S + 1.5)
	await _foto("05_varada")
	# 12 · fases por vida: al bajar de 2/3 el lago sube y la fila de la orilla se inunda; al bajar de 1/3 se abre otro hueco
	colocar_jugador(Vector2i(5, 9))
	co.vida = co.vida_max * Coca3D.FASE_2_VIDA + 5.0
	co.recibir(10.0)
	await avanzar_s(1.6)
	await _foto("12_fase2_el_lago_sube")
	await avanzar_s(5.5)
	_poner(Vector2i(8, 6), false)
	await avanzar_s(Coca3D.EMERGE_S + 0.8)
	await _foto("13_fase2_orilla_inundada")
	co.fase_vida = 2
	co.vida = co.vida_max * Coca3D.FASE_3_VIDA + 5.0
	co._cambiar(Coca3D.Fase.VARADA)
	co.recibir(10.0)
	await avanzar_s(4.5)
	_poner(Vector2i(5, 5), false)
	await avanzar_s(Coca3D.EMERGE_S + 0.8)
	await _foto("14_fase3_hueco_nuevo")
	Coca3D.ACECHA_S = viejo[0]
	Coca3D.POSE_S = viejo[1]
	Coca3D.CHORRO_S = viejo[2]
	Coca3D.VARADA_S = viejo[3]
	Coca3D.BAJO_AGUA_S = viejo[4]
