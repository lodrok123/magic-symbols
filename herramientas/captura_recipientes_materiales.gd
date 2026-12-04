extends "res://herramientas/escenario_muestra_materiales.gd"
## Misma prueba con proyectiles y guardado, con primeros planos del arte nuevo.
var carpeta_capturas: String = "res://docs/capturas/recipientes_materiales_2026-12-02"
func capturar(nombre: String) -> void:
	if DisplayServer.get_name()=="headless": return
	var anterior: Camera3D = root.get_camera_3d()
	var puzles: Node = maqueta.get_node("Puzles")
	var piezas: Array = ["condensador","decantador"] if nombre=="01_entrada" else []
	if nombre=="04_condensador": piezas=["condensador"]
	if nombre=="05_capas" or nombre=="06_restaurado": piezas=["decantador"]
	if nombre in ["07_base","08_norn"]: piezas=["condensador","decantador"]
	var carpeta: String = carpeta_capturas
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(carpeta))
	for id in piezas:
		var pieza: Node3D = puzles.nodo(id)
		var camara := Camera3D.new()
		root.add_child(camara)
		camara.projection=Camera3D.PROJECTION_ORTHOGONAL
		camara.size=2.8
		camara.global_position=pieza.global_position+Vector3(1.7,3.3,3.1)
		camara.look_at(pieza.global_position+Vector3(0,0.45,0))
		camara.make_current()
		await avanzar(15)
		await RenderingServer.frame_post_draw
		var resultado: Error = root.get_texture().get_image().save_png(carpeta+"/"+nombre+"_"+id+".png")
		_ok("captura "+nombre+" "+id,resultado==OK)
		camara.free()
		if is_instance_valid(anterior): anterior.make_current()
