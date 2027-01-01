extends "res://herramientas/escenario_base.gd"
## Los muros de cueva nuevos (presentacion/muros_piezas_cueva.gd) en toda la Cueva de Terra Fina: solo cambia lo que se ve (mismas casillas y
## cuerpos con ellos y sin ellos), las piezas cumplen las reglas en cualquier sala, se hunden enteras lo que manda el giro de la cámara (nada se
## aplasta al andar), no queda borde de muro sin roca y lo guardado está al día.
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
	_ok("con los muros de antes la cámara esquiva los cuerpos como siempre", maqueta.anti_pared)
	muros.poner(true)
	await avanzar(3)
	_ok("con los muros nuevos el rayo anti-pared está apagado", not maqueta.anti_pared)
	var escondidas: int = 0
	for c in muros.cambios:
		if c[1] == "visible" and not (c[0] as Object).get("visible"):
			escondidas += 1
	_ok("con los muros nuevos se esconde lo de antes", escondidas > 100, str(escondidas))
	var sin_tinte: Array = []
	var azules: int = 0
	for h in maqueta.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		if muros.is_ancestor_of(mi) or mi.mesh == null or mi.mesh.get_surface_count() == 0 or not mi.is_visible_in_tree():
			continue
		var m := mi.get_active_material(0) as ShaderMaterial
		if m == null or m.shader == GUION.SHADER or not muros._es_azul(m):
			continue
		azules += 1
		if not m.shader.code.contains(GUION.MARCA_TINTE):
			sin_tinte.append(mi.name)
	_ok("las rocas azules que se quedan a la vista llevan el tinte", sin_tinte.is_empty(), "%d a la vista, sin tinte %s" % [azules, sin_tinte.slice(0, 4)])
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
	_comprobar_rompibles_x(muros)

	if romper:
		_romper(muros)

	var con_cuerpo: Array = []
	var deformes: Array = []
	var en_sala: Array = []
	var en_paso: Array = []
	var en_objeto: Array = []
	for p in muros.puestas:
		var nodo: Node3D = p.nodo
		if not nodo.find_children("*", "CollisionObject3D", true, false).is_empty():
			con_cuerpo.append(nodo.name)
		for m in nodo.find_children("*", "MeshInstance3D", true, false):
			var e: Vector3 = (m as MeshInstance3D).global_transform.basis.get_scale().abs()
			if absf(e.x - e.y) > 0.001 * e.x or absf(e.x - e.z) > 0.001 * e.x:
				deformes.append([nodo.name, e])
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
			# Las jambas montan a propósito sobre el muro que se rompe: para ellas su casilla no cuenta como objeto.
			var guardados: Dictionary = muros.objetos.duplicate()
			if p.get("jamba", false):
				for r in muros.rompibles:
					muros.objetos.erase(r)
			dentro = muros.invasion(nodo, 2, 3)
			muros.objetos = guardados
			if dentro > 0.055:
				en_objeto.append(quien + [snappedf(dentro, 0.01)])
	_ok("ninguna pieza nueva tiene cuerpo", con_cuerpo.is_empty(), str(con_cuerpo))
	_ok("escala uniforme en todas", deformes.is_empty(), str(deformes.slice(0, 5)))
	await _comprobar_hundido(muros)
	_comprobar_pasillos(muros)
	_comprobar_rompibles(muros)
	_comprobar_rocas_sueltas(muros)
	_comprobar_roca_de_fondo(muros)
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
	_comprobar_firma(nuevo)
	muros.poner(true)
	await avanzar(3)
	await _comprobar_camara(muros, romper)
	var huellas: Dictionary = nuevo.huellas_de_los_modelos()
	var viejas: Array = GUION.IDS.filter(func(id): return huellas[id].size() != muros.huella(id).size())
	_ok("las huellas guardadas son las de los modelos", viejas.is_empty(), str(viejas))
	nuevo.free()
	print("PIEZAS %d" % muros.puestas.size())


