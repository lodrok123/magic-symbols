extends "res://herramientas/escenario_base.gd"
## Sala de prueba de las piezas de cueva (laboratorios/SalaPiezasCueva.tscn): alternar los muros no cambia por dónde se anda ni los cuerpos,
## y las piezas nuevas cumplen las reglas (sin cuerpo, escala uniforme, abatibles en el sur, sin comerse el suelo).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_piezas_cueva.gd

func _limites() -> PackedByteArray:
	var r := PackedByteArray()
	for y in 55:
		for x in 83:
			var c := Vector2i(x, y)
			r.append(int(Terreno3D.bloqueada(c)) + 2 * int(Terreno3D.celda_solida(c, 0)))
	return r


## Cuerpos de colisión activos de toda la escena: cuáles y en qué estado.
func _cuerpos() -> Array:
	var r: Array = []
	for n in maqueta.find_children("*", "CollisionShape3D", true, false):
		var f: CollisionShape3D = n
		var cuerpo := f.get_parent() as CollisionObject3D
		if not f.disabled and cuerpo != null and (cuerpo is StaticBody3D):
			r.append([cuerpo.get_instance_id(), cuerpo.collision_layer])
	r.sort()
	return r


## Cuántas mallas de la cueva se ven con un material que lleva el tinte.
func _con_tinte(pz: Node) -> int:
	var n: int = 0
	for h in maqueta.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		if pz.is_ancestor_of(mi) or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s) as ShaderMaterial
			if m != null and m.shader != null and m.shader.code.contains(pz.MARCA_TINTE):
				n += 1
				break
	return n


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/SalaPiezasCueva.tscn", false)
	var pz: Node = maqueta.get_node("PiezasCueva")
	for i in 3000:
		if pz.listo:
			break
		await process_frame
	_ok("la sala está montada", pz.listo)
	if not pz.listo:
		return
	for n in get_nodes_in_group("combate3d"):
		n.quieto = true
	await avanzar(20)
	_ok("partida aparte", Partida.carpeta.begins_with("user://sala_piezas_cueva/") and not Partida.AUTOGUARDADO, Partida.carpeta)
	_ok("la jugadora empieza en (22,40)", celda_jugador() == Vector2i(22, 40), str(celda_jugador()))
	_ok("arranca con los muros nuevos", pz.nuevos and pz.raiz.visible)

	pz.poner(false)
	await avanzar(3)
	var limites := _limites()
	var cuerpos := _cuerpos()
	var nodos: int = get_node_count()
	_ok("hay cuerpos que contar", cuerpos.size() > 50, str(cuerpos.size()))
	_ok("con los muros de ahora no se ve lo nuevo", not pz.raiz.visible)
	var escondidas: int = 0
	pz.poner(true)
	await avanzar(3)
	for c in pz.cambios:
		if c[1] == "visible" and not (c[0] as Object).get("visible"):
			escondidas += 1
	_ok("con los muros nuevos se esconde lo de ahora", escondidas > 100, str(escondidas))
	_ok("casillas bloqueadas y sólidas idénticas en los dos modos", limites == _limites())
	_ok("los mismos cuerpos activos en los dos modos", cuerpos == _cuerpos(), "%d / %d" % [cuerpos.size(), _cuerpos().size()])

	_tecla(pz.TECLA, true)
	await avanzar(3)
	_tecla(pz.TECLA, false)
	await avanzar(3)
	_ok("la tecla alterna", not pz.nuevos)
	# Sin dejar pasar fotogramas entre medias: en la cueva nacen y mueren nodos solos (motas, chispas) y taparían lo que se mide.
	var antes: int = get_node_count()
	for i in 10:
		pz.poner(i % 2 == 0)
	_ok("al alternar diez veces no crecen los nodos", get_node_count() == antes, "%d -> %d" % [antes, get_node_count()])
	await avanzar(3)
	var quietos: Dictionary = {}
	for n in maqueta.find_children("*", "", true, false):
		quietos[n.get_instance_id()] = true
	await avanzar(20)
	var solos: Dictionary = {}
	for n in maqueta.find_children("*", "", true, false):
		if not quietos.has(n.get_instance_id()):
			var k: String = "%s en %s" % [n.get_class(), n.get_parent().name]
			solos[k] = int(solos.get(k, 0)) + 1
	print("NODOS que nacen solos en 20 fotogramas, sin tocar nada: ", solos)
	_ok("y sigue igual el paso", limites == _limites() and cuerpos == _cuerpos())
	pz.poner(true)
	await avanzar(3)

	_ok("se han puesto todas las filas de la tabla", pz.puestas.size() == pz.TABLA.size(), "%d de %d" % [pz.puestas.size(), pz.TABLA.size()])
	var con_cuerpo: Array = []
	var deformes: Array = []
	var sin_abatir: Array = []
	var sur: int = 0
	var invasoras: Array = []
	for f in pz.puestas:
		var nodo: Node3D = f[0]
		var fila: Array = f[1]
		if not nodo.find_children("*", "CollisionObject3D", true, false).is_empty():
			con_cuerpo.append(nodo.name)
		for m in nodo.find_children("*", "MeshInstance3D", true, false):
			var e: Vector3 = (m as MeshInstance3D).global_transform.basis.get_scale().abs()
			if absf(e.x - e.y) > 0.001 * e.x or absf(e.x - e.z) > 0.001 * e.x:
				deformes.append([nodo.name, e])
		if String(fila[0]) == "cv_vagoneta":
			continue
		if float(fila[2]) >= float(pz.GALERIA.end.y):
			sur += 1
			for m in nodo.find_children("*", "MeshInstance3D", true, false):
				var mat := (m as MeshInstance3D).material_override as ShaderMaterial
				var abate: Variant = mat.get_shader_parameter("abatir") if mat != null else null
				if mat == null or mat.shader != pz.SHADER or (abate != null and float(abate) < 1.0):
					sin_abatir.append(nodo.name)
		var dentro: float = pz.invasion(nodo)
		if dentro > 0.455:                       # 0,45 u, con el redondeo de la medida
			invasoras.append([nodo.name, snappedf(dentro, 0.01)])
	_ok("ninguna pieza nueva tiene cuerpo", con_cuerpo.is_empty(), str(con_cuerpo))
	_ok("escala uniforme en todas", deformes.is_empty(), str(deformes))
	_ok("las del sur llevan el material con abatimiento", sur > 8 and sin_abatir.is_empty(), "%d piezas, sin abatir %s" % [sur, sin_abatir])
	_ok("ninguna se mete más de 0,45 u en el suelo", invasoras.is_empty(), str(invasoras))
	# Las rocas azules: copia gris con los muros nuevos y su material de siempre al volver con la tecla.
	pz.poner(false)
	var de_ahora: Dictionary = {}
	for c in pz.cambios:
		if String(c[1]).contains("material"):          # material propio y veladura
			de_ahora[[c[0], c[1]]] = (c[0] as Object).get(c[1])
	_ok("hay rocas azules que cambiar", de_ahora.size() > 20, str(de_ahora.size()))
	_ok("con los muros de ahora ninguna malla lleva el tinte", _con_tinte(pz) == 0, str(_con_tinte(pz)))
	pz.poner(true)
	var tintadas: int = _con_tinte(pz)
	var materiales: int = de_ahora.keys().filter(func(k): return k[1] != "material_overlay").size()      # el resto son veladuras
	_ok("con los muros nuevos las rocas azules llevan el tinte", tintadas >= materiales, "%d mallas, %d materiales, %d veladuras" % [tintadas, materiales, de_ahora.size() - materiales])
	_tecla(pz.TECLA, true)
	await avanzar(3)
	_tecla(pz.TECLA, false)
	await avanzar(3)
	var distintos: int = 0
	for k in de_ahora:
		if (k[0] as Object).get(k[1]) != de_ahora[k]:
			distintos += 1
	_ok("al pulsar X vuelven los materiales de antes", not pz.nuevos and distintos == 0 and _con_tinte(pz) == 0, "%d distintos, %d con tinte" % [distintos, _con_tinte(pz)])
	var pilar: int = 0
	for k in de_ahora:
		var p: Vector3 = (k[0] as Node3D).global_position / Terreno3D.casilla
		if Vector2(p.x, p.z).distance_to(Vector2(25.5, 39.5)) < 0.8:
			pilar += 1
	_ok("la roca suelta de (25,39) está entre ellas", pilar > 0)
	pz.poner(true)

	_ok("cv_roca_zarpazo no está", not pz.puestas.any(func(f): return String(f[1][0]) == "cv_roca_zarpazo"))
