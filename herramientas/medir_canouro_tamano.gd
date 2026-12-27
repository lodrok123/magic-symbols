extends "res://herramientas/prueba_canouro_completo.gd"
## 27/12/2026 · QUÉ CAMBIA AL PASAR EL CANOURO JEFE DE ×1,7 A ×1,9: mide animaciones (36 clips), patinaje de la marcha y colisiones del combate a los
## dos tamaños. No ajusta nada: solo mide. Sin ventana. Lanza él solo sus cinco pasadas (otros tantos Godot sin ventana, de uno en uno) y junta:
##   tools\Godot_v4.7.2-stable_win64.exe --headless --fixed-fps 30 --path . --log-file <ruta absoluta>.log --script res://herramientas/medir_canouro_tamano.gd
## Salida: docs/conceptos/canouro_combate/tamano/medidas.txt. Los datos de cada pasada y sus registros quedan en user://medir_canouro/.
## Tarda unos minutos. Para juntar de nuevo sin volver a medir: variable de entorno MEDIR_CANOURO=juntar.
##
## SONDAS: no son huesos, son VÉRTICES de la malla con piel (canouro_mandibula.res) posada con las mismas poses que se pintan (con el pulido, en combate):
## morro = el más adelantado del morro; planta = centro de la planta visible de cada pata; grupa = el más retrasado del tronco; cola = el de la punta más
## lejos del jefe; costado = el que más sobresale a cada lado (sin contar la cola). La jugadora es un círculo en planta de Jugador3D.RADIO_CUERPO (0,25).

const Tamano = preload("res://presentacion/canouro_tamano.gd")
const Pulido = preload("res://presentacion/canouro_pulido.gd")
const Actuacion = preload("res://presentacion/canouro_actuacion.gd")
const MALLA = preload("res://presentacion/canouro_mandibula.res")
const LIB = preload("res://presentacion/canouro_acciones.res")

const TALLAS := [1.7, 1.9]
const RAZON := 1.9 / 1.7
const DATOS := "user://medir_canouro"
const INFORME := "res://docs/conceptos/canouro_combate/tamano/medidas.txt"
const PATAS := {"mano.L": "FrontLowerLeg.L", "mano.R": "FrontLowerLeg.R", "pie.L": "BackLowerLeg.L", "pie.R": "BackLowerLeg.R"}
const SONDAS := ["morro", "mano.L", "mano.R", "pie.L", "pie.R", "grupa", "cola", "costado.L", "costado.R"]
const ESCENARIO := ["pared", "río", "fuera de arena", "antorcha o brasero"]
const MARCHA := [2, 10, 35, 21, 26]
const UMBRAL := 0.10                    ## u: a partir de aquí una diferencia a peor se marca
const RADIO_JUG := 0.25                 ## Jugador3D.RADIO_CUERPO
const ALTO_JUG := 1.2                   ## u: por encima de esto un vértice pasa sobre la jugadora

# --- la malla ---
var _sk: Skeleton3D
var _verts := PackedVector3Array()
var _huesos := PackedInt32Array()
var _pesos := PackedFloat32Array()
var _n := 4
var _bind_hueso: Array[int] = []
var _bind_pose: Array[Transform3D] = []
var _sel := PackedInt32Array()          ## vértices que se posan
var _grupo := {}                        ## nombre → posiciones dentro de _sel

# --- el combate ---
var _r := {}                            ## resultado de la pasada
var _enganchado: Skeleton3D
var _ultimo_tic := -1
var _pos_previa := Vector3.ZERO
var _tic_previo := -99
var _cuenta_previa := {}
var _ataque := {}                       ## el ataque en curso
var _paso_previo := ""
var _muro := Vector3.INF


func _escenario() -> void:
	var modo := OS.get_environment("MEDIR_CANOURO")
	if modo == "":
		await _todo()
	elif modo == "juntar":
		_juntar()
	else:
		var partes := modo.split("|")
		match partes[0]:
			"clips":
				await _pasada_clips()
			"combate":
				Guion.TAMANO_JEFE = float(partes[1])
				seed(24)
				await super._escenario()
				_cerrar_ataque()
				_guardar("combate_%s" % partes[1])
			"fase1":
				Guion.TAMANO_JEFE = float(partes[1])
				await _pasada_fase1()
				_cerrar_ataque()
				_guardar("fase1_%s" % partes[1])


func _guardar(nombre: String) -> void:
	if nombre != "clips" and (_r.get("estados", {}) as Dictionary).is_empty():
		_ok("la pasada %s ha medido algo (si no, mira los errores de script de su registro)" % nombre, false)
		return
	_r["fallos"] = _fallos
	_r["comprobaciones"] = _dichos
	var f := FileAccess.open(DATOS + "/%s.dat" % nombre, FileAccess.WRITE)
	f.store_var(_r)
	f.close()
	print("GUARDADO ", nombre)


func _todo() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DATOS))
	var pasadas := ["clips", "combate|1.7", "combate|1.9", "fase1|1.7", "fase1|1.9"]
	for p: String in pasadas:
		var nombre := p.replace("|", "_")
		var dat := DATOS + "/%s.dat" % nombre
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dat))
		OS.set_environment("MEDIR_CANOURO", p)
		var registro := ProjectSettings.globalize_path(DATOS + "/%s.log" % nombre)
		var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--fixed-fps", "30", "--path", ProjectSettings.globalize_path("res://"),
			"--log-file", registro, "--script", "res://herramientas/medir_canouro_tamano.gd"])
		var t0 := Time.get_ticks_msec()
		print("PASADA ", p, " (pid ", pid, ") → ", registro)
		while OS.is_process_running(pid):
			if Time.get_ticks_msec() - t0 > 900000:
				OS.kill(pid)
				break
			OS.delay_msec(500)
			await process_frame
		_ok("pasada %s (%.0f s)" % [p, (Time.get_ticks_msec() - t0) / 1000.0], FileAccess.file_exists(dat))
	OS.set_environment("MEDIR_CANOURO", "")
	if _fallos == 0:
		_juntar()


# ---------------------------------------------------------------------------------------------------------------------
#  La malla posada
# ---------------------------------------------------------------------------------------------------------------------