## Los muros de lado de los pasillos se quedan a unas 2 u, se mire desde donde se mire.
func _comprobar_pasillos(muros: Node) -> void:
	var de_pasillo: int = 0
	var altas: Array = []
	for p in muros.puestas:
		var c: AABB = muros.caja(p.nodo)
		if muros.es_exenta(p) or not muros.solo_pasillo(c):
			continue
		de_pasillo += 1
		if c.end.y - Terreno3D.alto_suelo > 2.11:
			altas.append([p.id, Vector2(p.x, p.z), snappedf(c.end.y - Terreno3D.alto_suelo, 0.01)])
	_ok("las piezas de pasillo se quedan a 2 u o menos", de_pasillo > 50 and altas.is_empty(), "%d de pasillo, altas %s" % [de_pasillo, altas.slice(0, 5)])


## En mitad del suelo no queda roca vieja alta a la vista: hay un pilar bajo en su sitio.
func _comprobar_rocas_sueltas(muros: Node) -> void:
	var viejas: Array = []
	for h in maqueta.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		if muros.is_ancestor_of(mi) or mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var m := mi.get_active_material(0) as ShaderMaterial
		var t: Variant = m.get_shader_parameter("tex_albedo") if m != null else null
		if not (t is Texture2D and (t as Texture2D).resource_path.contains("TotemRock")):
			continue
		var c: AABB = mi.global_transform * mi.mesh.get_aabb()
		var casilla := Vector2i((Vector2(c.get_center().x, c.get_center().z) / Terreno3D.casilla).floor())
		if c.end.y - Terreno3D.alto_suelo > 1.5 and not muros.es_muro(casilla):
			viejas.append(casilla)
	_ok("no queda roca vieja alta en mitad del suelo", viejas.is_empty() and muros.sueltas.size() >= 1, "viejas %s, %d pilares" % [viejas, muros.sueltas.size()])


## Andando por las rutas con el giro quieto, la distancia entre la cámara y la jugadora no salta (más de 0,3 u en 1/30 s) y la cámara nunca
## queda con roca encima (se mira la geometría sin hundir, que es lo más desfavorable).
func _comprobar_camara(muros: Node, romper: bool) -> void:
	var rocas: Array = []
	var mallas: Dictionary = {}
	var todas: Array = muros.raiz.find_children("*", "MeshInstance3D", true, false)
	todas.append_array(maqueta.find_children("ParedContinuaXiganton", "MeshInstance3D", true, false))
	for h in todas:
		var mi: MeshInstance3D = h
		if mi.mesh == null:
			continue
		if not mallas.has(mi.mesh):
			mallas[mi.mesh] = mi.mesh.generate_triangle_mesh()
		rocas.append([mi, mallas[mi.mesh], mi.global_transform * mi.mesh.get_aabb()])
	var velocidad: float = float(jugador.get("_vel_andar")) if jugador.get("_vel_andar") != null else 1.12
	var salto: float = 0.0
	var donde: String = ""
	var bajo_roca: Array = []
	var fotogramas: int = 0
	var rutas: Array = [["galeria", Vector2i(27, 36), Vector2i(27, 42)], ["pasillo_haz", Vector2i(20, 33), Vector2i(20, 30)],
		["paso_puerta", Vector2i(16, 41), Vector2i(19, 41)], ["paso_braseros", Vector2i(33, 27), Vector2i(33, 23)],
		["cristal", Vector2i(55, 19), Vector2i(57, 19)], ["arena", Vector2i(70, 8), Vector2i(76, 12)]]
	for giro in [0.0, 90.0, 180.0]:
		maqueta._giro_cam = giro
		for r in rutas:
			var a: Vector3 = Terreno3D.centro_de(r[1], Terreno3D.y_pies(r[1]))
			var b: Vector3 = Terreno3D.centro_de(r[2], Terreno3D.y_pies(r[2]))
			jugador.position = a
			maqueta._jugador.position = a
			maqueta._camara_salto = true
			await avanzar(30)
			var total: int = int(ceil(a.distance_to(b) / velocidad * 30.0))
			var antes: float = -1.0
			for f in total + 1:
				var q: Vector3 = a.lerp(b, float(f) / total)
				jugador.position = q
				maqueta._jugador.position = q
				if romper:
					maqueta.anti_pared = true
				await process_frame
				var cam: Vector3 = root.get_camera_3d().global_position
				var dist: float = cam.distance_to(q)
				if antes >= 0.0 and absf(dist - antes) > salto:
					salto = absf(dist - antes)
					donde = "%s giro %d" % [r[0], int(giro)]
				antes = dist
				fotogramas += 1
				if f % 3 == 0 and _roca_encima(rocas, cam) != &"":
					bajo_roca.append([r[0], int(giro), _roca_encima(rocas, cam)])

	# Y con cualquier giro: en puntos de las rutas y en todas las salas (los muros de lado no bajan y el anti-pared está apagado).
	var puntos: Array = []
	for r in rutas:
		for k in 5:
			puntos.append([r[0], Terreno3D.centro_de(r[1], Terreno3D.y_pies(r[1])).lerp(Terreno3D.centro_de(r[2], Terreno3D.y_pies(r[2])), k / 4.0)])
	var salas: Array = maqueta.get_node("PiezasCueva").SALAS
	for i in salas.size():
		puntos.append(["sala_%02d" % i, Terreno3D.centro_de(salas[i][1], Terreno3D.y_pies(salas[i][1]))])
	var vistas: int = 0
	for giro in range(0, 360, 30):
		maqueta._giro_cam = float(giro)
		for x in puntos:
			jugador.position = x[1]
			maqueta._jugador.position = x[1]
			if romper:
				maqueta.anti_pared = true
			maqueta._camara_salto = true
			await process_frame
			await process_frame
			vistas += 1
			var nombre: StringName = _roca_encima(rocas, root.get_camera_3d().global_position)
			if nombre != &"":
				bajo_roca.append([x[0], giro, nombre])
	maqueta._giro_cam = 0.0
	maqueta.anti_pared = false
	_ok("andando, la cámara no salta cerca y lejos", fotogramas > 1000 and salto <= 0.3, "peor %.2f u en un fotograma (%s), %d fotogramas" % [salto, donde, fotogramas])
	_ok("la cámara nunca queda dentro ni debajo de una roca, con ningún giro", bajo_roca.is_empty() and vistas > 400, "%d de %d: %s" % [bajo_roca.size(), vistas, bajo_roca.slice(0, 4)])


