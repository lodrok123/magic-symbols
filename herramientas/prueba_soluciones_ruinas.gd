extends "res://herramientas/comprobar_puzles_agua.gd"
## Ejecuta las alternativas del catálogo nuevo con páginas reales del libro
## de demo y gravedad normal. Cada solución comienza en un mundo nuevo.
## Admite ids como el comprobador padre; sin argumentos, rg_* y rv10..rv30.

func _escenario() -> void:
	_muro_defecto = Hechizo.MURO_POR_GEOMETRIA
	kit_de_pruebas = false
	prefijo = "RVComp%d_" % OS.get_process_id()
	_limpiar()
	var filtros: PackedStringArray = OS.get_cmdline_user_args()
	var negativos: bool = filtros.has("negativos")
	if negativos: filtros.remove_at(filtros.find("negativos"))
	var catalogo: Dictionary = Catalogo.todos()
	var ids: Array = catalogo.keys()
	ids.sort()
	for id in ids:
		# 2/12: también las nueve salas originales (rg_*), rehechas con varias soluciones.
		if not (String(id).begins_with("rv") or String(id).begins_with("rg_")): continue
		if not filtros.is_empty() and not filtros.has(id): continue
		var datos: Dictionary = (catalogo[id] as Dictionary).duplicate(true)
		if negativos: datos["pruebas"] = (datos["pruebas"] as Array).filter(func(p: String) -> bool: return not p.begins_with("solucion"))
		await _plantilla(id, datos)
	_ok("se ha probado al menos una plantilla", not _resultados.is_empty())
	_tabla()
	if maqueta != null:
		maqueta.get_parent().remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
		await avanzar(8)
	_limpiar()

func cargar(ruta: String = RUTA_BOSQUE, usar_escena: bool = false, fotogramas_max: int = 600) -> Node:
	var nodo: Node = await super.cargar(ruta, usar_escena, fotogramas_max)
	for glifo in ["rebote", "buscar"]: Repertoire.unlock_sigil(glifo)
	return nodo

func lanzar(elemento: String, glifos: Array, dir: Vector3) -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for glifo in glifos: lanzador.place_sigil(glifo)
	lanzador.cooldown_left[0] = 0
	return lanzador.lanzar_pagina_ya(0, jugador.position, Vector3(dir.x, 0, dir.z).normalized())
