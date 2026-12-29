extends "res://herramientas/escenario_base.gd"
## PRUEBA de las piedras del hondero (jugador/piedras_hondero_3d.gd y objetos/piedra_honda_3d.gd): las del zurrón, la de la mano, la que vuela y cómo queda en el suelo.
##   godot --headless --path . --script res://herramientas/prueba_piedra_honda.gd
## Primero sin mundo (como el laboratorio) y al final en la Sala del Empuje, contra el muro de (16, 5).

const Piedras = preload("res://jugador/piedras_hondero_3d.gd")
const Vuelo = preload("res://objetos/piedra_honda_3d.gd")
const DT: float = 1.0 / 60.0
const CARGADA: float = 0.94          ## s de DisparoHonda con la piedra en la honda
const FUERA: float = 2.5             ## s ya sin piedra

var _sitio: Node3D = null            ## de donde cuelgan las piedras sin mundo


func _cargar(id: String, donde: Vector3 = Vector3.ZERO) -> Pj3D:
	var pj := Pj3D.new()
	root.add_child(pj)
	pj.position = donde
	_ok("%s carga" % id, pj.cargar(id))
	pj.set_alto(0.85)
	if pj.arbol() != null:
		pj.arbol().active = false
	return pj


func _frames(n: int = 3) -> void:
	for i in n:
		await process_frame


## Deja al personaje quieto en el instante `t` del clip.
func _poner(pj: Pj3D, rol: String, t: float) -> void:
	var ap: AnimationPlayer = pj._ap
	ap.active = true
	ap.play(pj.clip_de(rol))
	ap.seek(t, true)
	ap.pause()
	await _frames()


func _a_la_vista(p: Node) -> Array:
	var r: Array = []
	for i in 3:
		if (p.en_zurron[i] as MeshInstance3D).visible:
			r.append(i)
	return r


func _variante_de(m: Mesh) -> int:
	return Piedras.mallas().find(m)


## El vértice más bajo de la piedra, en el mundo.
func _suelo_de(v: Node3D) -> float:
	var y: float = INF
	var t: Transform3D = v.cuerpo.global_transform
	for p in (v.malla as Mesh).get_faces():
		y = minf(y, (t * p).y)
	return y


## Lleva la piedra hasta el final a pasos fijos y apunta lo que ha visto.
func _seguir(v: Node3D) -> Dictionary:
	v.set_process(false)
	var r: Dictionary = {"toca": Vector3.INF, "fin": false, "hundido": INF, "alto": -INF, "reposo": INF, "donde": Vector3.INF, "celdas": [], "t": 0.0}
	v.toca.connect(func(p: Vector3) -> void: r["toca"] = p)
	v.fin.connect(func() -> void: r["fin"] = true)
	while not bool(r["fin"]) and float(r["t"]) < 8.0:
		v.avanzar(DT)
		r["t"] = float(r["t"]) + DT
		r["alto"] = maxf(float(r["alto"]), v.global_position.y)
		if Terreno3D.fuente != null:
			var c: Vector2i = Terreno3D.celda_de(v.global_position)
			if not (r["celdas"] as Array).has(c):
				(r["celdas"] as Array).append(c)
		if (r["toca"] as Vector3) != Vector3.INF and v.fase < Vuelo.HUNDE and v.fase != Vuelo.CAE:
			r["hundido"] = minf(float(r["hundido"]), _suelo_de(v))
		if v.fase == Vuelo.QUIETA:
			r["reposo"] = _suelo_de(v)
			r["donde"] = v.global_position
	await _frames()
	r["libre"] = not is_instance_valid(v)
	return r


func _escenario() -> void:
	_sitio = Node3D.new()
	root.add_child(_sitio)
	await _zurron_y_mano()
	await _vuelo()
	await _dos_y_otro()
	await _laboratorio()
	await _muro()