## El nombre de la roca que la cámara en `cam` tiene encima (está dentro o debajo de ella); vacío si ninguna.
func _roca_encima(rocas: Array, cam: Vector3) -> StringName:
	for roca in rocas:
		var caja_: AABB = roca[2]
		if cam.x < caja_.position.x or cam.x > caja_.end.x or cam.z < caja_.position.z or cam.z > caja_.end.z or cam.y > caja_.end.y:
			continue
		var inv: Transform3D = (roca[0] as MeshInstance3D).global_transform.affine_inverse()
		if not (roca[1] as TriangleMesh).intersect_ray(inv * cam, (inv.basis * Vector3.UP).normalized()).is_empty():
			return (roca[0] as Node).name
	return &""


## Los enemigos no cuentan: ni para el plan ni para la firma de lo guardado. Un objeto fijo, sí.
func _comprobar_firma(con: Node) -> void:
	var texto: String = FileAccess.get_file_as_string(GUION.MAPA)
	var lineas: PackedStringArray = texto.split("\n")
	var sin := PackedStringArray()
	var fijo: String = ""
	var limos: int = 0
	for l in lineas:
		var t: PackedStringArray = l.trim_prefix(";").strip_edges().split(" ", false)
		var pieza: bool = l.begins_with(";") and t.size() >= 5 and t[0] == "pieza"
		if pieza and GUION.ENEMIGOS.has(t[2]):
			limos += 1
			continue
		if pieza and t[1] == "tesoro":
			fijo = l
		sin.append(l)
	var otro: Node = GUION.new()
	otro.cargar_mapa("\n".join(sin))
	otro._apuntar_antorchas(maqueta)
	otro._plan(maqueta)
	var iguales: bool = otro.puestas.size() == con.puestas.size()
	for i in mini(otro.puestas.size(), con.puestas.size()):
		var a: Dictionary = otro.puestas[i]
		var b: Dictionary = con.puestas[i]
		iguales = iguales and a.id == b.id and is_equal_approx(a.x, b.x) and is_equal_approx(a.z, b.z) and is_equal_approx(a.alto, b.alto) and is_equal_approx(a.giro, b.giro)
	_ok("sin los enemigos del mapa sale el mismo plan y la misma firma", limos >= 5 and iguales and otro.firma() == con.firma(), "%d enemigos quitados" % limos)
	var t: PackedStringArray = fijo.split(" ", false)
	t[4] = str(int(t[4]) + 1)
	otro.cargar_mapa(texto.replace(fijo, " ".join(t)))
	var movido: String = otro.firma()
	otro.cargar_mapa(texto.replace(fijo + "\n", ""))
	_ok("mover o quitar un objeto fijo cambia la firma", not fijo.is_empty() and movido != con.firma() and otro.firma() != con.firma())
	otro.free()


