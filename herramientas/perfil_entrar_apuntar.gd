extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · ¿QUÉ PARTE de Lanzador3D._entrar_modo_lanzar cuesta 125–190 ms? (herramientas/perfil_lanzamiento_pasos.gd). Repite a mano sus pasos
## (el tiempo, la jugadora que apunta, los marcadores, el aro de carga) cronometrando cada uno, tres veces por hechizo. CON VENTANA.
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/perfil_entrar_apuntar.gd -- <escena.tscn>

const HECHIZOS: Array = [["fuego", "haz"], ["agua", "haz"], ["tierra", "haz"], ["agua", "flecha"]]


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
	var pj: Node = lanzador.get("jugador")
	for vuelta in 3:
		for h in HECHIZOS:
			if lanzador.get("tinta") != null:
				lanzador.get("tinta").call("rellenar")
			lanzador.select_page(0)
			lanzador.clear_sequence()
			lanzador.place_element(String(h[0]))
			lanzador.place_sigil(String(h[1]))
			lanzador.cooldown_left[0] = 0.0
			await avanzar(3)
			if not bool(lanzador.call("_preparar_pagina", 0)):
				print("@@NO SE PREPARA %s + %s" % h)
				continue
			var prep: Dictionary = lanzador.get("_preparado")
			var rune = prep["rune"]
			var receta = prep["receta"]
			var elem: String = String(Objetos.elemento_de(rune))
			var t: int = Time.get_ticks_usec()
			var bloquear_ms: float = 0.0
			var apuntar_ms: float = 0.0
			if pj != null:
				pj.call("bloquear", true)
				bloquear_ms = _ms(t)
				t = Time.get_ticks_usec()
				pj.call("apuntar_lanzar", elem, receta.forma_vfx(), 1.0, lanzador.call("usa_conjuro_ual", receta, elem),
					String((lanzador.call("gesto_de", receta, rune) as Dictionary)["punto"]))
				apuntar_ms = _ms(t)
			t = Time.get_ticks_usec()
			lanzador.call("_crear_marcadores", rune.color)
			var marcadores_ms: float = _ms(t)
			t = Time.get_ticks_usec()
			Sensacion3D.carga(lanzador, elem)
			var carga_ms: float = _ms(t)
			t = Time.get_ticks_usec()
			lanzador.emit_signal("modo_cambiado", true)
			var senal_ms: float = _ms(t)
			print("@@APUNTAR %s + %s (vuelta %d) · bloquear %.1f · jugadora apunta %.1f · marcadores %.1f · aro de carga %.1f · señal modo_cambiado %.1f ms" % [
				h[0], h[1], vuelta + 1, bloquear_ms, apuntar_ms, marcadores_ms, carga_ms, senal_ms])
			for s in lanzador.get_signal_connection_list("modo_cambiado"):
				if vuelta == 0 and h == HECHIZOS[0]:
					var cb: Callable = s["callable"]
					print("@@   oyente modo_cambiado → %s.%s" % [(cb.get_object() as Node).name if cb.get_object() is Node else str(cb.get_object()), cb.get_method()])
			lanzador.set("modo_lanzar", true)
			lanzador.call("_cancelar_modo")
			if pj != null:
				pj.call("bloquear", false)
			await avanzar_s(1.5)
