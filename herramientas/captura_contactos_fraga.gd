extends SceneTree
## Misma escala y cámara para los tres elementos. Medición de laboratorio, no de la ruta.
const Fx = preload("res://presentacion/vfx/impactos_demo_b.gd")
func _initialize() -> void:
	_capturar.call_deferred()

func _capturar() -> void:
	var destino := OS.get_cmdline_user_args()[0]
	var sala := Node3D.new()
	root.add_child(sala)
	var cam := Camera3D.new()
	sala.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.1
	cam.position = Vector3(3,5,8)
	cam.look_at(Vector3.ZERO)
	cam.current = true
	var luz := DirectionalLight3D.new()
	sala.add_child(luz)
	luz.rotation_degrees = Vector3(-55,-35,0)
	luz.light_energy = 1.65
	var piso := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(50,.2,50)
	piso.mesh = caja
	piso.position.y = -.72
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("495249")
	piso.material_override = mat
	sala.add_child(piso)
	for i in 12:
		await process_frame
	var tiempos := []
	for modo in [0,1,2,3,4]:
		var grupo := Node3D.new()
		sala.add_child(grupo)
		for j in 3:
			var fx = Fx.new()
			fx.element = j
			fx.tipo = modo
			fx.suelo = -.52
			grupo.add_child(fx)
			fx.position = cam.global_basis.x*(j-1)*3.68
			fx.iniciar()
		var antes := Time.get_ticks_usec()
		for f in 40:
			await RenderingServer.frame_post_draw
			var ahora := Time.get_ticks_usec()
			if f>1 and f not in [3,9,17]:
				tiempos.append((ahora-antes)/1000.0)
			antes = ahora
			if f in [2,8,16]:
				var img := root.get_texture().get_image()
				var err := img.save_jpg(destino+"/%d_%02d.jpg"%[modo,f],.94)
				assert(err==OK)
		assert(grupo.get_child_count()==0)
		grupo.queue_free()
	tiempos.sort()
	print("Contacto ms p50 / p95 ",tiempos[tiempos.size()/2]," / ",tiempos[int(tiempos.size()*.95)])
	quit()
