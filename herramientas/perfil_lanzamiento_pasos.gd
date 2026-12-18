extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · LA LLAMADA DE LANZAR, PASO A PASO (herramientas/perfil_lanzamiento.gd: 120–200 ms). Cronometra por separado elegir página, vaciar,
## poner el sello, poner el glifo y lanzar, tres veces cada hechizo, dejando pasar fotogramas entre pasos. CON VENTANA.
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/perfil_lanzamiento_pasos.gd -- <escena.tscn>

const HECHIZOS: Array = [["fuego", "haz"], ["agua", "haz"], ["tierra", "haz"], ["fuego", "flecha"], ["agua", "flecha"]]


func _ms(desde: int) -> float:
	return float(Time.get_ticks_usec() - desde) / 1000.0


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
	for vuelta in 3:
		for h in HECHIZOS:
			if lanzador.get("tinta") != null:
				lanzador.get("tinta").call("rellenar")
			var t: int = Time.get_ticks_usec()
			lanzador.select_page(0)
			var p_pagina: float = _ms(t)
			await avanzar(3)
			t = Time.get_ticks_usec()
			lanzador.clear_sequence()
			var p_vaciar: float = _ms(t)
			await avanzar(3)
			t = Time.get_ticks_usec()
			lanzador.place_element(String(h[0]))
			var p_sello: float = _ms(t)
			await avanzar(3)
			t = Time.get_ticks_usec()
			lanzador.place_sigil(String(h[1]))
			var p_glifo: float = _ms(t)
			await avanzar(3)
			lanzador.cooldown_left[0] = 0.0
			t = Time.get_ticks_usec()
			# Lo mismo que `lanzar_pagina_ya`, troceado: preparar la página, entrar en el modo de apuntar, salir de él y lanzar.
			var salio: bool = false
			var p_preparar: float = 0.0
			var p_entrar: float = 0.0
			var p_salir: float = 0.0
			var p_ahora: float = 0.0
			var listo: bool = lanzador.call("_preparar_pagina", 0)
			p_preparar = _ms(t)
			if listo:
				t = Time.get_ticks_usec()
				lanzador.call("_entrar_modo_lanzar")
				p_entrar = _ms(t)
				var datos: Dictionary = lanzador.get("_preparado")
				t = Time.get_ticks_usec()
				lanzador.call("_salir_modo", true)
				p_salir = _ms(t)
				lanzador.set("_preparado", {})
				t = Time.get_ticks_usec()
				salio = lanzador.lanzar_ahora(datos, jugador.position, Vector3(-1.0, 0.0, 0.0), false)
				p_ahora = _ms(t)
			print("@@PASOS %s + %s (vuelta %d)%s · sello %.1f · glifo %.1f · preparar %.1f · entrar en apuntar %.1f · salir %.1f · lanzar_ahora %.1f ms" % [h[0], h[1], vuelta + 1,
				"" if salio else " NO SALIÓ", p_sello, p_glifo, p_preparar, p_entrar, p_salir, p_ahora])
			await avanzar_s(3.0)
