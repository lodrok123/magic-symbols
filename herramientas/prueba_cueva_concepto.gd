extends "res://herramientas/prueba_cueva_terrafina.gd"
## La copia jugable del concepto de la Cueva de Terra Fina (29/12/2026), con las mismas comprobaciones que la cueva de la ruta. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cueva_concepto.gd -- <parte>
## partes: nivel (carga, piezas, suelo y paredes) · camino (se llega a cada sala) · puzles (haz, lesmas, muro) · vagoneta (su placa abre la sala del haz) y setas de los desvíos · muro (el de ruinas de las sombras) · lejos (el muro desde una casilla más atrás) · jefe (arena, tercer hueco, salida) · muerte (se vuelve a la puerta de la arena). Acaba con «FALLOS: n».
const COPIA: String = "CuevaTerrafinaConcepto01"


func _escenario() -> void:
	Partida.carpeta = CARPETA
	kit_de_pruebas = false
	avisos_permitidos = ["la cámara tendrá que acercarse al máximo", "pide muro, que aquí aún no se tiene", "tiene poco sitio para huir"]      # el muro sale del cofre del rostro; el gatopedro de la vagoneta es del concepto
	mapa_a_mano = "montado por tools/montar_cueva_concepto.py"
	Flags.nuevo()
	Estado.nuevo()
	var parte: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "nivel"
	await _cargar_nivel(COPIA)
	_ok("guarda aparte de la demo", Partida.carpeta == "user://partidas_cueva_concepto", Partida.carpeta)
	Partida.carpeta = CARPETA
	match parte:
		"nivel":
			_ok("se empieza con fuego, flecha y dos huecos", Repertoire.max_sigils_per_page == 2, str(Repertoire.max_sigils_per_page))
			await _comprobar_estatico()
			await _comparar_colision(COPIA)
		"camino":
			await _recorrer(false)
		"puzles":
			await _puzles()
		"vagoneta":
			await _vagoneta()
		"muro":
			await _muro_sombras()
		"lejos":
			await _raices_lejos()
		"macizo":
			await _macizo()
		"jefe":
			await _jefe()
		"muerte":
			await _muerte()
	await _descargar()
	_borrar_carpeta()


