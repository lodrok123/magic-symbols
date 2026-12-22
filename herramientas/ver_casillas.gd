extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · Dibuja en texto qué casillas de un nivel se pisan desde la entrada (`-- Ruinas_01`): `.` se llega andando, `o` libre pero no se llega, `#` cerrada, `S` la jugadora.
func _escenario() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	await cargar(Niveles.escena_de(a[0] if a.size() > 0 else "Ruinas_01"), false)
	await avanzar(60)
	var yo: Vector2i = celda_jugador()
	var visto: Dictionary = {yo: true}
	var cola: Array = [yo]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not visto.has(c + d) and Terreno3D.en_mapa(c + d) and not Terreno3D.bloqueada(c + d):
				visto[c + d] = true
				cola.append(c + d)
	for y in 60:
		if not Terreno3D.en_mapa(Vector2i(0, y)):
			break
		var f: String = "%2d " % y
		for x in 60:
			var c := Vector2i(x, y)
			if Terreno3D.en_mapa(c):
				f += "S" if c == yo else ("." if visto.has(c) else ("#" if Terreno3D.bloqueada(c) else "o"))
		print("MAPA ", f)
