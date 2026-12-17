extends "res://herramientas/escenario_base.gd"
## Qué ahorra cada arreglo posible del coste de la cabaña (17/12/2026). Cada opción se aplica, se calienta
## (Godot compila sombreadores al cambiar sombras), se mide y se deshace. Sin --headless, --fixed-fps 30.

var rid: RID

func _medir(n := 60) -> Array:
	await avanzar(20)
	var gpu := PackedFloat64Array()
	for i in n:
		await process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	gpu.sort()
	var pr := RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
	return [gpu[n / 2], RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, pr), RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, pr)]

func _opcion(nombre: String, poner: Callable, quitar: Callable) -> void:
	# calentar: aplicar y quitar una vez para que compile sus variantes
	poner.call()
	await avanzar(15)
	quitar.call()
	var a := await _medir()
	poner.call()
	var b := await _medir()
	quitar.call()
	print("OPCION %-58s %6.2f -> %6.2f ms (ahorra %6.2f) | tri %d -> %d | tri sombra %d -> %d" % [nombre, a[0], b[0], a[0] - b[0], a[1], b[1], a[2], b[2]])

var guard := {}  ## miembro: las lambdas no pueden reasignar variables locales de fuera

func _fijar(lista: Array, prop: String, valor) -> Dictionary:
	guard.clear()
	for g in lista:
		guard[g] = g.get(prop)
		g.set(prop, valor)
	return guard

func _restaurar(antes: Dictionary, prop: String) -> void:
	for g in antes:
		g.set(prop, antes[g])

func _escenario() -> void:
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/CabanaPintada.tscn", false)
	await avanzar(60)
	rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	colocar_jugador(Vector2i(13, 16))
	maqueta._camara_salto = true
	await avanzar(60)
	Engine.time_scale = 0.
	var v4: Node = maqueta.get("_v4")
	var meshy := []      # lotes con árboles de Meshy (arbol_*)
	var arboles := []    # todos los lotes de árboles (Meshy y SM_ de árbol)
	for g in v4.find_children("*", "MultiMeshInstance3D", true, false):
		var m: Mesh = g.multimesh.mesh if g.multimesh else null
		if m == null:
			continue
		var nom := m.resource_name
		if nom.begins_with("arbol_"):
			meshy.append(g)
			arboles.append(g)
		elif nom.contains("Tree") or nom.contains("Oak") or nom.contains("Elm") or nom.contains("Kapokier") or nom.contains("Osmanthus"):
			arboles.append(g)
	print("LOTES meshy ", meshy.size(), " árboles ", arboles.size())
	var c := 0
	for g in meshy:
		c += g.multimesh.instance_count
	print("ARBOLES meshy ", c)
	var sol: DirectionalLight3D = maqueta.get("_sol")
	var tarde: DirectionalLight3D = maqueta.get("_sol_tarde")
	print("CAMARA lod_threshold ", root.mesh_lod_threshold)

	var base := await _medir(90)
	print("BASE %.2f ms tri %d tri sombra %d" % base)
	await _opcion("sin los árboles de Meshy", func(): _fijar(meshy, "visible", false), func(): _restaurar(guard, "visible"))
	await _opcion("árboles de Meshy sin sombra", func(): _fijar(meshy, "cast_shadow", 0), func(): _restaurar(guard, "cast_shadow"))
	await _opcion("todos los árboles sin sombra", func(): _fijar(arboles, "cast_shadow", 0), func(): _restaurar(guard, "cast_shadow"))
	await _opcion("sol del agua sin sombra", func(): sol.shadow_enabled = false, func(): sol.shadow_enabled = true)
	var dist0 := sol.directional_shadow_max_distance
	await _opcion("sol del agua: sombra a 15 u", func(): sol.directional_shadow_max_distance = 15., func(): sol.directional_shadow_max_distance = dist0)
	await _opcion("sol de tarde: 1 cascada (ortogonal)", func(): tarde.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL, func(): tarde.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	await _opcion("LOD más agresivo (umbral 4)", func(): root.mesh_lod_threshold = 4., func(): root.mesh_lod_threshold = 1.)
	await _opcion("sol del agua sin sombra + árboles Meshy sin sombra", func():
		sol.shadow_enabled = false
		_fijar(meshy, "cast_shadow", 0), func():
		sol.shadow_enabled = true
		_restaurar(guard, "cast_shadow"))
	var fin := await _medir(90)
	print("FIN  %.2f ms (debe parecerse a la base)" % fin[0])
