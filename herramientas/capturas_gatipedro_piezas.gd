extends "res://herramientas/capturas_gatipedro.gd"
## 28/12/2026 · LA SAL Y LA JAULA DENTRO DEL JUEGO (sala PtGatipedro), sin repetir todas las capturas del Gatipedro. NECESITA VENTANA:
##   godot --path . --fixed-fps 30 --resolution 1600x900 --script res://herramientas/capturas_gatipedro_piezas.gd
## Rehace m16 a m21 y añade m18b (la sal a la altura de la lámina 02), m18c (el gato delante de la sal) y m21b (la cámara del juego).


func _tiras() -> void:
	pass


func _primeros_planos() -> void:
	pass


func _momentos() -> void:
	_todos_quietos(true)
	var t: Gatopedro3D = gatos["tramposo"]

	await _jugadora(Vector2i(30, 8))
	var ranura: SalNivel = SalNivel.en(self, Vector2i(32, 8))
	await _capturar_en("m16_ranura_seca", _centro(ranura.celda), 4.5, Vector3(-1, 0, 0.1))
	ranura.on_spell_hit(AGUA)
	await avanzar_s(3.0)
	_ok("la ranura queda diluida", ranura.diluida)
	await _capturar_en("m17_ranura_diluida", _centro(ranura.celda), 4.5, Vector3(-1, 0, 0.1))

	await _jugadora(Vector2i(4, 2))
	var cuenco: SalNivel = SalNivel.en(self, Vector2i(2, 2))
	var en_cuenco: Vector3 = _centro(cuenco.celda) + Vector3(0, 0.2, 0)
	await _capturar_en("m18_cuenco_seco", en_cuenco, 3.8)
	var juego: Camera3D = root.get_viewport().get_camera_3d()
	var cam: Camera3D = _camara_propia(30.0)
	cam.global_position = en_cuenco + Vector3(0, 0.75, 2.6)
	cam.look_at(en_cuenco)
	await _capturar("m18b_sal_como_la_lamina")
	juego.current = true
	cam.queue_free()
	_reponer(t, cuenco.celda, Vector3(-1, 0, 0))
	_poner(t, _centro(cuenco.celda) + Vector3(1.15, 0, 0), Vector3(-1, 0, 0))
	await avanzar_s(0.3)
	await _capturar_en("m18c_gato_ante_la_sal", en_cuenco, 3.8)
	cuenco.on_spell_hit(AGUA)
	await avanzar_s(3.0)
	_ok("el cuenco queda diluido", cuenco.diluida)
	_reponer(t, Vector2i(31, 5))
	await _capturar_en("m19_cuenco_diluido", en_cuenco, 3.8)

	var j: JaulaGato3D = (puzles.get("_piezas")["j1"]).nodo as JaulaGato3D
	await _jugadora(Vector2i(33, 3))
	jugador.visible = false
	var en_jaula: Vector3 = _centro(j.celda) + Vector3(0, 0.9, 0)
	await _capturar_en("m20_jaula_abierta", en_jaula, 5.2, Vector3(-1, 0, 0.35))
	_ok("la jaula se cierra", j.cerrar())
	t.jaula = j
	_poner(t, _centro(j.celda), Vector3(-1, 0, 0.6))
	_quieto(t, false)
	t.arbitro.pedir("captura", t._iniciar_captura)
	await avanzar_s(1.0)
	await _capturar_en("m21_gato_en_la_jaula", en_jaula, 5.2, Vector3(-1, 0, 0.35))
	jugador.visible = true
	await _capturar("m21b_jaula_camara_del_juego")
