extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · QUÉ TARDA EN EL PRIMER IMPACTO DE UN HECHIZO CONTRA UN MURO (optimización del tirón de 3,7 s del Bosque 01). CON VENTANA:
##   godot --path . --resolution 1280x720 -s res://herramientas/medir_impacto_muro_costes.gd -- [escena=res://escenas/Bosque01C.tscn] [elemento=fuego]
## Llama una a una, cronometradas, las piezas que `HechizoVivo._terminar` ejecuta al chocar con un muro: la 1.ª vez y la 2.ª (la diferencia es lo que se paga una vez).


func _tiempo(rotulo: String, f: Callable) -> void:
	var t0: int = Time.get_ticks_usec()
	f.call()
	var a: float = float(Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	f.call()
	var b: float = float(Time.get_ticks_usec() - t0) / 1000.0
	print("@@MURO %-44s 1.ª %8.1f ms · 2.ª %8.1f ms" % [rotulo, a, b])


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/Bosque01C.tscn"
	var elemento: String = "fuego"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("elemento="):
			elemento = a.substr(9)
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	await avanzar_s(2.0)
	var pos: Vector3 = jugador.position + Vector3(3.0, 0.9, 0.0)
	var dir := Vector3(1, 0, 0)
	_tiempo("Sfx.play_en golpe_mundo", func() -> void: Sfx.play_en(lanzador, "golpe_mundo", pos, 1.0))
	await avanzar_s(0.5)
	_tiempo("Sensacion3D.impacto_mundo (muro)", func() -> void: Sensacion3D.impacto_mundo(lanzador, pos, dir, elemento, 0.115, "muro"))
	await avanzar_s(0.5)
	_tiempo("lanzador._sonar_fase_v2 impacto", func() -> void: lanzador._sonar_fase_v2("impacto", elemento, "flecha", pos, null))
	await avanzar_s(0.5)
	for estilo in [-1]:
		var nodos: Array = []
		_tiempo("ImpactoFuegoToy.crear + add_child (pared)", func() -> void:
			var imp: ImpactoFuegoToy = ImpactoFuegoToy.crear(ImpactoFuegoToy.Variante.GOLPE, Vector3(-1, 0, 0), 0.5)
			maqueta.add_child(imp)
			imp.global_position = pos
			nodos.append(imp))
		var t_prev: int = Time.get_ticks_usec()
		for i in 8:
			await process_frame
			var t: int = Time.get_ticks_usec()
			print("@@MURO   fotograma %d tras crear el impacto: %.1f ms (pipelines %d)" % [i, float(t - t_prev) / 1000.0, int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE))])
			t_prev = t
		for n in nodos:
			if is_instance_valid(n):
				n.queue_free()
	print("@@MURO fin")
