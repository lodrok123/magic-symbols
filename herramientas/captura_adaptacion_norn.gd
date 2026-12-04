extends SceneTree
const Lab = preload("res://escenas/LaboratorioNorn.tscn")
func _initialize() -> void: call_deferred("ejecutar")
func ejecutar() -> void:
	root.size=Vector2i(1600,1000)
	var lab: Node3D = Lab.instantiate()
	root.add_child(lab)
	var carpeta: String = "res://docs/capturas/adaptacion_norn_2026-12-02"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(carpeta))
	var fallos: int = 0
	lab.selector.item_selected.emit(1)
	if lab.indice!=1: fallos+=1
	for boton in lab.find_children("*","Button",true,false):
		if boton.text=="Cambiar cámara":
			boton.pressed.emit()
			if lab.camara.projection!=Camera3D.PROJECTION_PERSPECTIVE: fallos+=1
			boton.pressed.emit()
			if lab.camara.projection!=Camera3D.PROJECTION_ORTHOGONAL: fallos+=1
		if boton.text=="Girar ←":
			boton.pressed.emit()
			if lab.angulo>=0: fallos+=1
		if boton.text=="Girar →":
			boton.pressed.emit()
			if not is_zero_approx(lab.angulo): fallos+=1
	print("Controles selector/cámara/giro: fallos ",fallos)
	for i in range(lab.CASOS.size()):
		lab.mostrar(i)
		# Captura un fotograma identificable del atlas; el banco interactivo anima.
		lab.set_process(false)
		for hijo in lab.contenido.get_children():
			if hijo.has_meta("atlas_norn"): hijo.material_override.set_shader_parameter("fotograma",1 if lab.CASOS[i] in ["salpicadura","nube_particulas"] else 0)
		for j in range(15): await process_frame
		await RenderingServer.frame_post_draw
		var resultado: Error = root.get_texture().get_image().save_png(carpeta+"/"+lab.CASOS[i]+".png")
		if resultado!=OK: fallos+=1
		print("Captura ",lab.CASOS[i],": ",resultado)
		if lab.CASOS[i]=="vapor":
			lab.camara.projection=Camera3D.PROJECTION_PERSPECTIVE
			for j in range(15): await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(carpeta+"/vapor_perspectiva.png")!=OK: fallos+=1
			lab.camara.position=Vector3(1.75,.8,.15)
			lab.camara.look_at(Vector3(1.75,.8,-2))
			for j in range(15): await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(carpeta+"/vapor_desde_dentro.png")!=OK: fallos+=1
			lab.camara.projection=Camera3D.PROJECTION_ORTHOGONAL
			lab._colocar_camara()
	lab.free()
	print("TOTAL DE FALLOS: ",fallos)
	quit(1 if fallos else 0)
