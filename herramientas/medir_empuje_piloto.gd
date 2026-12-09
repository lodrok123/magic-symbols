extends SceneTree
## MIDE EL CLIP EMPUJE DE BLENDER YA RETARGETEADO (9/12, piloto): deriva de los pies (cm del modelo, tobillo y punta, horizontal y vertical, contra el fotograma 0), salto de la flexión de
## cada rodilla entre fotogramas (° por fotograma) y distancia mínima de la mano derecha a la cabeza y al torso. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_empuje_piloto.gd

func _initialize() -> void:
	_correr()


func _correr() -> void:
	var pj := Pj3D.new()
	root.add_child(pj)
	pj.cargar("jugadora_intermedia")
	for i in 3:
		await process_frame
	var sk: Skeleton3D = pj.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var clip: String = pj._buscar_clip("cast_empuje_blender")
	print("clip: ", clip)
	if clip == "":
		quit(1)
		return
	var an: Animation = pj._ap.get_animation(clip)
	print("largo %.3f s (%d fotogramas)" % [an.length, int(round(an.length * 30.0)) + 1])
	var n: int = int(round(an.length * 30.0))
	var alto: float = 1.0
	var h: int = sk.find_bone("mixamorig_HeadTop_End")
	var tabla: Array = []
	for k in range(n + 1):
		tabla.append(_fk(sk, an, float(k) / 30.0))
	var alto_m: float = ((tabla[0] as Dictionary)["mixamorig_HeadTop_End"] as Vector3).y
	print("alto del modelo (HeadTop_End en f0): %.3f u" % alto_m)
	for hueso in ["mixamorig_LeftFoot", "mixamorig_RightFoot", "mixamorig_LeftToeBase", "mixamorig_RightToeBase"]:
		var p0: Vector3 = (tabla[0] as Dictionary)[hueso]
		var dh: float = 0.0
		var dv: float = 0.0
		for k in range(n + 1):
			var p: Vector3 = (tabla[k] as Dictionary)[hueso]
			dh = maxf(dh, Vector2(p.x - p0.x, p.z - p0.z).length())
			dv = maxf(dv, absf(p.y - p0.y))
		print("deriva %-24s horizontal %.2f cm · vertical %.2f cm (modelo de %.2f m: %.2f %% del alto)" % [hueso, dh * 100.0, dv * 100.0, alto_m, dh / alto_m * 100.0])
	# 9/12 pasada 3: el pie izquierdo también da un paso (planta f0–f4, f6–f14, f17–f20). Pasada 2: deriva de los pies solo en los tramos PLANTADOS (izquierdo todo el clip; derecho f7–f14 y f18–f20) y desplazamiento de la cadera (x, z) que conserva el retarget
	for rango in [["Left", 0, 4], ["Left", 6, 14], ["Left", 17, n], ["Right", 7, 14], ["Right", 18, n]]:
		for hueso in ["Foot", "ToeBase"]:
			var nombre_h: String = "mixamorig_%s%s" % [rango[0], hueso]
			var q0: Vector3 = (tabla[int(rango[1])] as Dictionary)[nombre_h]
			var dd: float = 0.0
			for k in range(int(rango[1]), int(rango[2]) + 1):
				var q: Vector3 = (tabla[k] as Dictionary)[nombre_h]
				dd = maxf(dd, maxf(Vector2(q.x - q0.x, q.z - q0.z).length(), absf(q.y - q0.y)))
			print("PLANTADO %s f%d–f%d %-9s deriva máx. %.2f cm" % [rango[0], rango[1], rango[2], hueso, dd * 100.0])
	var linea: PackedStringArray = []
	for k in range(n + 1):
		linea.append("(%.1f,%.1f)" % [((tabla[k] as Dictionary)["mixamorig_LeftFoot"] as Vector3).x * 100.0, ((tabla[k] as Dictionary)["mixamorig_LeftFoot"] as Vector3).z * 100.0])
	print("pie izquierdo, altura del tobillo por fotograma (cm): ", " ".join(linea))
	for k in [4, 5, 6]:
		var hh: Vector3 = (tabla[k] as Dictionary)["mixamorig_Hips"]
		print("cadera f%d x %.2f y %.2f z %.2f cm" % [k, hh.x * 100.0, hh.y * 100.0, hh.z * 100.0])
	var c0: Vector3 = (tabla[0] as Dictionary)["mixamorig_Hips"]
	var cmax: float = 0.0
	var cmin_y: float = 0.0
	for k in range(n + 1):
		var c: Vector3 = (tabla[k] as Dictionary)["mixamorig_Hips"]
		cmax = maxf(cmax, Vector2(c.x - c0.x, c.z - c0.z).length())
		cmin_y = minf(cmin_y, c.y - c0.y)
	var cf: Vector3 = (tabla[n] as Dictionary)["mixamorig_Hips"]
	print("CADERA (retarget): desplazamiento x/z máx. %.1f cm (el retarget lo conserva) · neto f0→f%d %.2f cm · bajada máx. %.1f cm" % [cmax * 100.0, n, Vector2(cf.x - c0.x, cf.z - c0.z).length() * 100.0, -cmin_y * 100.0])
	for lado in ["Left", "Right"]:
		var prev: float = -1.0
		var salto: float = 0.0
		var mn: float = 999.0
		var mx: float = 0.0
		for k in range(n + 1):
			var d: Dictionary = tabla[k]
			var a: Vector3 = d["mixamorig_%sUpLeg" % lado]
			var b: Vector3 = d["mixamorig_%sLeg" % lado]
			var c: Vector3 = d["mixamorig_%sFoot" % lado]
			var ang: float = rad_to_deg((a - b).angle_to(c - b))
			mn = minf(mn, ang)
			mx = maxf(mx, ang)
			if prev >= 0.0:
				salto = maxf(salto, absf(ang - prev))
			prev = ang
		print("rodilla %s: ángulo %.1f–%.1f° · mayor salto entre fotogramas %.1f°" % [lado, mn, mx, salto])
	var dmin_cab: float = 99.0
	var dmin_tor: float = 99.0
	var k_cab: int = 0
	var k_tor: int = 0
	for k in range(n + 1):
		var d: Dictionary = tabla[k]
		var m: Vector3 = d["mixamorig_RightHand"]
		var cab: Vector3 = d["mixamorig_Head"]
		var dc: float = m.distance_to(cab)
		if dc < dmin_cab:
			dmin_cab = dc
			k_cab = k
		# distancia al eje del torso (segmento Hips–Spine2)
		var a: Vector3 = d["mixamorig_Spine"]
		var b: Vector3 = d["mixamorig_Spine2"]
		var cp: Vector3 = Geometry3D.get_closest_point_to_segment(m, a, b)
		var dt: float = m.distance_to(cp)
		if dt < dmin_tor:
			dmin_tor = dt
			k_tor = k
	print("mano derecha: mínimo a la cabeza (hueso Head) %.1f cm en f%d · mínimo al eje del torso %.1f cm en f%d" % [dmin_cab * 100.0, k_cab, dmin_tor * 100.0, k_tor])
	# trayectoria de la mano derecha (adelante = +Z)
	for k in [0, 3, 6, 8, 10, 12, 20]:
		var d: Dictionary = tabla[k]
		var m: Vector3 = d["mixamorig_RightHand"]
		var cad: Vector3 = d["mixamorig_Hips"]
		print("f%d mano derecha respecto a la cadera: adelante %.2f · izquierda %.2f · arriba %.2f · cadera y %.3f" % [k, m.z - cad.z, m.x - cad.x, m.y - cad.y, cad.y])
	quit()


func _fk(sk: Skeleton3D, an: Animation, t: float) -> Dictionary:
	var rot: Dictionary = {}
	var p_cad: Vector3 = Vector3.ZERO
	var cad: int = sk.find_bone("mixamorig_Hips")
	for tr in range(an.get_track_count()):
		var b: int = sk.find_bone(String(an.track_get_path(tr)).get_slice(":", 1))
		if b < 0 or an.track_get_key_count(tr) == 0:
			continue
		if an.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
			rot[b] = an.rotation_track_interpolate(tr, t)
		elif an.track_get_type(tr) == Animation.TYPE_POSITION_3D and b == cad:
			p_cad = an.position_track_interpolate(tr, t)
	var g: Dictionary = {}
	var res: Dictionary = {}
	for i in range(sk.get_bone_count()):
		var q: Quaternion = rot.get(i, sk.get_bone_rest(i).basis.get_rotation_quaternion())
		var loc := Transform3D(Basis(q), p_cad if i == cad else sk.get_bone_rest(i).origin)
		var p: int = sk.get_bone_parent(i)
		g[i] = loc if p < 0 else (g[p] as Transform3D) * loc
		res[sk.get_bone_name(i)] = (g[i] as Transform3D).origin
	return res