## Los muros que se rompen: con X vuelven a su modelo de siempre y su caja de golpe no cambia en ningún modo.
func _comprobar_rompibles_x(muros: Node) -> void:
	var cajas: Array = []
	var volvio: bool = true
	for modo in [false, true]:
		muros.poner(modo)
		var de: Array = []
		for mv in muros.muros_vestidos:
			var n: Node3D = mv[0]
			for f in n.find_children("*", "CollisionShape3D", true, false):
				de.append([(f as CollisionShape3D).global_transform, ((f as CollisionShape3D).shape as BoxShape3D).size, n.golpes])
			var cuerpo: Node3D = n._cuerpo
			var escala: float = cuerpo.scale.x
			for m in n._mats_modelo:
				var puesto: bool = m.get_shader_parameter("fuerza_contacto") != null and float(m.get_shader_parameter("fuerza_contacto")) > 0.0
				volvio = volvio and puesto == modo
			volvio = volvio and (escala > 1.05) == modo
		cajas.append(de)
	_ok("hay dos muros que se rompen vestidos", muros.muros_vestidos.size() == 2, str(muros.muros_vestidos.size()))
	_ok("con X vuelven a su tamaño y su color, y su caja de golpe es la misma", volvio and cajas[0] == cajas[1] and not cajas[0].is_empty(), "%d cajas" % cajas[0].size())


