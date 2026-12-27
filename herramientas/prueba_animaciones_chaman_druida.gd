extends SceneTree
## PRUEBA de los clips del chamán y el druida goblin (jugador/animaciones_chaman_druida.gd). Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_animaciones_chaman_druida.gd
## Cómo se VE: docs/capturas/chaman_druida/ (herramientas/captura_comparadas_chaman_druida.gd y captura_clips_pj.gd).

const A := preload("res://jugador/animaciones_chaman_druida.gd")
const GIRO_MAX: float = 25.0          ## ° por fotograma (1/30 s) y hueso
const PALMA_MIN: float = 0.06         ## palma derecha respecto al eje del tronco (cadera-cuello)
const ORBE_MIN: float = 0.10          ## orbe respecto al centro de la cabeza
const PIE_MAX: float = 0.01           ## pies clavados
const ALTO_CABEZA: float = 0.125      ## del hueso Head al centro de la cabeza (caja de la malla: y 0,49–0,95)
const CIERRE_MAX: float = 1.0         ## ° entre el primer y el último fotograma de un bucle

var _fallos: int = 0
var _agarre: float = Equipo3D.BASTON_CHAMAN_AGARRE
var sk: Skeleton3D = null
var rig: AnimacionesChaman._Rig = null


func _ok(c: bool, m: String) -> void:
	if c:
		print("OK    ", m)
	else:
		_fallos += 1
		print("FALLO ", m)


func _fk(an: Animation, t: float) -> Array:
	return rig.fk_clip(an, t)


func _go(f: Array, n: String) -> Vector3:
	return (f[1] as Array)[rig.ix[n]]


func _centro_cabeza(f: Array) -> Vector3:
	var h: int = rig.ix["Head"]
	return _go(f, "Head") + ((f[0] as Array)[h] as Basis) * rig.rest_gb[h].inverse() * Vector3(0, ALTO_CABEZA, 0)


## [punta, palma (eje del palo a la altura de la mano), orbe, eje] a partir de la mano derecha.
func _baston(f: Array) -> Array:
	var h: int = rig.ix["RightHand"]
	var b: Basis = (f[0] as Array)[h]
	var punta: Vector3 = _go(f, "RightHand") + b * Vector3(Equipo3D.BASTON_CHAMAN_POS.x, Equipo3D.BASTON_CHAMAN_POS.y, -_agarre)
	var eje: Vector3 = b * Vector3(0, 0, 1)
	return [punta, punta + eje * _agarre, punta + eje * (Equipo3D.BASTON_CHAMAN_ESCALA * 0.88), eje]


func _a_segmento(p: Vector3, a: Vector3, b: Vector3) -> float:
	var u: float = clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a + (b - a) * u)


