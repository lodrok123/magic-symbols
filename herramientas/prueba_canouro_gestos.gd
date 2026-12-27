extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · Los tres gestos nuevos del Canouro (C34 mordisco, C35 galope cojo, C36 apunta cojo) y su enganche al combate. Sin ventana:
##   tools\Godot_v4.7.2-stable_win64.exe --headless --fixed-fps 30 --path . --log-file <ruta absoluta>.log --script res://herramientas/prueba_canouro_gestos.gd
## Las «puntas» se miden sobre la PLANTA VISIBLE de cada pata (vértices de la piel), no sobre el hueso «FF»: en la mano derecha el hueso queda
## 0,4 u por detrás de la mano que se ve. Unidades de REFERENCIA: las del jefe a ×1,7 (docs/conceptos/canouro_combate/hoy/clips.txt), que es
## con lo que se hicieron los gestos. Los clips se miden a ese tamaño (los umbrales en u no cambian); la sala, al tamaño real del combate.

const Guion = preload("res://escenas/canouro_encuentro.gd")
const Pulido = preload("res://presentacion/canouro_pulido.gd")
const LIB = preload("res://presentacion/canouro_acciones.res")
const CUERPO = preload("res://presentacion/canouro_mandibula.res")
const PATAS := {"mano.L": "FrontLowerLeg.L", "mano.R": "FrontLowerLeg.R", "pie.L": "BackLowerLeg.L", "pie.R": "BackLowerLeg.R"}

var actor: Node3D
var sk: Skeleton3D
var ap: AnimationPlayer
var morro := Vector3.ZERO                ## en el espacio de la malla
var plantas := {}                        ## pata → {bind, centro, talon, dedos, piel}


func _nombre(id: String) -> String:
	for n in LIB.get_animation_list():
		if String(n).begins_with(id):
			return n
	return ""


func _poner(clip: String, t: float) -> void:
	var n := _nombre(clip)
	sk.reset_bone_poses()
	ap.stop(true)
	ap.play(n)
	ap.seek(minf(t, ap.get_animation(n).length - 0.00001), true)


func _del_bind(b: int, p: Vector3) -> Vector3:
	var skin: Skin = CUERPO.get_meta("enlace")
	var i := sk.find_bone(skin.get_bind_name(b)) if String(skin.get_bind_name(b)) != "" else skin.get_bind_bone(b)
	return sk.global_transform * sk.get_bone_global_pose(i) * skin.get_bind_pose(b) * p


func _punto(pata: String, cual: String) -> Vector3:
	return _del_bind(plantas[pata].bind, plantas[pata][cual])


## Altura del vértice más bajo de la planta.
func _suela(pata: String) -> float:
	var skin: Skin = CUERPO.get_meta("enlace")
	var b: int = plantas[pata].bind
	var i := sk.find_bone(PATAS[pata])
	var m: Transform3D = sk.global_transform * sk.get_bone_global_pose(i) * skin.get_bind_pose(b)
	var bajo := INF
	for v: Vector3 in plantas[pata].piel:
		bajo = minf(bajo, (m * v).y)
	return bajo


func _morro() -> Vector3:
	var skin: Skin = CUERPO.get_meta("enlace")
	var cabeza := sk.find_bone("Head")
	for b in skin.get_bind_count():
		if String(skin.get_bind_name(b)) == "Head" or (String(skin.get_bind_name(b)) == "" and skin.get_bind_bone(b) == cabeza):
			return _del_bind(b, morro)
	return Vector3.ZERO


func _boca() -> float:
	var i := sk.find_bone("Jaw")
	return rad_to_deg(sk.get_bone_rest(i).basis.get_rotation_quaternion().angle_to(sk.get_bone_pose_rotation(i).normalized()))