## Enteros: ningún rayo de un lado al otro pasa. Quitados: queda un paso de 1,2 u o más a la altura del cuerpo. Y miden como la roca de al lado.
func _comprobar_rompibles(muros: Node) -> void:
	var S: float = Terreno3D.casilla
	var mallas: Dictionary = {}
	for mv in muros.muros_vestidos:
		var n: Node3D = mv[0]
		var nombre: String = "muro (%d,%d)" % [n.celda.x, n.celda.y]
		var cuerpo: Node3D = n._cuerpo
		var caja_muro: AABB = muros.caja(cuerpo)
		var alto: float = caja_muro.end.y - Terreno3D.alto_suelo
		var vecinas: float = muros.alto_de_vecinas(n.celda)
		_ok(nombre + " mide como la roca de al lado (±0,15 u)", absf(alto - vecinas) <= 0.15, "%.2f, la roca %.2f" % [alto, vecinas])
		var e: Vector3 = cuerpo.scale
		_ok(nombre + " crece a escala uniforme", is_equal_approx(e.x, e.y) and is_equal_approx(e.x, e.z), str(e))
		var centro := Vector3((n.celda.x + 0.5) * S, Terreno3D.alto_suelo, (n.celda.y + 0.5) * S)
		var eje := Vector3(0, 0, 1) if muros.es_muro(n.celda + Vector2i(1, 0)) else Vector3(1, 0, 0)
		var lado := Vector3(eje.z, 0, eje.x)
		var hondo: float = absf(caja_muro.size.dot(eje))
		_ok(nombre + " no se sale de su casilla más de 0,15 u", hondo <= S + 0.3, "%.2f u de hondo, casilla %.2f" % [hondo, S])
		var roca: Array = []
		var muro: Array = []
		var todas: Array = muros.raiz.find_children("*", "MeshInstance3D", true, false)
		todas.append_array(cuerpo.find_children("*", "MeshInstance3D", true, false))
		for h in todas:
			var mi: MeshInstance3D = h
			if mi.mesh == null:
				continue
			var c: AABB = mi.global_transform * mi.mesh.get_aabb()
			if not c.intersects(AABB(centro - Vector3(S * 2.0, 0.5, S * 2.0), Vector3(S * 4.0, 5.0, S * 4.0))):
				continue
			if not mallas.has(mi.mesh):
				mallas[mi.mesh] = mi.mesh.generate_triangle_mesh()
			(muro if cuerpo.is_ancestor_of(mi) else roca).append([mi.global_transform.affine_inverse(), mallas[mi.mesh]])
		var pasan: Array = []
		var tirados: int = 0
		var libre: float = 99.0
		var alturas: Array = [0.2, 0.6, 1.0, 1.4, alto - 0.08]
		for y in alturas:
			var tramo: float = 0.0
			var mayor: float = 0.0
			var s: float = -S * 0.65
			while s <= S * 0.65:
				for giro in [0.0, 30.0, -30.0]:
					var dir: Vector3 = eje.rotated(Vector3.UP, deg_to_rad(giro))
					var medio: Vector3 = centro + lado * s + Vector3(0, y, 0)
					var a: Vector3 = medio - dir * S * 0.85
					var b: Vector3 = medio + dir * S * 0.85
					tirados += 1
					if not _toca_alguna(muro, a, b) and not _toca_alguna(roca, a, b):
						pasan.append([snappedf(s, 0.01), snappedf(y, 0.01), giro])
					if giro == 0.0 and y <= 1.4:
						tramo = tramo + 0.05 if not _toca_alguna(roca, a, b) else 0.0
						mayor = maxf(mayor, tramo)
				s += 0.05
			if y <= 1.4:
				libre = minf(libre, mayor)
		_ok(nombre + " entero: ningún rayo pasa de un lado al otro", pasan.is_empty() and tirados > 700, "%d de %d: %s" % [pasan.size(), tirados, pasan.slice(0, 6)])
		_ok(nombre + " quitado: queda un paso de 1,2 u o más", libre >= 1.2, "%.2f u" % libre)


func _toca_alguna(mallas: Array, a: Vector3, b: Vector3) -> bool:
	for m in mallas:
		var inv: Transform3D = m[0]
		if not (m[1] as TriangleMesh).intersect_segment(inv * a, inv * b).is_empty():
			return true
	return false


## Estropea a propósito: una pieza metida en el suelo y con cuerpo, otra deformada, un trozo de muro sin piezas, una que no se hunde,
## otra con un material que mira dónde está la cámara y una roca de antes con el aplastado puesto.
func _romper(muros: Node) -> void:
	for mv in muros.muros_vestidos:                  # el muro que se rompe, otra vez pequeño: se abren las rendijas
		(mv[0]._cuerpo as Node3D).scale *= 0.6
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
	# Una pared de fondo que tendría que hundirse con la cámara girada se queda entera.
	var hondas: Array = muros.puestas.filter(func(p): return float(p.atras) > 1.0)
	for m in (hondas[0].nodo as Node3D).find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).set_instance_shader_parameter("hundir_atras", 0.0)
	# Otra, con un shader que vuelve a mirar la posición de la cámara.
	var malo := Shader.new()
	malo.code = (GUION.SHADER as Shader).code.replace("void vertex() {", "void vertex() {\n\tVERTEX.y -= 0.0 * MAIN_CAM_INV_VIEW_MATRIX[3].x;")
	for m in (hondas[1].nodo as Node3D).find_children("*", "MeshInstance3D", true, false):
		var copia: ShaderMaterial = ((m as MeshInstance3D).material_override as ShaderMaterial).duplicate()
		copia.shader = malo
		(m as MeshInstance3D).material_override = copia
	# Y una roca de antes, a la vista, con su material de siempre (con el aplastado).
	for c in muros.cambios:
		var h := c[0] as GeometryInstance3D
		if h != null and h.is_visible_in_tree() and c[2] is ShaderMaterial and (c[2] as ShaderMaterial).shader.code.contains(GUION.MARCA_APLASTA):
			h.set(c[1], c[2])
			break


