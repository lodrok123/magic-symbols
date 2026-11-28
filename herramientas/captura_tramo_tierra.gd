extends "res://herramientas/escenario_base.gd"
## 28/11/2026 · RONDA 4. Fotos del TRAMO DE TIERRA (tierra + suelo + flecha) creciendo sobre el precipicio de Lost Cave, para compararlo con la referencia en vídeo de Pablo: las losas salen UNA A UNA desde la jugadora
## (0,15 s por casilla), cada una EMERGE desde abajo y al asentarse suelta su anillo y sus cascotes, y por delante del frente corre una nubecilla de polvo. Dos secuencias, cada foto con su instante en el nombre:
##   1) `tramo_*`: el tramo (2 losas sobre el vacío + 1 capa en el suelo del otro lado) en 5 instantes (antes, primera losa, mitad, última con su anillo, asentado);
##   2) `losa_*`: una sola losa (tierra + suelo + posición sobre la casilla del vacío): antes, emergiendo, asentada con su anillo.
## NECESITA VENTANA (sin --headless; con `--fixed-fps 30` el reloj del juego avanza de 1/30 en 1/30 y las fotos salen en el instante pedido):
##   godot --fixed-fps 30 --path . --resolution 1280x720 --script res://herramientas/captura_tramo_tierra.gd -- [carpeta]
## Por defecto guarda en la carpeta de capturas temporales de la sesión (fuera del repo).

const RUTA: String = "res://escenas/PruebaLostCave.tscn"
const SUFIJO: String = "_r5"          ## ronda 5 (losas a 0,20 m y anillo fino): no pisa las fotos de la ronda 4
var _dir: String = "C:/Users/pablo/AppData/Local/Temp/claude/1a9309d146e88cf9/704388a3-b15f-4c4f-8355-cdc11c35c74d/scratchpad/tramo_capturas"
var _cam: Camera3D = null


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(nombre + SUFIJO + ".png"))
	print("foto ", nombre, "  t=", snappedf(reloj.t, 0.001), "  ", img.get_size())


## La cámara: desde arriba y de lado, mirando al medio del precipicio (15,6)-(15,7).
func _encuadrar() -> void:
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.far = 200.0
	_cam.fov = 42.0
	maqueta.add_child(_cam)
	var centro: Vector3 = Terreno3D.centro_de(Vector2i(15, 7), Terreno3D.y_pies(Vector2i(15, 8)))
	_cam.global_position = centro + Vector3(6.0, 6.5, 4.5)
	_cam.look_at(centro + Vector3(0.0, 0.2, -0.6), Vector3.UP)
	_cam.make_current()


func _lanzar_tramo() -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.place_sigil("suelo")
	lanzador.place_sigil("flecha")
	lanzador.place_sigil("linea_x")
	lanzador.cooldown_left[0] = 0.0
	jugador.tinta.actual = jugador.tinta.maxima
	var ok: bool = lanzador.lanzar_pagina_ya(0, jugador.position, Vector3(0, 0, -1))
	print("tramo lanzado: ", ok, "  tramos en marcha: ", lanzador._tramos.size())


func _limpiar_losas() -> void:
	lanzador._avanzar_caducidades(60.0)
	for pl in lanzador._plataformas_tierra.duplicate():
		lanzador._deshacer_plataforma_tierra(pl)


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] != "":
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, true)
	if maqueta == null:
		return
	(jugador as Jugador3D).vida = 1.0e9
	Repertoire.activate_all()
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	_encuadrar()
	colocar_jugador(Vector2i(15, 8))
	await avanzar_s(0.8)
	# 1 · el tramo
	await _foto("tramo_1_antes")
	_lanzar_tramo()
	await avanzar_s(0.10)
	await _foto("tramo_2_primera_losa")
	await avanzar_s(0.18)
	await _foto("tramo_3_mitad")
	await avanzar_s(0.07)
	await _foto("tramo_3b_anillo_a_medio_abrir")          # la 1.ª losa se asentó a 0,25 s: su anillo lleva ~0,10 s abriéndose
	await avanzar_s(0.12)
	await _foto("tramo_4_ultima_con_anillo")             # la 2.ª se asienta a 0,40 s
	await avanzar_s(1.4)
	await _foto("tramo_5_asentado")
	_limpiar_losas()
	await avanzar_s(1.0)
	# 2 · la losa sola (tierra + suelo + posición sobre la casilla del vacío más cercana)
	colocar_jugador(Vector2i(15, 8))
	await avanzar_s(0.5)
	await _foto("losa_1_antes")
	var h: Hechizo = Hechizo.construir(load("res://nucleo/earth_rune.tres"), {"suelo": 1, "posicion": 1})
	lanzador.lanzar_hechizo(h, Terreno3D.centro_de(Vector2i(15, 7), Terreno3D.y_pies(Vector2i(15, 8))), Vector3(0, 0, -1))
	await avanzar_s(0.12)
	await _foto("losa_2_emergiendo")
	await avanzar_s(0.21)
	await _foto("losa_3_anillo_a_medio_abrir")
	await avanzar_s(0.09)
	await _foto("losa_3_asentada_con_anillo")
	await avanzar_s(0.5)
	await _foto("losa_4_reposo")
	print("CAPTURAS en ", _dir)
