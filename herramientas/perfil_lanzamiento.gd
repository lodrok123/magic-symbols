extends "res://herramientas/perfil_picos.gd"
## 16/12/2026 · ¿QUÉ SE LLEVA EL FOTOGRAMA LARGO DE CADA LANZAMIENTO? (herramientas/perfil_primera_vez.gd: fuego ~37 ms, tierra ~28, agua ~120,
## las dos veces). Lanza unos hechizos y, del peor fotograma de los 2,5 s siguientes, reparte el tiempo entre: la llamada de lanzar, el
## `_process` / `_physics_process` de cada script (como perfil_picos) y lo que queda sin explicar (motor, render, nodos nuevos). CON VENTANA.
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/perfil_lanzamiento.gd -- <escena.tscn>

const HECHIZOS: Array = [["fuego", ["haz"]], ["agua", ["haz"]], ["agua", []], ["agua", ["flecha"]], ["tierra", ["haz"]], ["fuego", ["flecha"]]]


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var a: PackedStringArray = OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await cargar(a[0] if a.size() > 0 else "res://escenas/PruebaDemoNovedades.tscn", false, 4800)
	if maqueta == null:
		return
	jugador.set("vida", 9999.0)
	await avanzar(300)
	var lanz: Node = root.find_child("Lanzador3D", true, false)
	_tomar_control()
	_midiendo = true
	for vuelta in 2:
		for h in HECHIZOS:
			if lanz != null and lanz.get("tinta") != null:
				lanz.get("tinta").call("rellenar")
			var t0: int = Time.get_ticks_usec()
			var salio: bool = lanzar(String(h[0]), h[1], Vector3(-1.0, 0.0, 0.0))
			var ms_lanzar: float = float(Time.get_ticks_usec() - t0) / 1000.0
			var peor: float = 0.0
			var peor_reparto: Dictionary = {}
			var peor_i: int = 0
			var nodos_antes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			var peor_nodos: int = 0
			var t: int = Time.get_ticks_usec()
			var fin: int = Time.get_ticks_msec() + 2500
			var i: int = 0
			while Time.get_ticks_msec() < fin:
				_fot_actual = {}
				var n0: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
				await process_frame
				var ahora: int = Time.get_ticks_usec()
				var ms: float = float(ahora - t) / 1000.0
				t = ahora
				if ms > peor:
					peor = ms
					peor_reparto = _fot_actual
					peor_i = i
					peor_nodos = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - n0
				i += 1
			print("@@LANZA %s + %s (vuelta %d)%s · la llamada %.1f ms · peor fotograma %.1f ms (el nº %d tras lanzar; %+d nodos en él; %+d nodos en total)" % [h[0],
				"solo" if (h[1] as Array).is_empty() else String(h[1][0]), vuelta + 1, "" if salio else " NO SALIÓ", ms_lanzar, peor, peor_i, peor_nodos,
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodos_antes])
			var claves: Array = peor_reparto.keys()
			claves.sort_custom(func(x, y): return int(peor_reparto[x]) > int(peor_reparto[y]))
			var explicado: float = 0.0
			for k in claves:
				explicado += float(peor_reparto[k]) / 1000.0
			for k in claves.slice(0, 4):
				print("@@   %7.2f ms | %s" % [float(peor_reparto[k]) / 1000.0, String(k).replace("res://", "")])
			print("@@   %7.2f ms | (sin explicar: motor, render, nodos nacidos después)" % (peor - explicado))
	print("@@FIN")