func _zurron_y_mano() -> void:
	var pj: Pj3D = _cargar("goblin_hondero")
	var p: Node = Piedras.de(pj)
	_ok("1 el hondero lleva sus piedras", p != null and Piedras.mallas().size() == 3)
	var sk: Skeleton3D = p.sk
	var vieja := sk.get_parent().find_child("PiedraHonda", true, false) as MeshInstance3D
	_ok("1 la piedra fija del GLB va oculta", not vieja.visible)

	# En reposo, las tres donde dice la lámina (coordenadas de Blender → x, z, −y).
	pj._ap.active = false
	sk.reset_bone_poses()
	sk.set_bone_pose_scale(sk.find_bone("honda_piedra"), Vector3.ONE * 0.001)
	await _frames()
	var peor: float = 0.0
	for i in 3:
		var b: Vector3 = Piedras.ZURRON[i][0]
		peor = maxf(peor, (p.en_zurron[i] as Node3D).global_position.distance_to(vieja.global_transform * Vector3(b.x, b.z, -b.y)))
	_ok("2 en reposo las tres están en su sitio del zurrón", peor < 0.005 and _a_la_vista(p) == [0, 1, 2], "desvío %.4f u · a la vista %s" % [peor, _a_la_vista(p)])
	var h: int = sk.find_bone("honda_piedra")
	var centro: Vector3 = sk.global_transform * (sk.get_bone_global_rest(h) * p.en_mano.position)
	var centro_viejo: Vector3 = vieja.global_transform * vieja.get_aabb().get_center()
	_ok("2 la de la mano cae donde la malla del GLB", centro.distance_to(centro_viejo) < 0.005, "%.4f u" % centro.distance_to(centro_viejo))
	var largo: Vector3 = (sk.get_bone_global_rest(h).basis.inverse() * (sk.get_bone_global_rest(h).basis * p.en_mano.transform.basis.x)).normalized()
	_ok("2 con el largo en la Y del hueso", absf(largo.y) > 0.99, str(largo))

	await _poner(pj, "idle", 0.1)
	_ok("3 quieto: tres en el zurrón y la mano vacía", _a_la_vista(p) == [0, 1, 2] and p.en_mano.global_transform.basis.get_scale().x < 0.01)
	var salidas: Array = []
	for ataque in 4:
		await _poner(pj, "attack", 0.2)
		await _poner(pj, "attack", CARGADA)
		var v: int = _variante_de(p.en_mano.mesh)
		var quedan: Array = _a_la_vista(p)
		salidas.append(v)
		_ok("4 ataque %d: una en la mano (%d) y en el zurrón las otras dos %s" % [ataque + 1, v, quedan],
			p.en_mano.global_transform.basis.get_scale().x > 0.3 and quedan.size() == 2 and not quedan.has(v))
		await _poner(pj, "attack", FUERA)
		_ok("4 ataque %d: tras el tiro quedan dos" % (ataque + 1), _a_la_vista(p).size() == 2 and p.en_mano.global_transform.basis.get_scale().x < 0.01)
	_ok("5 tres ataques seguidos usan las tres distintas, y vuelta a empezar", salidas == [0, 1, 2, 0], str(salidas))
	pj.queue_free()
	await _frames()


func _vuelo() -> void:
	var pj: Pj3D = _cargar("goblin_hondero")
	var p: Node = Piedras.de(pj)
	await _poner(pj, "idle", 0.1)
	var golpe: float = pj.momento_golpe("attack") * pj._ap.get_animation(pj.clip_de("attack")).length
	await _poner(pj, "attack", golpe - 0.02)
	var mano: Vector3 = p.en_mano.global_position
	var malla: Mesh = p.en_mano.mesh
	var hasta := Vector3(0.0, 0.0, 3.5)
	var v: Node3D = p.soltar(_sitio, hasta)
	_ok("6 vuela la misma que iba en la mano", v.malla == malla and v.cuerpo.mesh == malla)
	_ok("6 y sale de donde estaba", v.global_position.distance_to(mano) < 0.02, "%.4f u" % v.global_position.distance_to(mano))
	var desde_y: float = v.global_position.y
	var r: Dictionary = await _seguir(v)
	var toca: Vector3 = r["toca"]
	_ok("7 llega a donde se apunta", toca.distance_to(hasta) < 0.1, "%.4f u" % toca.distance_to(hasta))
	_ok("7 en arco", float(r["alto"]) > desde_y + 0.15, "sube %.3f u" % (float(r["alto"]) - desde_y))
	_ok("8 queda apoyada en el suelo", absf(float(r["reposo"])) < 0.005, "vértice más bajo en y=%.4f" % float(r["reposo"]))
	_ok("8 ni el bote ni la rodada la hunden", float(r["hundido"]) > -0.005, "y mínima %.4f" % float(r["hundido"]))
	var donde: Vector3 = r["donde"]
	_ok("8 rueda un poco por delante", donde.z - hasta.z > 0.3 and donde.z - hasta.z < 0.75, "%.2f u más allá" % (donde.z - hasta.z))
	_ok("9 se hunde y se libera", bool(r["fin"]) and bool(r["libre"]), "a los %.2f s" % float(r["t"]))
	pj.queue_free()
	await _frames()