func _initialize() -> void:
	Estado.nuevo()
	await process_frame
	var mundo := Node3D.new()
	root.add_child(mundo)
	var p := Pj3D.new()
	mundo.add_child(p)
	_ok(p.cargar("goblin_chaman"), "el chamán carga como Pj3D")
	p.set_alto(0.85)
	await process_frame
	sk = p.find_children("*", "Skeleton3D", true, false)[0]
	rig = AnimacionesChaman._Rig.new(sk)
	var generados: Dictionary = A.construir(sk, "", {"Running": p._ap.get_animation("Running"), "Walking": p._ap.get_animation("Walking")})

	for rol in A.ROLES:
		print("--- ", rol)
		_agarre = A.agarre_de(rol)
		var clip: String = p.clip_de(rol)
		_ok(clip == rol, "rol %s -> clip «%s»" % [rol, clip])
		if clip == "":
			continue
		var an: Animation = p._ap.get_animation(clip)
		var dur: float = A.duracion_de(rol)
		_ok(absf(an.length - dur) < 0.002 and absf(p.duracion(rol) - dur) < 0.002, "dura %.4f s (constante %.4f)" % [an.length, dur])
		_ok(absf(Pj3D.instante_clip_de("goblin_chaman", rol) - A.instante_de(rol)) < 0.001, "instante clave %.2f s" % A.instante_de(rol))
		var bucle: bool = A.EN_BUCLE.has(rol)
		var propio: Animation = generados[rol]
		_ok((propio.loop_mode != Animation.LOOP_NONE) == bucle, "bucle = %s" % str(bucle))
		var nf: int = int(round(an.length * 30.0))
		var peor_giro: float = 0.0
		var donde: String = ""
		var palma_min: float = 9.0
		var orbe_min: float = 9.0
		var punta_min: float = 9.0
		var antes: Array = []
		var res_d: float = 0.0
		var res_i: float = 0.0
		for k in range(nf + 1):
			var t: float = an.length * float(k) / float(nf)
			var f: Array = _fk(an, t)
			var bas: Array = _baston(f)
			palma_min = minf(palma_min, _a_segmento(bas[1], _go(f, "Hips"), _go(f, "Neck")))
			orbe_min = minf(orbe_min, (bas[2] as Vector3).distance_to(_centro_cabeza(f)))
			punta_min = minf(punta_min, (bas[0] as Vector3).y)
			var ahora: Array = []
			for i in rig.n:
				var par: int = rig.padre[i]
				var lb: Basis = (f[0] as Array)[i] if par < 0 else ((f[0] as Array)[par] as Basis).inverse() * (f[0] as Array)[i]
				ahora.append(lb.get_rotation_quaternion())
			if not antes.is_empty():
				for i in rig.n:
					var g: float = rad_to_deg((antes[i] as Quaternion).angle_to(ahora[i]))
					if g > peor_giro:
						peor_giro = g
						donde = "%s a %.2f s" % [rig.nom[i], t]
			antes = ahora
		_ok(peor_giro <= GIRO_MAX, "giro máximo por fotograma %.1f° (%s) ≤ %.0f°" % [peor_giro, donde, GIRO_MAX])
		_ok(palma_min >= PALMA_MIN, "palma derecha al eje del tronco: mín %.3f ≥ %.2f" % [palma_min, PALMA_MIN])
		_ok(orbe_min >= ORBE_MIN, "orbe al centro de la cabeza: mín %.3f ≥ %.2f" % [orbe_min, ORBE_MIN])
		_ok(punta_min >= -0.0005, "la punta no baja de y = 0 (mín %.4f)" % punta_min)
		if bucle:
			var f0: Array = _fk(an, 0.0)
			var f1: Array = _fk(an, an.length)
			var dif: float = 0.0
			var dpos: float = 0.0
			for i in rig.n:
				dif = maxf(dif, rad_to_deg(((f0[0] as Array)[i] as Basis).get_rotation_quaternion().angle_to(((f1[0] as Array)[i] as Basis).get_rotation_quaternion())))
				dpos = maxf(dpos, ((f0[1] as Array)[i] as Vector3).distance_to((f1[1] as Array)[i]))
			_ok(dif <= CIERRE_MAX and dpos < 0.005, "el bucle cierra (dif %.2f°, %.4f)" % [dif, dpos])
		# alcance de las manos (lo que se queda corto el IK respecto a lo pedido)
		if not ["huir", "retirada", "correr_agachado"].has(rol):
			for k in range(nf + 1):
				var r: Array = A.fotograma(rig, rol, an.length * float(k) / float(nf))
				res_d = maxf(res_d, float(r[0][3]["res_d"]))
				res_i = maxf(res_i, float(r[0][3]["res_i"]))
		else:
			var base: Animation = p._ap.get_animation("Walking" if rol == "retirada" else "Running")
			_ok(absf(base.length - an.length) < 0.001, "mismo ciclo que su clip base (%.4f s)" % base.length)
			var retirada: bool = rol == "retirada"
			var peor_pie: float = 0.0
			var patina: float = 0.0
			var antes_n: Dictionary = {}
			var antes_b: Dictionary = {}
			# La referencia es el ciclo completo del base (sus nf+1 fotogramas) repartido en la misma duración: el base no repite el primero al final.
			var ref_b: Array = []
			for k in range(nf + 1):
				ref_b.append(_fk(base, base.length * float(k) / float(nf)))
			for k in range(nf + 1):
				var fa: Array = _fk(an, an.length * float(k) / float(nf))
				var s: float = float(k) * float(nf + 1) / float(nf)
				for n in ["LeftFoot", "RightFoot"]:
					var pa: Vector3 = _go(fa, n)
					var pb: Vector3 = _go(ref_b[int(floorf(s)) % (nf + 1)], n).lerp(_go(ref_b[(int(floorf(s)) + 1) % (nf + 1)], n), s - floorf(s))
					peor_pie = maxf(peor_pie, pa.distance_to(pb))
					# patinaje: lo que se aparta la velocidad horizontal del pie APOYADO de la del clip base
					if antes_b.has(n) and pb.y < rig.rest_go[rig.ix[n]].y + 0.025:
						var va: Vector3 = pa - (antes_n[n] as Vector3)
						var vb: Vector3 = pb - (antes_b[n] as Vector3)
						patina = maxf(patina, Vector2(va.x - vb.x, va.z - vb.z).length())
					antes_n[n] = pa
					antes_b[n] = pb
			print("      pies respecto al clip base: desvío máx %.4f; diferencia de velocidad del pie apoyado %.4f u/fotograma (ciclo completo en la misma duración%s)" % [peor_pie, patina, " y cadera más baja" if retirada else ""])
			_ok(patina < 0.02, "el pie apoyado no patina de más (%.4f < 0,02 u/fotograma respecto al clip base; la condición anterior, piernas idénticas, es incompatible con cerrar el bucle)" % patina)
			if retirada:
				var h0: float = 0.0
				var h1: float = 0.0
				for k in range(nf + 1):
					h0 += _go(_fk(base, an.length * float(k) / float(nf)), "Hips").y
					h1 += _go(_fk(an, an.length * float(k) / float(nf)), "Hips").y
				_ok((h0 - h1) / h0 > 0.09, "cadera %.1f %% más baja que en el Walking" % (100.0 * (h0 - h1) / h0))
			var abajo: Array = A.abajo_arreglado(rig, base)
			for k in range(nf):
				var fotc: Array = A._fotograma_capa(rig, rol, k, nf, abajo)
				res_d = maxf(res_d, float(fotc[0][3]["res_d"]))
				res_i = maxf(res_i, float(fotc[0][3]["res_i"]))
		print("      manos: la derecha se queda corta %.3f, la izquierda %.3f (máximos del clip)" % [res_d, res_i])
		_ok(res_d < 0.02, "la mano derecha llega adonde se pide (%.3f < 0,02)" % res_d)
		_ok(res_i < 0.035, "la mano izquierda llega adonde se pide (%.3f < 0,035)" % res_i)
		p.poner_agarre_baston(_agarre, true)
		_pies(rol, an)
		_propias(rol, an)

	# --- jugar(rol) en el grafo reducido de los enemigos, con el bastón en la mano ---
	print("--- jugar")
	p.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	var apoyo: PiezaApoyada3D = p.baston().get_parent().get_node("Apoyo")
	for rol in A.ROLES:
		p.animacion_actual = ""
		p.jugar(rol, not A.EN_BUCLE.has(rol))
		await process_frame
		_ok(p._arbol.estado == Pj3D.estado_de(rol) and apoyo.agarrado, "jugar(\"%s\"): estado «%s», bastón en la mano %s" % [rol, p._arbol.estado, str(apoyo.agarrado)])
	p.animacion_actual = ""
	p.jugar("idle")
	await process_frame
	_ok(not apoyo.agarrado, "al volver a idle el bastón se planta")
	await _ritual(mundo, p)
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## `trazar_bajo` DENTRO de ChamanRitual (opción `clip_trazo`): la runa tiene que salir igual que con `trazar`. El giro, el progreso y la punta real del bastón que alarga la línea
## los lleva el propio ritual, sin tocar chaman_3d.gd.
func _trazos(mundo: Node3D, p: Pj3D, clip: String) -> Array:
	p.animacion_actual = ""
	p.jugar("idle")
	p.rotation = Vector3.ZERO
	for i in 20:
		await process_frame
	var r: ChamanRitual = ChamanRitual.iniciar(p, mundo, clip)
	var puntos: Array = []
	var clip_al_final: String = ""
	while is_instance_valid(r) and r.fase == "trazar":
		await process_frame
		if not is_instance_valid(r) or r.fase != "trazar":
			break
		var punta: Vector3 = p.baston().punta_global() - p.global_position
		puntos.append([r.t_fase, punta, punta.y < ChamanRitual.PUNTA_BAJA_MAX * p.scale.y, p._arbol.posicion()])
		clip_al_final = p.animacion_actual
	var activada: Array = [false]
	if is_instance_valid(r):
		r.activado.connect(func() -> void: activada[0] = true)
	var n: int = 0
	while is_instance_valid(r) and n < 200:
		await process_frame
		n += 1
	return [puntos, activada[0], clip_al_final]


