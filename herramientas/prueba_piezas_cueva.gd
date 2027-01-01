extends "res://herramientas/escenario_base.gd"
## Los muros de cueva nuevos (presentacion/muros_piezas_cueva.gd) en toda la Cueva de Terra Fina: solo cambia lo que se ve (mismas casillas y
## cuerpos con ellos y sin ellos), las piezas cumplen las reglas en cualquier sala, no queda borde de muro sin roca y lo guardado está al día.
##   powershell -File tools\gd_claude.ps1 prueba_piezas_cueva
## Con `-Extra romper` estropea a propósito unas piezas: tiene que dar fallos (así se sabe que la prueba mira de verdad).

const GUION: GDScript = preload("res://presentacion/muros_piezas_cueva.gd")


func _limites() -> PackedByteArray:
	var r := PackedByteArray()
	for y in 55:
		for x in 83:
			var c := Vector2i(x, y)
			r.append(int(Terreno3D.bloqueada(c)) + 2 * int(Terreno3D.celda_solida(c, 0)))
	return r


## Cuerpos quietos activos de toda la escena.
func _cuerpos() -> Array:
	var r: Array = []
	for n in maqueta.find_children("*", "CollisionShape3D", true, false):
		var f: CollisionShape3D = n
		var cuerpo := f.get_parent() as CollisionObject3D
		if not f.disabled and cuerpo is StaticBody3D:
			r.append([cuerpo.get_instance_id(), cuerpo.collision_layer])
	r.sort()
	return r


