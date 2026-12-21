extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · A/B DE LOS MATERIALES COMPARTIDOS (punto 3 de la optimización: `PruebaTest2.COMPARTIR_MATERIALES_PIEZA`). CON VENTANA:
##   godot --path . --resolution 1600x900 -s res://herramientas/captura_materiales_compartidos.gd -- compartir=si|no [escena=res://escenas/TerrafinaC.tscn] [salida=carpeta]
## Pone a la jugadora en unas casillas fijas, espera, saca una foto (<salida>/<casilla>_<si|no>.png) y mide 2 s: mediana de CPU de render y de GPU.
## Las dos pasadas deben dar fotos iguales (compara_fotos) y la CPU de render igual o menor con «si».

const CASILLAS: Array = [Vector2i(9, 50), Vector2i(20, 41), Vector2i(13, 44), Vector2i(55, 22), Vector2i(71, 8)]


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/TerrafinaC.tscn"
	var compartir: bool = true
	var salida: String = "user://materiales_compartidos"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("compartir="):
			compartir = a.substr(10) == "si"
		elif a.begins_with("salida="):
			salida = a.substr(7)
	var script_maqueta: GDScript = load("res://presentacion/prueba_test2.gd")
	script_maqueta.set("COMPARTIR_MATERIALES_PIEZA", compartir)
	DirAccess.make_dir_recursive_absolute(salida)
	var vp: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	var etq: String = "si" if compartir else "no"
	for c in CASILLAS:
		if not Terreno3D.en_mapa(c):
			continue
		colocar_jugador(c)
		await avanzar_s(1.5)
		var cpu: Array = []
		var gpu: Array = []
		var fin: int = Time.get_ticks_msec() + 2000
		while Time.get_ticks_msec() < fin:
			await process_frame
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		cpu.sort()
		gpu.sort()
		var img: Image = root.get_texture().get_image()
		var ruta: String = salida.path_join("%d_%d_%s.png" % [c.x, c.y, etq])
		img.save_png(ruta)
		print("@@AB %s casilla %s · CPU de render %.2f ms · GPU %.2f ms · llamadas %d · %s" % [etq, str(c), cpu[cpu.size() / 2], gpu[gpu.size() / 2],
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), ProjectSettings.globalize_path(ruta)])
	print("FALLOS: %d" % _fallos)
