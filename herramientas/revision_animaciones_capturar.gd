extends SceneTree
## REVISIÓN DE ANIMACIONES: CAPTURAS (6/12). Para cada clip de docs/revision_animaciones_2026-12-06/candidatos.json (los elige
## herramientas/revision_animaciones/elegir_candidatos.py a partir de medidas.json) monta el personaje como el juego (Pj3D.cargar) y saca
## fotogramas repartidos por el clip más los instantes marcados por las medidas, desde dos vistas: 3/4 de frente y de lado.
## Salida: docs/revision_animaciones_2026-12-06/fotos/<id>__<clip>__<vista>_<n>.png e indice_fotos.json. Las tiras con rótulos y la lámina
## las monta herramientas/revision_animaciones/montar_laminas.py. NECESITA VENTANA (pinta de verdad):
##   godot --path . --resolution 320x240 --script res://herramientas/revision_animaciones_capturar.gd

const BASE: String = "res://docs/revision_animaciones_2026-12-06"
const TAM: Vector2i = Vector2i(360, 480)
const REPARTIDOS: int = 6
## Vistas en el marco del personaje (x = su derecha, z = hacia donde mira): 3/4 de frente por su derecha y de lado (por su derecha).
const VISTAS: Dictionary = {"frente": Vector3(0.6, 0.25, 0.8), "lado": Vector3(1.0, 0.12, 0.0)}
const DIST: float = 2.0
const GROSOR: float = 0.006
## Palitos encima del modelo (se ven a través de la ropa): izquierda azul, derecha roja, columna blanca.
const CADENAS: Array = [
	[["hips", "spine", "spine1", "spine2", "neck", "head"], Color(1, 1, 1)],
	[["leftshoulder", "leftarm", "leftforearm", "lefthand"], Color(0.2, 0.45, 1.0)],
	[["rightshoulder", "rightarm", "rightforearm", "righthand"], Color(1.0, 0.25, 0.2)],
	[["hips", "leftupleg", "leftleg", "leftfoot", "lefttoebase"], Color(0.2, 0.45, 1.0)],
	[["hips", "rightupleg", "rightleg", "rightfoot", "righttoebase"], Color(1.0, 0.25, 0.2)]]

var _vp: SubViewport
var _cam: Camera3D
var _palos: MeshInstance3D
var _im: ImmediateMesh
var _carpeta: String = "fotos"
var _indice: String = "indice_fotos.json"


func _initialize() -> void:
	_correr()


