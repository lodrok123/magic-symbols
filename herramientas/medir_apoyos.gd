extends SceneTree

## Muestreo de la pose real con reloj manual, independiente de las marcas de impacto.
func _initialize() -> void:
	_medir.call_deferred()

func _medir() -> void:
	var pj := Pj3D.new()
	root.add_child(pj)
	if not pj.cargar("jugadora_intermedia"):
		quit(1)
		return
	pj.set_alto(1.0)
	await process_frame
	await process_frame
	pj.set_process(false)
	var a := pj._arbol
	a.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/apoyos"))
	var csv := FileAccess.open("res://output/apoyos/ciclos.csv", FileAccess.WRITE)
	csv.store_line("rol,fps,tick,fase,izq_y,der_y,izq_z,der_z,contacto,distancia,fase_emitida")
	var fallos := 0
	for fps in [30, 60]:
		for rol in ["walk", "run"]:
			pj.jugar("idle")
			a.avanzar(0.3)
			pj.jugar(rol)
			a.avanzar(0.0)
			if not _comparar(pj, fps, rol, csv):
				fallos += 1
	csv.close()
	print("FALLOS: ", fallos)
	quit(fallos)

func _comparar(pj: Pj3D, fps: int, rol: String, csv: FileAccess) -> bool:
	var a := pj._arbol
	var pasos := Jugador3D.ApoyosPie.new()
	if not pasos.preparar(pj):
		push_error("Sin perfil para " + a.clip_actual())
		return false
	var distancia := 0.0
	var reales: Array[int] = []
	var antiguos: Array[int] = []
	var nuevos: Array[int] = []
	var prev := Vector2.ONE
	var errores_lado := 0
	for i in range(-fps, fps * 10):
		a.avanzar(1.0 / fps)
		var fase := a.posicion() / a.largo()
		var izq: Transform3D = pj.hueso_ahora("LeftToeBase")
		var der: Transform3D = pj.hueso_ahora("RightToeBase")
		var altura := Vector2(izq.origin.y, der.origin.y)
		# Referencia geométrica independiente de las fases. Personaje a escala de laboratorio.
		var contacto := 0
		# La punta trasera vuelve a bajar al despegar el talón. Solo es
		# contacto nuevo si el pie que baja es el adelantado (+Z local).
		var delante := 1 if izq.origin.z > der.origin.z else 2
		for pie in 2:
			if delante == (1 << pie) and prev[pie] > 0.04 and altura[pie] <= 0.04:
				contacto |= 1 << pie
		prev = altura
		var marca := pasos.avanzar(fase, true)
		if i < 0:
			continue
		distancia += (1.6 if rol == "walk" else 3.0) / fps
		var antes := distancia >= (Jugador3D.DIST_PASO_ANDAR if rol == "walk" else Jugador3D.DIST_PASO_CORRER)
		if antes:
			distancia = 0.0
			antiguos.append(i)
		if contacto:
			reales.append(i)
		if marca:
			nuevos.append(i)
			if marca != delante:
				errores_lado += 1
		csv.store_line(",".join([rol, fps, i, fase, altura.x, altura.y, izq.origin.z, der.origin.z, contacto, int(antes), marca]))
	var p95 := _error(reales, nuevos)
	print(rol, " fps=", fps, " apoyos=", reales.size(), " distancia=", antiguos.size(), " fase=", nuevos.size(),
			" error p95 (ticks) A/B=", _error(reales, antiguos), "/", p95, " lado incorrecto=", errores_lado)
	# 15/12: el mínimo de apoyos en 10 s baja de 30 a 24: con el andar más lento (Pj3D.RITMO_ANDAR_INT 0,70) hay 27, no 39.
	return reales.size() >= 24 and nuevos.size() == reales.size() and p95 <= 1 and errores_lado == 0

func _error(reales: Array[int], emisiones: Array[int]) -> int:
	var errores: Array[int] = []
	for t in reales:
		var menor := 999
		for tick in emisiones:
			menor = mini(menor, absi(tick - t))
		errores.append(menor)
	errores.sort()
	return errores[ceili(errores.size() * 0.95) - 1] if not errores.is_empty() else 999
