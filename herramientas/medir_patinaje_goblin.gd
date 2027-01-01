extends "res://herramientas/escenario_base.gd"
## 30/12/2026 · ¿PATINAN LOS PIES DE LOS GOBLINS? Dos medidas, sin ventana:
##   A  CLIP SOLO: cada clip de andar reproducido a velocidad 1 con el cuerpo quieto; zancada = velocidad (mediana) del pie apoyado respecto a la cadera × duración. Con signo:
##      positiva = el clip anda HACIA DELANTE del modelo; negativa = hacia atrás.
##   B  EN EL JUEGO: el goblin moviéndose de verdad (patrulla, persigue, embestida, arquero retrocediendo). Se mide lo que avanza el cuerpo y lo que retrocede el pie apoyado respecto
##      a la cadera: «pie/cuerpo» = 1 es sin patinar; < 1 el pie resbala hacia delante (clip lento o zancada de la tabla grande); < 0 el clip anda al revés de como va el cuerpo.
##      «resbala» = u/s del pie apoyado en el MUNDO, en el sentido de la marcha.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_patinaje_goblin.gd

const CLIPS: Array = ["walk", "walk02", "run", "walk_back"]
const LENTO: float = 0.25
const APOYO: float = 0.25                      ## el pie cuenta como apoyado en el cuarto más bajo de su recorrido vertical

var _j: Jugador3D = null


func _hueso(sk: Skeleton3D, lado: String, parte: String) -> int:
	for i in sk.get_bone_count():
		var n: String = sk.get_bone_name(i).to_lower()
		if n.contains(parte) and (lado == "" or n.contains(lado)) and not n.contains("toe") and not n.contains("end"):
			return i
	return -1


func _mediana(a: Array) -> float:
	if a.is_empty():
		return 0.0
	a.sort()
	return float(a[a.size() / 2])


func _en_mundo(sk: Skeleton3D, h: int) -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(h).origin