func _ritual(mundo: Node3D, p: Pj3D) -> void:
	print("--- trazar_bajo dentro de ChamanRitual")
	var a: Array = await _trazos(mundo, p, "trazar")
	var b: Array = await _trazos(mundo, p, "trazar_bajo")
	var pa: Array = a[0]
	var pb: Array = b[0]
	var n: int = mini(pa.size(), pb.size())
	var peor: float = 0.0
	var distintos: int = 0
	var apoyados_a: int = 0
	var apoyados_b: int = 0
	for k in range(8, n):      # los primeros fotogramas son la mezcla desde el reposo
		apoyados_a += 1 if pa[k][2] else 0
		apoyados_b += 1 if pb[k][2] else 0
		distintos += 1 if pa[k][2] != pb[k][2] else 0
		if pa[k][2] and pb[k][2]:
			peor = maxf(peor, (pa[k][1] as Vector3).distance_to(pb[k][1]))
	print("      %d y %d fotogramas trazando; punta apoyada en %d y %d; difieren en apoyo %d; desvío máx entre las dos puntas %.4f (escala %.3f)" % [pa.size(), pb.size(), apoyados_a, apoyados_b, distintos, peor, p.scale.y])
	_ok(n > 40 and apoyados_b > n / 2, "con trazar_bajo la punta dibuja (apoyada en %d fotogramas)" % apoyados_b)
	_ok(peor < 0.02 * p.scale.y and distintos <= 3, "la runa se dibuja igual que con `trazar` (desvío %.4f, fotogramas con apoyo distinto %d)" % [peor, distintos])
	_ok(b[2] == "trazar_bajo", "el clip durante el trazo era trazar_bajo («%s»)" % b[2])
	_ok(a[1] and b[1], "las dos runas se activan al clavar (%s, %s)" % [str(a[1]), str(b[1])])