func _con_tinte(muros: Node) -> int:
	var n: int = 0
	for h in maqueta.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		if muros.is_ancestor_of(mi) or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s) as ShaderMaterial
			if m != null and m.shader != null and m.shader.code.contains(GUION.MARCA_TINTE):
				n += 1
				break
	return n


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	Flags.nuevo()
	Estado.nuevo()
	var romper: bool = OS.get_cmdline_user_args().has("romper")

	# Apagado (activo = false): no monta nada ni toca nada.
	var suelto: Node = GUION.new()
	suelto.activo = false
	root.add_child(suelto)
	await process_frame
	_ok("con activo = false queda listo sin montar nada", suelto.listo and suelto.get_child_count() == 0 and suelto.cambios.is_empty())
	suelto.queue_free()

	await cargar("res://laboratorios/SalaPiezasCueva.tscn", false)
	var sala: Node = maqueta.get_node("PiezasCueva")
	var muros: Node = maqueta.get_node("MurosPiezas")
	for i in 4000:
		if sala.listo:
			break
		await process_frame
	_ok("la sala está montada", sala.listo)
	if not sala.listo:
		return
	for n in get_nodes_in_group("combate3d"):
		n.quieto = true
	await avanzar(20)
	_ok("partida aparte", Partida.carpeta.begins_with("user://sala_piezas_cueva/") and not Partida.AUTOGUARDADO, Partida.carpeta)
	_ok("arranca con los muros nuevos", muros.nuevos and muros.raiz.visible)
	_ok("el plan sale de lo guardado", muros.de_cache)

	muros.poner(false)
	await avanzar(3)
	var limites := _limites()
	var cuerpos := _cuerpos()
	_ok("hay cuerpos que contar", cuerpos.size() > 50, str(cuerpos.size()))
	_ok("con los muros de antes no se ve lo nuevo ni queda tinte", not muros.raiz.visible and _con_tinte(muros) == 0, "%d con tinte" % _con_tinte(muros))
	var sin_volver: int = 0
	for c in muros.cambios:
		if (c[0] as Object).get(c[1]) != c[2]:
			sin_volver += 1
	_ok("y todo lo tocado está como estaba", sin_volver == 0, str(sin_volver))
	muros.poner(true)
	await avanzar(3)
	var escondidas: int = 0
	for c in muros.cambios:
		if c[1] == "visible" and not (c[0] as Object).get("visible"):
			escondidas += 1
	_ok("con los muros nuevos se esconde lo de antes", escondidas > 100, str(escondidas))
	_ok("las rocas sueltas llevan el tinte", _con_tinte(muros) > 0, str(_con_tinte(muros)))
	_ok("casillas bloqueadas y sólidas idénticas en los dos modos", limites == _limites())
	_ok("los mismos cuerpos activos en los dos modos", cuerpos == _cuerpos(), "%d / %d" % [cuerpos.size(), _cuerpos().size()])

	_tecla(sala.TECLA, true)
	await avanzar(3)
	_tecla(sala.TECLA, false)
	await avanzar(3)
	_ok("la tecla X alterna", not muros.nuevos)
	var antes: int = get_node_count()            # sin fotogramas entre medias: en la cueva nacen y mueren chispas solas
	for i in 10:
		muros.poner(i % 2 == 0)
	_ok("al alternar diez veces no crecen los nodos", get_node_count() == antes, "%d -> %d" % [antes, get_node_count()])
	muros.poner(true)
	await avanzar(3)

	if romper:
		_romper(muros)

	var con_cuerpo: Array = []
	var deformes: Array = []
	var sin_abatir: Array = []
	var en_sala: Array = []
	var en_paso: Array = []
	var en_objeto: Array = []
	var sur: int = 0
	for p in muros.puestas:
		var nodo: Node3D = p.nodo
		if not nodo.find_children("*", "CollisionObject3D", true, false).is_empty():
			con_cuerpo.append(nodo.name)
		for m in nodo.find_children("*", "MeshInstance3D", true, false):
			var e: Vector3 = (m as MeshInstance3D).global_transform.basis.get_scale().abs()
			if absf(e.x - e.y) > 0.001 * e.x or absf(e.x - e.z) > 0.001 * e.x:
				deformes.append([nodo.name, e])
		if p.mira == Vector2i(0, -1) and p.id != "cv_vagoneta" and p.id != "cv_portico_mina":
			sur += 1
			for m in nodo.find_children("*", "MeshInstance3D", true, false):
				var mat := (m as MeshInstance3D).material_override as ShaderMaterial
				var abate: Variant = mat.get_shader_parameter("abatir") if mat != null else null
				if mat == null or mat.shader != GUION.SHADER or (abate != null and float(abate) < 1.0):
					sin_abatir.append(nodo.name)
		if p.id == "cv_vagoneta":
			continue                             # la de adorno sigue en el suelo, donde estaba la de antes
		var quien: Array = [nodo.name, Vector2(p.x, p.z)]
		# Las puestas a mano en la galería (aceptadas en la sala de prueba) entran algo más en el paso: se les pide solo el tope de sala.
		var galeria: bool = p.mano and Rect2(GUION.GALERIA).grow(1.0).has_point(Vector2(p.x, p.z))
		var dentro: float = muros.invasion(nodo, 0, 3)
		if dentro > 0.455:
			en_sala.append(quien + [snappedf(dentro, 0.01)])
		if not galeria:
			dentro = muros.invasion(nodo, 1, 3)
			if dentro > 0.255:
				en_paso.append(quien + [snappedf(dentro, 0.01)])
			dentro = muros.invasion(nodo, 2, 3)
			if dentro > 0.055:
				en_objeto.append(quien + [snappedf(dentro, 0.01)])
	_ok("ninguna pieza nueva tiene cuerpo", con_cuerpo.is_empty(), str(con_cuerpo))
	_ok("escala uniforme en todas", deformes.is_empty(), str(deformes.slice(0, 5)))
	_ok("las que dan al norte llevan el material con abatimiento", sur > 50 and sin_abatir.is_empty(), "%d piezas, sin abatir %s" % [sur, sin_abatir.slice(0, 5)])
	_ok("ninguna se mete más de 0,45 u en el suelo", en_sala.is_empty(), str(en_sala.slice(0, 5)))
	_ok("ninguna se mete más de 0,25 u en un paso de una casilla", en_paso.is_empty(), str(en_paso.slice(0, 5)))
	_ok("ninguna pisa la casilla de un objeto del mapa", en_objeto.is_empty(), str(en_objeto.slice(0, 5)))
	_ok("cv_roca_zarpazo no está", not muros.puestas.any(func(p): return p.id == "cv_roca_zarpazo"))

	# Sin huecos: cada casilla de muro que toca suelo tiene una pieza a menos de 1,2 u. Se mira con las piezas que hay de verdad.
	var S: float = Terreno3D.casilla
	var huecos: Array = []
	for y in 55:
		for x in 83:
			var c := Vector2i(x, y)
			if muros.es_muro(c) and GUION.DIRS.any(func(d): return not muros.es_muro(c + d)):
				if muros.distancia_a_pieza((Vector2(c) + Vector2(0.5, 0.5)) * S) >= 1.2:
					huecos.append(c)
	_ok("no hay borde de muro sin pieza", huecos.is_empty(), "%d: %s" % [huecos.size(), huecos.slice(0, 8)])
	var fondo: int = muros.raiz.get_children().filter(func(n): return String(n.name).begins_with("RocaDeFondo")).size()
	_ok("la roca de fondo está montada", fondo > 20, str(fondo))

	# Lo guardado es lo que sale hoy de las reglas. Si falla: tools\gd_claude.ps1 generar_huellas_muros
	muros.poner(false)
	var nuevo: Node = GUION.new()
	nuevo.cargar_mapa()
	nuevo._apuntar_antorchas(maqueta)
	nuevo._plan(maqueta)
	var distintas: int = absi(nuevo.puestas.size() - muros.puestas.size())
	for i in mini(nuevo.puestas.size(), muros.puestas.size()):
		var a: Dictionary = nuevo.puestas[i]
		var b: Dictionary = muros.puestas[i]
		if a.id != b.id or absf(a.x - b.x) + absf(a.z - b.z) + absf(a.y - b.y) + absf(a.alto - b.alto) > 0.02 or absf(angle_difference(deg_to_rad(a.giro), deg_to_rad(b.giro))) > 0.01:
			distintas += 1
	_ok("el plan guardado está al día", distintas == 0, "%d piezas distintas de %d" % [distintas, muros.puestas.size()])
	var huellas: Dictionary = nuevo.huellas_de_los_modelos()
	var viejas: Array = GUION.IDS.filter(func(id): return huellas[id].size() != muros.huella(id).size())
	_ok("las huellas guardadas son las de los modelos", viejas.is_empty(), str(viejas))
	nuevo.free()
	print("PIEZAS %d" % muros.puestas.size())


## Estropea a propósito: una pieza metida en el suelo y con cuerpo, otra deformada y un trozo de muro sin piezas.
func _romper(muros: Node) -> void:
	var sueltas: Array = muros.puestas.filter(func(p): return not p.mano)
	var a: Dictionary = sueltas[0]
	(a.nodo as Node3D).position += Vector3(a.mira.x, 0, a.mira.y) * 1.8
	(a.nodo as Node3D).add_child(StaticBody3D.new())
	(sueltas[1].nodo as Node3D).scale *= Vector3(1.0, 1.3, 1.0)
	var lejos: Array = muros.puestas.filter(func(p): return Vector2(p.x, p.z).distance_to(Vector2(a.x, a.z)) < 4.0)
	for p in lejos:
		muros.puestas.erase(p)
		muros._ocupado.clear()
		muros._tocado.clear()
	muros.puestas.push_front(a)
	muros._sin_apuntar = muros.puestas.size() - 1