## Elige los vértices (con la pose de reposo, así salen los mismos a los dos tamaños).
func _preparar_malla(sk: Skeleton3D, pj: Node3D) -> void:
	_sk = sk
	_verts = PackedVector3Array()
	_huesos = PackedInt32Array()
	_pesos = PackedFloat32Array()
	for s in MALLA.get_surface_count():
		var a: Array = MALLA.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		_n = (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size()
		_verts.append_array(v)
		_huesos.append_array(a[Mesh.ARRAY_BONES])
		_pesos.append_array(a[Mesh.ARRAY_WEIGHTS])
	var piel: Skin = MALLA.get_meta("enlace")
	_bind_hueso = []
	_bind_pose = []
	for b in piel.get_bind_count():
		_bind_hueso.append(sk.find_bone(piel.get_bind_name(b)) if String(piel.get_bind_name(b)) != "" else piel.get_bind_bone(b))
		_bind_pose.append(piel.get_bind_pose(b))
	# posiciones en reposo, en u del mundo y ejes del animal
	var t: Transform3D = pj.global_transform.affine_inverse() * sk.global_transform
	var mats: Array[Transform3D] = []
	for b in _bind_hueso.size():
		mats.append(t * sk.get_bone_global_rest(_bind_hueso[b]) * _bind_pose[b])
	var k: float = Tamano.JEFE / Tamano.ANTES
	var escala := pj.scale.x
	var reposo := PackedVector3Array()
	var manda := PackedInt32Array()
	for i in _verts.size():
		var p := Vector3.ZERO
		var mayor := 0.0
		var hueso := 0
		for q in _n:
			var w := _pesos[i * _n + q]
			if w > 0.0:
				var b := _huesos[i * _n + q]
				p += mats[b] * _verts[i] * w
				if w > mayor:
					mayor = w
					hueso = _bind_hueso[b]
		reposo.append(p * escala)
		manda.append(hueso)
	var nombres: Array[String] = []
	for i in _verts.size():
		nombres.append(sk.get_bone_name(manda[i]))
	var elegidos := {}                    # índice → posición en _sel
	_grupo = {}
	var meter := func(g_nombre: String, i: int) -> void:
		if not elegidos.has(i):
			elegidos[i] = elegidos.size()
		if not _grupo.has(g_nombre):
			_grupo[g_nombre] = PackedInt32Array()
		var l: PackedInt32Array = _grupo[g_nombre]
		l.append(elegidos[i])
		_grupo[g_nombre] = l
	# 1) una muestra pareja de todo el cuerpo y los seis extremos de cada hueso
	var paso_m := maxi(1, _verts.size() / 700)
	var extremos := {}
	for i in _verts.size():
		for eje in 3:
			for signo in [-1.0, 1.0]:
				var clave := "%d|%d|%d" % [manda[i], eje, int(signo)]
				if not extremos.has(clave) or reposo[i][eje] * signo > reposo[extremos[clave]][eje] * signo:
					extremos[clave] = i
	var todos := {}
	for i in range(0, _verts.size(), paso_m):
		todos[i] = true
	for i: int in extremos.values():
		todos[i] = true
	for i: int in todos:
		meter.call("cola_entera" if nombres[i].begins_with("Tail") else "cuerpo", i)
	# 2) las sondas
	var z_max := -INF
	var z_min_grupa := INF
	for i in _verts.size():
		z_max = maxf(z_max, reposo[i].z)
		if nombres[i].begins_with("Back") or nombres[i] == "Body":
			z_min_grupa = minf(z_min_grupa, reposo[i].z)
	var punta: Array[int] = []
	for i in _verts.size():
		if reposo[i].z > z_max - 0.06 * k:
			meter.call("morro", i)
		if (nombres[i].begins_with("Back") or nombres[i] == "Body") and reposo[i].z < z_min_grupa + 0.10 * k:
			meter.call("grupa", i)
		if nombres[i] == "Tail8" or nombres[i] == "Tail7":
			punta.append(i)
	for j in range(0, punta.size(), maxi(1, punta.size() / 60)):
		meter.call("cola", punta[j])
	for pata: String in PATAS:
		var suelo := INF
		var mios: Array[int] = []
		for i in _verts.size():
			if nombres[i] == PATAS[pata] and reposo[i].y < 0.14 * k:
				mios.append(i)
				suelo = minf(suelo, reposo[i].y)
		for j in range(0, mios.size(), maxi(1, mios.size() / 70)):
			meter.call(pata, mios[j])
	for i: int in elegidos.duplicate():
		if nombres[i].begins_with("Torso") and reposo[i].y > 1.25 * k:
			meter.call("lomo", i)
	_sel = PackedInt32Array()
	_sel.resize(elegidos.size())
	for i: int in elegidos:
		_sel[elegidos[i]] = i
	print("MALLA %d vértices, %d posados · %s" % [_verts.size(), _sel.size(), ", ".join(_grupo.keys().map(func(n): return "%s %d" % [n, _grupo[n].size()]))])


func _posar() -> PackedVector3Array:
	var g_sk := _sk.global_transform
	var mats: Array[Transform3D] = []
	for b in _bind_hueso.size():
		mats.append(g_sk * _sk.get_bone_global_pose(_bind_hueso[b]) * _bind_pose[b])
	var r := PackedVector3Array()
	r.resize(_sel.size())
	for s in _sel.size():
		var i := _sel[s]
		var p := Vector3.ZERO
		for q in _n:
			var w := _pesos[i * _n + q]
			if w > 0.0:
				p += mats[_huesos[i * _n + q]] * _verts[i] * w
		r[s] = p
	return r


func _extremo(w: PackedVector3Array, grupo: String, o: Vector3, eje: Vector3) -> Vector3:
	var mejor := Vector3.ZERO
	var v := -INF
	for s in _grupo[grupo]:
		var d := (w[s] - o).dot(eje)
		if d > v:
			v = d
			mejor = w[s]
	return mejor


func _sondas(w: PackedVector3Array, o: Vector3, f: Vector3, izq: Vector3) -> Dictionary:
	var r := {}
	r["morro"] = _extremo(w, "morro", o, f)
	for pata: String in PATAS:
		var centro := Vector3.ZERO
		var bajo := INF
		for s in _grupo[pata]:
			centro += w[s]
			bajo = minf(bajo, w[s].y)
		r[pata] = centro / _grupo[pata].size()
		r["bajo " + pata] = bajo
		r["dedos " + pata] = _extremo(w, pata, o, f)
	r["grupa"] = _extremo(w, "grupa", o, -f)
	var lejos := -INF
	for s in _grupo["cola"]:
		var d := Vector2(w[s].x - o.x, w[s].z - o.z).length()
		if d > lejos:
			lejos = d
			r["cola"] = w[s]
	r["costado.L"] = _extremo(w, "cuerpo", o, izq)
	r["costado.R"] = _extremo(w, "cuerpo", o, -izq)
	r["lomo"] = _extremo(w, "lomo", o, Vector3.UP)
	return r


# ---------------------------------------------------------------------------------------------------------------------
#  A y B · los clips, sin combate
# ---------------------------------------------------------------------------------------------------------------------

func _pasada_clips() -> void:
	var guardado := {}                    # talla → clip → {poses, verts}
	_r = {"A": {}, "B": {}, "igualdad": {}}
	for talla: float in TALLAS:
		Guion.TAMANO_JEFE = talla
		var actor: Node3D = load("res://presentacion/canouro_actor.gd").new()
		root.add_child(actor)
		actor.montar()
		await process_frame
		var sk: Skeleton3D = actor.sk
		var ap: AnimationPlayer = actor.ap
		var pj: Node3D = actor.pj
		_preparar_malla(sk, pj)
		var o := pj.global_position
		var f := pj.global_basis.z.normalized()
		var izq := pj.global_basis.x.normalized()
		var nombres := {}
		for n in LIB.get_animation_list():
			nombres[int(String(n).substr(1, 2))] = n
		var poner := func(id: int, t: float) -> void:
			var n: StringName = nombres[id]
			sk.reset_bone_poses()
			ap.stop(true)
			ap.play(n)
			ap.seek(minf(t, ap.get_animation(n).length - 0.00001), true)
		var altura := pj.scale.y * float(pj.call("alto_modelo"))
		print("TALLA %.1f · alto %.3f u" % [talla, altura])
		guardado[talla] = {}
		var ids: Array = nombres.keys()
		ids.sort()
		for id: int in ids:
			var largo := LIB.get_animation(nombres[id]).length
			var n := roundi(largo * 30.0) + 1
			var m := {}
			var poses := PackedFloat32Array()
			var todos := PackedVector3Array()
			for i in n:
				poner.call(id, largo * i / maxf(n - 1, 1))
				for h in sk.get_bone_count():
					var tf := sk.get_bone_global_pose(h)
					for v: Vector3 in [tf.basis.x, tf.basis.y, tf.basis.z, tf.origin]:
						poses.append(v.x)
						poses.append(v.y)
						poses.append(v.z)
				var w := _posar()
				var s := _sondas(w, o, f, izq)
				for v in w:
					todos.append(v - o)
				for pata: String in PATAS:
					_menor(m, "hundido " + pata, s["bajo " + pata] - o.y)
					_mayor(m, "alto " + pata, s["bajo " + pata] - o.y)
				_mayor(m, "morro delante", (s["morro"] - o).dot(f))
				for mano: String in ["mano.L", "mano.R"]:
					_mayor(m, mano + " delante", (s["dedos " + mano] - o).dot(f))
				_mayor(m, "grupa atrás", -(s["grupa"] - o).dot(f))
				for q in _grupo["cola"]:
					_mayor(m, "cola atrás", -(w[q] - o).dot(f))
				for q in _grupo["cuerpo"]:
					_mayor(m, "media anchura", absf((w[q] - o).dot(izq)))
			guardado[talla][id] = {"poses": poses, "verts": todos}
			if not _r.A.has(id):
				_r.A[id] = {"nombre": String(nombres[id])}
			_r.A[id][talla] = m
		# B · patinaje: velocidad hacia atrás de las plantas mientras apoyan (u por segundo DE CLIP)
		poner.call(1, 0.0)
		var reposo := _sondas(_posar(), o, f, izq)
		var k := talla / Tamano.ANTES
		for id: int in MARCHA:
			var largo := LIB.get_animation(nombres[id]).length
			var n := 240
			var antes := {}
			var vels: Array[float] = []
			var por_pata := {}
			var apoyo := 0
			for i in n + 1:
				poner.call(id, largo * i / n)
				var s := _sondas(_posar(), o, f, izq)
				for pata: String in PATAS:
					var pisa: bool = s["bajo " + pata] <= reposo["bajo " + pata] + 0.06 * k
					var z: float = (s[pata] - o).dot(f)
					if pisa:
						apoyo += 1
						if antes.has(pata):
							var v: float = (antes[pata] - z) / (largo / n)
							vels.append(v)
							if not por_pata.has(pata):
								por_pata[pata] = []
							por_pata[pata].append(v)
						antes[pata] = z
					else:
						antes.erase(pata)
			var medias := {}
			for pata: String in por_pata:
				medias[pata] = _media(por_pata[pata])
			if not _r.B.has(id):
				_r.B[id] = {"nombre": String(nombres[id]), "largo": largo}
			vels.sort()
			_r.B[id][talla] = {"media": _media(vels), "mediana": vels[vels.size() / 2] if vels.size() > 0 else 0.0,
				"apoyo": float(apoyo) / (4.0 * (n + 1)), "patas": medias}
		actor.queue_free()
		await process_frame
	var peor_pose := 0.0
	var peor_vert := 0.0
	var donde := ""
	for id: int in guardado[1.7]:
		var a: PackedFloat32Array = guardado[1.7][id].poses
		var b: PackedFloat32Array = guardado[1.9][id].poses
		for i in a.size():
			peor_pose = maxf(peor_pose, absf(a[i] - b[i]))
		var va: PackedVector3Array = guardado[1.7][id].verts
		var vb: PackedVector3Array = guardado[1.9][id].verts
		for i in va.size():
			var d := (va[i] * RAZON).distance_to(vb[i])
			if d > peor_vert:
				peor_vert = d
				donde = _r.A[id].nombre
	_r.igualdad = {"pose": peor_pose, "vert": peor_vert, "donde": donde, "clips": guardado[1.7].size()}
	_ok("36 clips medidos", guardado[1.7].size() == 36, str(_r.igualdad))
	_guardar("clips")


func _menor(d: Dictionary, k: String, v: float) -> void:
	d[k] = minf(d.get(k, INF), v)


func _mayor(d: Dictionary, k: String, v: float) -> void:
	d[k] = maxf(d.get(k, -INF), v)


func _media(a: Array) -> float:
	var t := 0.0
	for v in a:
		t += v
	return t / maxf(a.size(), 1.0)


# ---------------------------------------------------------------------------------------------------------------------
#  C · el combate, muestra a muestra (un paso de física)
# ---------------------------------------------------------------------------------------------------------------------

func cargar(ruta: String = RUTA_BOSQUE, usar_escena: bool = false, fotogramas_max: int = 600) -> Node:
	var m: Node = await super.cargar(ruta, usar_escena, fotogramas_max)
	var enc: Guion = m.get_node("CanouroJefe")
	g = enc
	c = enc.jefe
	j = jugador as Jugador3D
	_preparar_malla(c.pj._esqueleto(), c.pj)
	_r = {"estados": {}, "velocidades": {}, "ataques": [], "efectos": [], "carga": [], "letras": {}, "tics": Engine.physics_ticks_per_second,
		"capsula": (c._col.shape as CapsuleShape3D).radius * c._col.global_basis.x.length(), "alto_capsula": (c._col.shape as CapsuleShape3D).height}
	_enganchado = c.pj._esqueleto()
	_enganchado.skeleton_updated.connect(_muestrear)
	return m


func _pasada_fase1() -> void:
	kit_de_pruebas = false
	seed(24)
	await cargar("res://escenas/Canouro.tscn", false)
	g.guarida.omitir = true
	for i in 400:
		if not g.guarida.entrada:
			break
		await avanzar(1)
	_ok("la presentación termina", not g.guarida.entrada)
	# la jugadora cambia de sitio cada 3,2 s y se queda quieta: el jefe la persigue y la ataca por varios lados
	var sitios := [Vector2i(9, 8), Vector2i(9, 11), Vector2i(7, 8), Vector2i(11, 8), Vector2i(9, 5), Vector2i(12, 8), Vector2i(6, 8), Vector2i(8, 9), Vector2i(10, 7), Vector2i(9, 9),
		Vector2i(13, 8), Vector2i(5, 8), Vector2i(9, 12), Vector2i(9, 4)]
	for i in sitios.size():
		if g.terminada or g.fase != 1:
			break
		colocar_jugador(sitios[i])
		var fin := reloj.t + 3.2
		var disparado := false
		while reloj.t < fin:
			j.vida = 1000
			c.health = Guion.VIDA              # que no pase a la fase 2: aquí se miden los ataques de cerca
			if not disparado and i % 4 == 2 and reloj.t > fin - 1.5:
				disparado = true
				lanzador.cooldown_left[0] = 0.0
				lanzador.lanzar_pagina_ya(0, j.position, (c.position - j.position).normalized())
			await avanzar(1)
	_ok("sigue en la fase 1", g.fase == 1, str(g.cuenta))


func _nombre_estado() -> String:
	if g.guarida.entrada:
		return "ENTRADA"
	var e: String = P.keys()[g.paso]
	return "INICIO (fase 1)" if e == "INICIO" else e


func _muestrear() -> void:
	var tic := Engine.get_physics_frames()
	if tic == _ultimo_tic or not is_instance_valid(c) or not is_instance_valid(c.pj):
		return
	_ultimo_tic = tic
	var act: Actuacion = g.actuacion
	var o := c.global_position
	var f := c.pj.global_basis.z.normalized()
	var izq := c.pj.global_basis.x.normalized()
	var w := _posar()
	var s := _sondas(w, o, f, izq)
	var e := _nombre_estado()
	var suelo: float = g._pos(g.CENTRO).y
	var atacando: bool = act.restante > 0.0 and act.actual in [3, 4, 34]
	if not _r.estados.has(e):
		_r.estados[e] = {"n": 0, "cap": {}, "cap_suma": {}, "jug": {}, "esc": {}, "bajo": {}}
	var st: Dictionary = _r.estados[e]
	st.n += 1
	# cuerpo frente a su cápsula
	var radio: float = _r.capsula
	var centro: Vector3 = c._col.global_position
	for n: String in SONDAS:
		var fuera := maxf(0.0, Vector2(s[n].x - centro.x, s[n].z - centro.z).length() - radio)
		_mayor(st.cap, n, fuera)
		st.cap_suma[n] = st.cap_suma.get(n, 0.0) + fuera
	# cuerpo frente a la jugadora
	var quien := "ataque" if atacando else "resto"
	var jp := j.global_position
	var hondo := 0.0
	for n: String in SONDAS:
		if s[n].y < jp.y + ALTO_JUG:
			hondo = maxf(hondo, RADIO_JUG - Vector2(s[n].x - jp.x, s[n].z - jp.z).length())
	var hondo_malla := 0.0
	for v in w:
		if v.y < jp.y + ALTO_JUG:
			hondo_malla = maxf(hondo_malla, RADIO_JUG - Vector2(v.x - jp.x, v.z - jp.z).length())
	for par in [["sondas", hondo], ["malla", hondo_malla]]:
		if par[1] > 0.0:
			var clave: String = "%s %s" % [par[0], quien]
			st.jug[clave + " n"] = st.jug.get(clave + " n", 0) + 1
			_mayor(st.jug, clave + " max", par[1])
	# cuerpo frente al escenario
	var toca := {}
	var braseros: Array = []
	var celdas_brasero := {}
	for r in g.antorchas + g.exteriores:
		if is_instance_valid(r) and not g.rotas.has(r):
			braseros.append(r)
			celdas_brasero[Terreno3D.celda_de(r.global_position)] = true
	var es_pared := func(celda: Vector2i) -> bool:
		var l: String = Terreno3D.letra_de(celda)
		return l != "~" and (l == "#" or l == " " or (Terreno3D.bloqueada(celda) and not celdas_brasero.has(celda)))      # el río va aparte
	var es_rio := func(celda: Vector2i) -> bool: return Terreno3D.es_agua(celda)
	var es_fuera := func(celda: Vector2i) -> bool: return not g._dentro(Terreno3D.centro_de(celda))
	for n: String in SONDAS:
		var p: Vector3 = s[n]
		var d := {"pared": _hondo_celda(p, es_pared), "río": _hondo_celda(p, es_rio), "fuera de arena": _hondo_celda(p, es_fuera), "antorcha o brasero": 0.0}
		if d["pared"] > 0.0:
			_r.letras[Terreno3D.letra_de(Terreno3D.celda_de(p))] = true
		for r in braseros:
			var forma: CollisionShape3D = r._forma_cuerpo
			if forma == null or not forma.shape is BoxShape3D:
				continue
			var tam: Vector3 = (forma.shape as BoxShape3D).size
			var l: Vector3 = forma.global_transform.affine_inverse() * p
			if absf(l.y) <= tam.y * 0.5:
				d["antorcha o brasero"] = maxf(d["antorcha o brasero"], minf(tam.x * 0.5 - absf(l.x), tam.z * 0.5 - absf(l.z)))
		for cat: String in d:
			if d[cat] > 0.001:
				toca[cat] = maxf(toca.get(cat, 0.0), d[cat])
				_mayor(st.esc, cat + " " + n, d[cat])
	for cat: String in toca:
		st.esc[cat + " n"] = st.esc.get(cat + " n", 0) + 1
		_mayor(st.esc, cat + " max", toca[cat])
	# plantas respecto al suelo de la arena
	var bajo := INF
	for pata: String in PATAS:
		bajo = minf(bajo, s["bajo " + pata] - suelo)
	_menor(st.bajo, "min", bajo)
	_mayor(st.bajo, "max", bajo)
	st.bajo["ultimo"] = bajo
	# velocidad a la que el juego mueve al jefe
	var pos := c.position
	if tic - _tic_previo <= 2 and c.moviendo > 0:
		var v := Vector2(pos.x - _pos_previa.x, pos.z - _pos_previa.z).length() * Engine.physics_ticks_per_second / (tic - _tic_previo)
		if v > 0.05 and v < 25.0:
			var clave := "%s|%d" % [e, act.actual]
			if not _r.velocidades.has(clave):
				_r.velocidades[clave] = {"v": [], "ritmo": act.get_playing_speed()}
			_r.velocidades[clave].v.append(v)
	_pos_previa = pos
	_tic_previo = tic
	_medir_ataque(s, act, atacando, e)
	_medir_efectos(s, e)
	_paso_previo = e


## Cuánto se ha metido `p` en casillas «malas»: distancia en planta a la casilla buena más cercana.
func _hondo_celda(p: Vector3, mala: Callable) -> float:
	var celda := Terreno3D.celda_de(p)
	if not mala.call(celda):
		return 0.0
	var mejor := 4.0 * Terreno3D.casilla
	var medio := Terreno3D.casilla * 0.5
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var otra := celda + Vector2i(dx, dy)
			var m := Terreno3D.centro_de(otra)
			var d := Vector2(maxf(absf(p.x - m.x) - medio, 0.0), maxf(absf(p.z - m.z) - medio, 0.0)).length()
			if d < mejor and not mala.call(otra):
				mejor = d
	return maxf(mejor, 0.002)


func _medir_ataque(s: Dictionary, act: Actuacion, atacando: bool, e: String) -> void:
	if not atacando:
		_cerrar_ataque()
		return
	var numero := int(act.usados.get(act.actual, 0))
	if _ataque.get("clip", 0) != act.actual or _ataque.get("numero", -1) != numero:
		_cerrar_ataque()
		_ataque = {"clip": act.actual, "numero": numero, "estado": e, "impacto": false, "m": {}}
	var m: Dictionary = _ataque.m
	var o := c.global_position
	var frente: Vector3 = g._frente
	var lado := frente.cross(Vector3.UP)
	var pega: String = "morro" if act.actual == 34 else ("mano.L" if act.actual == 3 else "mano.R")
	var partes := {"mano": s["dedos " + pega] if pega != "morro" else s["dedos mano.L"], "morro": s["morro"]}
	if act.actual == 34:                                  # en el mordisco la «mano» es la que más se adelante
		if (s["dedos mano.R"] - o).dot(frente) > (s["dedos mano.L"] - o).dot(frente):
			partes["mano"] = s["dedos mano.R"]
	var impacto: bool = not _ataque.impacto and act.tau >= 0.53
	for parte: String in partes:
		var rel: Vector3 = partes[parte] - o
		var delante := rel.dot(frente)
		var lateral := absf(rel.dot(lado))
		_mayor(m, parte + " delante máx", delante)
		_mayor(m, parte + " de lado máx", lateral)
		_mayor(m, parte + " sobra por delante", maxf(0.0, delante - g.alcance_garra))
		_mayor(m, parte + " sobra de lado", maxf(0.0, lateral - g.ancho_garra))
		if impacto:
			m[parte + " delante en el impacto"] = delante
			m[parte + " de lado en el impacto"] = lateral
			m[parte + " sobra en el impacto"] = maxf(0.0, maxf(delante - g.alcance_garra, lateral - g.ancho_garra))
			m[parte + " altura en el impacto"] = partes[parte].y - o.y
	if impacto:
		_ataque.impacto = true
		# Si el cuerpo no está alineado con el rectángulo en el impacto, el «sobra de lado» es de giro, no de tamaño.
		var eje: Vector3 = s["morro"] - s["grupa"]
		m["giro del cuerpo respecto al rectángulo en el impacto (grados)"] = rad_to_deg(Vector2(eje.x, eje.z).angle_to(Vector2(frente.x, frente.z))) as float
		m["giro del cuerpo respecto al rectángulo en el impacto (grados)"] = absf(m["giro del cuerpo respecto al rectángulo en el impacto (grados)"])
		var toca: Vector3 = s["morro"] if act.actual == 34 else s["dedos " + pega]
		if act.actual != 34:
			var arco: Vector3 = c.position + g._frente * Tamano.de_antes(1.65) + Vector3.UP * Tamano.de_antes(1.15)
			_efecto("arco del zarpazo → punta de la mano que pega", arco.distance_to(toca))
			_efecto("arco del zarpazo → centro de la planta que pega", arco.distance_to(s[pega]))
			var polvo: Vector3 = Actuacion.punta_garra(_sk, act.actual == 4) + c.pj.global_basis.z.normalized() * 0.38
			_efecto("polvo del zarpazo (suelo) → planta que pega, en planta", Vector2(polvo.x - s[pega].x, polvo.z - s[pega].z).length())


func _cerrar_ataque() -> void:
	if not _ataque.is_empty():
		_r.ataques.append(_ataque)
	_ataque = {}


func _efecto(nombre: String, d: float) -> void:
	_r.efectos.append([nombre, d])


## Los efectos de sitio fijo se lanzan con su evento: la misma cuenta que hace el encuentro, contra la parte del cuerpo a la que acompaña.
func _medir_efectos(s: Dictionary, e: String) -> void:
	var nuevos: Array = []
	for k: String in g.cuenta:
		if int(g.cuenta[k]) > int(_cuenta_previa.get(k, 0)):
			nuevos.append(k)
	_cuenta_previa = g.cuenta.duplicate()
	var o := c.global_position
	var delante: Vector3 = (s["mano.L"] + s["mano.R"]) * 0.5
	var detras: Vector3 = (s["pie.L"] + s["pie.R"]) * 0.5
	var planta := func(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
	for k: String in nuevos:
		match k:
			"absorcion":
				_efecto("velo al absorber (jefe+1,03 arriba) → lomo", (o + Vector3.UP * Tamano.de_antes(1.03)).distance_to(s["lomo"]))
				_efecto("velo al absorber: lomo por encima del velo", s["lomo"].y - (o.y + Tamano.de_antes(1.03)))
			"mota", "furia":
				_efecto("velo de mota/furia (jefe+1,0 arriba) → lomo", (o + Vector3.UP * Tamano.de_antes(1.0)).distance_to(s["lomo"]))
			"impulso":
				_efecto("polvo del impulso (jefe−0,68) → patas traseras, en planta", planta.call(o - c.mirada * Tamano.de_antes(0.68), detras))
			"aviso_carga":
				_efecto("polvo del aviso de carga (jefe−0,85) → patas traseras, en planta", planta.call(g._desde - g._frente * Tamano.de_antes(0.85), detras))
			"apoyo_delantero":
				_efecto("polvo del apoyo tras el muro (jefe+0,64) → manos, en planta", planta.call(c.position + g._frente * Tamano.de_antes(0.64), delante))
			"golpe_suelo":
				_efecto("polvo de la caída del salto (destino) → centro de las cuatro patas, en planta", planta.call(g._hasta, (delante + detras) * 0.5))
	# carga y muro
	if g.paso == P.CORRE or g.paso == P.FIJA_CARGA:
		for zona in j.lanz._zonas_v2:
			if is_instance_valid(zona) and not zona.is_queued_for_deletion() and zona.elemento == "fuego" and zona.get_meta("muro_geo", false) and zona.vida > 0.0 and zona.muro != null:
				_muro = zona.muro.centro
	if e == "DERRAPE":
		if _paso_previo != "DERRAPE":
			var contacto: Vector3 = g._desde + g._frente * Tamano.de_antes(1.70)
			var fila := {"contacto": contacto, "morro pasa del punto de choque (jefe+1,70)": (s["morro"] - contacto).dot(g._frente),
				"morro pasa del toque del muro (jefe+1,41)": (s["morro"] - g._desde).dot(g._frente) - Tamano.de_antes(1.41)}
			if _muro != Vector3.INF:
				fila["morro pasa del centro del muro"] = (s["morro"] - _muro).dot(g._frente)
			fila["máximo en el derrape, sobre el punto de choque"] = fila["morro pasa del punto de choque (jefe+1,70)"]
			_r.carga.append(fila)
			var chispas: Vector3 = contacto
			_efecto("chispas y destello del choque (jefe+1,70) → morro, en planta", planta.call(chispas, s["morro"]))
		elif not _r.carga.is_empty():
			var fila: Dictionary = _r.carga.back()
			_mayor(fila, "máximo en el derrape, sobre el punto de choque", (s["morro"] - fila.contacto).dot(g._frente))


# ---------------------------------------------------------------------------------------------------------------------
#  Juntar
# ---------------------------------------------------------------------------------------------------------------------

var _lineas: PackedStringArray = []
var _peores: Array = []                 ## [gravedad, texto]


func _leer(nombre: String) -> Dictionary:
	var f := FileAccess.open(DATOS + "/%s.dat" % nombre, FileAccess.READ)
	return f.get_var() if f != null else {}


func _n2(v: Variant) -> String:
	return "—" if v == null else ("%.3f" % float(v)).replace(".", ",")


## Una fila con las dos tallas. `peor`: +1 = más es peor, -1 = menos es peor, 0 = no se juzga.
func _fila(nombre: String, a: Variant, b: Variant, peor: int = 1, seccion: String = "") -> void:
	var marca := ""
	var dif := "—"
	if a != null and b != null:
		var d := float(b) - float(a)
		dif = ("%+.3f" % d).replace(".", ",")
		if peor != 0:
			marca = "PEOR" if d * peor > UMBRAL else "IGUAL"
			if marca == "PEOR":
				_peores.append([d * peor, "%s · %s: %s → %s" % [seccion, nombre, _n2(a), _n2(b)]])
	_lineas.append("  %-86s %9s %9s %9s  %s" % [nombre, _n2(a), _n2(b), dif, marca])


func _fila_n(nombre: String, a: int, b: int, seccion: String) -> void:
	var marca := "PEOR" if b > a else "IGUAL"
	if b > a:
		_peores.append([0.05 + float(b - a) / 1000.0, "%s · %s: %d → %d muestras" % [seccion, nombre, a, b]])
	_lineas.append("  %-86s %9d %9d %9s  %s" % [nombre, a, b, "%+d" % (b - a), marca])


func _cabecera(t: String) -> void:
	_lineas.append("")
	_lineas.append(t)
	_lineas.append("  %-86s %9s %9s %9s" % ["medida", "×1,7", "×1,9", "dif."])


func _juntar() -> void:
	var clips := _leer("clips")
	var com := {1.7: _leer("combate_1.7"), 1.9: _leer("combate_1.9")}
	var f1 := {1.7: _leer("fase1_1.7"), 1.9: _leer("fase1_1.9")}
	if clips.is_empty() or com[1.7].is_empty() or com[1.9].is_empty() or f1[1.7].is_empty() or f1[1.9].is_empty():
		_ok("están las cinco pasadas", false)
		return
	_lineas = ["CANOURO JEFE · ×1,7 frente a ×1,9. Generado por herramientas/medir_canouro_tamano.gd. Unidades del mundo (u).",
		"Sondas = vértices de la malla con piel posada. Muestras del combate = pasos de física (%d por segundo). PEOR = a peor en más de 0,10 u (o más muestras de solape)." % com[1.7].tics,
		"Cápsula del jefe: radio %s / %s u · alto %s / %s u." % [_n2(com[1.7].capsula), _n2(com[1.9].capsula), _n2(com[1.7].alto_capsula), _n2(com[1.9].alto_capsula)],
		"Pasadas: combate guionizado %d/%d comprobaciones fallidas a ×1,7 y %d/%d a ×1,9 (a ×1,7 la de «un 90 %% más» falla a propósito); fase 1 %d y %d." % [
			com[1.7].fallos, com[1.7].comprobaciones, com[1.9].fallos, com[1.9].comprobaciones, f1[1.7].fallos, f1[1.9].fallos]]
	_parte_a(clips)
	_parte_b(clips, com, f1)
	_parte_c("C1 · COMBATE GUIONIZADO (las tres fases)", com)
	_parte_c("C2 · FASE 1 LARGA (la jugadora quieta en varios sitios: zarpazos, mordisco y persecución)", f1)
	_peores.sort_custom(func(x, y): return x[0] > y[0])
	_lineas.append("")
	_lineas.append("LO MARCADO COMO PEOR, de más a menos grave (%d)" % _peores.size())
	for p in _peores:
		_lineas.append("  " + p[1])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(INFORME.get_base_dir()))
	var f := FileAccess.open(INFORME, FileAccess.WRITE)
	f.store_string("\n".join(_lineas) + "\n")
	f.close()
	_ok("informe escrito", true, ProjectSettings.globalize_path(INFORME))


func _parte_a(clips: Dictionary) -> void:
	var ig: Dictionary = clips.igualdad
	_lineas.append("")
	_lineas.append("A · LOS %d CLIPS, sin combate" % ig.clips)
	_lineas.append("  Pose en espacio del esqueleto, diferencia máxima entre tallas: %.7f (0 = idéntica)." % ig.pose)
	_lineas.append("  Vértices posados: |×1,9 − ×1,7 × (1,9/1,7)| máximo = %.5f u (%s)." % [ig.vert, ig.donde])
	var no_escalan: PackedStringArray = []
	var ids: Array = clips.A.keys()
	ids.sort()
	for id in ids:
		var d: Dictionary = clips.A[id]
		for k: String in d[1.7]:
			if absf(d[1.7][k] * RAZON - d[1.9][k]) > 0.002:
				no_escalan.append("%s %s: %s → %s (esperado %s)" % [d.nombre, k, _n2(d[1.7][k]), _n2(d[1.9][k]), _n2(d[1.7][k] * RAZON)])
	_lineas.append("  Medidas que NO escalan ×(1,9/1,7) (margen 0,002 u): %d" % no_escalan.size())
	for l in no_escalan:
		_lineas.append("    " + l)
	_cabecera("  Peor de todos los clips")
	var claves: Array = clips.A[ids[0]][1.7].keys()
	for k: String in claves:
		var menos: bool = k.begins_with("hundido")
		var v := {1.7: INF if menos else -INF, 1.9: INF if menos else -INF}
		var donde := ""
		for id in ids:
			for t: float in TALLAS:
				var x: float = clips.A[id][t][k]
				if (x < v[t]) if menos else (x > v[t]):
					v[t] = x
					if t == 1.9:
						donde = clips.A[id].nombre
		_fila("%s (%s)" % [k, donde], v[1.7], v[1.9], -1 if menos else 0, "A")
	_cabecera("  Plantas que a ×1,9 se hunden más de 0,10 u bajo el suelo")
	for id in ids:
		for pata: String in PATAS:
			if clips.A[id][1.9]["hundido " + pata] < -0.10:
				_fila("%s · %s" % [clips.A[id].nombre, pata], clips.A[id][1.7]["hundido " + pata], clips.A[id][1.9]["hundido " + pata], -1, "A")
	_cabecera("  Clip a clip")
	for id in ids:
		var d: Dictionary = clips.A[id]
		_lineas.append("  %s" % d.nombre)
		for k: String in claves:
			_fila("    " + k, d[1.7][k], d[1.9][k], -1 if k.begins_with("hundido") else 0, "A " + d.nombre)


func _resumen_v(a: Array) -> Dictionary:
	if a.is_empty():
		return {}
	var v := a.duplicate()
	v.sort()
	return {"min": v[int(v.size() * 0.05)], "med": v[v.size() / 2], "max": v[int((v.size() - 1) * 0.95)], "n": v.size()}


func _parte_b(clips: Dictionary, com: Dictionary, f1: Dictionary) -> void:
	_lineas.append("")
	_lineas.append("B · PATINAJE. Velocidad hacia atrás de las plantas apoyadas (a la velocidad de reproducción del juego) frente a la del jefe.")
	_lineas.append("  Desajuste = (jefe − plantas) / jefe. Positivo: patina hacia delante; negativo: las patas corren de más. Jefe: mediana [percentil 5 … 95].")
	for id in clips.B:
		var d: Dictionary = clips.B[id]
		_lineas.append("  %s (%.3f s): apoyo %.0f %% del ciclo; plantas en u/s de clip, media %s → %s, mediana %s → %s; por pata ×1,9: %s" % [d.nombre, d.largo,
			100.0 * d[1.9].apoyo, _n2(d[1.7].media), _n2(d[1.9].media), _n2(d[1.7].mediana), _n2(d[1.9].mediana),
			", ".join(d[1.9].patas.keys().map(func(k): return "%s %s" % [k, _n2(d[1.9].patas[k])]))])
	_lineas.append("  C25/C26 (derrape y pasos laterales) no salen aquí: su avance es lateral y lo pone el código. La deriva de sus pies la mide")
	_lineas.append("  prueba_canouro_completo («Dos pasos con apoyos fijos»).")
	_cabecera("  Por estado y clip")
	for datos in [com, f1]:
		for clave: String in datos[1.9].velocidades:
			var partes := clave.split("|")
			var id := int(partes[1])
			if not clips.B.has(id) or not datos[1.7].velocidades.has(clave):
				continue
			var ritmo: float = datos[1.9].velocidades[clave].ritmo
			var des := {}
			var faltan := {}
			var jefe := {}
			for t: float in TALLAS:
				jefe[t] = _resumen_v(datos[t].velocidades[clave].v)
				var pies: float = clips.B[id][t].media * ritmo
				des[t] = 100.0 * (jefe[t].med - pies) / jefe[t].med
				faltan[t] = absf(jefe[t].med - pies)
			var nombre := "%s · %s%s (ritmo %s)" % [partes[0], clips.B[id].nombre, "" if datos == com else " [fase 1 larga]", _n2(ritmo)]
			_lineas.append("  %s: jefe %s [%s … %s] u/s, %d muestras; plantas %s → %s u/s" % [nombre, _n2(jefe[1.9].med), _n2(jefe[1.9].min), _n2(jefe[1.9].max), jefe[1.9].n,
				_n2(clips.B[id][1.7].media * ritmo), _n2(clips.B[id][1.9].media * ritmo)])
			_lineas.append("      desajuste ×1,7 %+.0f %% [%+.0f … %+.0f]  ·  ×1,9 %+.0f %% [%+.0f … %+.0f]" % [des[1.7],
				100.0 * (1.0 - clips.B[id][1.7].media * ritmo / jefe[1.7].min), 100.0 * (1.0 - clips.B[id][1.7].media * ritmo / jefe[1.7].max), des[1.9],
				100.0 * (1.0 - clips.B[id][1.9].media * ritmo / jefe[1.9].min), 100.0 * (1.0 - clips.B[id][1.9].media * ritmo / jefe[1.9].max)])
			_fila("    |jefe − plantas| (u/s)", faltan[1.7], faltan[1.9], 1, "B " + nombre)


func _parte_c(titulo: String, d: Dictionary) -> void:
	var a: Dictionary = d[1.7]
	var b: Dictionary = d[1.9]
	_lineas.append("")
	_lineas.append(titulo)
	var estados: Array = b.estados.keys()
	for e in a.estados:
		if not estados.has(e):
			estados.append(e)
	_lineas.append("  Cubierto (muestras ×1,7/×1,9): " + ", ".join(estados.map(func(e): return "%s %d/%d" % [e, a.estados.get(e, {}).get("n", 0), b.estados.get(e, {}).get("n", 0)])))
	_cabecera("  Sale de su cápsula en planta (u): máximo y media, peor estado de cada sonda")
	for n: String in SONDAS:
		for que in ["máx", "media"]:
			var v := {1.7: 0.0, 1.9: 0.0}
			var donde := ""
			for t: float in TALLAS:
				for e in d[t].estados:
					var st: Dictionary = d[t].estados[e]
					var x: float = st.cap[n] if que == "máx" else st.cap_suma[n] / st.n
					if x > v[t]:
						v[t] = x
						if t == 1.9:
							donde = e
			_fila("%s %s (%s)" % [n, que, donde], v[1.7], v[1.9], 1, "C cápsula")
	_cabecera("  Sale de su cápsula, por estado: la sonda que más (máximo)")
	for e in estados:
		var v := {}
		var cual := ""
		for t: float in TALLAS:
			if d[t].estados.has(e):
				var m := 0.0
				for n: String in SONDAS:
					if d[t].estados[e].cap[n] > m:
						m = d[t].estados[e].cap[n]
						if t == 1.9:
							cual = n
				v[t] = m
		_fila("%s (%s)" % [e, cual], v.get(1.7), v.get(1.9), 1, "C cápsula por estado")
	_cabecera("  Cuerpo dentro del círculo de la jugadora (muestras y profundidad)")
	for clave: String in ["sondas ataque", "sondas resto", "malla ataque", "malla resto"]:
		for e in estados:
			var na: int = a.estados.get(e, {}).get("jug", {}).get(clave + " n", 0)
			var nb: int = b.estados.get(e, {}).get("jug", {}).get(clave + " n", 0)
			if na + nb == 0:
				continue
			_fila_n("%s · %s: muestras" % [clave, e], na, nb, "C jugadora")
			_fila("%s · %s: profundidad máx" % [clave, e], a.estados.get(e, {}).get("jug", {}).get(clave + " max", 0.0),
				b.estados.get(e, {}).get("jug", {}).get(clave + " max", 0.0), 1, "C jugadora")
	_lineas.append("")
	_lineas.append("  «Fuera de arena» = fuera de la elipse de `_dentro` (río incluido). En patrulla, acecho y barrido el jefe está en la orilla por diseño;")
	_lineas.append("  la profundidad se corta en 4 casillas (9,2 u).")
	_cabecera("  Cuerpo dentro del escenario (muestras con alguna sonda dentro, profundidad máxima)")
	for cat: String in ESCENARIO:
		for e in estados:
			var ea: Dictionary = a.estados.get(e, {}).get("esc", {})
			var eb: Dictionary = b.estados.get(e, {}).get("esc", {})
			if not ea.has(cat + " n") and not eb.has(cat + " n"):
				continue
			var cual := ""
			var m := 0.0
			for n: String in SONDAS:
				if eb.get(cat + " " + n, 0.0) > m:
					m = eb[cat + " " + n]
					cual = n
			_fila_n("%s · %s: muestras" % [cat, e], ea.get(cat + " n", 0), eb.get(cat + " n", 0), "C " + cat)
			_fila("%s · %s: profundidad máx (%s)" % [cat, e, cual], ea.get(cat + " max", 0.0), eb.get(cat + " max", 0.0), 1, "C " + cat)
	_lineas.append("  Letras de mapa de las casillas «pared» tocadas: ×1,7 %s · ×1,9 %s" % [a.letras.keys(), b.letras.keys()])
	_cabecera("  Planta más baja de las cuatro respecto al suelo de la arena (u): mínimo, máximo y en la última muestra del estado")
	for e in estados:
		if not a.estados.has(e) or not b.estados.has(e):
			continue
		_fila("%s: mínimo (negativo = hundida)" % e, a.estados[e].bajo.min, b.estados[e].bajo.min, -1, "C plantas")
		_fila("%s: máximo (lo que flota la más baja)" % e, a.estados[e].bajo.max, b.estados[e].bajo.max, 1 if not e in ["SALTO", "ENTRADA"] else 0, "C plantas")
		if e in ["SALTO", "GARRA", "CAIDO"]:
			_fila("%s: al acabar el estado" % e, a.estados[e].bajo.ultimo, b.estados[e].bajo.ultimo, 0, "C plantas")
	_cabecera("  Ataques frente a su rectángulo (alcance 2,50 · medio ancho 1,20). Peor de todos los de cada clip")
	_lineas.append("  Solo cuentan los ataques con el cuerpo a 45° o menos del rectángulo en el impacto. Los demás (cuerpo vuelto, casi siempre porque la")
	_lineas.append("  herramienta cambia a la jugadora de sitio en pleno aviso) se cuentan aparte: su «sobra» sería de giro, no de tamaño.")
	for clip in [3, 4, 34]:
		var v := {1.7: {}, 1.9: {}}
		var cuantos := {1.7: 0, 1.9: 0}
		var vueltos := {1.7: 0, 1.9: 0}
		for t: float in TALLAS:
			for at in d[t].ataques:
				if at.clip != clip:
					continue
				if at.m.get("giro del cuerpo respecto al rectángulo en el impacto (grados)", 0.0) > 45.0:
					vueltos[t] += 1
					continue
				cuantos[t] += 1
				for k: String in at.m:
					_mayor(v[t], k, at.m[k])
		_lineas.append("  C%02d: %d / %d ataques alineados (vueltos, sin contar: %d / %d)" % [clip, cuantos[1.7], cuantos[1.9], vueltos[1.7], vueltos[1.9]])
		for k: String in v[1.9]:
			_fila("    " + k, v[1.7].get(k), v[1.9][k], 1 if k.contains("sobra") else 0, "C ataque C%02d" % clip)
	_cabecera("  Carga y muro (cada choque)")
	for i in maxi(a.carga.size(), b.carga.size()):
		var fa: Dictionary = a.carga[i] if i < a.carga.size() else {}
		var fb: Dictionary = b.carga[i] if i < b.carga.size() else {}
		for k: String in fb:
			if k != "contacto":
				_fila("choque %d: %s" % [i + 1, k], fa.get(k), fb[k], 1, "C carga")
	_cabecera("  Efectos colocados a mano (distancia media a la parte del cuerpo; u)")
	var nombres := {}
	for t: float in TALLAS:
		for ef in d[t].efectos:
			if not nombres.has(ef[0]):
				nombres[ef[0]] = {1.7: [], 1.9: []}
			nombres[ef[0]][t].append(ef[1])
	for n: String in nombres:
		var va: Array = nombres[n][1.7]
		var vb: Array = nombres[n][1.9]
		_fila("%s (%d veces)" % [n, vb.size()], _media(va) if va.size() > 0 else null, _media(vb) if vb.size() > 0 else null, 0 if n.contains("por encima") else 1, "C efectos")
