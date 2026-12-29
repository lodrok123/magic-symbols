extends "res://herramientas/escenario_base.gd"
## CAPTURAS de la sala del goblin hondero (PtHondero, 28/12/2026) con la cámara del juego, en output/hondero_sala/. Con ventana.
##   godot --fixed-fps 30 --path . --script res://herramientas/captura_hondero_sala.gd

const Hondero = preload("res://enemigos/hondero_ia.gd")
const SALIDA: String = "res://output/hondero_sala"

var g: Combate3D = null
var ia: Node = null


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaPtHondero.tscn", true)
	lanzador.tinta = null
	for n in get_nodes_in_group("combate3d"):
		g = n
	ia = g.get_node("HonderoIA")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	g.quieto = true
	await avanzar(60)
	await _foto("1_entrada")
	var puestos: Array = [Vector2i(4, 3), Vector2i(9, 3), Vector2i(14, 3)]
	for i in 3:
		_poner(puestos[i])
		await avanzar(20)
		await _foto("2_puesto_%d" % (i + 1))
	# Corriendo por el hueco del 4 al 9.
	_poner(puestos[0])
	jugador.vida = 1000.0
	g.quieto = false
	ia.destino = puestos[1]
	ia.fase = Hondero.Fase.AVISA
	ia._t = 0.0
	await avanzar(int((Hondero.T_AVISO_CAMBIO + 1.1) * 30.0))
	await _foto("3_corriendo")
	# La piedra en el aire, con su círculo.
	_poner(puestos[1])
	colocar_jugador(Vector2i(9, 8))
	ia.fase = Hondero.Fase.ESPERA
	ia._t = 0.1
	g.quieto = false
	var antes: int = ia.lanzadas
	for k in 300:
		await process_frame
		if ia.lanzadas > antes:
			break
	await avanzar(12)
	await _foto("4_piedra_en_vuelo")
	await avanzar(60)
	# Los setos.
	_poner(puestos[1])
	g.quieto = true
	colocar_jugador(Vector2i(9, 8))
	lanzador.cooldown_left[0] = 0.0
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("flecha")
	_ok("la flecha a los setos sale", lanzador.lanzar_pagina_ya(0, jugador.position, Vector3(0, 0, -1)))
	await avanzar(70)
	await _foto("5_setos_ardiendo")
	g.quieto = false
	for k in 450:
		await process_frame
		jugador.vida = 1000.0
	await _foto("6_quemados")
	_ok("capturas hechas", true, ProjectSettings.globalize_path(SALIDA))


func _poner(p: Vector2i) -> void:
	ia._quitar_aviso()
	ia.fase = Hondero.Fase.ESPERA
	ia._t = 5.0
	ia.tiros = 0
	ia._golpeado = false
	ia.puesto = p
	ia.destino = p
	g._t_anim = 0.0
	g.quieto = true
	g.position = Terreno3D.centro_de(p, Terreno3D.y_pies(p))


func _foto(nombre: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [SALIDA, nombre])
