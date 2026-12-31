extends "res://herramientas/probar_identidad_dibujo.gd"
## PROBAR «EL SITIO QUE PIDE REESCRIBIR» DEL BOSQUE 01 (22/12/2026, docs/PROPUESTA_RUTA_REESCRIBIR_2026-12-22.md). `tools\probar_dos_rebotes.cmd`. Se llega como en la ruta: saliendo de la antorcha
## escondida con fuego + flecha + rebote en la primera página. Al norte, la antorcha de los dos rebotes. T abre el libro para reescribir; F6 la apaga y vuelve a empezar. No guarda nada.

const SALIDA := Vector2i(8, 8)          ## dentro de la sala, delante de la ruina (31/12: antes (5, 10), que ahora es la puerta de la antorcha escondida)


func _texto() -> String:
	return "Al norte, la ruina   ·   T  Libro   ·   F6  Repetir"


func _preparar() -> void:
	Repertoire.unlock_sigil("rebote")
	Repertoire.unlock_sigil("muro")
	for i in 3:
		_lanzador.select_page(i)
		_lanzador.clear_sequence()
		_lanzador.place_element("fuego")
		for g in [["flecha", "rebote"], ["linea_x"], ["linea_z"]][i]:
			_lanzador.place_sigil(g)
	_lanzador.select_page(0)
	var p: Vector3 = Terreno3D.centro_de(SALIDA, Terreno3D.y_pies(SALIDA))
	var pj: Node3D = _jugador.get("pj") as Node3D
	if pj != null:
		pj.position = p
	_jugador.position = p


func _unhandled_key_input(ev: InputEvent) -> void:
	if cofre == null or not ev.is_pressed() or ev.is_echo() or (ev as InputEventKey).keycode != KEY_F6:
		return
	for pz in find_children("*", "Puzle3D", true, false):
		var br: Node = pz.call("nodo", "cats12_br")
		if br != null and bool(br.get("is_lit")):
			br.call("apagar_llama")
	_preparar()