## Muros sin huecos (rayos de lado a lado de cada tabique y por cada cara de muro) y nada en el aire (vestido real y, como aquí falta el pack, cajas de mentira en su sitio).
func _macizo() -> void:
	var n: int = 0
	while maqueta.get_node_or_null("NucleoMuros") == null and n < 600:
		await avanzar(1)
		n += 1
	var mm: RefCounted = maqueta.get("muros_macizos")
	_ok("el núcleo de los muros está puesto", mm != null)
	if mm == null:
		return
	var S: float = Terreno3D.casilla
	var invade: int = 0
	for k in mm.mallas:
		for v: Vector3 in (mm.mallas[k] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if not mm.solido(Vector2i(floori(v.x / S), floori(v.z / S))):
				invade += 1
	_ok("la roca no invade el suelo", invade == 0, "%d vértices" % invade)
	var huecos: PackedStringArray = []
	var rayos: int = 0
	for y in mm.mapa.size():
		for x in mm.mapa[y].length():
			var c := Vector2i(x, y)
			if mm.solido(c):
				continue
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if not mm.solido(c + d):
					continue
				var cara := Vector3(d.x, 0, d.y)
				var lado := Vector3(d.y, 0, d.x)
				for u in [-0.48, -0.25, 0.0, 0.25, 0.48]:
					if absf(u) > 0.4 and not mm.solido(c + d + Vector2i(d.y, d.x) * int(signf(u))):
						continue                              # canto del muro (redondeado) junto a un paso abierto
					for h in [0.1, 0.35, 0.55]:
						var desde: Vector3 = Vector3((x + 0.5) * S, Terreno3D.alto_suelo + h, (y + 0.5) * S) + lado * u * S
						var toca: Variant = mm.rayo(desde, cara, c + d)
						rayos += 1
						if toca == null or (toca as Vector3).distance_to(desde) > S:
							huecos.append("%s hacia %s u=%.2f h=%.1f" % [c, d, u, h])
	_ok("ninguna cara de muro tiene hueco (%d rayos)" % rayos, huecos.is_empty(), "%d: %s" % [huecos.size(), ", ".join(huecos.slice(0, 6))])
	var bajos: PackedStringArray = []
	for c: Vector2i in mm._suelos:
		var cima: float = 0.0
		for j in mm.N + 1:
			for i in mm.N + 1:
				cima = maxf(cima, float(mm._base(c.x * mm.N + i, c.y * mm.N + j)[0]))
		if cima < 1.15:
			bajos.append("%s %.2f" % [c, cima])
	_ok("cada casilla de muro es más alta que la jugadora", bajos.is_empty(), "%d: %s" % [bajos.size(), ", ".join(bajos.slice(0, 6))])
	_ok("no quedan troncos ni cajas flotando en seco", maqueta.find_children("*", "Flotador3D", true, false).is_empty())
	var ojo: Array = Array(maqueta.get("anclado")).filter(func(l: String) -> bool: return l.begins_with("OJO"))
	_ok("cada antorcha de pared tiene su muro", ojo.is_empty(), str(ojo))
	_ok("las raíces cuelgan de su visera de roca", maqueta.find_children("Visera_*", "MeshInstance3D", true, false).size() == 2)
	# Cajas de mentira con el sitio del vestido, levantadas 0,3 u.
	var cajas := Node3D.new()
	root.add_child(cajas)
	var lista: Array = []
	for l in FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s_vestido.txt" % COPIA).split("\n"):
		var t: PackedStringArray = l.trim_prefix(";").strip_edges().split(" ", false)
		if t.size() < 4 or t[0] != "atrezo" or "calca" in t[1]:
			continue
		var c := Vector2i(int(t[2]), int(t[3]))
		var nd := Node3D.new()
		cajas.add_child(nd)
		var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		for k in t:
			if k.begins_with("dy="): p.y += float(k.trim_prefix("dy="))
			elif k.begins_with("dx="): p.x += float(k.trim_prefix("dx="))
			elif k.begins_with("dz="): p.z += float(k.trim_prefix("dz="))
		nd.position = p
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.6, 0.6, 0.6)
		mi.mesh = b
		mi.position.y = 0.6
		nd.add_child(mi)
		lista.append([nd, t[1], c])
	mm.anclar(cajas, lista)
	await process_frame
	var mal: PackedStringArray = []
	var sin_malla: PackedStringArray = []
	var miradas: int = 0
	var del_kit: int = 0
	for a in lista:
		if String(a[1]).begins_with("tc_"):                  # el kit del túnel sí está en el repositorio: que se vea y que apoye
			del_kit += 1
			var kit: Node3D = (load("res://arte/piezas/%s.tscn" % a[1]) as PackedScene).instantiate() as Node3D
			root.add_child(kit)
			var suya: AABB = mm.caja_de(kit)
			if suya.size == Vector3.ZERO or suya.position.y > 0.0:
				sin_malla.append(String(a[1]))
			kit.free()
		if not is_instance_valid(a[0]) or String(a[1]).begins_with("arco_") or String(a[1]).begins_with("ss_") or String(a[1]).begins_with("tc_"):
			continue                                      # las ruinas van a la altura que dice el mapa
		miradas += 1
		var caja: AABB = mm.caja_de(a[0])
		var c: Vector2i = Terreno3D.celda_de((a[0] as Node3D).global_position)
		if mm.CUELGAN.any(func(k: String) -> bool: return String(a[1]).contains(k)):
			if mm.pared_cerca((a[0] as Node3D).global_position).is_empty():
				mal.append("%s %s cuelga sin pared" % [a[1], a[2]])
		elif mm.solido(c) or caja.position.y > Terreno3D.y_pies(c) + mm.HOLGURA:
			mal.append("%s %s" % [a[1], a[2]])
	_ok("las %d piezas del vestido tocan suelo o pared" % miradas, mal.is_empty(), str(mal.slice(0, 8)))
	_ok("las %d piezas del túnel tienen malla y llegan al suelo" % del_kit, del_kit > 0 and sin_malla.is_empty(), str(sin_malla.slice(0, 8)))
	cajas.queue_free()