## Los pies que tienen que estar clavados.
func _pies(rol: String, an: Animation) -> void:
	var cuales: Dictionary = {"acechar": [["RightFoot", "LeftFoot"], 0.0, 99.0], "asomar": [["RightFoot", "LeftFoot"], 0.0, 99.0], "trazar_bajo": [["RightFoot", "LeftFoot"], 0.0, 99.0],
		"lanzar_alto": [["RightFoot"], 0.0, 99.0], "disparar": [["RightFoot", "LeftFoot"], 0.4, 0.6], "ritual_roto": [["RightFoot", "LeftFoot"], 0.3, 0.46],
		"clavar_dos_manos": [["RightFoot", "LeftFoot"], 0.62, 99.0]}
	if not cuales.has(rol):
		return
	var c: Array = cuales[rol]
	var t0: float = c[1]
	var f0: Array = _fk(an, t0)
	var peor: float = 0.0
	var t: float = t0
	while t <= minf(float(c[2]), an.length) + 0.0001:
		var f: Array = _fk(an, t)
		for n in (c[0] as Array):
			peor = maxf(peor, _go(f, n).distance_to(_go(f0, n)))
		t += 1.0 / 30.0
	_ok(peor <= PIE_MAX, "pies clavados (%s, de %.2f a %.2f s): se mueven %.4f ≤ 0,01" % [", ".join(PackedStringArray(c[0])), t0, minf(float(c[2]), an.length), peor])


