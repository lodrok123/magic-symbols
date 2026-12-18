extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · EL TIRÓN AL IMPACTAR LA FLECHA DE FUEGO (playtest de Pablo del prototipo de Terra Fina: «revisa un pequeño tirón que ocurre cuando impacta la
## flecha de fuego»). CON VENTANA (sin ella no se compilan shaders ni se dibuja: el tirón no se vería). Dispara N flechas de fuego contra la pared y apunta
## cuánto dura cada fotograma (reloj de pared) desde el disparo hasta 2,5 s después; compara con fotogramas sin disparar.
##   godot --path . --resolution 1280x720 -s res://herramientas/medir_tiron_flecha_fuego.gd -- [n=5] [casilla=13,112] [dir=-1,0] [escena=res://escenas/...tscn]
## Imprime «@@TIRON» por disparo: ms del peor fotograma, en qué fotograma tras el disparo cayó y la mediana de base.

var _t_prev: int = 0


func _frame_ms() -> float:
	await process_frame
	var t: int = Time.get_ticks_usec()
	var ms: float = float(t - _t_prev) / 1000.0
	_t_prev = t
	return ms


func _pipes() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var n: int = 5
	var casilla := Vector2i(13, 112)
	var dir := Vector3(-1, 0, 0)
	var escena: String = "res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("casilla="):
			var p: PackedStringArray = a.substr(8).split(",")
			casilla = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("dir="):
			var q: PackedStringArray = a.substr(4).split(",")
			dir = Vector3(float(q[0]), 0, float(q[1]))
		elif a.begins_with("escena="):
			escena = a.substr(7)
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	jugador.set("vida", 9999.0)
	Repertoire.unlock_sigil("flecha")
	colocar_jugador(casilla)
	await avanzar_s(4.0)
	_t_prev = Time.get_ticks_usec()
	var base: Array = []
	for i in 90:
		base.append(await _frame_ms())
	base.sort()
	var mediana: float = base[base.size() / 2]
	print("@@TIRON base: mediana %.1f ms, peor %.1f ms (90 fotogramas sin disparar)" % [mediana, base[-1]])
	for k in n:
		colocar_jugador(casilla)
		await avanzar_s(1.0)
		_t_prev = Time.get_ticks_usec()
		var antes_n: Dictionary = {}
		for nd in maqueta.find_children("*", "", true, false):
			antes_n[nd.get_instance_id()] = true
		var pipes0: int = _pipes()
		# Como `lanzar` de escenario_base, pero cronometrando sus tres pasos: entrar a apuntar (libro, carga), salir del modo y el hechizo.
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element("fuego")
		lanzador.place_sigil("flecha")
		lanzador.cooldown_left[0] = 0.0
		var u0: int = Time.get_ticks_usec()
		lanzador.cast_page(0)
		var u1: int = Time.get_ticks_usec()
		var datos: Dictionary = lanzador._preparado
		lanzador._salir_modo(true)
		lanzador._preparado = {}
		var u2: int = Time.get_ticks_usec()
		var r: Variant = lanzador.lanzar_ahora(datos, jugador.position, dir.normalized(), false)
		var u3: int = Time.get_ticks_usec()
		print("@@TIRON   pasos: apuntar %.1f ms · salir %.1f ms · hechizo %.1f ms" % [(u1 - u0) / 1000.0, (u2 - u1) / 1000.0, (u3 - u2) / 1000.0])
		var por_frame: PackedStringArray = PackedStringArray()
		var t_lanzar: float = float(Time.get_ticks_usec() - _t_prev) / 1000.0
		var peor: float = 0.0
		var en: int = -1
		var picos: PackedStringArray = PackedStringArray()
		for f in 150:
			var ms: float = await _frame_ms()
			var pp: int = _pipes()
			if pp != pipes0:
				por_frame.append("f%d+%d" % [f, pp - pipes0])
				if k == n - 1:
					var nuevos: Dictionary = {}
					for nd in maqueta.find_children("*", "", true, false):
						if not antes_n.has(nd.get_instance_id()):
							antes_n[nd.get_instance_id()] = true
							var s: Script = nd.get_script()
							var key: String = "%s(%s)" % [nd.get_class(), s.resource_path.get_file() if s != null else nd.name.substr(0, 18)]
							nuevos[key] = int(nuevos.get(key, 0)) + 1
					print("@@TIRON   f%d nodos nuevos: %s" % [f, str(nuevos)])
				pipes0 = pp
			if ms > peor:
				peor = ms
				en = f
			if ms > mediana * 2.5 and ms > 25.0:
				# Qué pesa: proceso (scripts), físicas y pipelines de render compilados en ese fotograma.
				var pr: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
				var fi: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
				var comp: int = int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
					+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))
				picos.append("f%d=%.0f(proc %.0f fis %.0f pipes %d)" % [f, ms, pr, fi, comp])
		print("@@TIRON disparo %d (%s): lanzar() %.0f ms · peor %.1f ms en el fotograma %d · picos %s · pipelines nuevos %s" % [k + 1, str(r).substr(0, 40), t_lanzar, peor, en, ", ".join(picos), ", ".join(por_frame)])
		await avanzar_s(1.5)