func _puzles() -> void:
	var raices: Callable = func(a: Vector2i, b: Vector2i) -> Array: return [Terreno3D.bloqueada(a), Terreno3D.bloqueada(b)]
	(jugador as Jugador3D).vida = 1.0e9
	# Sala del haz: con dos flechas seguidas rebrotan; el haz las prende a la vez.
	var a := Vector2i(13, 69)
	var b := Vector2i(14, 69)
	_ok("las raíces cierran la sala del haz", raices.call(a, b) == [true, true], str(raices.call(a, b)))
	Repertoire.set_active(PackedStringArray(["fuego"]), PackedStringArray(["flecha", "haz", "muro"]))
	colocar_jugador(Vector2i(16, 69))
	await avanzar(5)
	lanzar("fuego", ["flecha"], Vector3.LEFT)
	await avanzar_s(6.0)
	_ok("una flecha no las quita", raices.call(a, b) == [true, true], str(raices.call(a, b)))
	lanzar("fuego", ["linea_x"], Vector3.LEFT)
	await avanzar_s(6.0)
	_ok("el haz sí", raices.call(a, b) == [false, false], str(raices.call(a, b)))
	await _raices_de_dos()
	await _lesmas()


## Las raíces de dos con el muro de dos rayas (2 huecos): lo que falló jugando (29/12) y lo que tiene que seguir sin valer.
func _raices_de_dos() -> void:
	var a := Vector2i(23, 32)
	var b := Vector2i(24, 32)
	var ra: Array = get_nodes_in_group(Reactivo3D.GRUPO_ARDE).filter(func(n: Node) -> bool: return n is Reactivo3D and n.celda in [a, b])
	var cerrado: Callable = func() -> Array: return [Terreno3D.bloqueada(a), Terreno3D.bloqueada(b)]
	_ok("las raíces de dos cierran el paso a la arena", cerrado.call() == [true, true], str(cerrado.call()))
	colocar_jugador(Vector2i(23, 33))
	await avanzar(5)
	lanzar("fuego", ["flecha"], Vector3.FORWARD)
	await avanzar_s(1.3)
	colocar_jugador(Vector2i(24, 33))
	await avanzar(5)
	lanzar("fuego", ["flecha"], Vector3.FORWARD)
	await avanzar_s(7.0)
	_ok("dos flechas seguidas no las quitan", cerrado.call() == [true, true], str(cerrado.call()))
	# Una ya arde (de una flecha): el muro las iguala y caen las dos.
	lanzar("fuego", ["flecha"], Vector3.FORWARD)
	await avanzar_s(1.6)
	var arden: Array = ra.map(func(r: Reactivo3D) -> bool: return r.esta_ardiendo())
	_ok("arde solo una de las dos", arden.count(true) == 1, str(arden))
	lanzar("fuego", ["linea_z", "linea_z"], Vector3.FORWARD)
	await avanzar_s(6.0)
	_ok("el muro las quema aunque una ya ardiera", cerrado.call() == [false, false], str(cerrado.call()))