## Lo propio de cada clip en su instante.
func _propias(rol: String, an: Animation) -> void:
	var f: Array = _fk(an, A.instante_de(rol))
	var bas: Array = _baston(f)
	var eje: Vector3 = bas[3]
	var elev: float = rad_to_deg(asin(eje.y))
	var orbe: Vector3 = bas[2]
	var cab: Vector3 = _centro_cabeza(f)
	print("      en el instante: punta %s palma %s orbe %s cabeza %s elevación %.0f°" % [_v(bas[0]), _v(bas[1]), _v(orbe), _v(cab), elev])
	if rol == "lanzar_alto":
		_ok(orbe.y > cab.y + 0.08, "al soltar el orbe está %.3f por encima del centro de la cabeza (> 0,08); la punta del gorro está a %.3f" % [orbe.y - cab.y, 0.95])
		var delante: float = orbe.z - _go(f, "Spine2").z
		print("      orbe %.3f sobre el centro de la cabeza (pedido ≥ 0,15) y %.3f por delante del pecho (≥ 0,20)" % [orbe.y - cab.y, delante])
		_ok(orbe.y - cab.y >= 0.15 and delante >= 0.20, "el brazo estirado arriba y adelante: orbe alto y adelantado")
		_ok(elev > 50.0 and elev < 68.0, "bastón a %.0f° de elevación (≈ 60°)" % elev)
		_ok(_go(f, "LeftFoot").z - _go(f, "RightFoot").z > 0.1, "piernas abiertas, la izquierda delante (%.3f)" % (_go(f, "LeftFoot").z - _go(f, "RightFoot").z))
	elif rol == "disparar":
		_ok(orbe.z > _go(f, "Spine2").z + 0.15, "al soltar el orbe está delante del cuerpo (%.3f por delante del pecho)" % (orbe.z - _go(f, "Spine2").z))
		# 27/12/2026, segunda vuelta: el encargo pasó a pedir el palo a ~20° (antes «casi horizontal», ≤ 15°).
		_ok(elev > 15.0 and elev < 25.0, "palo a %.0f° de elevación (≈ 20°)" % elev)
		_ok(_go(f, "LeftFoot").z - _go(f, "RightFoot").z > 0.16, "zancada: el izquierdo %.3f por delante del derecho" % (_go(f, "LeftFoot").z - _go(f, "RightFoot").z))
		print("      rodillas: delantera %.0f° de flexión, trasera %.0f°" % [_flexion(f, "Left"), _flexion(f, "Right")])
	elif rol == "clavar_dos_manos":
		# 27/12/2026: la punta se clava más lejos que en `clavar` (encargo: 0,45–0,50 delante) para que las manos queden ante el pecho; la runa iría en PUNTA_CLAVAR2.
		var ref: Animation = AnimacionesChaman.construir(sk, "")["clavar"]
		_agarre = Equipo3D.BASTON_CHAMAN_AGARRE      # `clavar` coge el palo donde siempre
		var p0: Vector3 = _baston(_fk(ref, AnimacionesChaman.INSTANTE_CLAVAR))[0]
		_agarre = A.agarre_de(rol)
		_ok((bas[0] as Vector3).distance_to(A.PUNTA_CLAVAR2) < 0.008, "la punta cae en PUNTA_CLAVAR2 (a %.4f; queda a %.3f de la de `clavar`)" % [(bas[0] as Vector3).distance_to(A.PUNTA_CLAVAR2), (bas[0] as Vector3).distance_to(p0)])
		var mi: Vector3 = _go(f, "LeftHand") + ((f[0] as Array)[rig.ix["LeftHand"]] as Basis) * AnimacionesChaman.MANO_IZQ_PALMA
		var u: float = (mi - (bas[0] as Vector3)).dot(eje)
		var sep: float = mi.distance_to((bas[0] as Vector3) + eje * u)
		_ok(sep < 0.02 and u < _agarre - 0.08, "la izquierda coge el palo (a %.3f del eje) y por debajo de la derecha (%.2f < %.2f)" % [sep, u, _agarre])
	elif rol == "trazar_bajo":
		var peor: float = 0.0
		var alto_mano: float = 0.0
		for k in range(75):
			var uu: float = float(k) / 75.0
			var g: Array = _fk(an, uu * an.length)
			if float(TrazosRitual.punta(uu)["baja"]) > 0.99:
				peor = maxf(peor, (_baston(g)[0] as Vector3).distance_to(AnimacionesChaman.punta_pedida(uu)))
			alto_mano = maxf(alto_mano, _go(g, "LeftHand").y)
		_ok(peor < 0.012, "la punta pasa por los trazos de la runa (desvío máx %.4f)" % peor)
		var fm: Array = _fk(an, A.instante_de(rol))
		print("      columna a %.0f° de la vertical" % rad_to_deg((_go(fm, "Neck") - _go(fm, "Hips")).angle_to(Vector3.UP)))
		_ok(alto_mano < 0.09, "la mano izquierda está en el suelo (muñeca a %.3f como mucho)" % alto_mano)


func _flexion(f: Array, lado: String) -> float:
	var a: Vector3 = _go(f, lado + "UpLeg")
	var b: Vector3 = _go(f, lado + "Leg")
	var c: Vector3 = _go(f, lado + "Foot")
	return rad_to_deg((b - a).angle_to(c - b))


func _v(v: Vector3) -> String:
	return "(%.2f %.2f %.2f)" % [v.x, v.y, v.z]
