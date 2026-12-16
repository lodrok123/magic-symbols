extends "res://herramientas/escenario_base.gd"
## 16/12 (Pablo: «el viento no debería afectar a los troncos»). Dos fotos separadas 0,4 s y, encima de la
## segunda, en rojo lo que se ha movido. MS_TRONCO_ANTES=1 vuelve a mecer los árboles desde el pie (como antes).
## Guarda herramientas/viento_troncos_<antes|ahora>.png

func _escenario() -> void:
	root.get_window().size = Vector2i(1280, 720)
	var antes := OS.get_environment("MS_TRONCO_ANTES") == "1"
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaBosque01.tscn", true)
	await avanzar(20)
	colocar_jugador(Vector2i(12, 24))
	await avanzar_s(3.0)
	if antes:
		for n in maqueta.find_children("*", "GeometryInstance3D", true, false):
			var malla: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh != null else null)
			if malla == null:
				continue
			for s in malla.get_surface_count():
				var m = malla.surface_get_material(s)
				if m is ShaderMaterial:
					m.set_shader_parameter("viento_desde", 0.0)
			if n.material_override is ShaderMaterial:
				n.material_override.set_shader_parameter("viento_desde", 0.0)
	# Cámara de lado frente al roble o árbol grande más cercano a la jugadora: desde arriba el tronco no se ve.
	var objetivo := Vector3.INF
	var alto := 0.0
	var pj: Vector3 = maqueta._jugador.global_position
	for n in maqueta.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = n.multimesh
		if mm == null or mm.mesh == null or not (mm.mesh.resource_name.begins_with("SM_Oak") or mm.mesh.resource_name.begins_with("SM_BigTree")):
			continue
		for i in mm.instance_count:
			var t: Transform3D = n.global_transform * mm.get_instance_transform(i)
			if objetivo == Vector3.INF or t.origin.distance_to(pj) < objetivo.distance_to(pj):
				objetivo = t.origin
				alto = mm.mesh.get_aabb().size.y * t.basis.get_scale().y
	if objetivo != Vector3.INF:
		var cam := Camera3D.new()
		maqueta.add_child(cam)
		cam.fov = 40.0
		cam.global_position = objetivo + Vector3(0.0, alto * 0.45, alto * 1.6)
		cam.look_at(objetivo + Vector3(0.0, alto * 0.45, 0.0))
		cam.make_current()
		print("ARBOL en %s alto %.2f" % [objetivo, alto])
	# Sin sombras: la de las hojas se mueve sobre el tronco y se confundiría con él.
	if OS.get_environment("MS_SIN_SOMBRA") == "1":
		maqueta._sol.shadow_enabled = false
	# Viento de vendaval para que el movimiento se vea en una foto.
	Ocluso3D.poner_viento_global(Vector2(0.8, 0.6), 2.2)
	await avanzar_s(2.0)
	var a := root.get_texture().get_image()
	await avanzar_s(0.4)
	var b := root.get_texture().get_image()
	var movidos := 0
	for y in b.get_height():
		for x in b.get_width():
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) > 0.12:
				b.set_pixel(x, y, cb.lerp(Color(1, 0, 0), 0.75))
				movidos += 1
	var ruta := "res://herramientas/viento_troncos_%s.png" % ("antes" if antes else "ahora")
	b.save_png(ruta)
	print("CAPTURA %s píxeles movidos %d" % [ruta, movidos])
