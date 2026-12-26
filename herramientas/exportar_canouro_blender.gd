extends "res://herramientas/escenario_base.gd"
## 25/12/2026 · Saca a GLB la casa de Leonardo, la jugadora y el Canouro (cuerpo con mandíbula y sus gestos) para dibujar láminas y animar en Blender.
##   godot --path . --script res://herramientas/exportar_canouro_blender.gd -- <carpeta de salida>
const CUERPO = preload("res://presentacion/canouro_mandibula.res")
const LIB = preload("res://presentacion/canouro_acciones.res")

func _escenario() -> void:
	Partida.AUTOGUARDADO = false
	var sal: String = OS.get_cmdline_user_args()[0]
	for c in LIB.get_animation_list():
		print("CLIP %s %.2f %s" % [c, LIB.get_animation(c).length, LIB.get_animation(c).track_get_path(0)])
	await cargar("res://escenas/PuestoLeonardo.tscn")
	var p: Node = maqueta.get_node("PuestoGuardabosques")
	var n := 0
	while not p.call("listo") and n < 3000:
		n += 1
		await process_frame
	var sala: Node3D = p.call("nodo_sala", "cabana")
	print("SALA en ", sala.global_position)
	for h in sala.get_children():
		print("  ", h.name, " ", h.get("position"))
	_guardar(sala, sal + "/casa.glb")
	if OS.get_cmdline_user_args().size() > 1:                       # sola: sin el Canouro
		await _jugadora_sola(sal)
		_ok("exportado", true)
		return
	# el Canouro
	var pj := Pj3D.new()
	root.add_child(pj)
	pj.cargar("canouro_jefe")
	print("ESCALA jefe ", pj.scale, " alto ", pj.alto_modelo())
	var sk: Skeleton3D = pj._esqueleto()
	var ap: AnimationPlayer = pj._ap
	print("CLIPS jefe ", ap.get_animation_list(), " raiz ", ap.root_node)
	var tx: Texture2D = null
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var mt: Material = (mi as MeshInstance3D).get_active_material(0)
		print("MALLA ", mi.name, " ", mt, " ", mt.get("albedo_texture") if mt is BaseMaterial3D else "")
	var jaw := sk.add_bone("Jaw")
	sk.set_bone_parent(jaw, sk.find_bone("Head"))
	sk.set_bone_rest(jaw, CUERPO.get_meta("articulacion"))
	sk.reset_bone_pose(jaw)
	var pieza: MeshInstance3D = sk.find_children("*", "MeshInstance3D", true, false)[0]
	var base: Material = pieza.get_active_material(0)
	pieza.mesh = CUERPO
	pieza.skin = CUERPO.get_meta("enlace")
	pieza.set_surface_override_material(0, base)
	var boca := MeshInstance3D.new()
	boca.name = "Denticion"
	boca.mesh = CUERPO.get_meta("denticion")
	boca.skin = CUERPO.get_meta("dental")
	sk.add_child(boca)
	boca.skeleton = NodePath("..")
	ap.stop()
	ap.free()
	var ap2 := AnimationPlayer.new()
	sk.add_child(ap2)
	ap2.root_node = NodePath("..")
	ap2.add_animation_library("", LIB)
	var modelo: Node = sk
	while modelo.get_parent() != pj:
		modelo = modelo.get_parent()
	print("MODELO ", modelo.name, " ", (modelo as Node3D).transform)
	_guardar(modelo, sal + "/canouro.glb")
	await _jugadora_sola(sal)


func _jugadora_sola(sal: String) -> void:
	var jp: Node3D = maqueta.get("_jugador")
	var jap: AnimationPlayer = jp.get("_ap")
	print("JUGADORA ", jp.scale, " alto ", jp.call("alto_modelo"), " clips ", jap.get_animation_list())
	(jp.call("arbol") as AnimationTree).active = false
	for q in [["leer", "Idle", 0.5], ["susto", "kim_asustarse", 0.6], ["miedo", "kim_asustado", 0.8]]:
		jap.play(q[1])
		jap.seek(q[2], true)
		jap.pause()
		print("  ", q[1], " ", jap.get_animation(q[1]).length)
		await process_frame
		var cop: Node3D = jp.duplicate(0)
		for x in cop.find_children("*", "AnimationMixer", true, false) + cop.find_children("*", "SkeletonModifier3D", true, false) + cop.find_children("*", "GPUParticles3D", true, false):
			if is_instance_valid(x): x.free()
		cop.set_script(null)
		_guardar(cop, sal + "/jugadora_%s.glb" % q[0])
	_ok("exportado", true)

func _guardar(n: Node, ruta: String) -> void:
	for v in n.find_children("*", "MeshInstance3D", true, false):
		var mi := v as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mt: Material = mi.get_active_material(i)
			if mt is ShaderMaterial:
				var st := StandardMaterial3D.new()
				for q in (mt as ShaderMaterial).shader.get_shader_uniform_list():
					var val: Variant = (mt as ShaderMaterial).get_shader_parameter(q["name"])
					if val is Texture2D and st.albedo_texture == null and not String(q["name"]).to_lower().contains("norm"):
						st.albedo_texture = val
						print("   tex ", mi.name, " ", q["name"])
					elif val is Color and st.albedo_texture == null and String(q["name"]).contains("color"):
						st.albedo_color = val
				mi.material_override = null
				mi.set_surface_override_material(i, st)
	var doc := GLTFDocument.new()
	doc.visibility_mode = GLTFDocument.VISIBILITY_MODE_EXCLUDE      # Blender no lee los nodos ocultos
	var est := GLTFState.new()
	var e: int = doc.append_from_scene(n, est)
	print("GLB ", ruta, " ", e, " ", doc.write_to_filesystem(est, ruta))