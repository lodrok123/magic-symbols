extends SceneTree
## MIDE los clips candidatos de marcha (15/12/2026) ya traducidos a la jugadora: cuánto avanza la cadera, a qué velocidad entra y sale, cuánto gira el cuerpo
## y en qué instantes apoya cada pie. Sirve para decidir recortes y cómo quitar el avance al montarlos. Sin ventana:
##   <godot> --headless --path . --script res://herramientas/medir_clips_candidatos.gd -- <glb_de_clips>

const ID_DESTINO: String = "jugadora_intermedia"
const DT: float = 1.0 / 30.0


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	if args.is_empty() or doc.append_from_file(args[0], estado) != OK:
		push_error("uso: -- <glb_de_clips>")
		quit(1)
		return
	var fuente: Node3D = doc.generate_scene(estado) as Node3D
	root.add_child(fuente)
	var sk_s: Skeleton3D = fuente.find_children("*", "Skeleton3D", true, false)[0]
	var ap_s: AnimationPlayer = fuente.find_children("*", "AnimationPlayer", true, false)[0]
	var pj := Pj3D.new()
	root.add_child(pj)
	pj.cargar(ID_DESTINO)
	for i in 3:
		await process_frame
	var sk: Skeleton3D = pj.find_children("*", "Skeleton3D", true, false)[0]
	if pj._arbol != null:
		pj._arbol.active = false
	var ap: AnimationPlayer = pj._ap
	ap.active = true
	var c := ClipsFamilia._Ctx.new()
	c.preparar(fuente, sk_s, pj._modelo, sk, ClipsFamilia.alinear_de(ID_DESTINO))
	var lib: AnimationLibrary = ap.get_animation_library("")
	var prefijo: String = String(pj._modelo.get_path_to(sk)) + ":"
	var h: int = sk.find_bone("mixamorig_Hips")
	var pies: Array = [sk.find_bone("mixamorig_LeftFoot"), sk.find_bone("mixamorig_RightFoot")]
	print("clip;dur;avance_x;avance_z;vel_ini;vel_fin;giro_grados;apoyos_izq;apoyos_der")
	for nombre in ap_s.get_animation_list():
		var an: Animation = (c.traducir(ap_s.get_animation(nombre), prefijo) as Array)[0]
		lib.add_animation("mx_" + String(nombre), an)
		ap.play("mx_" + String(nombre))
		ap.pause()
		var n: int = int(round(an.length / DT))
		var pos: Array = []
		var yaw: Array = []
		var alt: Array = [[], []]
		for f in n + 1:
			ap.seek(minf(float(f) * DT, an.length), true)
			await process_frame
			var t: Transform3D = sk.global_transform * sk.get_bone_global_pose(h)
			pos.append(t.origin)
			var z: Vector3 = t.basis.z
			yaw.append(atan2(z.x, z.z))
			for p in 2:
				(alt[p] as Array).append((sk.global_transform * sk.get_bone_global_pose(pies[p])).origin.y)
		var giro: float = 0.0
		for f in range(1, yaw.size()):
			giro += angle_difference(yaw[f - 1], yaw[f])
		var k: int = mini(4, n)
		var v_ini: float = Vector2(pos[k].x - pos[0].x, pos[k].z - pos[0].z).length() / (float(k) * DT)
		var v_fin: float = Vector2(pos[n].x - pos[n - k].x, pos[n].z - pos[n - k].z).length() / (float(k) * DT)
		var ap_txt: Array = []
		for p in 2:
			var a: Array = alt[p]
			var suelo: float = a.min() + 0.02
			var tramos: Array = []
			var ini: int = -1
			for f in a.size():
				var abajo: bool = a[f] <= suelo
				if abajo and ini < 0:
					ini = f
				if (not abajo or f == a.size() - 1) and ini >= 0:
					tramos.append("%.2f-%.2f" % [float(ini) * DT, float(f) * DT])
					ini = -1
			ap_txt.append(" ".join(tramos))
		print("%s;%.2f;%.2f;%.2f;%.2f;%.2f;%.0f;%s;%s" % [nombre, an.length, pos[n].x - pos[0].x, pos[n].z - pos[0].z, v_ini, v_fin, rad_to_deg(giro), ap_txt[0], ap_txt[1]])
		# Curvas cada 0,1 s: lo recorrido desde el principio (u) y lo girado (°). Para elegir los recortes.
		var cur: Array = []
		var g: float = 0.0
		for f in range(0, n + 1):
			if f > 0:
				g += angle_difference(yaw[f - 1], yaw[f])
			if f % 3 == 0 or f == n:
				cur.append("%.1f:%.2f/%.0f" % [float(f) * DT, Vector2(pos[f].x - pos[0].x, pos[f].z - pos[0].z).length(), rad_to_deg(g)])
		print("   curva t:avance/giro  ", " ".join(cur))
	quit(0)