func _dos_y_otro() -> void:
	var a: Pj3D = _cargar("goblin_hondero")
	var b: Pj3D = _cargar("goblin_hondero", Vector3(2.0, 0.0, 0.0))
	var pa: Node = Piedras.de(a)
	var pb: Node = Piedras.de(b)
	await _poner(a, "idle", 0.1)
	await _poner(b, "idle", 0.1)
	await _poner(a, "attack", CARGADA)
	_ok("10 dos honderos: sacar en uno no toca al otro", pa != pb and pa.variante == 0 and pb.variante == -1 and _a_la_vista(pb) == [0, 1, 2])
	await _poner(a, "idle", 0.1)
	await _poner(a, "attack", CARGADA)
	await _poner(b, "attack", CARGADA)
	_ok("10 y cada uno lleva su cuenta", pa.variante == 1 and pb.variante == 0 and _a_la_vista(pa) == [0, 2] and _a_la_vista(pb) == [1, 2])
	var otro: Pj3D = _cargar("goblin_archer_chibi", Vector3(4.0, 0.0, 0.0))
	await _frames()
	_ok("11 el arquero no gana nada", Piedras.de(otro) == null and otro.find_children("Zurron*", "", true, false).is_empty())
	for n in [a, b, otro]:
		n.queue_free()
	await _frames()


## El laboratorio tira una piedra cada vez que el ataque pasa por el golpe, también al dar la vuelta el bucle; en pausa, ninguna.
func _laboratorio() -> void:
	var lab: Node = (load("res://laboratorios/LabHumanoide3D.tscn") as PackedScene).instantiate()
	root.add_child(lab)
	await _frames()
	lab.call("_elegir_personaje", "goblin_hondero")
	lab.call("_elegir_clip", "DisparoHonda")
	var tiradas: Array = []
	lab.child_entered_tree.connect(func(n: Node) -> void:
		if String(n.name).begins_with("PiedraHondaVuelo"):
			tiradas.append(Piedras.mallas().find(n.get("malla"))))
	var t0: int = 0
	while tiradas.size() < 3 and t0 < 450:
		t0 += 1
		await process_frame
	_ok("13 el laboratorio tira en cada vuelta, con la piedra siguiente", tiradas == [0, 1, 2], "%s en %d fotogramas" % [tiradas, t0])
	(lab.get("_chk_pausa") as CheckBox).button_pressed = true
	var hay: int = tiradas.size()
	for v in [0.6, 0.8, 0.6, 0.8]:
		(lab.get("_sl_tiempo") as HSlider).value = v
		await _frames()
	_ok("13 arrastrando el fotograma en pausa no tira", tiradas.size() == hay)
	lab.queue_free()
	await _frames()


func _muro() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaSalaEmpuje.tscn", true)
	if lanzador == null:
		return
	var muro := Vector2i(16, 5)
	for caso in [["contra el muro", Vector2i(13, 5), Vector2i(17, 5), Vector2i(15, 5)], ["sin nada en medio", Vector2i(10, 5), Vector2i(14, 5), Vector2i(14, 5)]]:
		var a: Vector2i = caso[1]
		var z: Vector2i = caso[2]
		var hasta: Vector3 = Terreno3D.centro_de(z, Terreno3D.y_pies(z))
		var v: Node3D = Vuelo.lanzar(maqueta as Node3D, Terreno3D.centro_de(a, Terreno3D.y_pies(a)) + Vector3(0.0, 0.8, 0.0), hasta, Piedras.mallas()[0], null, 0.7)
		var r: Dictionary = await _seguir(v)
		var toca: Vector3 = r["toca"]
		var fin: Vector2i = Terreno3D.celda_de(r["donde"])
		if z == Vector2i(17, 5):
			_ok("12 %s: no lo atraviesa y cae delante" % caso[0], not (r["celdas"] as Array).has(muro) and not (r["celdas"] as Array).has(z) and fin == caso[3], "casillas %s · queda en %s" % [r["celdas"], fin])
		else:
			_ok("12 %s: llega" % caso[0], Vector2(toca.x - hasta.x, toca.z - hasta.z).length() < 0.1, "casillas %s · queda en %s" % [r["celdas"], fin])
		var suelo: float = float(r["reposo"]) - Terreno3D.y_pies(fin)
		_ok("12 %s: apoyada en el suelo del nivel" % caso[0], absf(suelo) < 0.005, "%.4f" % suelo)