## Empujando la vagoneta a pie se pisa la placa y se abre la puerta de la sala del haz; y las setas de los desvíos dan luz.
func _vagoneta() -> void:
	(jugador as Jugador3D).vida = 1.0e9
	var puerta := Vector2i(24, 76)
	_ok("la sala del haz empieza cerrada", Terreno3D.bloqueada(puerta))
	colocar_jugador(Vector2i(24, 83))
	await avanzar(5)
	await mover_hacia(Vector2i(24, 80), 12.0)
	await avanzar_s(3.0)
	_ok("con la vagoneta en la placa se abre", not Terreno3D.bloqueada(puerta), str(celda_jugador()))
	colocar_jugador(Vector2i(24, 77))
	await avanzar(5)
	await mover_hacia(Vector2i(24, 74), 6.0)
	_ok("y se pasa a la sala del haz", celda_jugador().y <= 75, str(celda_jugador()))
	var setas: Array = (maqueta.get_node("Reglas").get("atrezo") as Array).filter(func(a: Array) -> bool: return a[1] == "setas_azules" and is_instance_valid(a[0]))
	_ok("están las nueve setas azules de los desvíos", setas.size() == 9, str(setas.size()))
	if not bool(maqueta.get("piloto_listo")):       # sin los packs de arte (fuera de git) el vestido del piloto no se monta: se llama a mano a lo que pone estas luces
		var pc := Node3D.new()
		maqueta.add_child(pc)
		maqueta.set("_pc_reglas", maqueta.get_node("Reglas"))
		maqueta.set("_pc", pc)
		maqueta.call("_brillo_natural")
	var luces: Array = maqueta.find_children("*", "OmniLight3D", true, false)
	var con_luz: int = setas.filter(func(a: Array) -> bool: return luces.any(func(l: OmniLight3D) -> bool: return l.visible and l.global_position.distance_to((a[0] as Node3D).global_position) < 0.8)).size()
	_ok("y todas dan luz", con_luz == 9, str(con_luz))


## El muro de ruinas de «El secreto de las sombras». El pack Stylescape está fuera de git: si no está, se comprueba el encaje con otra pieza del juego.
func _muro_sombras() -> void:
	await avanzar_s(0.5)
	var pista: SombraPista3D = maqueta.find_child("cats11_brasero_sombra", true, false) as SombraPista3D
	_ok("la pared de las sombras está", pista != null and bool(maqueta.get("_muro_sombras_puesto")))
	var guion: GDScript = maqueta.get_script()
	var caja: MeshInstance3D = pista.get_child(0) as MeshInstance3D
	if caja.visible:
		guion.vestir_muro_sombras(pista, "res://arte/piezas/muro_ruina.tscn", "")
	_ok("la caja lisa ya no se ve", not caja.visible)
	var tam: Vector3 = (caja.mesh as BoxMesh).size
	var junto := AABB()
	var n: int = 0
	for h in pista.get_children():
		if h is MeshInstance3D:
			continue
		for m in h.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = pista.global_transform.affine_inverse() * (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			junto = a if n == 0 else junto.merge(a)
			n += 1
	_ok("el muro tapa todo lo que tapaba la caja", n >= 18 and absf(junto.size.x - tam.x) < 0.05 and junto.size.y > tam.y - 0.05, "%d piezas, %s de %s" % [n, junto.size, tam])
	_ok("y no se come las sombras", junto.end.z < float(pista.get("_z_cara")), "cara %.3f, sombras %.3f" % [junto.end.z, float(pista.get("_z_cara"))])


func _raices_lejos() -> void:
	(jugador as Jugador3D).vida = 1.0e9
	Repertoire.set_active(PackedStringArray(["fuego"]), PackedStringArray(["flecha", "haz", "muro"]))
	colocar_jugador(Vector2i(24, 34))
	await avanzar(5)
	lanzar("fuego", ["linea_z", "linea_z"], Vector3.FORWARD)
	await avanzar_s(6.0)
	var libres: Array = [Terreno3D.bloqueada(Vector2i(23, 32)), Terreno3D.bloqueada(Vector2i(24, 32))]
	_ok("el muro las quema también desde una casilla más atrás", libres == [false, false], str(libres))


## La galería de las lesmas: esperan en fila dentro del pasillo, un haz atraviesa la fila y al caer las tres se abre la reja del cofre.
func _lesmas() -> void:
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var fila: Array = ["lesma_1", "lesma_2", "lesma_3"].map(func(id: String) -> Node: return pz.nodo(id))
	_ok("hay tres lesmas", fila.all(func(e: Node) -> bool: return e is Combate3D))
	colocar_jugador(Vector2i(10, 61))
	await avanzar_s(4.0)
	var donde: Array = fila.map(func(e: Combate3D) -> Vector2i: return Terreno3D.celda_de(e.global_position))
	_ok("desde el cruce no salen a buscarla", donde.all(func(c: Vector2i) -> bool: return c.x == 6 and c.y < 60), str(donde))
	await mover_hacia(Vector2i(6, 61), 6.0)
	var max_golpe: int = 0
	var lanzados: int = 0
	for i in range(14):
		var vivas: Array = fila.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.muerto)
		if vivas.is_empty():
			break
		var vidas: Array = vivas.map(func(e: Combate3D) -> float: return e.health)
		colocar_jugador(Vector2i(6, 60))
		lanzar("fuego", ["linea_x"], Vector3.FORWARD)
		lanzados += 1
		await avanzar_s(0.6)
		var n: int = 0
		for k in range(vivas.size()):
			if not is_instance_valid(vivas[k]) or vivas[k].muerto or vivas[k].health < vidas[k]:
				n += 1
		max_golpe = maxi(max_golpe, n)
		await avanzar_s(1.4)
	_ok("un solo haz da a las tres a la vez", max_golpe == 3, "%d a la vez, %d haces en total" % [max_golpe, lanzados])
	await avanzar_s(3.0)
	_ok("al caer las tres se abre la reja del cofre", not Terreno3D.bloqueada(Vector2i(6, 53)))
	_ok("y la puerta de la galería", not Terreno3D.bloqueada(Vector2i(8, 61)))


