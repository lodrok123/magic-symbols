extends "res://herramientas/escenario_base.gd"
## Comparación V8/V9: dos procesos con igual mapa, cámaras A4 y reloj de shader fijo.
## godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/captura_piloto_arte_v9.gd -- v8
## Repetir con -- v9. Sin precalentado de hechizos ni partículas ambientales para aislar el arte.
const DIR := "res://output/piloto_arte_v9"
const VISTAS := [
	["01_entrada", Vector2i(12, 35)], ["02_paso", Vector2i(13, 29)],
	["03_pradera", Vector2i(15, 24)], ["04_puente", Vector2i(17, 22)],
	["05_orilla_norte", Vector2i(17, 16)], ["06_escalera", Vector2i(18, 12)],
	["07_santuario", Vector2i(18, 8)], ["08_castro", Vector2i(30, 29)],
	["09_roble", Vector2i(6, 13)], ["10_mirador", Vector2i(34, 14)],
]
var _shaders_fijados: Dictionary = {}


func _escenario() -> void:
	var version := "v8" if "v8" in OS.get_cmdline_user_args() else "v9"
	Engine.set_meta("lab_sin_raton", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	var ruta := "res://laboratorios/piloto_%s/PilotoArte%s.tscn" % [version, version.to_upper()]
	var packed := load(ruta) as PackedScene
	_ok("la escena carga", packed != null)
	if packed == null:
		return
	maqueta = packed.instantiate()
	maqueta.set("precalentar_al_inicio", false)
	root.add_child(maqueta)
	await avanzar(15)
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador if lanzador != null else null
	_ok("jugadora y agua disponibles", jugador != null and Terreno3D.agua_sim != null)
	if jugador == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	for tipo in ["GPUParticles3D", "CPUParticles3D"]:
		for obj in maqueta.find_children("*", tipo, true, false):
			(obj as Node3D).visible = false
	await avanzar(100)
	_fijar_reloj()
	var invariantes := _invariantes()
	var fotos: Array = []
	var base: Dictionary = {}
	if version == "v9" and FileAccess.file_exists(DIR + "/v8.json"):
		base = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/v8.json"))
		for clave in invariantes:
			# JSON carga los números como float: normalizar ambos lados evita confundir 63 con 63.0.
			var normalizado: Variant = JSON.parse_string(JSON.stringify(invariantes[clave]))
			_ok("V8/V9: " + clave, JSON.stringify(normalizado) == JSON.stringify(base["invariantes"].get(clave)))
	for i in VISTAS.size():
		var v: Array = VISTAS[i]
		var c: Vector2i = v[1]
		_ok("posición transitable " + v[0], maqueta.call("_letra", c) != "#" and maqueta.call("_letra", c) != "~")
		colocar_jugador(c)
		maqueta.call("fijar_modo", 1, 3)
		maqueta.set("_giro_cam", 0.0)
		maqueta.set("_camara_salto", true)
		await avanzar(60)
		_fijar_reloj()
		var original := root.get_camera_3d()
		var tf := original.global_transform
		if not base.is_empty():
			var t: Array = base["fotos"][i]["transformacion"]
			tf = Transform3D(Basis(Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], t[5]), Vector3(t[6], t[7], t[8])), Vector3(t[9], t[10], t[11]))
		var fija := Camera3D.new()
		root.add_child(fija)
		fija.global_transform = tf
		fija.fov = original.fov
		fija.near = original.near
		fija.far = original.far
		fija.keep_aspect = original.keep_aspect
		fija.make_current()
		Engine.time_scale = 0.0
		await avanzar(2)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var archivo: String = "%s_%s.png" % [v[0], version]
		_ok("foto " + archivo, img.save_png(DIR + "/" + archivo) == OK and img.get_size() == Vector2i(1600, 900))
		var valores := [tf.basis.x.x, tf.basis.x.y, tf.basis.x.z, tf.basis.y.x, tf.basis.y.y, tf.basis.y.z, tf.basis.z.x, tf.basis.z.y, tf.basis.z.z, tf.origin.x, tf.origin.y, tf.origin.z]
		fotos.append({"archivo": archivo, "celda": [c.x, c.y], "transformacion": valores, "fov": fija.fov, "preset": maqueta.get("cp_preset"), "hierba": (maqueta.get("_hierba_v4") as Node).call("estadisticas")})
		original.make_current()
		fija.queue_free()
		Engine.time_scale = 1.0
	var f := FileAccess.open(DIR + "/" + version + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": version, "fotos": fotos, "invariantes": invariantes, "fallos": _fallos, "renderer": RenderingServer.get_current_rendering_method(), "gpu": RenderingServer.get_video_adapter_name(), "protocolo": "Shader TIME=4 s; sin precalentado, HUD, combate ni partículas ambientales. V9 usa las cámaras guardadas por V8. No mide rendimiento."}, "\t"))
	maqueta.queue_free()
	maqueta = null
	jugador = null
	lanzador = null
	await avanzar(20)


func _fijar_reloj() -> void:
	var re := RegEx.new()
	re.compile("\\bTIME\\b")
	for obj in maqueta.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = []
		var g := obj as GeometryInstance3D
		mats.append(g.material_override)
		var mesh: Mesh = null
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				mats.append((g as MeshInstance3D).get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i))
		for mat in mats:
			if mat is ShaderMaterial:
				var sh: Shader = (mat as ShaderMaterial).shader
				if sh != null and not _shaders_fijados.has(sh.get_instance_id()):
					_shaders_fijados[sh.get_instance_id()] = true
					sh.code = re.sub(sh.code, "(4.0)", true)


func _invariantes() -> Dictionary:
	var bloqueos: Array = []
	for c in maqueta.get("_bloqueos"):
		bloqueos.append("%d,%d" % [c.x, c.y])
	bloqueos.sort()
	var alturas := PackedFloat32Array(maqueta.get("_alturas_bajas_v5"))
	var sol: DirectionalLight3D = maqueta.get("_sol")
	var firma: Dictionary = {}
	for nombre in ["_mat_agua", "_mat_lecho_agua", "_mat_pared_cauce"]:
		var mat: Material = maqueta.get(nombre)
		if mat is ShaderMaterial:
			var sm := mat as ShaderMaterial
			firma[nombre] = sm.shader.code.md5_text()
			for u in sm.shader.get_shader_uniform_list():
				var valor: Variant = sm.get_shader_parameter(u.name)
				firma[nombre + "/" + String(u.name)] = (valor as Resource).resource_path if valor is Resource else str(valor)
	return {"mapa": FileAccess.get_md5("res://mundo/datos_nivel/mapas/PilotoArteV8.txt"), "casillas_bloqueadas": bloqueos, "cuerpos_solidos": (maqueta.get("_cuerpos") as Node).get_child_count(), "relieve_bajo": alturas.to_byte_array().hex_encode().sha256_text(), "rampas": JSON.stringify(Terreno3D.rampas_acotadas), "sol_agua": str([sol.light_color, sol.light_energy, sol.rotation_degrees, sol.shadow_caster_mask]), "materiales_agua": firma}