## El ratón gira la cámara todo el rato: de -100° a 100° ninguna pieza cambia de altura ni de claridad; de 130° a 180° las paredes de fondo y
## las del norte están hundidas.
func _comprobar_giro(muros: Node) -> void:
	var piezas: Array = []                              # [nodo, fija, hundir_atras, oscuro_fijo, y]
	for p in muros.puestas:
		for m in (p.nodo as Node3D).find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = m
			var a: Variant = mi.get_instance_shader_parameter("hundir_atras")
			var o: Variant = mi.get_instance_shader_parameter("oscuro_fijo")
			piezas.append([p, mi, a if a != null else 0.0, o if o != null else 0.0, mi.global_position.y])
	# La fórmula del shader, que es la única línea de todos los de las piezas que mira la cámara.
	var linea: String = "float atras = smoothstep(0.2, 0.65, -normalize(MAIN_CAM_INV_VIEW_MATRIX[2].xz).y) * hundir_escala;"
	var otras: Array = []
	var vistos: Dictionary = {}
	for x in piezas:
		var sh: Shader = ((x[1] as MeshInstance3D).material_override as ShaderMaterial).shader
		if not vistos.has(sh):
			vistos[sh] = true
			if not sh.code.contains(linea) or sh.code.count("MAIN_CAM_INV_VIEW_MATRIX") != 1:
				otras.append(sh.resource_path)
	var cambian: Array = []
	for grados in range(-100, 101, 10):
		var atras: float = smoothstep(0.2, 0.65, -cos(deg_to_rad(float(grados))))
		for x in piezas:
			if absf(float(x[2]) * atras) > 0.001 or atras * smoothstep(0.1, 0.9, float(x[2])) > float(x[3]) + 0.001:
				cambian.append([(x[0].nodo as Node).name, grados])
				break
	for grados in [-100.0, 50.0, 100.0, 180.0]:
		maqueta._giro_cam = fposmod(grados, 360.0)
		maqueta._camara_salto = true
		await process_frame
		await process_frame
		for x in piezas:
			if absf((x[1] as MeshInstance3D).global_position.y - float(x[4])) > 0.001:
				cambian.append([(x[0].nodo as Node).name, grados, "movida"])
				break
	maqueta._giro_cam = 0.0
	_ok("de -100° a 100° de giro ninguna pieza cambia de altura ni de claridad", otras.is_empty() and cambian.is_empty(), "shaders %s, cambian %s" % [otras, cambian.slice(0, 4)])
	var sin_hundir: Array = []
	var del_norte: int = 0
	for grados in range(130, 181, 10):
		var atras: float = smoothstep(0.2, 0.65, -cos(deg_to_rad(float(grados))))
		for x in piezas:
			var p: Dictionary = x[0]
			if muros.es_exenta(p):
				continue
			var fondo: bool = float(p.atras) > 0.05
			var norte: bool = float(p.fija) > 0.05
			del_norte += int(norte or fondo)
			if fondo and float(x[2]) * atras < float(p.atras) - 0.02:
				sin_hundir.append([(p.nodo as Node).name, grados])
			if norte and muros.caja(p.nodo).position.y > Terreno3D.alto_suelo + float(p.y) - float(p.fija) + 0.5:
				sin_hundir.append([(p.nodo as Node).name, grados, "fija"])
	_ok("con la cámara de 130° a 180° las paredes de fondo están hundidas, y las demás siguen bajas", del_norte > 1000 and sin_hundir.is_empty(), "%d, sin hundir %s" % [del_norte, sin_hundir.slice(0, 4)])


