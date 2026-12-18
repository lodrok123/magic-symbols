extends SceneTree
## FOTOGRAMAS de clips candidatos (15/12/2026: frenadas, giros, arranques y paso lateral de Mixamo) traducidos a la jugadora del juego, para montarlos en GIF
## con herramientas/montar_clips_candidatos.py. A diferencia de captura_mixamo_clips.gd (hojas de 3 instantes), saca el clip entero a 15 fotogramas por segundo.
## NECESITA VENTANA:
##   <godot> --path . --resolution 480x480 --script res://herramientas/captura_clips_candidatos.gd -- <glb_de_clips> [<carpeta_salida>]
## Salida: <carpeta_salida>/<clip>/<nnn>.png (por defecto output/revision_anim/clips).

const ID_DESTINO: String = "jugadora_intermedia"
const FPS: float = 15.0
var _cam: Camera3D = null


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("uso: -- <glb_de_clips> [<carpeta_salida>]")
		quit(1)
		return
	var salida: String = args[1] if args.size() > 1 else ProjectSettings.globalize_path("res://output/revision_anim/clips")
	_entorno()
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.far = 100.0
	_cam.fov = 30.0
	root.add_child(_cam)
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	if doc.append_from_file(args[0], estado) != OK:
		push_error("no se pudo leer " + args[0])
		quit(1)
		return
	var fuente: Node3D = doc.generate_scene(estado) as Node3D
	root.add_child(fuente)
	fuente.visible = false
	var sk_s: Skeleton3D = fuente.find_children("*", "Skeleton3D", true, false)[0]
	var ap_s: AnimationPlayer = fuente.find_children("*", "AnimationPlayer", true, false)[0]
	var pj := Pj3D.new()
	root.add_child(pj)
	pj.cargar(ID_DESTINO)
	for i in 3:
		await process_frame
	var sk_d: Skeleton3D = pj.find_children("*", "Skeleton3D", true, false)[0]
	if pj._arbol != null:
		pj._arbol.active = false
	var ap_d: AnimationPlayer = pj._ap
	ap_d.active = true
	var c := ClipsFamilia._Ctx.new()
	c.preparar(fuente, sk_s, pj._modelo, sk_d, ClipsFamilia.alinear_de(ID_DESTINO))
	var lib: AnimationLibrary = ap_d.get_animation_library("")
	var prefijo: String = String(pj._modelo.get_path_to(sk_d)) + ":"
	var cadera_i: int = sk_d.find_bone("mixamorig_Hips")
	for nombre in ap_s.get_animation_list():
		var an_d: Animation = (c.traducir(ap_s.get_animation(nombre), prefijo) as Array)[0]
		lib.add_animation("mx_" + String(nombre), an_d)
		var dir: String = salida.path_join(String(nombre))
		DirAccess.make_dir_recursive_absolute(dir)
		ap_d.play("mx_" + String(nombre))
		ap_d.pause()
		var n: int = int(ceil(an_d.length * FPS))
		var x0: float = INF
		var recorre: float = 0.0
		for f in n + 1:
			ap_d.seek(minf(float(f) / FPS, an_d.length), true)
			await process_frame
			var cadera: Vector3 = sk_d.global_transform * sk_d.get_bone_global_pose(cadera_i).origin
			if x0 == INF:
				x0 = cadera.x
			# La cámara sigue a la cadera en tres cuartos (varios clips avanzan y se salían del cuadro): el avance se ve en las baldosas del suelo.
			var foco := Vector3(cadera.x, 0.5, cadera.z)
			_cam.look_at_from_position(foco + Vector3(0.75, 0.35, 1.0).normalized() * 4.2, foco)
			recorre = maxf(recorre, Vector2(cadera.x - x0, cadera.z).length())
			for i in 2:
				await process_frame
			root.get_viewport().get_texture().get_image().save_png(dir.path_join("%03d.png" % f))
		print("CLIP %-28s %.2f s  fotogramas=%d  cadera se aleja %.2f u" % [nombre, an_d.length, n + 1, recorre])
	quit(0)


func _entorno() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.47, 0.5)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.light_energy = 0.9
	sol.rotation_degrees = Vector3(-40.0, -25.0, 0.0)
	root.add_child(sol)
	var suelo := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(20, 20)
	suelo.mesh = pl
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvarying vec3 p;\nvoid vertex(){ p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\nvoid fragment(){ float c = mod(floor(p.x * 2.0) + floor(p.z * 2.0), 2.0); ALBEDO = mix(vec3(0.27, 0.29, 0.33), vec3(0.34, 0.36, 0.40), c); }"
	var mt := ShaderMaterial.new()
	mt.shader = sh
	suelo.material_override = mt
	root.add_child(suelo)