func _correr() -> void:
	Pj3D.validar_al_cargar = false
	var cand: Array = JSON.parse_string(FileAccess.get_file_as_string(BASE.path_join("candidatos.json")))
	# Con `-- id:clip,id:clip` recaptura solo esos clips en fotos_despues/ (índice indice_fotos_despues.json): las fotos de antes se quedan.
	var solo: PackedStringArray = OS.get_cmdline_user_args()[0].split(",") if not OS.get_cmdline_user_args().is_empty() else PackedStringArray()
	if not solo.is_empty():
		cand = cand.filter(func(c): return solo.has("%s:%s" % [c["id"], c["clip"]]))
		for s in solo:     # los que no estaban entre los candidatos (p. ej. clips que Pablo marcó en el lab) se capturan igual, sin marcas
			if not cand.any(func(c): return "%s:%s" % [c["id"], c["clip"]] == s):
				cand.append({"id": s.get_slice(":", 0), "clip": s.get_slice(":", 1), "marcas": []})
		_carpeta = "fotos_despues"
		_indice = "indice_fotos_despues.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BASE.path_join(_carpeta)))
	_vp = SubViewport.new()
	_vp.size = TAM
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	root.add_child(_vp)
	_escenario()
	var indice: Array = []
	var por_id: Dictionary = {}
	for c in cand:
		if not por_id.has(c["id"]):
			por_id[c["id"]] = []
		(por_id[c["id"]] as Array).append(c)
	for id in por_id:
		var pj := Pj3D.new()
		_vp.add_child(pj)
		if not pj.cargar(String(id)) or pj._ap == null:
			print("FALTA ", id)
			pj.queue_free()
			continue
		pj.set_alto(1.0)
		await process_frame
		pj.set_process(false)
		if pj._arbol != null:
			pj._arbol.active = false
		pj._ap.active = true
		var sk: Skeleton3D = pj.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var huesos: Dictionary = {}
		for i in range(sk.get_bone_count()):
			var k: String = sk.get_bone_name(i).replace("mixamorig", "").lstrip("_:").to_lower()
			if not huesos.has(k):
				huesos[k] = i
		var cad: int = int(huesos.get("hips", -1))
		# Marco del personaje en reposo: derecha = de la pierna izquierda a la derecha; frente = derecha × arriba.
		var der := Vector3.RIGHT
		if huesos.has("leftupleg") and huesos.has("rightupleg"):
			var bl: Basis = sk.global_transform.basis
			der = bl * (sk.get_bone_global_rest(int(huesos["rightupleg"])).origin - sk.get_bone_global_rest(int(huesos["leftupleg"])).origin)
			der.y = 0.0
			der = der.normalized()
		var frente: Vector3 = Vector3.UP.cross(der).normalized()
		for c in (por_id[id] as Array):
			var clip: String = String(c["clip"])
			if not pj._ap.has_animation(clip):
				print("FALTA CLIP ", id, " ", clip)
				continue
			var largo: float = pj._ap.get_animation(clip).length
			var tiempos: Array = []
			for k in range(REPARTIDOS):
				tiempos.append([largo * float(k) / float(REPARTIDOS - 1) if k < REPARTIDOS - 1 else maxf(largo - 0.01, 0.0), false])
			for m in (c["marcas"] as Array):
				tiempos.append([float(m), true])
			tiempos.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
			var fotos: Array = []
			for n in range(tiempos.size()):
				var t: float = float(tiempos[n][0])
				pj._ap.play(clip)
				pj._ap.seek(t, true)
				pj._ap.pause()
				sk.force_update_all_bone_transforms()
				var foco := Vector3(0.0, 0.5, 0.0)
				if cad >= 0:
					var pc: Vector3 = sk.global_transform * sk.get_bone_global_pose(cad).origin
					foco = Vector3(pc.x, 0.5, pc.z)
				var nombres: Dictionary = {}
				for v in VISTAS:
					var vv: Vector3 = VISTAS[v]
					var pos_cam: Vector3 = foco + (der * vv.x + Vector3.UP * vv.y + frente * vv.z).normalized() * DIST
					_cam.look_at_from_position(pos_cam, foco)
					_dibujar_palos(sk, huesos, pos_cam)
					await RenderingServer.frame_post_draw
					await RenderingServer.frame_post_draw
					var arch: String = "%s__%s__%s_%d.png" % [id, clip.validate_filename(), v, n]
					_vp.get_texture().get_image().save_png(BASE.path_join(_carpeta).path_join(arch))
					nombres[v] = arch
				fotos.append({"t": snappedf(t, 0.01), "marca": bool(tiempos[n][1]), "archivos": nombres})
			indice.append({"id": id, "clip": clip, "fotos": fotos})
			print("capturado ", id, " ", clip)
		pj.queue_free()
		await process_frame
	# 7/12: una recaptura parcial SUMA al índice de después (antes lo pisaba y la lámina perdía las fotos de las otras arregladas).
	if not solo.is_empty() and FileAccess.file_exists(BASE.path_join(_indice)):
		var previo = JSON.parse_string(FileAccess.get_file_as_string(BASE.path_join(_indice)))
		if previo is Array:
			var nuevos: Dictionary = {}
			for e in indice:
				nuevos[str(e.id) + "/" + str(e.clip)] = true
			var juntos: Array = []
			for e in previo:
				if not nuevos.has(str(e.id) + "/" + str(e.clip)):
					juntos.append(e)
			indice = juntos + indice
	var f := FileAccess.open(BASE.path_join(_indice), FileAccess.WRITE)
	f.store_string(JSON.stringify(indice, "\t"))
	f.close()
	print("FIN")
	quit()


## Cada tramo es una tira plana encarada a la cámara (2 triángulos), para que se vea gruesa; con `vista` = posición de la cámara.
func _dibujar_palos(sk: Skeleton3D, huesos: Dictionary, vista: Vector3) -> void:
	_im.clear_surfaces()
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for cad in CADENAS:
		var nombres: Array = cad[0]
		for i in range(nombres.size() - 1):
			if not huesos.has(nombres[i]) or not huesos.has(nombres[i + 1]):
				continue
			var a: Vector3 = sk.global_transform * sk.get_bone_global_pose(int(huesos[nombres[i]])).origin
			var b: Vector3 = sk.global_transform * sk.get_bone_global_pose(int(huesos[nombres[i + 1]])).origin
			var lado: Vector3 = (b - a).cross(vista - a).normalized() * GROSOR
			for v in [a - lado, a + lado, b + lado, a - lado, b + lado, b - lado]:
				_im.surface_set_color(cad[1])
				_im.surface_add_vertex(v)
	_im.surface_end()


func _escenario() -> void:
	_im = ImmediateMesh.new()
	_palos = MeshInstance3D.new()
	_palos.mesh = _im
	var mp := StandardMaterial3D.new()
	mp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mp.vertex_color_use_as_albedo = true
	mp.no_depth_test = true
	mp.cull_mode = BaseMaterial3D.CULL_DISABLED
	mp.render_priority = 10
	_palos.material_override = mp
	_vp.add_child(_palos)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.82, 0.84, 0.87)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.light_energy = 1.0
	sol.rotation_degrees = Vector3(-45.0, 30.0, 0.0)
	_vp.add_child(sol)
	var suelo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	suelo.mesh = pm
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded;\nvarying vec3 p_mundo;\nvoid vertex(){ p_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\nvoid fragment(){\n\tvec2 p = p_mundo.xz * 4.0;\n\tvec2 g = abs(fract(p - 0.5) - 0.5) / fwidth(p);\n\tfloat l = 1.0 - min(min(g.x, g.y), 1.0);\n\tALBEDO = mix(vec3(0.55, 0.57, 0.6), vec3(0.35, 0.37, 0.42), l);\n}\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	suelo.material_override = mat
	_vp.add_child(suelo)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_cam.near = 0.05
	_vp.add_child(_cam)
	_cam.current = true
