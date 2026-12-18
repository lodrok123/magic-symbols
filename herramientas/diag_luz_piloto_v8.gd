extends "res://herramientas/escenario_base.gd"
## Diagnóstico (10/12/2026, Pablo: «¿por qué aparece una banda amarilla abajo? la sombra no es natural»).
## Fotos de la V8 con cámara A4 en varias vistas: normal, sin rayos de los claros y sin atmósfera; y vuelca la luz del entorno.
## godot --path . --resolution 1600x900 -s res://herramientas/diag_luz_piloto_v8.gd -- v8
const DIR := "res://output/diag_luz_piloto_v8"
const VISTAS := [["01_entrada", Vector2i(12, 35)], ["02_paso", Vector2i(13, 29)], ["03_pradera", Vector2i(15, 24)], ["04_puente", Vector2i(17, 22)],
	["05_orilla_norte", Vector2i(17, 16)], ["06_escalera", Vector2i(18, 12)], ["08_castro", Vector2i(30, 29)], ["09_roble", Vector2i(6, 13)],
	["10_vagoneta", Vector2i(23, 29)], ["11_vagoneta_sur", Vector2i(23, 31)]]


func _escenario() -> void:
	var version := "v9" if "v9" in OS.get_cmdline_user_args() else "v8"
	var variante := "blanca" if "blanca" in OS.get_cmdline_user_args() else "actual"
	Engine.set_meta("lab_sin_raton", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	var packed := load("res://laboratorios/piloto_%s/PilotoArte%s.tscn" % [version, version.to_upper()]) as PackedScene
	maqueta = packed.instantiate()
	maqueta.set("precalentar_al_inicio", false)
	maqueta.set("luz_blanca", variante == "blanca")
	root.add_child(maqueta)
	await avanzar(15)
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador if lanzador != null else null
	if jugador == null:
		_ok("jugadora", false)
		return
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	if not "hud" in OS.get_cmdline_user_args():
		for cl in root.find_children("*", "CanvasLayer", true, false):
			(cl as CanvasLayer).visible = false
	else:
		root.size = Vector2i(2000, 1069)
	await avanzar(100)
	var env: Environment = maqueta.get("_env")
	var sol: DirectionalLight3D = maqueta.get("_sol")
	var tarde: DirectionalLight3D = maqueta.get("_sol_tarde")
	print("DIAG env ambient src=%s color=%s energy=%s sky_contrib=%s tonemap=%s exp=%s white=%s" % [env.ambient_light_source, env.ambient_light_color, env.ambient_light_energy, env.ambient_light_sky_contribution, env.tonemap_mode, env.tonemap_exposure, env.tonemap_white])
	print("DIAG fog on=%s color=%s dens=%s  adj=%s sat=%s  bg=%s" % [env.fog_enabled, env.fog_light_color, env.fog_density, env.adjustment_enabled, env.adjustment_saturation, env.background_mode])
	if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		var s := env.sky.sky_material as ProceduralSkyMaterial
		print("DIAG sky top=%s hor=%s ground=%s" % [s.sky_top_color, s.sky_horizon_color, s.ground_bottom_color])
	print("DIAG sol agua color=%s e=%s | sol tarde color=%s e=%s" % [sol.light_color, sol.light_energy, tarde.light_color, tarde.light_energy])
	var atm: Node = maqueta.get("_atm")
	var rayos: Array = []
	if atm != null:
		for n in atm.get_children():
			print("DIAG atm hijo ", n.name, " ", n.get_class())
			if n is MeshInstance3D and String(n.name).begins_with("Rayos"):
				rayos.append(n)
	print("DIAG rayos=%d" % rayos.size())
	var solo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.substr(5)
	for v in VISTAS:
		if solo != "" and not String(v[0]).begins_with(solo):
			continue
		print("DIAG vista ", v[0])
		colocar_jugador(v[1])
		maqueta.call("fijar_modo", 1, 3)
		maqueta.set("_giro_cam", 0.0)
		maqueta.set("_camara_salto", true)
		await avanzar(60)
		await _foto("%s_%s_%s" % [v[0], version, variante])
		if "giros" in OS.get_cmdline_user_args():
			for gr in [45.0, 90.0, 135.0, 180.0, 225.0, 270.0, 315.0]:
				maqueta.set("_giro_cam", gr)
				maqueta.set("_camara_salto", true)
				await avanzar(30)
				await _foto("%s_%s_%s_g%03d" % [v[0], version, variante, int(gr)])
				_que_tapa(gr)
				if int(gr) == 270:
					var fondo := maqueta.find_child("FondoTerreno", true, false) as Node3D
					if fondo != null:
						fondo.visible = false
						await avanzar(2)
						await _foto("%s_%s_g270_sinfondo" % [v[0], version])
						fondo.visible = true
					var ocultos: Array = []
					for obj in maqueta.find_children("*", "MultiMeshInstance3D", true, false):
						var mm := obj as MultiMeshInstance3D
						if mm.visible:
							var caja := mm.global_transform * mm.get_aabb()
							if caja.has_point(root.get_camera_3d().global_position + Vector3.DOWN * 1.0) or caja.intersects(AABB(root.get_camera_3d().global_position - Vector3(3, 6, 3), Vector3(6, 6, 6))):
								ocultos.append(mm)
								print("DIAG mm cerca ", mm.get_path(), " ", mm.multimesh.mesh.resource_name if mm.multimesh and mm.multimesh.mesh else "")
					for grupo in ["Decorado", "ArteFondoBosque", "VestidoV4"]:
						var este: Array = ocultos.filter(func(m): return String(m.get_path()).contains("/" + grupo + "/"))
						for mm in este:
							mm.visible = false
						await avanzar(2)
						await _foto("%s_%s_g270_sin_%s" % [v[0], version, grupo])
						for mm in este:
							mm.visible = true
					for mm in ocultos:
						if String(mm.get_path()).contains("/Decorado/"):
							var mt: Material = mm.material_override
							if mt == null and mm.multimesh.mesh:
								mt = mm.multimesh.mesh.surface_get_material(0)
							print("DIAG mat decorado ", mm.multimesh.mesh.resource_name, " ", mt, " ", (mt as ShaderMaterial).shader.resource_path if mt is ShaderMaterial else "")
							if mt is ShaderMaterial and String(mm.multimesh.mesh.resource_name) == "SM_BigTree3":
								var cod: String = (mt as ShaderMaterial).shader.code
								print("DIAG codigo BigTree3 (", cod.length(), "): ", cod.substr(0, 600).replace("\n", " | "))
								var i := cod.find("VERTEX.z")
								while i >= 0:
									print("DIAG   VERTEX.z: ", cod.substr(maxi(0, i - 160), 260).replace("\n", " | "))
									i = cod.find("VERTEX.z", i + 1)
			maqueta.set("_giro_cam", 0.0)
			maqueta.set("_camara_salto", true)
			await avanzar(30)
		if variante == "actual":
			for r in rayos:
				(r as Node3D).visible = false
			await avanzar(2)
			await _foto("%s_%s_sinrayos" % [v[0], version])
			for r in rayos:
				(r as Node3D).visible = true
	maqueta.queue_free()
	maqueta = null
	jugador = null
	lanzador = null
	await avanzar(20)


## Lo que hay entre la cámara y la mitad de abajo de la pantalla (lo que cubriría la franja inferior).
func _que_tapa(gr: float) -> void:
	var cam := root.get_camera_3d()
	var vistos: Dictionary = {}
	for sx in [0.1, 0.3, 0.5, 0.7, 0.9]:
		for sy in [0.85, 0.95]:
			var px := Vector2(root.size) * Vector2(sx, sy)
			var o := cam.project_ray_origin(px)
			var d := cam.project_ray_normal(px)
			for t in range(1, 30):
				var p := o + d * float(t) * 0.25
				for obj in maqueta.find_children("*", "GeometryInstance3D", true, false):
					var g := obj as GeometryInstance3D
					if vistos.has(g) or not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
						continue
					if g is MultiMeshInstance3D:
						continue
					var caja := g.global_transform * g.get_aabb()
					if caja.has_point(p) and (caja.size.length() < 30.0 or t <= 8):
						vistos[g] = true
						print("DIAG tapa g%d t=%.1f %s  mat=%s  caja=%s" % [int(gr), float(t) * 0.25, g.get_path(), g.material_override, caja.size])


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_jpg(DIR + "/" + nombre + ".jpg", 0.85)
