extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · ¿QUÉ PARTE de Mundo3D._process da el tirón? (herramientas/perfil_picos.gd señaló mundo_3d.gd con 14 ms en los fotogramas lentos).
## Apaga el `_process` del mundo y llama ella a sus tres partes, cronometrando cada una. CON VENTANA.
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/perfil_picos_mundo.gd -- <escena.tscn> [fotogramas=900]

const PICO_MS: float = 3.0


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var n_fot: int = int(a[1]) if a.size() > 1 else 900
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await cargar(a[0] if a.size() > 0 else "res://escenas/PruebaDemoNovedades.tscn", true, 4800)
	if maqueta == null:
		return
	await avanzar(240)
	var mundo: Node = null
	for n in root.find_children("*", "Node", true, false):
		var sc: Script = n.get_script() as Script
		if sc != null and sc.resource_path == "res://mundo/mundo_3d.gd":
			mundo = n
			break
	_ok("hay Mundo3D", mundo != null)
	if mundo == null:
		return
	mundo.set_process(false)
	var estados: Object = mundo.get("estados")
	# Qué estado cambia en el fotograma del pico, y quién escucha el cambio (lo caro suele ser el que repinta, no el reloj).
	mundo.connect("casilla_cambio", func(c: Vector2i, que: String) -> void: print("@@CAMBIO casilla %s · %s" % [c, que]))
	if estados.has_signal("caducado"):
		estados.connect("caducado", func(c: Vector2i, e: String) -> void: print("@@CADUCA casilla %s · %s" % [c, e]))
	for s in mundo.get_signal_connection_list("casilla_cambio"):
		var cb: Callable = s["callable"]
		print("@@ESCUCHA casilla_cambio → %s.%s" % [(cb.get_object() as Node).get_path() if cb.get_object() is Node else str(cb.get_object()), cb.get_method()])
	for sn in ["cambio", "caducado"]:
		if estados.has_signal(sn):
			for s in estados.get_signal_connection_list(sn):
				var cb2: Callable = s["callable"]
				print("@@ESCUCHA estados.%s → %s.%s" % [sn, (cb2.get_object() as Node).get_path() if cb2.get_object() is Node else str(cb2.get_object()), cb2.get_method()])
	var maximos: Dictionary ={"estados": 0.0, "iluminadas": 0.0, "microclima": 0.0}
	var sumas: Dictionary = {"estados": 0.0, "iluminadas": 0.0, "microclima": 0.0}
	for i in n_fot:
		await process_frame
		var dt: float = root.get_process_delta_time()
		var t0: int = Time.get_ticks_usec()
		estados.call("avanzar", dt)
		var t1: int = Time.get_ticks_usec()
		mundo.call("avanzar_iluminadas", dt)
		var t2: int = Time.get_ticks_usec()
		if EstadoZona3D.actual != null:
			Microclima3D.tic(Terreno3D.celda_de(jugador.global_position))
		var t3: int = Time.get_ticks_usec()
		var ms: Dictionary = {"estados": float(t1 - t0) / 1000.0, "iluminadas": float(t2 - t1) / 1000.0, "microclima": float(t3 - t2) / 1000.0}
		for k in ms:
			sumas[k] += ms[k]
			maximos[k] = maxf(maximos[k], ms[k])
			if ms[k] >= PICO_MS:
				print("@@PICO fotograma %d · %s · %.1f ms" % [i, k, ms[k]])
	for k in sumas:
		print("@@PARTE %s · media %.3f ms · peor %.1f ms" % [k, sumas[k] / float(n_fot), maximos[k]])
	# Cuánto tarda CADA oyente de un cambio de estado, llamado suelto (tres casillas junto a la jugadora, poner y quitar «mojada»).
	var cj: Vector2i = Terreno3D.celda_de(jugador.global_position)
	for s in estados.get_signal_connection_list("cambio") + mundo.get_signal_connection_list("casilla_cambio"):
		var cb3: Callable = s["callable"]
		if not (cb3.get_object() is Node):
			continue
		var de_estados: bool = String(s["signal"].get_name()) == "cambio"
		for estado in (["mojada", "helada", "escombro", "quemada"] if de_estados else ["mojado", "hielo", "tierra", "quemado"]):
			var peor: float = 0.0
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				for si in [true, false]:
					var ta: int = Time.get_ticks_usec()
					if de_estados:
						cb3.call(cj + d, estado, si)
					else:
						cb3.call(cj + d, estado)
					peor = maxf(peor, float(Time.get_ticks_usec() - ta) / 1000.0)
					await process_frame
			if peor >= 0.5:
				print("@@OYENTE %s.%s · %s · peor %.2f ms" % [(cb3.get_object() as Node).name, cb3.get_method(), estado, peor])
	# Y el cambio ENTERO, tal como lo hace el juego (poner y quitar cada estado en una casilla libre junto a la jugadora).
	for estado in ["mojada", "helada", "escombro", "quemada"]:
		for si in [true, false]:
			var tb: int = Time.get_ticks_usec()
			estados.call("poner", cj + Vector2i(1, 1), estado, si)
			print("@@PONER %s %s · %.2f ms" % [estado, "sí" if si else "no", float(Time.get_ticks_usec() - tb) / 1000.0])
			await process_frame
	# ¿Es solo la PRIMERA vez (compilar el efecto) o siempre? Vapor suelto tres veces, y helar/derretir una casilla tres veces.
	var lanz: Node = root.find_child("Lanzador3D", true, false)
	if lanz != null and lanz.get("fx") != null:
		for i in 3:
			var td: int = Time.get_ticks_usec()
			lanz.get("fx").call("vapor", Terreno3D.centro_de(cj + Vector2i(2, 0), Terreno3D.alto_suelo))
			print("@@VAPOR nº %d · %.2f ms" % [i + 1, float(Time.get_ticks_usec() - td) / 1000.0])
			await avanzar(30)
	for i in 3:
		var ce: Vector2i = cj + Vector2i(-1, i - 1)
		estados.call("poner", ce, "helada", true)
		await process_frame
		var te: int = Time.get_ticks_usec()
		ReaccionesSuelo3D.derretir(ce)
		print("@@DERRETIR_SUELO nº %d · %.2f ms" % [i + 1, float(Time.get_ticks_usec() - te) / 1000.0])
		await avanzar(30)
	for s in estados.get_signal_connection_list("caducado"):
		var cb4: Callable = s["callable"]
		if not (cb4.get_object() is Node):
			continue
		for estado in ["mojada", "helada", "escombro", "quemada"]:
			var tc: int = Time.get_ticks_usec()
			cb4.call(cj + Vector2i(1, 1), estado)
			print("@@CADUCAR %s.%s · %s · %.2f ms" % [(cb4.get_object() as Node).name, cb4.get_method(), estado, float(Time.get_ticks_usec() - tc) / 1000.0])
			await process_frame
	print("@@ZONA EstadoZona3D.actual %s" % ("sí" if EstadoZona3D.actual != null else "no"))