## La planta visible: vértices del hueso de abajo que en reposo están pegados al suelo.
func _medir_plantas() -> void:
	var skin: Skin = CUERPO.get_meta("enlace")
	var s: Array = CUERPO.surface_get_arrays(0)
	var v: PackedVector3Array = s[Mesh.ARRAY_VERTEX]
	var bo: PackedInt32Array = s[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = s[Mesh.ARRAY_WEIGHTS]
	var n := bo.size() / v.size()
	for x: Vector3 in v:
		if x.z > morro.z or morro == Vector3.ZERO:
			morro = x
	for pata: String in PATAS:
		var i := sk.find_bone(PATAS[pata])
		var bind := -1
		for b in skin.get_bind_count():
			if String(skin.get_bind_name(b)) == PATAS[pata] or (String(skin.get_bind_name(b)) == "" and skin.get_bind_bone(b) == i):
				bind = b
		var m: Transform3D = sk.global_transform * sk.get_bone_global_rest(i) * skin.get_bind_pose(bind)
		var piel := PackedVector3Array()
		var mundo: Array[Vector3] = []
		for k in v.size():
			for j in n:
				if bo[k * n + j] == bind and w[k * n + j] > 0.5:
					var p := m * v[k]
					if p.y < 0.14:
						piel.append(v[k])
						mundo.append(p)
		var suelo := INF
		for p in mundo:
			suelo = minf(suelo, p.y)
		var cx := 0.0
		var zs: Array[float] = []
		for p in mundo:
			if p.y < suelo + 0.05:
				cx += p.x
				zs.append(p.z)
		cx /= zs.size()
		zs.sort()
		var z0: float = zs[zs.size() / 20]
		var z1: float = zs[zs.size() * 19 / 20]
		var inv := m.affine_inverse()
		plantas[pata] = {"bind": bind, "piel": piel, "centro": inv * Vector3(cx, suelo, (z0 + z1) * 0.5), "talon": inv * Vector3(cx, suelo, z0),
			"dedos": inv * Vector3(cx, suelo, z1), "suelo": suelo}


func _pistas(clip: String) -> Dictionary:
	var a := LIB.get_animation(_nombre(clip))
	var r := {}
	for p in a.get_track_count():
		r["%s|%d" % [String(a.track_get_path(p).get_concatenated_subnames()), a.track_get_type(p)]] = true
	return r


## Las pistas del clip: las de sus análogos (todas) más exactamente las `extra`.
func _comprobar_pistas(clip: String, analogos: Array, extra: Array) -> void:
	var mias := _pistas(clip)
	var suyas := {}
	for a: String in analogos:
		suyas.merge(_pistas(a))
	var faltan := suyas.keys().filter(func(k: String) -> bool: return not mias.has(k))
	var sobran := mias.keys().filter(func(k: String) -> bool: return not suyas.has(k))
	sobran.sort()
	var esperadas := extra.duplicate()
	esperadas.sort()
	_ok("A %s tiene las pistas de %s%s" % [clip, " + ".join(PackedStringArray(analogos)), (" y %d más" % extra.size()) if extra.size() > 0 else ""],
		faltan.is_empty() and sobran == esperadas, "faltan %s · de más %s" % [faltan, sobran])


func _clips() -> void:
	for id: String in ["C34", "C35", "C36"]:
		_ok("A existe %s" % id, _nombre(id) != "")
	var giro := Animation.TYPE_ROTATION_3D
	var sitio := Animation.TYPE_POSITION_3D
	var extra34: Array = []
	for n: String in ["BackUpperLeg.L", "BackLeg.R", "BackUpperLeg.R", "BackLowerLeg.R"]:
		extra34.append("%s|%d" % [n, giro])
	for n: String in ["Torso", "Torso2", "Ear1.L", "Ear1.R"]:
		extra34.append("%s|%d" % [n, sitio])
	_comprobar_pistas("C34", ["C01", "C03"], extra34)
	# 27/12/2026: el bandazo lateral mueve pecho y orejas, huesos que C10 y C19 no animan de posición
	var pecho: Array = []
	for n: String in ["Torso", "Torso2", "Ear1.L", "Ear1.R"]:
		pecho.append("%s|%d" % [n, sitio])
	_comprobar_pistas("C35", ["C10"], pecho)
	_comprobar_pistas("C36", ["C19"], pecho + ["Neck3|%d" % giro])
	var c34 := LIB.get_animation(_nombre("C34"))
	var c35 := LIB.get_animation(_nombre("C35"))
	var c36 := LIB.get_animation(_nombre("C36"))
	_ok("A duraciones y bucles", is_equal_approx(c34.length, 1.0) and c34.loop_mode == Animation.LOOP_NONE
		and is_equal_approx(c35.length, LIB.get_animation(_nombre("C10")).length) and c35.loop_mode == LIB.get_animation(_nombre("C10")).loop_mode
		and is_equal_approx(c36.length, LIB.get_animation(_nombre("C19")).length) and c36.loop_mode == LIB.get_animation(_nombre("C19")).loop_mode)


func _mordisco() -> void:
	_poner("C01", 0.0)
	var base := {}
	var guardia: Array[Transform3D] = []
	for pata: String in PATAS:
		base[pata] = {"talon": _punto(pata, "talon"), "dedos": _punto(pata, "dedos"), "centro": _punto(pata, "centro"), "suela": _suela(pata)}
	for i in sk.get_bone_count():
		guardia.append(sk.get_bone_global_pose(i))
	var morro0 := _morro()
	var deriva := {}
	var centro := {}
	var hundido := {}
	var boca_antes := 0.0
	var boca_golpe := 0.0
	var avance := 0.0
	var alto_golpe := INF
	for k in 121:                                    # cada cuarto de fotograma
		var t := k / 120.0
		_poner("C34", t)
		for pata: String in PATAS:
			# clavada = el borde sobre el que rueda (talón o dedos) no se mueve
			var d := minf(_punto(pata, "talon").distance_to(base[pata].talon), _punto(pata, "dedos").distance_to(base[pata].dedos))
			deriva[pata] = maxf(deriva.get(pata, 0.0), d)
			centro[pata] = maxf(centro.get(pata, 0.0), _punto(pata, "centro").distance_to(base[pata].centro))
			hundido[pata] = minf(hundido.get(pata, 0.0), _suela(pata) - base[pata].suela)
		if t < 0.50:
			boca_antes = maxf(boca_antes, _boca())
		if t >= 0.53 - 0.001 and t <= 0.56:
			boca_golpe = maxf(boca_golpe, _boca())
		if t >= 0.43 and t <= 0.75:
			avance = maxf(avance, _morro().z - morro0.z)
			alto_golpe = minf(alto_golpe, _morro().y)
	for pata: String in PATAS:
		_ok("B mordisco: %s clavada (deriva < 0,02 u)" % pata, deriva[pata] < 0.02, "apoyo %.3f u · centro de la planta %.3f u" % [deriva[pata], centro[pata]])
		_ok("B mordisco: %s no se hunde (< 0,02 u)" % pata, hundido[pata] > -0.02, "%.3f u" % hundido[pata])
	_ok("B mordisco: boca ≥ 35° antes del golpe", boca_antes >= 35.0, "%.1f°" % boca_antes)
	_ok("B mordisco: cerrada (≤ 3°) de 0,53 a 0,56", boca_golpe <= 3.0, "%.1f°" % boca_golpe)
	_ok("B mordisco: el morro avanza ≥ 0,4 u", avance >= 0.4, "%.3f u, baja a %.2f u del suelo" % [avance, alto_golpe])
	for t: float in [0.0, 1.0]:
		_poner("C34", t)
		var mm := 0.0
		for i in sk.get_bone_count():
			mm = maxf(mm, sk.global_basis.get_scale().x * sk.get_bone_global_pose(i).origin.distance_to(guardia[i].origin))
		_ok("B mordisco: en %.0f s está en guardia" % t, mm < 0.01, "%.4f u" % mm)


## Posiciones de las plantas (centro y suela) en `n` + 1 instantes del clip.
func _recorrido(clip: String, n: int) -> Array:
	var largo := LIB.get_animation(_nombre(clip)).length
	var r := []
	for k in n + 1:
		_poner(clip, largo * k / n)
		var f := {}
		for pata: String in PATAS:
			f[pata] = _punto(pata, "centro")
		f.suela = _suela("mano.R")
		f.suela_i = _suela("mano.L")
		f.pecho = sk.to_global(sk.get_bone_global_pose(sk.find_bone("Torso2")).origin)
		f.cabeza = sk.to_global(sk.get_bone_global_pose(sk.find_bone("Head")).origin)
		r.append(f)
	return r


func _galope() -> void:
	var largo := LIB.get_animation(_nombre("C35")).length
	var n := roundi(largo * 30.0)
	var a := _recorrido("C10", n * 4)
	var b := _recorrido("C35", n * 4)
	var salto := 0.0
	for pata: String in PATAS:
		salto = maxf(salto, (b[0][pata] as Vector3).distance_to(b[n * 4][pata]))
	salto = maxf(salto, (b[0].cabeza as Vector3).distance_to(b[n * 4].cabeza))
	_ok("C galope: el bucle cierra", salto < 0.005, "%.4f u" % salto)
	# 27/12/2026, segunda pasada: la cojera tiene que LEERSE. La mano mala no toca nunca; el bandazo es lateral.
	var suelo: float = plantas["mano.R"].suelo
	var bajo := INF
	for k in n * 4:
		bajo = minf(bajo, b[k].suela - suelo)
	_ok("C galope: la mano derecha no toca nunca el suelo (≥ 0,30 u)", bajo >= 0.30, "mínimo %.3f u" % bajo)
	var lado := 0.0
	for k in n * 4:
		lado = maxf(lado, b[k].pecho.x - a[k].pecho.x)          # x+ = su izquierda
	_ok("C galope: el pecho se va a la izquierda ≥ 0,25 u respecto a C10", lado >= 0.25 and lado <= 0.45, "%.3f u" % lado)
	for pata: String in ["pie.L", "pie.R"]:
		var d := 0.0
		for k in n * 4 + 1:
			d = maxf(d, (a[k][pata] as Vector3).distance_to(b[k][pata]))
		_ok("C galope: %s como en C10 (< 0,02 u)" % pata, d < 0.02, "%.4f u" % d)
	# la buena: la trayectoria de C10 (recortada donde el pecho ido la dejaría estirada) y más tiempo en el suelo
	var fino := _recorrido("C10", n * 16)
	var fuera := 0.0
	var suelo_i: float = plantas["mano.L"].suelo
	var apoyo_a := 0
	var apoyo_b := 0
	for k in n * 4:
		var cerca := INF
		for f: Dictionary in fino:
			cerca = minf(cerca, (f["mano.L"] as Vector3).distance_to(b[k]["mano.L"]))
		fuera = maxf(fuera, cerca)
		if a[k].suela_i - suelo_i < 0.03:
			apoyo_a += 1
		if b[k].suela_i - suelo_i < 0.03:
			apoyo_b += 1
	_ok("C galope: mano.L sigue la trayectoria de C10 (< 0,05 u)", fuera < 0.05, "%.4f u" % fuera)
	_ok("C galope: mano.L aguanta más en el suelo que en C10", apoyo_b > apoyo_a, "%.0f %% del ciclo (C10: %.0f %%)" % [100.0 * apoyo_b / (n * 4), 100.0 * apoyo_a / (n * 4)])
	var baja := 0.0
	var sube := 0.0
	for k in n * 4:
		var d: float = b[k].cabeza.y - a[k].cabeza.y
		baja = minf(baja, d)
		sube = maxf(sube, d)
	_ok("C galope: la cabeza cae ~0,25 u de más", baja < -0.20 and baja > -0.50, "cae %.3f u · sube %.3f u respecto a C10" % [-baja, sube])


func _apunta() -> void:
	var largo := LIB.get_animation(_nombre("C36")).length
	var n := roundi(largo * 30.0) * 4
	var a := _recorrido("C19", n)
	var b := _recorrido("C36", n)
	for pata: String in ["mano.L", "pie.L", "pie.R"]:
		var d := 0.0
		for k in n + 1:
			d = maxf(d, (a[k][pata] as Vector3).distance_to(b[k][pata]))
		_ok("D apunta: %s clavada donde en C19 (< 0,02 u)" % pata, d < 0.02, "%.4f u" % d)
	var suelo: float = plantas["mano.R"].suelo
	var alto := 0.0
	var toca := INF
	var fuera := 0
	for k in n + 1:
		var h: float = b[k].suela - suelo
		alto = maxf(alto, h)
		var u := float(k) / n
		if u >= 0.38 and u <= 0.45:
			toca = minf(toca, h)
		elif (u <= 0.20 or u >= 0.55) and (h < 0.60 or h > 0.90):
			fuera += 1
	_ok("D apunta: la mano derecha va levantada 0,60–0,90 u (respingo ≤ 1,0)", fuera == 0 and alto <= 1.0, "máximo %.3f u · instantes fuera %d" % [alto, fuera])
	var lado := 0.0
	for k in n + 1:
		lado = maxf(lado, b[k].pecho.x - a[k].pecho.x)
	_ok("D apunta: el pecho cargado a la izquierda ≥ 0,14 u", lado >= 0.14 and lado <= 0.30, "%.3f u" % lado)
	_ok("D apunta: hacia 0,4 la apoya", toca < 0.03, "%.3f u" % toca)


func _escenario() -> void:
	kit_de_pruebas = false
	seed(26)
	var tamano_real: float = Guion.TAMANO_JEFE
	Guion.TAMANO_JEFE = Guion.Tamano.ANTES
	actor = load("res://presentacion/canouro_actor.gd").new()
	root.add_child(actor)
	actor.montar()
	await process_frame
	sk = actor.sk
	ap = actor.ap
	_medir_plantas()
	_clips()
	_mordisco()
	_galope()
	_apunta()
	actor.queue_free()
	await process_frame
	Guion.TAMANO_JEFE = tamano_real
	await _combate()


# --- en la sala ---

var g: Guion
var c: Combate3D


func _paso(estado: String, segunda := false) -> int:
	g._segunda = segunda
	g.t = 1.0
	g.duracion = 2.0
	g.actuacion.combatir(g, estado, "", 1.0 / 30.0)
	await process_frame
	return g.actuacion.actual


func _soltar() -> void:
	g.actuacion.restante = 0.0
	await _paso("INICIO")


## Cuatro ataques de cerca seguidos por el camino de verdad del encuentro.
func _cuatro() -> Array:
	var r := []
	g.actuacion.garra = 0
	g._garra_final = false
	for i in 4:
		g._clip("Zarpazo", 0.8)
		r.append(g.actuacion.actual)
		await _soltar()
	return r


func _visibles(n: Node) -> int:
	var total := 0
	for h in n.get_children():
		if h is MeshInstance3D and (h as MeshInstance3D).visible:
			total += 1
	return total


func _combate() -> void:
	Pulido.ACTIVO = true
	await cargar("res://escenas/Canouro.tscn", false)
	g = maqueta.get_node("CanouroJefe")
	c = g.jefe
	g.guarida.omitir = true
	for i in 300:
		if not g.guarida.entrada:
			break
		await avanzar(1)
	_ok("E la presentación termina", not g.guarida.entrada)
	g.set_physics_process(false)
	c.set_physics_process(false)
	c.set_process(false)

	_ok("E mordisco: uno de cada tres ataques de cerca", await _cuatro() == [3, 4, 34, 3])
	_ok("E galope y apunta cojos (35 y 36); la segunda carga sigue con 23", await _paso("DISTANCIA") == 35 and await _paso("APUNTA") == 36 and await _paso("APUNTA", true) == 23)
	_ok("E la carga, fijar y frenar no cambian", await _paso("FIJA_CARGA") == 20 and await _paso("CORRE") == 21)
	Pulido.ACTIVO = false
	var antes: Array = await _cuatro()
	_ok("E Alt+F7: vuelven los dos zarpazos alternos", antes == [3, 4, 3, 4], str(antes))
	_ok("E Alt+F7: vuelven C10 y C19", await _paso("DISTANCIA") == 10 and await _paso("APUNTA") == 19)
	Pulido.ACTIVO = true
	Pulido.MORDISCO = false
	_ok("E sin MORDISCO: zarpazos alternos y la cojera sigue", await _cuatro() == [3, 4, 3, 4] and await _paso("DISTANCIA") == 35)
	Pulido.MORDISCO = true
	Pulido.COJERA = false
	_ok("E sin COJERA: C10 y C19, y el mordisco sigue", await _paso("DISTANCIA") == 10 and await _paso("APUNTA") == 19 and await _cuatro() == [3, 4, 34, 3])
	Pulido.COJERA = true

	# el impacto del mordisco cae en la fracción 0,53 y la capa de pulido le deja la boca
	for ritmo: bool in [true, false]:
		Pulido.RITMO = ritmo
		g.actuacion.garra = 2
		g._clip("Zarpazo", 0.8)
		var cierre := 0.0
		for i in 33:                                   # 33/60 = AVISO
			g.t = 1.0
			g.duracion = 2.0
			g.actuacion.combatir(g, "INICIO", "", 1.0 / 60.0)
			await process_frame
			if i == 20:
				cierre = g.actuacion.pulido.dbg.get("boca_grados", -1.0)
		var frac: float = g.actuacion.current_animation_position / g.actuacion.current_animation_length
		_ok("E impacto del mordisco en 0,53 (ritmo %s)" % ("sí" if ritmo else "no"), g.actuacion.actual == 34 and absf(frac - 0.53) <= 0.005, "%.4f" % frac)
		_ok("E estado MORDISCO, la boca la manda el clip", g.actuacion.pulido.estado == "MORDISCO" and cierre > 30.0
			and g.actuacion.pulido.dbg.get("boca_grados", 99.0) <= 3.0, "antes %.1f°, en el golpe %.1f°" % [cierre, g.actuacion.pulido.dbg.get("boca_grados", -1.0)])
		await _soltar()
	Pulido.RITMO = true

	# sin marcas de garra; el rectángulo de peligro se queda
	for caso in [[0, 3], [2, 34]]:
		g.actuacion.garra = caso[0]
		g._doble = false
		g._zarpazo()
		var hijos: int = g.jefe._aviso.get_child_count()
		var vistos := _visibles(g.jefe._aviso)
		if caso[1] == 34:
			_ok("E mordisco: el rectángulo de peligro se ve y no hay surcos de garra", vistos > 0 and vistos == hijos, "%d de %d" % [vistos, hijos])
		else:
			_ok("E zarpazo: los surcos de garra de siempre", hijos - vistos > 0, "%d ocultos, %d surcos" % [hijos - vistos, vistos])
		g.jefe._aviso.cancelar()
		g.jefe._ataque_id += 1
		await _soltar()

	# el remate de la carga en la fase 3
	for con: bool in [true, false]:
		Pulido.ACTIVO = con
		g.fase = 3
		g.paso = Guion.Paso.CORRE
		g._variante = 2
		g.t = 0.0
		g.actuacion.garra = 0
		g._desde = c.position
		g._frente = c.mirada
		g._hasta = c.position
		g._jug.position = c.position + c.mirada * 1.5
		g._golpeado = true
		g._correr(1.0 / 30.0)
		_ok("E remate de la carga %s" % ("con el pulido: mordisco" if con else "sin el pulido: zarpazo"),
			g._garra_final and g.actuacion.actual == (34 if con else 3) and g._mensaje == ("¡Mordisco! Esquiva de lado" if con else "¡Zarpazo! Esquiva de lado"),
			"clip %d · %s" % [g.actuacion.actual, g._mensaje])
		if is_instance_valid(c._aviso):
			c._aviso.cancelar()
		c._ataque_id += 1
		g.actuacion.restante = 0.0
	Pulido.ACTIVO = true