func _goblin(c: Vector2i, id: String) -> Combate3D:
	var r: Dictionary = {"clase": "combate", "id": id, "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "M_%s_%d_%d" % [id, c.x, c.y], "nombre": id,
		"debil": "", "resiste": "", "fijo": false, "quieto": false, "premia_tinta": false, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	var g: Combate3D = Combate3D.recrear(r, maqueta as Node3D, _j, lanzador)
	g.health = 1.0e6
	g.vida_max = 1.0e6
	return g


func _poner(p: Vector3) -> void:
	_j.global_position = Vector3(p.x, _j.global_position.y, p.z)
	_j._empuje = Vector3.ZERO
	_j.vida = 1.0e6


## A · el clip solo, con el nodo quieto.
func _clip_solo(id: String) -> void:
	var g: Combate3D = _goblin(Vector2i(13, 6), id)
	g.set_physics_process(false)
	await avanzar(5)
	var pj: Pj3D = g.pj
	var sk: Skeleton3D = pj._esqueleto()
	var cadera: int = _hueso(sk, "", "hips")
	if cadera < 0:
		cadera = _hueso(sk, "", "pelvis")
	for clip in CLIPS:
		if pj.duracion(clip) <= 0.0:
			continue
		pj.animacion_actual = ""
		pj.set_velocidad_animacion(LENTO, false)
		pj.jugar(clip)
		var dur: float = pj.duracion(clip)
		await avanzar(int(8.0 / LENTO))
		var inv: Basis = pj.global_transform.basis.orthonormalized().inverse()
		var series := {"left": [], "right": []}
		var tiempos: Array = []
		for k in int(ceil(dur * 3.0 * 30.0 / LENTO)):
			await avanzar(1)
			tiempos.append(reloj.t)
			for lado in ["left", "right"]:
				series[lado].append(inv * (_en_mundo(sk, _hueso(sk, lado, "foot")) - _en_mundo(sk, cadera)))
		var res: Array = []
		for lado in ["left", "right"]:
			var sr: Array = series[lado]
			var ys: Array = sr.map(func(v: Vector3) -> float: return v.y)
			var y0: float = ys.min()
			var y1: float = ys.max()
			var vs: Array = []
			for k in range(1, sr.size() - 1):
				if float(ys[k]) <= y0 + (y1 - y0) * APOYO:
					# el pie apoyado retrocede (-Z del modelo) cuando el clip anda hacia delante
					vs.append(-((sr[k + 1] as Vector3).z - (sr[k - 1] as Vector3).z) / (float(tiempos[k + 1]) - float(tiempos[k - 1])) / LENTO)
			res.append(_mediana(vs) * dur)
		print("A %-20s %-9s «%s» %.3f s  zancada izq %+.3f der %+.3f -> %+.3f u/ciclo (tabla %.3f)" % [id, clip, pj.clip_de(clip), dur, res[0], res[1], (res[0] + res[1]) / 2.0, g.zancada_goblin(clip)])
	g.retirar()
	await avanzar(3)


## B · `preparar` deja al goblin en la situación; `cada` mueve a la jugadora; `vale` dice qué fotogramas cuentan.
func _en_juego(titulo: String, g: Combate3D, cada: Callable, vale: Callable, max_s: float) -> void:
	var pj: Pj3D = g.pj
	var sk: Skeleton3D = pj._esqueleto()
	var cadera: int = _hueso(sk, "", "hips")
	if cadera < 0:
		cadera = _hueso(sk, "", "pelvis")
	var muestras: Array = []               # [t, clip, cuerpo, pie izq, pie der, cadera, vale]
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		cada.call()
		await avanzar(1)
		muestras.append([reloj.t, pj.animacion_actual, pj.global_position, _en_mundo(sk, _hueso(sk, "left", "foot")), _en_mundo(sk, _hueso(sk, "right", "foot")), _en_mundo(sk, cadera), vale.call(),
			pj.global_transform.basis.z.normalized()])
	var por_clip: Dictionary = {}
	for k in range(1, muestras.size() - 1):
		var a: Array = muestras[k - 1]
		var b: Array = muestras[k + 1]
		if not (a[6] and b[6] and muestras[k][6]) or a[1] != b[1] or a[1] != muestras[k][1]:
			continue
		var dt: float = float(b[0]) - float(a[0])
		var v: Vector3 = ((b[2] as Vector3) - (a[2] as Vector3)) / dt
		v.y = 0.0
		if v.length() < 0.05:
			continue
		if not por_clip.has(a[1]):
			por_clip[a[1]] = {"v": [], "y": [[], []], "rel": [[], []], "mundo": [[], []], "cara": []}
		var d: Dictionary = por_clip[a[1]]
		var dir: Vector3 = v.normalized()
		d["v"].append(v.length())
		d["cara"].append((muestras[k][7] as Vector3).dot(dir))
		for i in 2:
			d["y"][i].append((muestras[k][3 + i] as Vector3).y - (muestras[k][2] as Vector3).y)
			d["rel"][i].append(-(((b[3 + i] as Vector3) - (b[5] as Vector3)) - ((a[3 + i] as Vector3) - (a[5] as Vector3))).dot(dir) / dt)
			d["mundo"][i].append(((b[3 + i] as Vector3) - (a[3 + i] as Vector3)).dot(dir) / dt)
	for clip in por_clip:
		var d: Dictionary = por_clip[clip]
		var n: int = (d["v"] as Array).size()
		if n < 6:
			continue
		var rel: Array = []
		var mundo: Array = []
		# En marcha, el pie apoyado es el MÁS BAJO de los dos: el umbral de altura de A se lleva aquí el final del vuelo del arquero, que arrastra el pie casi a ras de suelo.
		for k in n:
			var i: int = 0 if float(d["y"][0][k]) <= float(d["y"][1][k]) else 1
			rel.append(d["rel"][i][k])
			mundo.append(d["mundo"][i][k])
		var vc: float = _mediana((d["v"] as Array).duplicate())
		var vp: float = _mediana(rel)
		var dur: float = pj.duracion(clip)
		var zanc: float = g.zancada_goblin(clip)
		var vel_clip: float = clampf(vc * dur / zanc, Combate3D.CLIP_ANDAR_MIN, Combate3D.CLIP_ANDAR_MAX) if zanc > 0.0 else -1.0
		print("B %-34s clip %-9s cuerpo %.3f u/s  pie %+.3f u/s  pie/cuerpo %+.2f  resbala %+.3f u/s  (%.0f fotogramas; velocidad de clip según la tabla %.2f; frente del modelo · marcha %+.2f)" % [titulo, clip, vc, vp,
			vp / maxf(vc, 0.001), _mediana(mundo), n, vel_clip, _mediana((d["cara"] as Array).duplicate())])


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	for id in ["escudo_a", "escudo_b", "coraza_arena", "limo_brasa_arena", "tumba_arena", "mouro_arena", "compana_arena"]:
		var m: Node = z.nodo(id) if z != null else null
		if m is Combate3D:
			(m as Combate3D).retirar()
		elif m != null:
			m.queue_free()
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and is_instance_valid(n):
			(n as Combate3D).retirar()
	_j = jugador as Jugador3D
	await avanzar(5)
	for id in ["goblin_warrior_chibi", "goblin_archer_chibi", "goblin_tapadero"]:
		await _clip_solo(id)

	var antes: Array = [GoblinEmbestida.ACTIVO, ArqueroTactica.RECOLOCA, ArqueroTactica.HUIDA, ArqueroTactica.ESCAPE, ArqueroTactica.ADELANTO, Combate3D.ARQUERO_SOLO_EN_PANTALLA]
	ArqueroTactica.RECOLOCA = false
	ArqueroTactica.HUIDA = false
	ArqueroTactica.ESCAPE = false
	ArqueroTactica.ADELANTO = false
	Combate3D.ARQUERO_SOLO_EN_PANTALLA = false
	var casa := Vector2i(13, 8)
	var base: Vector3 = Terreno3D.centro_de(casa, Terreno3D.y_pies(casa))
	for id in ["goblin_warrior_chibi", "goblin_tapadero", "goblin_archer_chibi"]:
		# andar tranquilo (patrulla y vuelta al puesto usan `walk`): ella muy lejos y él a 3 u de su casa, para que la vuelta sea larga
		GoblinEmbestida.ACTIVO = false
		CoordinadorEncuentro.reiniciar()
		var g: Combate3D = _goblin(casa, id)
		_poner(base + Vector3(-60.0, 0.0, 0.0))
		g.position += Vector3(-3.0, 0.0, 0.0)
		g.estado = "vuelve"
		await _en_juego(id + " vuelve/patrulla", g, func() -> void: _poner(base + Vector3(-60.0, 0.0, 0.0)), func() -> bool: return g.moviendo > 0 and g.estado in ["vuelve", "patrulla"], 14.0)
		g.retirar()
		await avanzar(3)
		if id != "goblin_archer_chibi":
			# persigue: ella quieta a 5 u
			g = _goblin(casa, id)
			_poner(base + Vector3(-5.0, 0.0, 0.0))
			await _en_juego(id + " persigue", g, func() -> void: _poner(base + Vector3(-5.0, 0.0, 0.0)), func() -> bool: return g.moviendo > 0 and g.estado == "persigue", 12.0)
			g.retirar()
			await avanzar(3)
			# embestida
			GoblinEmbestida.ACTIVO = true
			g = _goblin(casa, id)
			if g._embestida != null:
				g.set_physics_process(false)
				_poner(base + Vector3(-3.5, 0.0, 0.0))
				await avanzar(20)
				g.set_physics_process(true)
				g.estado = "persigue"
				g.objetivo = _j
				g._embestida._empezar(_j)
				await _en_juego(id + " embestida", g, func() -> void: _poner(base + Vector3(-3.5, 0.0, 1.5)), func() -> bool: return g._embestida.fase == GoblinEmbestida.Fase.CARRERA, 4.0)
			else:
				print("B %s: sin embestida" % id)
			g.retirar()
			await avanzar(3)
		else:
			# el arquero retrocede: ella siempre a 2 u a su oeste
			g = _goblin(Vector2i(9, 8), id)
			_poner(g.position + Vector3(-2.0, 0.0, 0.0))
			await _en_juego(id + " retrocede", g, func() -> void: _poner(g.position + Vector3(-2.0, 0.0, 0.0)), func() -> bool: return g.moviendo > 0 and g._arq_retrocede, 6.0)
			g.retirar()
			await avanzar(3)
			# y se acerca: ella a 5,5 u
			g = _goblin(casa, id)
			_poner(base + Vector3(-6.0, 0.0, 0.0))
			await _en_juego(id + " se acerca", g, func() -> void: _poner(g.position + Vector3(-6.0, 0.0, 0.0)), func() -> bool: return g.moviendo > 0 and g._arq_acercando, 6.0)
			g.retirar()
			await avanzar(3)
	GoblinEmbestida.ACTIVO = antes[0]
	ArqueroTactica.RECOLOCA = antes[1]
	ArqueroTactica.HUIDA = antes[2]
	ArqueroTactica.ESCAPE = antes[3]
	ArqueroTactica.ADELANTO = antes[4]
	Combate3D.ARQUERO_SOLO_EN_PANTALLA = antes[5]
	_ok("medido", true)
