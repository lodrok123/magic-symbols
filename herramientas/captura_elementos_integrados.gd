extends SceneTree
const Escena = preload("res://laboratorios/LabElementosIntegrados.tscn")
const DIR: String = "res://docs/capturas/elementos_integrados_2026-12-02"
func _initialize() -> void: call_deferred("ejecutar")
func ejecutar() -> void:
	var solo_taller: bool = OS.get_cmdline_user_args().has("solo=taller")
	var salida: String = DIR
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("destino="): salida=argumento.trim_prefix("destino=")
	root.size=Vector2i(1600,1000)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(salida))
	var lab := Escena.instantiate()
	root.add_child(lab)
	for modo in range(0 if solo_taller else 5):
		lab.comparacion.cambiar_modo(modo)
		if modo in [0,4]: lab.comparacion.accion("agua")
		for i in range(90): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/ab_%d.png"%[salida,modo])
		print("Capturado A/B ",modo)
	lab.pestañas.current_tab=1
	for modo in range(6):
		lab.taller.cambiar(modo)
		if modo==0:
			lab.taller.hechizo("calor",lab.taller.reactor)
			lab.taller.hechizo("frio",lab.taller.reactor)
			lab.taller.hechizo("calor",lab.taller.baba)
		if modo==3:
			lab.taller.destino=lab.taller.destinos.buscar(Vector3.ZERO,3,func(p: Vector3) -> Vector3: return p,func(p: Vector3) -> bool: return p.x<0 and p.z>0)
			lab.taller.refrescar()
		for i in range(75): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/taller_%d.png"%[salida,modo])
		print("Capturado taller ",modo)
	lab.free()
	await process_frame
	print("Captura de elementos integrados finalizada")
	quit()