## Distancia (u) desde `q` al primer suelo en la dirección `d`, andando de 5 en 5 cm (cuenta propia, no la del juego); INF a más de 3 casillas.
func _al_suelo(muros: Node, q: Vector2, d: Vector2i) -> float:
	var S: float = Terreno3D.casilla
	var r: float = 0.0
	while r <= 3.0 * S:
		if not muros.es_muro(Vector2i(((q + Vector2(d) * r) / S).floor())):
			return r
		r += 0.05
	return INF


## Lo que queda a la vista de cada pieza: desde el lado de la cámara de salida tapa como mucho ~0,55 u; a los lados se queda en unas 2 u; las
## paredes de fondo, enteras, solo se hunden con la cámara girada. Nada se mueve según dónde esté la cámara.
func _comprobar_hundido(muros: Node) -> void:
	var altas: Array = []
	var miradas: int = 0
	var fijas: int = 0
	var fondos: int = 0
	var ajenos: Array = []
	var S: float = Terreno3D.casilla
	for p in muros.puestas:
		var nodo: Node3D = p.nodo
		var c: AABB = muros.caja(nodo)
		var tope: float = c.end.y - Terreno3D.alto_suelo
		var atras: float = 0.0
		for m in nodo.find_children("*", "MeshInstance3D", true, false):
			var mat := (m as MeshInstance3D).material_override as ShaderMaterial
			if mat == null or mat.shader != GUION.SHADER:
				ajenos.append(nodo.name)
			var v: Variant = (m as MeshInstance3D).get_instance_shader_parameter("hundir_atras")
			atras = v if v != null else 0.0
		if muros.es_exenta(p):
			continue
		fijas += int(float(p.fija) > 0.05)
		fondos += int(atras > 0.05)
		var tapa: float = 1.05 if muros.es_tabique(muros.casilla_de(p)) else 0.55
		var dist: Array = []                          # al suelo de norte, sur, este y oeste
		for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var centro := Vector2(c.get_center().x, c.get_center().z)
			if d.x != 0:
				centro -= Vector2(p.mira) * 0.5
			var lado := Vector2(absf(d.y), absf(d.x))
			var medio: float = 0.4 * (c.size.x * lado.x + c.size.z * lado.y)
			var cerca: float = _al_suelo(muros, centro, d)
			for k in [-1.0, 1.0]:
				var q: Vector2 = centro + lado * medio * k
				if muros.es_muro(Vector2i((q / S).floor())):
					cerca = minf(cerca, _al_suelo(muros, q, d))
			dist.append(cerca)
		var al_lado: float = minf(dist[2], dist[3])
		if dist[0] < INF:
			miradas += 1
			if tope > (float(dist[0]) + tapa) * 0.727 + 0.12:
				altas.append([nodo.name, "norte", snappedf(tope, 0.01), snappedf(dist[0], 0.01)])
		if al_lado < INF:
			miradas += 1
			if tope > maxf(2.11, (al_lado + tapa) * 0.727 + 0.12):
				altas.append([nodo.name, "lado", snappedf(tope, 0.01), snappedf(al_lado, 0.01)])
		if dist[1] < INF and dist[0] > 0.5 * S and al_lado > 0.5 * S and float(p.fija) <= 0.05:
			miradas += 1
			if tope - atras > (float(dist[1]) + tapa) * 0.727 + 0.12:
				altas.append([nodo.name, "sur", snappedf(tope - atras, 0.01), snappedf(dist[1], 0.01)])
	_ok("lo que queda a la vista de cada pieza no tapa más de la cuenta", miradas > 300 and fijas > 150 and fondos > 20 and altas.is_empty(), "%d miradas, %d bajadas fijas, %d paredes de fondo, altas %s" % [miradas, fijas, fondos, altas.slice(0, 5)])
	_comprobar_giro(muros)
	var usados: Array = [GUION.SHADER]
	for h in muros.raiz.find_children("*", "MeshInstance3D", true, false):
		var mat := (h as MeshInstance3D).material_override as ShaderMaterial
		if mat != null and not usados.has(mat.shader):
			usados.append(mat.shader)
	var sin_comentarios := RegEx.create_from_string("//[^\n]*")
	var posicion: Array = []
	for sh in usados:
		var codigo: String = sin_comentarios.sub((sh as Shader).code, "", true)
		for palabra in ["INV_VIEW_MATRIX[3]", "CAMERA_POSITION_WORLD", "NODE_POSITION_VIEW", "length("]:
			var en_vertex: String = codigo.substr(codigo.find("void vertex()"), codigo.find("void fragment()") - codigo.find("void vertex()"))
			if en_vertex.contains(palabra):
				posicion.append(palabra)
	_ok("las piezas nuevas usan su shader y no mueven nada según dónde esté la cámara", ajenos.is_empty() and posicion.is_empty(), "ajenos %s, usa %s" % [ajenos.slice(0, 3), posicion])
	var aplastan: Array = []
	for h in maqueta.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = h
		if not g.is_visible_in_tree():
			continue
		var mats: Array = [g.material_override, g.material_overlay]
		var mesh: Mesh = null
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
		if g.material_override == null and mesh != null:
			for i in mesh.get_surface_count():
				mats.append((g as MeshInstance3D).get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i))
		for m in mats:
			var pasada := m as Material
			while pasada != null:
				var sm := pasada as ShaderMaterial
				if sm != null and sm.shader != null and sm.shader.code.contains(GUION.MARCA_APLASTA):
					aplastan.append(String(maqueta.get_path_to(g)))
				pasada = pasada.next_pass
	_ok("con los muros nuevos no queda a la vista nada que se aplaste", aplastan.is_empty(), "%d: %s" % [aplastan.size(), aplastan.slice(0, 5)])
	var pared: Array = maqueta.find_children("ParedContinuaXiganton", "MeshInstance3D", true, false)
	var con_radial: bool = pared.size() == 1
	if con_radial:
		var mp := (pared[0] as MeshInstance3D).material_override as ShaderMaterial
		con_radial = mp != null and mp.shader == GUION.SHADER and float(mp.get_shader_parameter("radial")) == 1.0
	_ok("la pared de la arena lleva el material que baja por el giro", con_radial)
	# Para el parte: qué rocas de antes llevaban el aplastado y ahora van con la copia.
	var quitado: Dictionary = {}
	for c in muros.cambios:
		if not c[2] is ShaderMaterial:
			continue
		var viejo: ShaderMaterial = c[2]
		if viejo.shader != null and viejo.shader.code.contains(GUION.MARCA_APLASTA):
			var tex: Variant = viejo.get_shader_parameter("tex_albedo")
			var nombre: String = (tex as Texture2D).resource_path.get_file() if tex is Texture2D else "sin textura"
			quitado[nombre] = int(quitado.get(nombre, 0)) + 1
	print("APLASTADO quitado (textura: superficies): %s" % quitado)


