extends SceneTree
## MIDE LA MEZCLA DE ENTRADA DEL EMPUJE DE BLENDER EN EL JUEGO (9/12): con Pj3D real y su árbol de animación, para varias `mezcla` de la variación x_mano:
##   · PESO del clip en cada fotograma tras `lanzar`: para cada hueso, giro respecto al idle del juego dividido por el giro de la referencia (mezcla 0 = clip puro);
##     se imprime la mediana de los huesos que el clip mueve más de 6° (no es un peso del árbol: es lo que se ve en el esqueleto).
##   · SALTO DE ENTRADA: máximo giro de un hueso (°) y desplazamiento de manos y pies (cm, en el mundo) entre el último fotograma de idle y el primero del lanzamiento,
##     frente al salto normal entre fotogramas dentro del clip (máximo y mediana de los máximos por fotograma).
## Sin ventana:  godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_mezcla_empuje.gd

const MEZCLAS: Array = [0.0, 0.05, 0.10, 0.15]
const N: int = 14
const EXTREMOS: Array = ["mixamorig_LeftHand", "mixamorig_RightHand", "mixamorig_LeftFoot", "mixamorig_RightFoot"]


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var res: Dictionary = {}
	for m in MEZCLAS:
		CastPoints.EMPUJE_BLENDER_DATOS["mezcla"] = m
		res[m] = await _una(float(m))
	CastPoints.EMPUJE_BLENDER_DATOS["mezcla"] = 0.05
	var ref: Dictionary = res[0.0]
	var base: Array = (ref["idle"] as Array)
	print("")
	print("PESO del clip por fotograma tras lanzar (t = k/30 s; el disparo está a 0.25 s ≈ k 7–8; f3 ≈ k 3, f5 ≈ k 5)")
	for m in MEZCLAS:
		if m == 0.0:
			continue
		var linea: PackedStringArray = []
		for k in range(N):
			linea.append("k%d:%.2f" % [k, _peso(base, (res[m]["poses"] as Array)[k], (ref["poses"] as Array)[k])])
		print("mezcla %.2f  " % m, " ".join(linea))
	print("")
	for m in MEZCLAS:
		var r: Dictionary = res[m]
		print("ENTRADA mezcla %.2f: salto idle→primer fotograma del lanzamiento: hueso máx. %.1f° · manos/pies máx. %.2f cm  |  dentro del clip (k1..): máx. %.1f° / %.2f cm · mediana de los máx. %.1f° / %.2f cm" % [m, r["ent_g"], r["ent_cm"], r["clip_g"], r["clip_cm"], r["clip_g_med"], r["clip_cm_med"]])
	quit()


func _una(mezcla: float) -> Dictionary:
	var pj := Pj3D.new()
	root.add_child(pj)
	pj.cargar("jugadora_intermedia")
	pj.grafo = ArbolAnimPj.GRAFO_HEROE
	pj.set_alto(1.0)
	for i in 5:
		await process_frame
	var sk: Skeleton3D = pj.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	pj.jugar("idle")
	for i in 20:
		await process_frame
	var idle: Array = _pose(sk)
	var idle_ext: Array = _ext(sk)
	var dur: float = pj.lanzar("proyectil", "fire", "x_mano")
	var poses: Array = []
	var exts: Array = []
	for k in range(N):
		await process_frame
		poses.append(_pose(sk))
		exts.append(_ext(sk))
	var r: Dictionary = {"idle": idle, "poses": poses, "mezcla": mezcla, "dur": dur}
	# salto de entrada (idle → primer fotograma del lanzamiento) y saltos normales dentro del clip
	r["ent_g"] = _salto_g(idle, poses[0])
	var lista: Array = []
	for i in range(idle.size()):
		lista.append([_ang(idle[i], poses[0][i]), sk.get_bone_name(i)])
	lista.sort_custom(func(a, b): return a[0] > b[0])
	var tx: PackedStringArray = []
	for j in range(6):
		tx.append("%s %.0f°" % [String(lista[j][1]).trim_prefix("mixamorig_"), lista[j][0]])
	print("mezcla %.2f: huesos que más saltan en la entrada: %s" % [mezcla, ", ".join(tx)])
	r["ent_cm"] = _salto_cm(idle_ext, exts[0])
	var gs: Array = []
	var cs: Array = []
	for k in range(1, N):
		gs.append(_salto_g(poses[k - 1], poses[k]))
		cs.append(_salto_cm(exts[k - 1], exts[k]))
	r["clip_g"] = _maximo(gs)
	r["clip_cm"] = _maximo(cs)
	r["clip_g_med"] = _mediana(gs)
	r["clip_cm_med"] = _mediana(cs)
	pj.soltar_lanzar()
	for i in 30:
		await process_frame
	pj.queue_free()
	await process_frame
	return r


func _pose(sk: Skeleton3D) -> Array:
	var a: Array = []
	for i in range(sk.get_bone_count()):
		a.append(sk.get_bone_pose_rotation(i))
	return a


func _ext(sk: Skeleton3D) -> Array:
	var a: Array = []
	for h in EXTREMOS:
		a.append(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(h)).origin)
	return a


func _ang(a: Quaternion, b: Quaternion) -> float:
	return rad_to_deg(a.angle_to(b))


func _salto_g(a: Array, b: Array) -> float:
	var mx: float = 0.0
	for i in range(a.size()):
		mx = maxf(mx, _ang(a[i], b[i]))
	return mx


func _salto_cm(a: Array, b: Array) -> float:
	var mx: float = 0.0
	for i in range(a.size()):
		mx = maxf(mx, ((a[i] as Vector3) - (b[i] as Vector3)).length() * 100.0)
	return mx


func _maximo(v: Array) -> float:
	var mx: float = 0.0
	for x in v:
		mx = maxf(mx, float(x))
	return mx


func _mediana(v: Array) -> float:
	var s: Array = v.duplicate()
	s.sort()
	return float(s[s.size() / 2])


## Mediana, sobre los huesos que la referencia mueve más de 6° desde el idle, de (giro del hueso en `pose`) / (giro de la referencia).
func _peso(idle: Array, pose: Array, ref: Array) -> float:
	var v: Array = []
	for i in range(idle.size()):
		var g_ref: float = _ang(idle[i], ref[i])
		if g_ref > 6.0:
			v.append(_ang(idle[i], pose[i]) / g_ref)
	if v.is_empty():
		return -1.0
	return _mediana(v)
