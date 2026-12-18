extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · ¿POR QUÉ CREAR LA CARGA DEL APUNTADO CUESTA 100–145 ms? (herramientas/perfil_entrar_apuntar.gd: VfxToyJuego._al_modo). Crea el toy de
## cada elemento tres veces y cronometra `new()`, `add_child` (su `_ready`) y `empezar_carga`; luego, dentro del `_ready`, cada función que llame.
## CON VENTANA.   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/perfil_toy_nuevo.gd -- <escena.tscn>


func _ms(desde: int) -> float:
	return float(Time.get_ticks_usec() - desde) / 1000.0


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var a: PackedStringArray = OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	await cargar(a[0] if a.size() > 0 else "res://escenas/PruebaDemoNovedades.tscn", false, 4800)
	if maqueta == null:
		return
	await avanzar(120)
	var vt: Node = root.find_child("VfxToyJuego", true, false)
	_ok("hay VfxToyJuego", vt != null)
	if vt == null:
		return
	var mundo: Node3D = vt.get("_mundo")
	for vuelta in 3:
		for el in ["fuego", "agua", "tierra"]:
			var t: int = Time.get_ticks_usec()
			var toy: Node3D = vt.call("_nuevo", el)
			var nuevo_ms: float = _ms(t)
			t = Time.get_ticks_usec()
			mundo.add_child(toy)
			var anadir_ms: float = _ms(t)
			toy.global_position = jugador.global_position + Vector3(0.0, 1.0, 0.0)
			t = Time.get_ticks_usec()
			toy.call("empezar_carga", 0.6, 0.3)
			var carga_ms: float = _ms(t)
			var t2: int = Time.get_ticks_usec()
			await process_frame
			var fot_ms: float = _ms(t2)
			print("@@TOY %s (vuelta %d) · new %.1f · add_child %.1f · empezar_carga %.1f · siguiente fotograma %.1f ms · %d hijos" % [el, vuelta + 1, nuevo_ms, anadir_ms,
				carga_ms, fot_ms, toy.get_child_count()])
			await avanzar(30)
			toy.queue_free()
			await avanzar(10)
	print("@@FIN")