func _jefe() -> void:
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var jefe: Combate3D = pz.nodo("jefe1") as Combate3D
	_ok("el Xigantón de verdad está en la arena", jefe != null and jefe.get("_jefe_elem") != null)
	_ok("sin cofre", pz.nodo("jefe1_cofre") == null)
	var puerta: Node = pz.nodo("jefe1_puerta")
	_ok("la salida empieza cerrada", puerta != null and not bool(puerta.get("abierta")) and Terreno3D.bloqueada(Vector2i(15, 20)))
	(jugador as Jugador3D).vida = 1.0e9
	colocar_jugador(Vector2i(23, 26))
	await avanzar(5)
	await mover_hacia(Vector2i(19, 26), 8.0)
	await avanzar_s(4.0)
	_ok("al entrar se cierra la boca con enredaderas", Terreno3D.bloqueada(Vector2i(21, 25)) and Terreno3D.bloqueada(Vector2i(21, 26)), str(celda_jugador()))
	await avanzar_s(12.0)
	_ok("tras la presentación el jefe pelea", not bool(jefe.get("quieto")))
	var antes: int = Repertoire.max_sigils_per_page
	jefe.receive_damage(1.0e9)
	await avanzar_s(7.0)
	_ok("al caer se abre la salida", bool(puerta.get("abierta")) and not Terreno3D.bloqueada(Vector2i(15, 20)))
	_ok("y se pasa de 2 a 3 glifos por página", antes == 2 and Repertoire.max_sigils_per_page == 3, "%d -> %d" % [antes, Repertoire.max_sigils_per_page])


func _muerte() -> void:
	var jg: Jugador3D = jugador as Jugador3D
	jg.vida = 1.0e9
	colocar_jugador(Vector2i(23, 26))
	await avanzar(5)
	await mover_hacia(Vector2i(19, 26), 8.0)
	await avanzar_s(16.0)
	jg.set("_t_inv", 0.0)
	jg.vida = 1.0
	jg.recibir_dano(100000)
	for i in 24:
		await avanzar_s(0.5)
		if not jg.muerto:
			break
	await avanzar_s(3.0)
	_ok("al morir ante el jefe se vuelve a la puerta de la arena", not jg.muerto and celda_jugador().distance_to(Vector2i(23, 26)) < 3.0, str(celda_jugador()))