## La roca de fondo es estática: ya nace baja (el pie de ~0,56 u aparte).
func _comprobar_roca_de_fondo(muros: Node) -> void:
	var S: float = Terreno3D.casilla
	var altos: int = 0
	var peor: float = 0.0
	for h in muros.raiz.get_children():
		if not String(h.name).begins_with("RocaDeFondo"):
			continue
		for v in (h as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var p := Vector2(v.x, v.z) / S
			var c := Vector2i(p.floor())
			var d: float = 9.0
			for z in range(c.y - 3, c.y + 4):
				for x in range(c.x - 3, c.x + 4):
					if not muros.es_muro(Vector2i(x, z)):
						d = minf(d, (p - Vector2(x + 0.5, z + 0.5)).abs().max(Vector2(0.5, 0.5)).distance_to(Vector2(0.5, 0.5)))
			var sobra: float = (v.y - Terreno3D.alto_suelo) - maxf((d * S + 0.3 + 0.55) * 0.727, 0.72)
			if sobra > 0.0:
				altos += 1
				if sobra > peor:
					print("fondo alto: casillas %s, y %.2f, d %.2f" % [p, v.y - Terreno3D.alto_suelo, d])
				peor = maxf(peor, sobra)
	_ok("la roca de fondo no tapa más de la cuenta desde ningún lado", altos == 0, "%d vértices, el peor %.2f u de más" % [altos, peor])

